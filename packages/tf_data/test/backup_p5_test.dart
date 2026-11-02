/// Backup and restore of the schema v7 tables (P5): notes with their folders,
/// history, tags and links, the reading list and templates travel in a backup,
/// tombstones included. The search and backlink indexes do NOT: they are
/// derived, so a restore rebuilds them from the restored notes.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

BackupService _svc(TaskFlowDatabase db, {void Function(String)? onTable}) =>
    BackupService(db,
        appVersion: 't',
        now: () => DateTime.utc(2026, 11, 2),
        onTableRestored: onTable);

const _p5Tables = [
  'note_folders',
  'notes',
  'note_versions',
  'note_tags',
  'note_task_links',
  'reading_items',
  'reading_item_tags',
  'templates',
  'template_items',
];

/// Turns a current backup into the shape a v6 build wrote.
Uint8List _asV6(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 6;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in _p5Tables) {
    tables.remove(t);
    counts.remove(t);
  }
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

String doc(String text) => deltaFromPlainText(text);

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;
  late Fixture sf;

  Future<Object?> one(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  setUp(() async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    source = openTestDatabase();
    target = openTestDatabase();
    sf = Fixture(source);
    await sf.installDevice();
    await Fixture(target).installDevice();
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  /// Writes through the real repositories, deleted rows included.
  Future<void> seedNotes() async {
    final t = TombstoneService(source, sf.sync);
    final folders = NoteFolderRepository(source, sf.sync, t);
    final notes = NoteRepository(source, sf.sync, t);
    final versions = NoteVersionRepository(source, sf.sync, t);
    final links = NoteLinkRepository(source, sf.sync, t);
    final reading = ReadingRepository(
        source, sf.sync, t, TaskRepository(source, sf.sync, t));
    final templates = TemplateRepository(source, sf.sync, t);
    final tags = TagRepository(source, sf.sync, t);
    final tasks = TaskRepository(source, sf.sync, t);

    final top = await folders.create(name: 'Top');
    final sub = await folders.create(name: 'Sub', parentId: top.id);
    final tag = await tags.create(name: 'idea');
    final task = await tasks.create(title: 'Write it up');
    final target1 = await notes.create(title: 'Target', body: doc('landing'));
    final n1 = await notes.create(
        title: 'Plans',
        body: doc('alpha plans with taskflow://note/${target1.id}'),
        folderId: sub.id);
    await notes.saveBody(
        n1.id, doc('alpha plans, revised taskflow://note/${target1.id}'));
    await versions.snapshot(n1.id);
    await notes.addTag(n1.id, tag.id);
    await links.link(n1.id, task.id);
    final gone = await notes.create(title: 'Gone', body: doc('removed words'));
    await notes.saveBody(gone.id, doc('removed words, more'));
    await notes.addTag(gone.id, tag.id);
    await notes.delete(gone.id);
    final goneFolder = await folders.create(name: 'Gone folder');
    await folders.delete(goneFolder.id);

    final item = await reading.create(
        title: 'Paper', url: 'not a url', estMinutes: 30, tagIds: {tag.id});
    await reading.markRead(item.id, rating: 5);
    final dead = await reading.create(title: 'Dead');
    await reading.delete(dead.id);

    await templates.ensureBuiltIns();
    await templates.create(kind: 'task', name: 'Mine', items: const [
      TemplateItemSpec(title: 'one'),
      TemplateItemSpec(title: 'two', dayOffset: 2),
    ]);
  }

  test('every P5 table is in a backup; the two indexes are not', () {
    final tables = backupTablesInInsertOrder();
    expect(tables, containsAll(_p5Tables));
    for (final t in ['note_link_index', 'notes_fts']) {
      expect(tables, isNot(contains(t)));
      expect(backupExcludedTables, contains(t));
    }
    // Parents come before children.
    expect(tables.indexOf('notes'), lessThan(tables.indexOf('note_versions')));
    expect(tables.indexOf('tags'), lessThan(tables.indexOf('note_tags')));
    expect(tables.indexOf('templates'),
        lessThan(tables.indexOf('template_items')));
  });

  test('the backup file carries no index', () async {
    await seedNotes();
    final bytes = await _svc(source).createBackup();
    final m = await _svc(target).inspect(bytes);
    expect(m.counts.keys, containsAll(_p5Tables));
    expect(m.counts.keys, isNot(contains('notes_fts')));
    expect(m.counts.keys, isNot(contains('note_link_index')));
    expect(m.counts['notes'], 3);
    expect(utf8.decode(gzip.decode(bytes)), isNot(contains('notes_fts')));
  });

  test('a restore is identical, tombstones included', () async {
    await seedNotes();
    final bytes = await _svc(source).createBackup();
    await _svc(target).restore(bytes);
    expect(canonicalJson(await target.dumpAll()),
        canonicalJson(await source.dumpAll()));
    expect(await one(target, 'SELECT COUNT(*) FROM notes'), 3);
    expect(
        await one(
            target, 'SELECT COUNT(*) FROM notes WHERE deleted_at IS NULL'),
        2);
    expect(await one(target, 'SELECT COUNT(*) FROM note_folders'), 3);
    expect(await one(target, 'SELECT COUNT(*) FROM note_versions'),
        greaterThan(1));
    expect(await one(target, 'SELECT COUNT(*) FROM note_tags'), 2);
    expect(
        await one(
            target, 'SELECT COUNT(*) FROM note_tags WHERE deleted_at IS NULL'),
        1,
        reason: 'the deleted note took its tag membership');
    expect(await one(target, 'SELECT COUNT(*) FROM note_task_links'), 1);
    expect(await one(target, 'SELECT COUNT(*) FROM reading_items'), 2);
    expect(await one(target, 'SELECT COUNT(*) FROM reading_item_tags'), 1);
    expect(await one(target, 'SELECT COUNT(*) FROM templates'),
        builtinTemplates.length + 1);
    expect(
        await one(
            target, "SELECT url FROM reading_items WHERE title = 'Paper'"),
        'not a url',
        reason: 'a broken URL is kept exactly');
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('a restore rebuilds the search and backlink indexes from the notes',
      () async {
    await seedNotes();
    // The target already has a note, and indexes, of its own: both go.
    final tt = TombstoneService(target, Fixture(target).sync);
    final tf = Fixture(target);
    await NoteRepository(target, tf.sync, tt)
        .create(title: 'Old', body: doc('stale words'));
    expect(await one(target, 'SELECT COUNT(*) FROM notes_fts'), 1);

    await _svc(target).restore(await _svc(source).createBackup());

    expect(await one(target, 'SELECT COUNT(*) FROM notes_fts'), 2,
        reason: 'one entry per live restored note');
    expect(await NoteIndexer(target).isConsistent(), isTrue);
    final search = NoteSearchRepository(target, tf.sync, tt);
    Future<List<String>> hits(String q) async =>
        [for (final h in await search.search(q)) h.note.title];
    expect(await hits('revised'), ['Plans']);
    expect(await hits('stale'), isEmpty, reason: 'the old note is gone');
    expect(await hits('removed'), isEmpty,
        reason: 'a restored tombstone is not searchable');
    expect(await one(target, 'SELECT COUNT(*) FROM note_link_index'), 1);
    final links = NoteLinkRepository(target, tf.sync, tt);
    final landing = (await NoteRepository(target, tf.sync, tt).list())
        .firstWhere((n) => n.title == 'Target');
    expect([for (final n in await links.backlinksOfNote(landing.id)) n.title],
        ['Plans']);
  });

  test('a restore rebuilds the sync clocks and queue of every P5 table',
      () async {
    await seedNotes();
    await _svc(target).restore(await _svc(source).createBackup());
    for (final t in _p5Tables) {
      final rows = await target.customSelect('SELECT id, hlc FROM $t').get();
      expect(rows, isNotEmpty, reason: 'the seed reached $t');
      for (final r in rows) {
        final clocks = await target.customSelect(
          'SELECT hlc FROM sync_field_clock WHERE entity_table = ? '
          'AND row_id = ?',
          variables: [
            Variable<String>(t),
            Variable<String>(r.read<String>('id')),
          ],
        ).get();
        expect(clocks, hasLength((await target.trackedColumns(t)).length),
            reason: t);
        for (final c in clocks) {
          expect(c.read<String>('hlc'), r.read<String>('hlc'), reason: t);
        }
      }
      expect(
        await one(target,
            "SELECT COUNT(*) FROM sync_outbox WHERE entity_table = '$t'"),
        rows.length,
        reason: '$t: the restored content is queued once',
      );
    }
    for (final t in ['notes_fts', 'note_link_index']) {
      expect(
          await one(target,
              "SELECT COUNT(*) FROM sync_outbox WHERE entity_table = '$t'"),
          0,
          reason: '$t is derived and never queued');
    }
  });

  test('a failed restore leaves the notes and their indexes as they were',
      () async {
    await seedNotes();
    final tf = Fixture(target);
    final tt = TombstoneService(target, tf.sync);
    await NoteRepository(target, tf.sync, tt)
        .create(title: 'Keep me', body: doc('safe words'));
    final before = canonicalJson(await target.dumpAll());
    await expectLater(
      _svc(target, onTable: (t) {
        if (t == 'note_versions') throw StateError('disk full');
      }).restore(await _svc(source).createBackup()),
      throwsA(anything),
    );
    expect(canonicalJson(await target.dumpAll()), before);
    expect(await NoteIndexer(target).isConsistent(), isTrue);
    final hits = await NoteSearchRepository(target, tf.sync, tt).search('safe');
    expect(hits.map((h) => h.note.title), ['Keep me']);
  });

  test(
      'a restored database captures new note writes and guards unstamped '
      'ones', () async {
    await seedNotes();
    await _svc(target).restore(await _svc(source).createBackup());
    final sync = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1900000000000,
      last: await target.maxHlc(),
    );
    final t = TombstoneService(target, sync);
    final notes = NoteRepository(target, sync, t);
    final n = (await notes.list()).first;
    final restoredNewest = (await target.maxHlc())!.toString();
    await notes.saveBody(n.id, doc('after restore'));
    expect(
        await one(
            target,
            "SELECT hlc FROM sync_field_clock WHERE entity_table = 'notes' "
            "AND row_id = '${n.id}' AND column_name = 'body'"),
        await one(target, "SELECT hlc FROM notes WHERE id = '${n.id}'"),
        reason:
            'the new write carries the row clock, above every restored one');
    expect(
        (await one(target, "SELECT hlc FROM notes WHERE id = '${n.id}'"))!
            .toString()
            .compareTo(restoredNewest),
        greaterThan(0));
    await expectLater(
      target.customStatement("UPDATE notes SET title = 'x'"),
      throwsA(anything),
    );
    expect(await NoteIndexer(target).isConsistent(), isTrue);
  });

  test('a v6 backup restores: no P5 rows, indexes empty', () async {
    await seedNotes();
    final v6 = _asV6(await _svc(source).createBackup());
    expect((await _svc(target).inspect(v6)).schemaVersion, 6);
    // The target has notes now; the old backup replaces everything.
    final tf = Fixture(target);
    await NoteRepository(target, tf.sync, TombstoneService(target, tf.sync))
        .create(title: 'Will go', body: doc('x'));
    await _svc(target).restore(v6);
    for (final t in _p5Tables) {
      expect(await one(target, 'SELECT COUNT(*) FROM $t'), 0, reason: t);
    }
    expect(await one(target, 'SELECT COUNT(*) FROM notes_fts'), 0);
    expect(await one(target, 'SELECT COUNT(*) FROM note_link_index'), 0);
    expect(await one(target, 'SELECT COUNT(*) FROM tasks'), 1,
        reason: 'the older tables came with the backup');
    expect(await target.foreignKeyViolations(), isEmpty);
  });
}
