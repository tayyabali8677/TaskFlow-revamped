/// P5-T02: note folders, notes, versions, tags and links on real SQLite.
library;

import 'dart:convert';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

String doc(String text) => deltaFromPlainText(text);

void main() {
  late TaskFlowDatabase db;
  late Fixture f;
  late TombstoneService tombstones;
  late NoteFolderRepository folders;
  late NoteRepository notes;
  late NoteVersionRepository versions;
  late NoteLinkRepository links;
  late TaskRepository tasks;
  late TagRepository tags;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    folders = NoteFolderRepository(db, f.sync, tombstones);
    notes = NoteRepository(db, f.sync, tombstones);
    versions = NoteVersionRepository(db, f.sync, tombstones);
    links = NoteLinkRepository(db, f.sync, tombstones);
    tasks = TaskRepository(db, f.sync, tombstones);
    tags = TagRepository(db, f.sync, tombstones);
  });
  tearDown(() => db.close());

  Future<String> hlcOf(String table, String id) async =>
      (await db.customSelect('SELECT hlc FROM $table WHERE id = ?',
              variables: [Variable<String>(id)]).getSingle())
          .read<String>('hlc');

  Future<int> n(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  group('folders', () {
    test(
        'create nests, numbers siblings and refuses a blank name or a dead '
        'parent', () async {
      final a = await folders.create(name: ' Work ');
      final b = await folders.create(name: 'Home');
      final c = await folders.create(name: 'Plans', parentId: a.id);
      expect(a.name, 'Work', reason: 'trimmed');
      expect([a.position, b.position], [0, 1]);
      expect(c.parentId, a.id);
      expect(c.position, 0);
      await expectLater(
          folders.create(name: '  '), throwsA(isA<ArgumentError>()));
      await expectLater(folders.create(name: 'x', parentId: 'nope'),
          throwsA(isA<ArgumentError>()));
      expect((await folders.tree()).childrenOf(a.id), [c.id]);
    });

    test('rename and move stamp; an unchanged update writes nothing', () async {
      final a = await folders.create(name: 'A');
      final before = await hlcOf('note_folders', a.id);
      await folders.update(a.id, name: const Value('A'));
      expect(await hlcOf('note_folders', a.id), before);
      final renamed = await folders.update(a.id, name: const Value('B'));
      expect(renamed.name, 'B');
      expect(await hlcOf('note_folders', a.id), isNot(before));
      await expectLater(folders.update('missing'), throwsStateError);
    });

    test('a cycle is refused: under itself or under a descendant', () async {
      final a = await folders.create(name: 'A');
      final b = await folders.create(name: 'B', parentId: a.id);
      final c = await folders.create(name: 'C', parentId: b.id);
      await expectLater(folders.move(a.id, a.id), throwsArgumentError);
      await expectLater(folders.move(a.id, c.id), throwsArgumentError);
      await expectLater(folders.move(a.id, b.id), throwsArgumentError);
      final moved = await folders.move(c.id, null);
      expect(moved.parentId, isNull);
      expect((await folders.tree()).rootIds, containsAll([a.id, c.id]));
      await expectLater(folders.move(c.id, 'nope'), throwsArgumentError);
    });

    test(
        'deleting a folder moves its notes to the root and its subfolders up, '
        'and tombstones only the folder', () async {
      final top = await folders.create(name: 'Top');
      final mid = await folders.create(name: 'Mid', parentId: top.id);
      final leaf = await folders.create(name: 'Leaf', parentId: mid.id);
      final n1 = await notes.create(title: 'in mid', folderId: mid.id);
      final n2 = await notes.create(title: 'in leaf', folderId: leaf.id);

      final r = await folders.delete(mid.id);
      expect(await folders.find(mid.id), isNull);
      expect(r.movedNoteIds, [n1.id]);
      expect(r.movedFolderIds, [leaf.id]);
      expect((await notes.find(n1.id))!.folderId, isNull,
          reason: 'moved to the root, not deleted');
      expect((await notes.find(n2.id))!.folderId, leaf.id);
      expect((await folders.find(leaf.id))!.parentId, top.id,
          reason: 'moved up to the deleted folder\'s parent');
      expect(
          await n(
              'SELECT COUNT(*) AS n FROM notes WHERE deleted_at IS NOT NULL'),
          0);
      expect(
          await n('SELECT COUNT(*) AS n FROM note_folders '
              'WHERE deleted_at IS NOT NULL'),
          1);
    });

    test('deleting a root folder sends its subfolders to the root', () async {
      final a = await folders.create(name: 'A');
      final b = await folders.create(name: 'B', parentId: a.id);
      final r = await folders.delete(a.id);
      expect(r.parentId, isNull);
      expect((await folders.find(b.id))!.parentId, isNull);
    });

    test('undo puts back only what is still where the delete left it',
        () async {
      final top = await folders.create(name: 'Top');
      final mid = await folders.create(name: 'Mid', parentId: top.id);
      final kept = await notes.create(title: 'kept', folderId: mid.id);
      final edited = await notes.create(title: 'edited', folderId: mid.id);
      final r = await folders.delete(mid.id);
      // Someone files one of the notes elsewhere before the undo.
      final other = await folders.create(name: 'Other');
      await notes.move(edited.id, other.id);

      await folders.restoreDeleted(r);
      expect((await folders.find(mid.id))!.parentId, top.id);
      expect((await notes.find(kept.id))!.folderId, mid.id);
      expect((await notes.find(edited.id))!.folderId, other.id,
          reason: 'a later edit is never overwritten');
    });

    test('undo is refused when the folder was changed since the delete',
        () async {
      final a = await folders.create(name: 'A');
      final r = await folders.delete(a.id);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE note_folders SET hlc = ? WHERE id = ?', ['f' * 34, a.id]));
      await expectLater(
          folders.restoreDeleted(r), throwsA(isA<RestoreRefused>()));
      expect(await folders.find(a.id), isNull, reason: 'nothing was revived');
    });

    test('reorder renumbers once, in one clock reading', () async {
      final a = await folders.create(name: 'A');
      final b = await folders.create(name: 'B');
      final c = await folders.create(name: 'C');
      await folders.reorder(null, [c.id, a.id, b.id]);
      final listed = await folders.list();
      expect([for (final x in listed) x.id], [c.id, a.id, b.id]);
      expect(
          await hlcOf('note_folders', c.id), await hlcOf('note_folders', a.id));
      await expectLater(
          folders.reorder(null, [a.id, a.id]), throwsArgumentError);
    });

    test('a folder whose parent was deleted elsewhere is drawn at the root',
        () async {
      final a = await folders.create(name: 'A');
      final b = await folders.create(name: 'B', parentId: a.id);
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE note_folders SET deleted_at = 1 WHERE id = ?', [a.id]));
      final tree = await folders.tree();
      expect(tree.rootIds, [b.id]);
      expect(tree.parentOf(b.id), isNull);
    });
  });

  group('notes', () {
    test('create stores the empty document by default and the given one',
        () async {
      final blank = await notes.create();
      expect(blank.body, emptyDeltaBody);
      expect(blank.bodyFormat, 'delta_v1');
      expect(blank.createdAt, f.clock.millis);
      final n1 =
          await notes.create(title: 'T', body: doc('hello'), pinned: true);
      expect(NoteDocument.parse(n1.body).plainText, 'hello');
      expect(n1.pinned, isTrue);
      await expectLater(
          notes.create(body: 'not json'), throwsA(isA<ArgumentError>()));
      await expectLater(notes.create(body: '{"a":1}'), throwsArgumentError);
      await expectLater(notes.create(folderId: 'nope'), throwsArgumentError);
      expect(await n('SELECT COUNT(*) AS n FROM notes'), 2,
          reason: 'a refused create writes nothing');
    });

    test('the list filters by folder, subfolders, unfiled, tag and pin',
        () async {
      final a = await folders.create(name: 'A');
      final b = await folders.create(name: 'B', parentId: a.id);
      final tag = await tags.create(name: 'idea');
      final root = await notes.create(title: 'root');
      final inA = await notes.create(title: 'inA', folderId: a.id);
      final inB =
          await notes.create(title: 'inB', folderId: b.id, pinned: true);
      await notes.addTag(inB.id, tag.id);

      Future<Set<String>> ids(NoteFilter fl) async =>
          {for (final x in await notes.list(filter: fl)) x.id};
      expect(await ids(const NoteFilter()), {root.id, inA.id, inB.id});
      expect(await ids(NoteFilter(folderId: a.id)), {inA.id});
      expect(await ids(NoteFilter(folderId: a.id, includeSubfolders: true)),
          {inA.id, inB.id});
      expect(await ids(const NoteFilter(unfiled: true)), {root.id});
      expect(await ids(NoteFilter(tagId: tag.id)), {inB.id});
      expect(await ids(const NoteFilter(pinnedOnly: true)), {inB.id});

      // A note in a deleted folder reads as unfiled.
      await folders.delete(a.id);
      expect(await ids(const NoteFilter(unfiled: true)), {root.id, inA.id});
      expect(await ids(NoteFilter(folderId: a.id)), isEmpty);
    });

    test('sorts: pinned first, then updated, created or title', () async {
      f.clock.advance(const Duration(minutes: 1));
      final first = await notes.create(title: 'banana');
      f.clock.advance(const Duration(minutes: 1));
      final second = await notes.create(title: 'Apple');
      f.clock.advance(const Duration(minutes: 1));
      final third = await notes.create(title: 'cherry', pinned: true);
      f.clock.advance(const Duration(minutes: 1));
      await notes.setMeta(first.id, icon: const Value('x'));

      Future<List<String>> order(NoteSort s, {bool desc = true}) async => [
            for (final x in await notes.list(sort: s, descending: desc)) x.id,
          ];
      expect(await order(NoteSort.updated), [third.id, first.id, second.id]);
      expect(await order(NoteSort.created), [third.id, second.id, first.id]);
      expect(await order(NoteSort.title, desc: false),
          [third.id, second.id, first.id],
          reason: 'case-insensitive: Apple, banana (cherry is pinned)');
    });

    test('saveBody writes only a real difference and refuses a bad body',
        () async {
      final note = await notes.create(body: doc('one'));
      final before = await hlcOf('notes', note.id);
      final same = await notes.saveBody(note.id, doc('one'));
      expect(same.changed, isFalse);
      expect(await hlcOf('notes', note.id), before);
      final r = await notes.saveBody(note.id, doc('two'), title: 'Titled');
      expect(r.changed, isTrue);
      expect(r.note.title, 'Titled');
      expect(NoteDocument.parse(r.note.body).plainText, 'two');
      await expectLater(notes.saveBody(note.id, '[oops'), throwsArgumentError);
      expect((await notes.find(note.id))!.body, r.note.body,
          reason: 'a refused save changes nothing');
      await expectLater(notes.saveBody('missing', doc('x')), throwsStateError);
    });

    test(
        'versions follow the policy: first save, then time or size, manual '
        'always', () async {
      final note = await notes.create(body: doc('start'));
      expect(await versions.count(note.id), 0);

      var r = await notes.saveBody(note.id, doc('start one'));
      expect(r.versionId, isNotNull, reason: 'no version yet');
      expect(await versions.count(note.id), 2,
          reason: 'the new text and, before it, the text it replaced');

      f.clock.advance(const Duration(seconds: 30));
      r = await notes.saveBody(note.id, doc('start one two'));
      expect(r.versionId, isNull, reason: 'recent and small');

      f.clock.advance(const Duration(minutes: 6));
      r = await notes.saveBody(note.id, doc('start one two three'));
      expect(r.versionId, isNotNull, reason: 'older than five minutes');

      f.clock.advance(const Duration(seconds: 5));
      r = await notes.saveBody(note.id, doc('x' * 450));
      expect(r.versionId, isNotNull, reason: '400 or more characters changed');

      f.clock.advance(const Duration(seconds: 5));
      r = await notes.saveBody(note.id, doc('${'x' * 450}!'),
          reason: VersionReason.manual);
      expect(r.versionId, isNotNull, reason: 'manual always');
      expect((await versions.latest(note.id))!.reason, 'manual');
      expect(await versions.count(note.id), 5);
    });

    test('setMeta, pin and move write only differences', () async {
      final folder = await folders.create(name: 'F');
      final note = await notes.create(title: 'T');
      final h0 = await hlcOf('notes', note.id);
      await notes.setMeta(note.id, title: const Value('T'));
      await notes.pin(note.id, pinned: false);
      await notes.move(note.id, null);
      expect(await hlcOf('notes', note.id), h0);
      expect((await notes.pin(note.id)).pinned, isTrue);
      expect((await notes.move(note.id, folder.id)).folderId, folder.id);
      await expectLater(notes.move(note.id, 'nope'), throwsArgumentError);
      await expectLater(notes.move('missing', null), throwsStateError);
    });

    test('duplicate copies body, metadata, folder and tags, not the history',
        () async {
      final folder = await folders.create(name: 'F');
      final tag = await tags.create(name: 'idea');
      final src = await notes.create(
          title: 'Src', body: doc('body'), folderId: folder.id, icon: 'i');
      await notes.addTag(src.id, tag.id);
      await notes.saveBody(src.id, doc('body 2'));
      final copy = await notes.duplicate(src.id, title: 'Src copy');
      expect(copy.id, isNot(src.id));
      expect(copy.title, 'Src copy');
      expect(copy.folderId, folder.id);
      expect(copy.icon, 'i');
      expect(NoteDocument.parse(copy.body).plainText, 'body 2');
      expect(await notes.tagIdsOf(copy.id), [tag.id]);
      expect(await versions.count(copy.id), 0);
    });

    test(
        'delete tombstones the note with its history, tags and links, and '
        'undo brings them back', () async {
      final tag = await tags.create(name: 'idea');
      final task = await tasks.create(title: 'Task');
      final note = await notes.create(body: doc('hello world'));
      await notes.saveBody(note.id, doc('hello brave world'));
      await notes.addTag(note.id, tag.id);
      await links.link(note.id, task.id);

      final counts = await notes.deleteCounts(note.id);
      expect(counts.byTable, {
        'notes': 1,
        'note_versions': 2,
        'note_tags': 1,
        'note_task_links': 1
      });
      final r = await notes.delete(note.id);
      expect(r.deleteHlc, isNotNull);
      expect(await notes.find(note.id), isNull);
      expect(await notes.list(), isEmpty);
      expect(await versions.list(note.id), isEmpty);
      expect(await notes.tagIdsOf(note.id), isEmpty);
      expect(await links.tasksOf(note.id), isEmpty);
      expect(await NoteIndexer(db).isConsistent(), isTrue);
      expect(
          await n(
              "SELECT COUNT(*) AS n FROM notes_fts WHERE note_id = '${note.id}'"),
          0);

      await notes.restore(note.id, expectedHlc: r.deleteHlc!);
      expect((await notes.find(note.id))!.id, note.id);
      expect(await versions.count(note.id), 2);
      expect(await notes.tagIdsOf(note.id), [tag.id]);
      expect([for (final t in await links.tasksOf(note.id)) t.id], [task.id]);
      expect(
          await n(
              "SELECT COUNT(*) AS n FROM notes_fts WHERE note_id = '${note.id}'"),
          1,
          reason: 'indexed again');
      expect(await NoteIndexer(db).isConsistent(), isTrue);
    });

    test('undo is refused once the deleted note was changed', () async {
      final note = await notes.create(body: doc('x'));
      final r = await notes.delete(note.id);
      await expectLater(notes.restore(note.id, expectedHlc: 'f' * 34),
          throwsA(isA<RestoreRefused>()));
      await notes.restore(note.id, expectedHlc: r.deleteHlc!);
      await expectLater(
          notes.restore(note.id, expectedHlc: r.deleteHlc!), throwsStateError,
          reason: 'already live');
    });

    test('summaries and counts are derived from the body and the rows',
        () async {
      final folder = await folders.create(name: 'F');
      final a = await notes.create(
          title: 'A',
          body: jsonEncode([
            {'insert': 'Plan the trip'},
            {
              'insert': '\n',
              'attributes': {'header': 1}
            },
            {'insert': 'book flights'},
            {
              'insert': '\n',
              'attributes': {'list': 'checked'}
            },
            {'insert': 'pack'},
            {
              'insert': '\n',
              'attributes': {'list': 'unchecked'}
            },
          ]),
          folderId: folder.id);
      await notes.create(title: 'B');
      final s = NoteRepository.summaryOf(a);
      expect(s.wordCount, 6);
      expect(s.excerpt, startsWith('Plan the trip'));
      expect((s.checklist.done, s.checklist.total), (1, 2));
      final c = await notes.counts();
      expect(c.perFolder[folder.id], 1);
      expect(c.unfiled, 1);
      expect(
          await db
              .customSelect("PRAGMA table_info(notes)")
              .get()
              .then((r) => [for (final x in r) x.read<String>('name')]),
          isNot(contains('word_count')));
    });

    test(
        'tags: add is idempotent, remove tombstones, add again revives, '
        'setTags writes the difference', () async {
      final a = await tags.create(name: 'a');
      final b = await tags.create(name: 'b');
      final c = await tags.create(name: 'c');
      final note = await notes.create();
      await notes.addTag(note.id, a.id);
      final h = await hlcOf('note_tags', noteTagId(note.id, a.id));
      await notes.addTag(note.id, a.id);
      expect(await hlcOf('note_tags', noteTagId(note.id, a.id)), h);

      await notes.removeTag(note.id, a.id);
      expect(await notes.tagIdsOf(note.id), isEmpty);
      await notes.removeTag(note.id, a.id); // already gone: a no-op
      await notes.addTag(note.id, a.id);
      expect(await notes.tagIdsOf(note.id), [a.id]);
      expect(await n('SELECT COUNT(*) AS n FROM note_tags'), 1,
          reason: 'the same deterministic row was revived');

      await notes.setTags(note.id, {b.id, c.id});
      expect((await notes.tagIdsOf(note.id)).toSet(), {b.id, c.id});
      await expectLater(notes.setTags(note.id, {'nope'}), throwsArgumentError);
      expect((await notes.tagIdsOf(note.id)).toSet(), {b.id, c.id},
          reason: 'a refused set writes nothing');

      await tags.delete(b.id);
      expect([for (final t in await notes.tagsOf(note.id)) t.id], [c.id],
          reason: 'deleting a tag takes only the membership');
      expect(await notes.find(note.id), isNotNull);
    });

    test('every write advances the clock and fills the tracking columns',
        () async {
      final note = await notes.create(title: 'a');
      final row = await db.customSelect(
        'SELECT hlc, updated_at, last_device_id FROM notes WHERE id = ?',
        variables: [Variable<String>(note.id)],
      ).getSingle();
      expect(row.read<String>('last_device_id'), f.device.toString());
      var last = row.read<String>('hlc');
      for (final step in <Future<Object?> Function()>[
        () => notes.setMeta(note.id, title: const Value('b')),
        () => notes.saveBody(note.id, doc('c')),
        () => notes.pin(note.id),
      ]) {
        await step();
        final h = await hlcOf('notes', note.id);
        expect(h.compareTo(last), greaterThan(0));
        last = h;
      }
    });
  });

  group('versions', () {
    test(
        'restore keeps what it overwrites, and restoring twice returns the '
        'original', () async {
      final note = await notes.create(title: 'T0', body: doc('original'));
      await notes.saveBody(note.id, doc('first edit'), title: 'T1');
      f.clock.advance(const Duration(minutes: 10));
      await notes.saveBody(note.id, doc('second edit'), title: 'T2');
      final all = await versions.list(note.id);
      expect(all.map((v) => NoteDocument.parse(v.body).plainText),
          ['second edit', 'first edit', 'original']);
      final first = all[1];

      f.clock.advance(const Duration(minutes: 1));
      final r1 = await versions.restore(first.id);
      expect(r1.changed, isTrue);
      expect(NoteDocument.parse(r1.note.body).plainText, 'first edit');
      expect(r1.note.title, 'T1');
      // The newest version already held 'second edit', so it IS the
      // pre-restore snapshot; nothing duplicated.
      expect(r1.preRestoreVersionId, all.first.id);

      // Edit again, restore the old one again: now a real pre_restore is added.
      f.clock.advance(const Duration(minutes: 1));
      await notes.saveBody(note.id, doc('third edit'));
      f.clock.advance(const Duration(minutes: 1));
      final r2 = await versions.restore(first.id);
      final pre = await versions.find(r2.preRestoreVersionId!);
      expect(pre!.reason, 'pre_restore');
      expect(NoteDocument.parse(pre.body).plainText, 'third edit');

      // Restoring the pre_restore version brings the original back.
      await versions.restore(pre.id);
      expect(NoteDocument.parse((await notes.find(note.id))!.body).plainText,
          'third edit');
      expect(await NoteIndexer(db).isConsistent(), isTrue);
    });

    test('restoring what the note already says writes nothing', () async {
      final note = await notes.create(body: doc('same'));
      final saved = await notes.saveBody(note.id, doc('same!'));
      final before = await hlcOf('notes', note.id);
      final r = await versions.restore(saved.versionId!);
      expect(r.changed, isFalse);
      expect(await hlcOf('notes', note.id), before);
    });

    test('restore updates the search index', () async {
      final note = await notes.create(body: doc('alpha beta'));
      final saved = await notes.saveBody(note.id, doc('gamma delta'));
      f.clock.advance(const Duration(minutes: 10));
      await notes.saveBody(note.id, doc('epsilon zeta'));
      await versions.restore(saved.versionId!);
      Future<int> hits(String q) => n(
          "SELECT COUNT(*) AS n FROM notes_fts WHERE notes_fts MATCH '\"$q\"'");
      expect(await hits('gamma'), 1);
      expect(await hits('epsilon'), 0);
    });

    test('delete a version is a tombstone; undo revives it', () async {
      final note = await notes.create(body: doc('a'));
      final v = (await notes.saveBody(note.id, doc('b'))).versionId!;
      final r = await versions.delete(v);
      expect(await versions.find(v), isNull);
      expect(await versions.count(note.id), 1, reason: 'the baseline stays');
      await versions.restoreDeleted(v, expectedHlc: r.deleteHlc!);
      expect(await versions.count(note.id), 2);
    });

    test(
        'snapshot takes a manual version, but not of what is already the '
        'newest', () async {
      final note = await notes.create(body: doc('a'));
      expect(await versions.snapshot(note.id), isNotNull);
      expect(await versions.snapshot(note.id), isNull);
      expect((await versions.latest(note.id))!.reason, 'manual');
    });

    test(
        'retention thins by tombstoning, never deleting, and spares conflict '
        'losers', () async {
      final note = await notes.create(body: doc('a'));
      const day = Duration.millisecondsPerDay;
      final now = f.clock.millis;
      // Ten versions on each of two old days, and a conflict loser.
      Future<void> put(int savedAt, String reason, int i) async {
        await f.insert('note_versions', {
          'note_id': note.id,
          'body': doc('v$i'),
          'saved_at': savedAt,
          'reason': reason,
        });
      }

      final old1 = now - 60 * day;
      final old2 = now - 50 * day;
      for (var i = 0; i < 10; i++) {
        await put(old1 + i * 1000, 'autosave', i);
        await put(old2 + i * 1000, 'autosave', 100 + i);
      }
      await put(old1 - 5, 'conflict_loser', 999);
      expect(await versions.count(note.id), 21);

      final removed = await versions.applyRetention();
      expect(removed, hasLength(18), reason: 'one per old day survives');
      expect(await versions.count(note.id), 3);
      final losers = await versions.list(note.id);
      expect(losers.where((v) => v.reason == 'conflict_loser'), hasLength(1));
      expect(
          await n('SELECT COUNT(*) AS n FROM note_versions '
              'WHERE deleted_at IS NOT NULL'),
          18,
          reason: 'tombstones, not deletes');
    });

    test(
        'a body that lost a concurrent edit is read from the conflict list '
        'and can be kept as a version', () async {
      final note = await notes.create(body: doc('kept'));
      await db.customStatement(
        'INSERT INTO sync_conflict (id, entity_table, row_id, column_name, '
        'lost_value, lost_hlc, lost_device, kept_hlc, created_at) '
        "VALUES ('c1', 'notes', ?, 'body', ?, ?, 'dev', ?, 5)",
        [
          note.id,
          jsonEncode(doc('the lost words')),
          '${1700000000000.toRadixString(16).padLeft(12, '0')}-0000-'
              '${'a' * 16}',
          'b' * 34,
        ],
      );
      await db.customStatement(
        'INSERT INTO sync_conflict (id, entity_table, row_id, column_name, '
        'lost_value, lost_hlc, lost_device, kept_hlc, created_at) '
        "VALUES ('c2', 'tasks', 'x', 'notes', '\"other\"', 'h', 'dev', 'k', 6)",
      );
      final found = await versions.conflictsOf(note.id);
      expect(found, hasLength(1));
      expect(NoteDocument.parse(found.single.lostBody).plainText,
          'the lost words');

      final v = await versions.keepConflictAsVersion(found.single.id);
      expect(v.reason, 'conflict_loser');
      expect(v.savedAt, 1700000000000, reason: 'when it was written');
      expect(NoteDocument.parse(v.body).plainText, 'the lost words');
      expect(await versions.conflictsOf(note.id), isEmpty, reason: 'resolved');
      await expectLater(versions.keepConflictAsVersion('c2'), throwsStateError);
      // Restoring it is an ordinary, reversible restore.
      final r = await versions.restore(v.id);
      expect(NoteDocument.parse(r.note.body).plainText, 'the lost words');
    });
  });

  group('links', () {
    test('link and unlink are idempotent and revive the same row', () async {
      final note = await notes.create();
      final task = await tasks.create(title: 'T');
      final l1 = await links.link(note.id, task.id);
      final l2 = await links.link(note.id, task.id);
      expect(l2.id, l1.id);
      expect(l1.id, noteTaskLinkId(note.id, task.id));
      expect(await links.unlink(note.id, task.id), isTrue);
      expect(await links.unlink(note.id, task.id), isFalse);
      await links.link(note.id, task.id);
      expect(await n('SELECT COUNT(*) AS n FROM note_task_links'), 1);
      await expectLater(links.link('missing', task.id), throwsArgumentError);
      await expectLater(links.link(note.id, 'missing'), throwsArgumentError);
    });

    test(
        'deleting a task takes its links; undoing the delete brings them '
        'back', () async {
      final note = await notes.create();
      final task = await tasks.create(title: 'T');
      await links.link(note.id, task.id);
      final r = await tasks.delete(task.id);
      expect(await links.tasksOf(note.id), isEmpty);
      expect(await links.notesOfTask(task.id), isEmpty);
      await tombstones.restore('tasks', task.id, expectedHlc: r.deleteHlc!);
      expect([for (final t in await links.tasksOf(note.id)) t.id], [task.id]);
      expect(
          [for (final x in await links.notesOfTask(task.id)) x.id], [note.id]);
    });

    test('links written in the text give backlinks and a derived task count',
        () async {
      final target = await notes.create(title: 'Target', body: doc('t'));
      final task = await tasks.create(title: 'T');
      final other = await tasks.create(title: 'U');
      final src = await notes.create(
        title: 'Src',
        body: jsonEncode([
          {'insert': 'see '},
          {
            'insert': 'target',
            'attributes': {'link': 'taskflow://note/${target.id}'}
          },
          {'insert': ' and taskflow://task/${task.id} and '},
          {
            'insert': {'task': other.id}
          },
          {'insert': '\n'},
        ]),
      );
      expect([for (final x in await links.backlinksOfNote(target.id)) x.id],
          [src.id]);
      expect([for (final x in await links.backlinksOfTask(task.id)) x.id],
          [src.id]);
      expect([for (final x in await links.outgoingNotes(src.id)) x.id],
          [target.id]);
      expect(await links.linkedTaskIds(src.id), {task.id, other.id});

      // An explicit link to a task already named in the text counts once.
      await links.link(src.id, task.id);
      expect(await links.linkedTaskCount(src.id), 2);
      final third = await tasks.create(title: 'V');
      await links.link(src.id, third.id);
      expect(await links.linkedTaskCount(src.id), 3);

      // A deleted task, an edit that drops the link and a deleted source all
      // remove it.
      await tasks.delete(other.id);
      expect(await links.linkedTaskCount(src.id), 2);
      await notes.saveBody(src.id, doc('no links now'));
      expect(await links.backlinksOfNote(target.id), isEmpty);
      expect(await links.backlinksOfTask(task.id), isEmpty);
      expect(await links.linkedTaskCount(src.id), 2,
          reason: 'only the explicit links are left');
    });

    test('a deleted source note is not a backlink; a self link is ignored',
        () async {
      final a = await notes.create(title: 'A');
      final b =
          await notes.create(title: 'B', body: doc('taskflow://note/${a.id}'));
      await notes.saveBody(a.id, doc('taskflow://note/${a.id}'));
      expect([for (final x in await links.backlinksOfNote(a.id)) x.id], [b.id]);
      await notes.delete(b.id);
      expect(await links.backlinksOfNote(a.id), isEmpty);
    });
  });

  group('indexes follow every path', () {
    test(
        'create, edit, rename, delete and restore keep one current entry per '
        'live note', () async {
      final indexer = NoteIndexer(db);
      final a = await notes.create(title: 'Alpha', body: doc('first words'));
      final b = await notes.create(title: 'Beta', body: doc('second words'));
      expect(await indexer.isConsistent(), isTrue);
      await notes.saveBody(a.id, doc('changed words'));
      await notes.setMeta(b.id, title: const Value('Renamed'));
      expect(await indexer.isConsistent(), isTrue);
      final r = await notes.delete(a.id);
      expect(await indexer.isConsistent(), isTrue);
      expect(await n('SELECT COUNT(*) AS n FROM notes_fts'), 1);
      await notes.restore(a.id, expectedHlc: r.deleteHlc!);
      expect(await n('SELECT COUNT(*) AS n FROM notes_fts'), 2);
      expect(await indexer.isConsistent(), isTrue);
      final title = await db.customSelect(
          "SELECT title FROM notes_fts WHERE note_id = ?",
          variables: [Variable<String>(b.id)]).getSingle();
      // The index holds the folded form (P9-T05).
      expect(title.read<String>('title'), 'renamed');
    });

    test(
        'metadata writes (pin, move, folder delete and its undo) keep the '
        'entries current without rewriting them', () async {
      final indexer = NoteIndexer(db);
      final folder = await folders.create(name: 'F');
      final a = await notes.create(
          title: 'Alpha', body: doc('findme text'), folderId: folder.id);
      await notes.pin(a.id);
      expect(await indexer.isConsistent(), isTrue, reason: 'after a pin');
      await notes.move(a.id, null);
      await notes.move(a.id, folder.id);
      expect(await indexer.isConsistent(), isTrue, reason: 'after moves');
      final r = await folders.delete(folder.id);
      expect(await indexer.isConsistent(), isTrue,
          reason: 'after a folder delete');
      await folders.restoreDeleted(r);
      expect(await indexer.isConsistent(), isTrue, reason: 'after the undo');
      expect(await indexer.repairStale(), 0);
      expect(
          await n("SELECT COUNT(*) AS n FROM notes_fts "
              "WHERE notes_fts MATCH '\"findme\"'"),
          1);
    });

    test('a change the repository did not make is caught and repaired',
        () async {
      final indexer = NoteIndexer(db);
      final a = await notes.create(body: doc('before'));
      await db.withCaptureSuspended(() async {
        // What applying a peer's edit looks like to the indexes.
        await db.customStatement(
            'UPDATE notes SET body = ?, hlc = ? WHERE id = ?',
            [doc('after'), 'f' * 34, a.id]);
      });
      expect(await indexer.isConsistent(), isFalse);
      expect(await indexer.repairStale(), 1);
      expect(await indexer.isConsistent(), isTrue);
      expect(await indexer.repairStale(), 0);
      expect(
          await n("SELECT COUNT(*) AS n FROM notes_fts "
              "WHERE notes_fts MATCH '\"after\"'"),
          1);
    });

    test('rebuildAll recreates both indexes from the live notes only',
        () async {
      final indexer = NoteIndexer(db);
      final t = await notes.create(title: 'T', body: doc('x'));
      await notes.create(body: doc('taskflow://note/${t.id}'));
      final gone = await notes.create(body: doc('gone'));
      await notes.delete(gone.id);
      await db.customStatement('DELETE FROM notes_fts');
      await db.customStatement('DELETE FROM note_link_index');
      await db.customStatement(
          "INSERT INTO note_link_index VALUES ('ghost', 'note', 'x')");
      await indexer.rebuildAll();
      expect(await n('SELECT COUNT(*) AS n FROM notes_fts'), 2);
      expect(await n('SELECT COUNT(*) AS n FROM note_link_index'), 1);
      expect(await indexer.isConsistent(), isTrue);
    });

    test('a malformed stored body is still indexed, as text', () async {
      final a = await notes.create(body: doc('fine'));
      await db.withCaptureSuspended(() => db.customStatement(
          'UPDATE notes SET body = ?, hlc = ? WHERE id = ?',
          ['{broken but searchable', 'f' * 34, a.id]));
      await NoteIndexer(db).reindexIds([a.id]);
      expect(
          await n("SELECT COUNT(*) AS n FROM notes_fts "
              "WHERE notes_fts MATCH '\"searchable\"'"),
          1);
    });
  });

  group('no hard deletes', () {
    test('deleting never removes a row', () async {
      final folder = await folders.create(name: 'F');
      final note = await notes.create(folderId: folder.id, body: doc('x'));
      await notes.saveBody(note.id, doc('y'));
      await notes.delete(note.id);
      await folders.delete(folder.id);
      expect(await n('SELECT COUNT(*) AS n FROM notes'), 1);
      expect(await n('SELECT COUNT(*) AS n FROM note_versions'), 2);
      expect(await n('SELECT COUNT(*) AS n FROM note_folders'), 1);
      await expectLater(
          db.customStatement('DELETE FROM notes WHERE id = ?', [note.id]),
          throwsA(anything),
          reason: 'the database refuses a physical delete');
    });
  });
}
