/// Adversarial audit of the P5 note repositories: versions, concurrent
/// edits, folders, tags and the search index under sync-shaped writes.
library;

import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

String doc(String text) => deltaFromPlainText(text);
String plain(String body) => NoteDocument.parse(body).plainText;

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late NoteRepository notes;
  late NoteVersionRepository versions;
  late NoteFolderRepository folders;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    notes = NoteRepository(db, f.sync, tombstones);
    versions = NoteVersionRepository(db, f.sync, tombstones);
    folders = NoteFolderRepository(db, f.sync, tombstones);
  });
  tearDown(() => db.close());

  /// What the sync store does when a peer's edit of the body is applied: the
  /// row changes with a newer clock, no repository involved, no version.
  Future<void> remoteBodyArrives(String id, String body) async {
    f.clock.advance(const Duration(seconds: 1));
    final stamp = f.sync.stamp();
    await db.withCaptureSuspended(
      () => db.customStatement(
        'UPDATE notes SET body = ?, hlc = ?, updated_at = ?, '
        'last_device_id = ? WHERE id = ?',
        [body, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, id],
      ),
    );
    await NoteIndexer(db).reindexIds([id]);
  }

  group('the text a first edit replaces', () {
    test('a note with content keeps it as a version when first edited',
        () async {
      final note = await notes.create(title: 'T', body: doc('original words'));
      expect(await versions.count(note.id), 0);
      await notes.saveBody(note.id, doc('x'));
      final bodies = [
        for (final v in await versions.list(note.id)) plain(v.body),
      ];
      expect(bodies, contains('original words'),
          reason: 'replacing a note wholesale must leave the old text '
              'restorable');
      final original =
          (await versions.list(note.id)).firstWhere((v) => v.body == note.body);
      final r = await versions.restore(original.id);
      expect(plain(r.note.body), 'original words');
    });

    test('an empty new note gets no baseline version', () async {
      final note = await notes.create();
      await notes.saveBody(note.id, doc('first words'));
      expect(await versions.count(note.id), 1);
    });
  });

  group('a stored change the editor never saw', () {
    test('is kept as a conflict_loser version when the editor saves over it',
        () async {
      final note = await notes.create(body: doc('shared start'));
      await notes.saveBody(note.id, doc('shared start, mine'));
      await remoteBodyArrives(note.id, doc('theirs, written on the phone'));

      final r = await notes.saveBody(
        note.id,
        doc('shared start, mine and more'),
        baseBody: doc('shared start, mine'),
      );
      expect(r.changed, isTrue);
      expect(plain(r.note.body), 'shared start, mine and more');
      final losers = [
        for (final v in await versions.list(note.id))
          if (v.reason == 'conflict_loser') v,
      ];
      expect(losers, hasLength(1));
      expect(plain(losers.single.body), 'theirs, written on the phone');
      // Restorable like any version.
      final back = await versions.restore(losers.single.id);
      expect(plain(back.note.body), 'theirs, written on the phone');
    });

    test('saving on top of our own last save adds no conflict version',
        () async {
      final note = await notes.create(body: doc('a'));
      await notes.saveBody(note.id, doc('ab'));
      await notes.saveBody(note.id, doc('abc'), baseBody: doc('ab'));
      await notes.saveBody(note.id, doc('abcd'), baseBody: doc('abc'));
      expect(
          (await versions.list(note.id))
              .where((v) => v.reason == 'conflict_loser'),
          isEmpty);
    });

    test('the same foreign text is kept once, not once per autosave', () async {
      final note = await notes.create(body: doc('start'));
      await notes.saveBody(note.id, doc('start mine'));
      await remoteBodyArrives(note.id, doc('foreign'));
      await notes.saveBody(note.id, doc('start mine 2'),
          baseBody: doc('start mine'));
      // A retry of the same save after it landed: stored is now ours.
      await notes.saveBody(note.id, doc('start mine 2'),
          baseBody: doc('start mine'));
      expect(
          (await versions.list(note.id))
              .where((v) => plain(v.body) == 'foreign'),
          hasLength(1));
    });
  });

  group('conflict list', () {
    test('keeping the same conflict twice makes one version', () async {
      final note = await notes.create(body: doc('kept'));
      await db.customStatement(
        'INSERT INTO sync_conflict (id, entity_table, row_id, column_name, '
        'lost_value, lost_hlc, lost_device, kept_hlc, created_at) '
        "VALUES ('c1', 'notes', ?, 'body', ?, ?, 'dev', ?, 5)",
        [
          note.id,
          jsonEncode(doc('lost words')),
          '${1700000000000.toRadixString(16).padLeft(12, '0')}-0000-'
              '${'a' * 16}',
          'b' * 34,
        ],
      );
      final a = await versions.keepConflictAsVersion('c1');
      final b = await versions.keepConflictAsVersion('c1');
      expect(b.id, a.id, reason: 'a double tap must not duplicate');
      expect(await versions.count(note.id), 1);
    });
  });

  group('folders', () {
    test('deleting a folder with notes and undoing restores them', () async {
      final folder = await folders.create(name: 'F');
      final sub = await folders.create(name: 'Sub', parentId: folder.id);
      final a = await notes.create(title: 'A', folderId: folder.id);
      final b = await notes.create(title: 'B', folderId: sub.id);
      final r = await folders.delete(folder.id);
      expect((await notes.find(a.id))!.folderId, isNull);
      expect((await folders.find(sub.id))!.parentId, isNull);
      await folders.restoreDeleted(r);
      expect((await notes.find(a.id))!.folderId, folder.id);
      expect((await notes.find(b.id))!.folderId, sub.id);
      expect((await folders.find(sub.id))!.parentId, folder.id);
      expect(await NoteIndexer(db).isConsistent(), isTrue);
    });
  });

  group('bodies a peer or an older build may have written', () {
    final bodies = <String, String>{
      'not json': 'just words',
      'not a list': '{"insert":"x"}',
      'op without insert': '[{"retain":3}]',
      'insert is a number': '[{"insert":5}]',
      'unknown embed': '[{"insert":{"image":"a.png"}},{"insert":"\\n"}]',
      'embed with wrong id type':
          '[{"insert":{"note":5}},{"insert":{"task":null}},{"insert":"\\n"}]',
      'attributes of the wrong type':
          '[{"insert":"x","attributes":"bold"},{"insert":"\\n","attributes":{"header":"1","list":7}}]',
      'link of the wrong type':
          '[{"insert":"x","attributes":{"link":42}},{"insert":"\\n"}]',
      'empty list': '[]',
      'no final newline': '[{"insert":"abc"}]',
      'deep nesting': '${'[' * 5000}${']' * 5000}',
      'only an embed': '[{"insert":{"divider":"hr"}}]',
      'lone surrogate': '[{"insert":"a\\ud800b\\n"}]',
    };
    for (final e in bodies.entries) {
      test('a synced body (${e.key}) cannot break the readers', () async {
        final note = await notes.create(title: 'N', body: doc('x'));
        f.clock.advance(const Duration(seconds: 1));
        final stamp = f.sync.stamp();
        await db.withCaptureSuspended(
          () => db.customStatement(
            'UPDATE notes SET body = ?, hlc = ?, updated_at = ?, '
            'last_device_id = ? WHERE id = ?',
            [e.value, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, note.id],
          ),
        );
        await NoteIndexer(db).reindexIds([note.id]);
        final row = (await notes.find(note.id))!;
        NoteRepository.summaryOf(row);
        await notes.list();
        await notes.counts();
        await NoteSearchRepository(db, f.sync, tombstones).search('abc');
        await NoteSearchRepository(db, f.sync, tombstones, forceScan: true)
            .search('abc');
        await NoteLinkRepository(db, f.sync, tombstones).linkedTaskIds(note.id);
        expect(await NoteIndexer(db).isConsistent(), isTrue);
        // Saving over it is allowed (the editor shows its text).
        await notes.saveBody(note.id, doc('fixed'), baseBody: row.body);
      });
    }
  });

  group('size', () {
    String words(int n) => List.generate(n, (i) => 'word$i').join(' ');

    test('a 10,000 word note saves, versions, indexes and searches quickly',
        () async {
      final note = await notes.create(title: 'Big', body: doc(words(10000)));
      final watch = Stopwatch()..start();
      for (var i = 0; i < 5; i++) {
        f.clock.advance(const Duration(minutes: 6));
        await notes.saveBody(note.id, doc('${words(10000)} edit $i'));
      }
      final hits = await NoteSearchRepository(db, f.sync, tombstones)
          .search('word9999 edit');
      expect(hits, hasLength(1));
      NoteRepository.summaryOf((await notes.find(note.id))!);
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });

    test('watching one note does not follow other notes\' content', () async {
      final a = await notes.create(title: 'A', body: doc('a'));
      final b = await notes.create(title: 'B', body: doc('b'));
      final seen = <String?>[];
      final sub = notes.watchOne(a.id).listen((n) => seen.add(n?.title));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await notes.saveBody(a.id, doc('a2'), title: 'A2');
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await notes.delete(a.id);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await sub.cancel();
      expect(seen, ['A', 'A2', null]);
      expect((await notes.find(b.id))!.title, 'B');
    });
  });

  group('holds', () {
    test('a note in a folder a peer deleted reads as unfiled', () async {
      final folder = await folders.create(name: 'F');
      final note = await notes.create(title: 'N', folderId: folder.id);
      f.clock.advance(const Duration(seconds: 1));
      final stamp = f.sync.stamp();
      await db.withCaptureSuspended(
        () => db.customStatement(
          'UPDATE note_folders SET deleted_at = ?, hlc = ?, updated_at = ?, '
          'last_device_id = ? WHERE id = ?',
          [
            stamp.updatedAt,
            stamp.hlcSql,
            stamp.updatedAt,
            stamp.deviceSql,
            folder.id
          ],
        ),
      );
      expect([
        for (final n
            in await notes.list(filter: const NoteFilter(unfiled: true)))
          n.id
      ], [
        note.id
      ]);
      expect(
          await notes.list(filter: NoteFilter(folderId: folder.id)), isEmpty);
      expect((await notes.counts()).unfiled, 1);
      await expectLater(notes.move(note.id, folder.id), throwsArgumentError);
    });

    test('the same tag on the same note is one membership row, revived',
        () async {
      final tags = TagRepository(db, f.sync, tombstones);
      final tag = await tags.create(name: 'idea');
      final note = await notes.create(title: 'N');
      await notes.addTag(note.id, tag.id);
      await notes.addTag(note.id, tag.id);
      await notes.removeTag(note.id, tag.id);
      await notes.addTag(note.id, tag.id);
      final rows = await db.customSelect(
          'SELECT id, deleted_at FROM note_tags WHERE note_id = ?',
          variables: [Variable<String>(note.id)]).get();
      expect(rows, hasLength(1));
      expect(rows.single.read<String>('id'), noteTagId(note.id, tag.id));
      expect(rows.single.read<int?>('deleted_at'), isNull);
    });

    test('a duplicate is a different note with its own identity', () async {
      final a = await notes.create(title: 'A', body: doc('text'));
      final b = await notes.duplicate(a.id, title: 'A (copy)');
      expect(b.id, isNot(a.id));
      expect(b.body, a.body);
      expect(await versions.count(b.id), 0);
    });
  });

  group('index drift', () {
    test('a remote edit and a remote delete leave the index consistent',
        () async {
      final a = await notes.create(title: 'A', body: doc('alpha'));
      await remoteBodyArrives(a.id, doc('omega'));
      expect(await NoteIndexer(db).isConsistent(), isTrue);
      final hits =
          await NoteSearchRepository(db, f.sync, tombstones).search('omega');
      expect(hits.map((h) => h.note.id), [a.id]);
      await notes.delete(a.id);
      expect(await NoteIndexer(db).isConsistent(), isTrue);
    });
  });
}
