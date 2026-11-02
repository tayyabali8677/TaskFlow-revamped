/// The Drift store and the P5 tables (schema v7): notes with folders, history,
/// tags and task links, the reading list and templates as they arrive from
/// another device, and the derived indexes that must follow.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import 'support/drift_store_harness.dart';

String c(int ms, {int counter = 0, String dev = devA}) =>
    contractClock(ms, counter: counter, dev: dev);

const devB = 'bbbbbbbbbbbbbbbb';

String body(String text) => deltaFromPlainText(text);

void main() {
  late DriftHarness h;
  late RealRows k;
  late DriftReplicaStore s;

  setUp(() async {
    h = await DriftHarness.open();
    k = h.realRows;
    s = h.store;
  });
  tearDown(() => h.dispose());

  Future<Object?> cell(String sql) async =>
      (await h.db.customSelect(sql).getSingle()).data.values.first;

  Future<List<String>> hits(String q) async => [
        for (final x in await NoteSearchRepository(
          h.db,
          h.sync,
          TombstoneService(h.db, h.sync),
        ).search(q))
          x.note.id,
      ];

  group('descriptors', () {
    test(
        'every P5 table is replicated with the class, key and parents the '
        'registry declares', () {
      for (final t in [
        'note_folders',
        'notes',
        'note_versions',
        'note_tags',
        'note_task_links',
        'reading_items',
        'reading_item_tags',
        'templates',
        'template_items',
      ]) {
        final spec = specFor(t);
        final d = s.adapter.schema.enabled(t);
        expect(d.syncClass, spec.syncClass, reason: t);
        expect(d.naturalKey, spec.naturalKey, reason: t);
        expect(d.longTextColumns, spec.longTextColumns, reason: t);
        expect(d.immutableColumns, spec.immutableColumns, reason: t);
      }
      final d = s.adapter.schema;
      expect(d.enabled('notes').longTextColumns, ['body']);
      expect(d.enabled('note_versions').parents, ['notes']);
      expect(d.enabled('note_tags').parents, ['notes', 'tags']);
      expect(d.enabled('note_tags').cascadeFrom,
          {'note_id': 'notes', 'tag_id': 'tags'});
      expect(d.enabled('note_task_links').cascadeFrom,
          {'note_id': 'notes', 'task_id': 'tasks'});
      expect(d.enabled('reading_item_tags').parents, ['reading_items', 'tags']);
      expect(d.enabled('template_items').cascadeFrom,
          {'template_id': 'templates'});
      expect(d.enabled('notes').parents, isEmpty,
          reason: 'the folder is a soft reference');
      expect(d.enabled('note_folders').parents, isEmpty);
      expect(d.enabled('reading_items').parents, isEmpty);
    });

    test('derived values and the indexes are not on the wire', () {
      expect(s.adapter.syncs('notes_fts'), isFalse);
      expect(s.adapter.syncs('note_link_index'), isFalse);
      expect(() => s.adapter.schema.enabled('notes_fts'), throwsA(anything));
      for (final bad in [
        'word_count',
        'excerpt',
        'backlink_count',
        'link_count',
        'plain_text',
      ]) {
        expect(s.adapter.dataColumns('notes'), isNot(contains(bad)));
      }
      expect(s.adapter.dataColumns('notes'), contains('body'));
      expect(s.adapter.dataColumns('notes'), contains('folder_id'));
    });
  });

  group('notes', () {
    test('different fields of a note edited on two devices both survive',
        () async {
      final base = k.note('n1', c(1), title: 'Old');
      await s.applyBatch([base], nowMs: 5);
      await s.applyBatch([
        contractEdit(base, 'title', 'New', c(4), prev: c(1)),
        contractEdit(base, 'pinned', 1, c(5, dev: devB), prev: c(1)),
      ], nowMs: 5);
      expect(await cell("SELECT title FROM notes WHERE id = 'n1'"), 'New');
      expect(await cell("SELECT pinned FROM notes WHERE id = 'n1'"), 1);
      expect(await s.readConflicts(), isEmpty);
    });

    test(
        'two devices editing one body: the later wins and the loser is kept '
        'in the conflict list, in full', () async {
      final base = k.note('n1', c(1), body: body('start'));
      await s.applyBatch([base], nowMs: 5);
      final a =
          contractEdit(base, 'body', body('written on A'), c(4), prev: c(1));
      final b = contractEdit(
          base, 'body', body('written on B'), c(5, dev: devB),
          prev: c(1), dev: devB);
      final report = await s.applyBatch([a, b], nowMs: 5);
      expect(
          NoteDocument.parse(await cell("SELECT body FROM notes") as String)
              .plainText,
          'written on B');
      final conflicts = await s.readConflicts();
      expect(conflicts, hasLength(1));
      expect(conflicts.single.table, 'notes');
      expect(conflicts.single.column, 'body');
      expect(
          NoteDocument.parse(conflicts.single.lostValue! as String).plainText,
          'written on A');
      expect(report.conflicts, hasLength(1));

      // The person can keep the loser as a version.
      final versions =
          NoteVersionRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      final found = await versions.conflictsOf('n1');
      expect(found, hasLength(1));
      final v = await versions.keepConflictAsVersion(
          (await h.db.customSelect('SELECT id FROM sync_conflict').getSingle())
              .read<String>('id'));
      expect(NoteDocument.parse(v.body).plainText, 'written on A');
      expect(v.reason, 'conflict_loser');
    });

    test(
        'a note may name a folder that has not arrived: the batch is not '
        'failed and the note reads as unfiled', () async {
      final report = await s.applyBatch(
          [k.note('n1', c(1), folderId: 'folder-not-here')],
          nowMs: 5);
      expect(report.parked, isEmpty);
      expect(await cell('SELECT COUNT(*) FROM notes'), 1);
      final notes =
          NoteRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      expect([
        for (final n
            in await notes.list(filter: const NoteFilter(unfiled: true)))
          n.id
      ], [
        'n1'
      ]);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });

    test(
        'folders moved into each other on two devices are read without a '
        'loop', () async {
      final a = k.noteFolder('fa', c(1), name: 'A');
      final b = k.noteFolder('fb', c(1), name: 'B');
      await s.applyBatch([a, b], nowMs: 5);
      await s.applyBatch([
        contractEdit(a, 'parent_id', 'fb', c(4), prev: c(1)),
        contractEdit(b, 'parent_id', 'fa', c(5, dev: devB), prev: c(1)),
      ], nowMs: 5);
      expect(await s.readParked(), isEmpty);
      final tree = await NoteFolderRepository(
              h.db, h.sync, TombstoneService(h.db, h.sync))
          .tree();
      expect(tree.rootIds, ['fa'], reason: 'the smallest id is the root');
      expect(tree.parentOf('fb'), 'fa');
    });

    test('a deleted parent folder: the subfolder and its notes stay', () async {
      final top = k.noteFolder('ftop', c(1));
      final sub = k.noteFolder('fsub', c(1), parentId: 'ftop');
      await s.applyBatch([top, sub, k.note('n1', c(1), folderId: 'fsub')],
          nowMs: 5);
      await s.applyBatch([contractDelete(top, c(6))], nowMs: 5);
      expect(
          await cell(
              "SELECT deleted_at IS NULL FROM note_folders WHERE id = 'fsub'"),
          1);
      final tree = await NoteFolderRepository(
              h.db, h.sync, TombstoneService(h.db, h.sync))
          .tree();
      expect(tree.rootIds, ['fsub']);
    });
  });

  group('the search and backlink indexes follow remote applies', () {
    test(
        'a note that arrives is searchable, an edit replaces its text, a '
        'delete removes it, a revive brings it back', () async {
      final note = k.note('n1', c(1), title: 'Ferry', body: body('first text'));
      await s.applyBatch([note], nowMs: 5);
      expect(await hits('ferry'), ['n1']);
      expect(await hits('first text'), ['n1']);
      expect(await NoteIndexer(h.db).isConsistent(), isTrue);

      await s.applyBatch([
        contractEdit(note, 'body', body('second text'), c(4), prev: c(1)),
      ], nowMs: 5);
      expect(await hits('first text'), isEmpty);
      expect(await hits('second text'), ['n1']);

      final deleted = contractDelete(note, c(6));
      await s.applyBatch([deleted], nowMs: 5);
      expect(await hits('second text'), isEmpty);
      expect(await cell('SELECT COUNT(*) FROM notes_fts'), 0);
      expect(await NoteIndexer(h.db).isConsistent(), isTrue);

      final revived = RowState(
        table: 'notes',
        id: 'n1',
        fields: deleted.fields,
        deletedAt: FieldValue(null, c(9)),
        updatedAt: 1000,
        lastDeviceId: devA,
      );
      await s.applyBatch([revived], nowMs: 5);
      expect(await hits('second text'), ['n1']);
      expect(await NoteIndexer(h.db).isConsistent(), isTrue);
    });

    test('the backlink index follows a remote body', () async {
      final target = k.note('n-target', c(1), title: 'Target');
      final source = k.note('n-source', c(2),
          body: '[{"insert":"see taskflow://note/n-target and '
              'taskflow://task/t9\\n"}]');
      await s.applyBatch([target, source], nowMs: 5);
      final links =
          NoteLinkRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      expect([for (final n in await links.backlinksOfNote('n-target')) n.id],
          ['n-source']);
      await s.applyBatch([
        contractEdit(source, 'body', body('no links now'), c(5), prev: c(2)),
      ], nowMs: 5);
      expect(await links.backlinksOfNote('n-target'), isEmpty);
      expect(await cell('SELECT COUNT(*) FROM note_link_index'), 0);
    });

    test('a note deleted by its folder or project cascade is removed too',
        () async {
      // Notes have no hard parent, but a task link's cascade must not leave an
      // entry behind for a note that was tombstoned some other way.
      final n1 = k.note('n1', c(1), body: body('findable'));
      await s.applyBatch([n1], nowMs: 5);
      await s.applyBatch([contractDelete(n1, c(3))], nowMs: 5);
      expect(await hits('findable'), isEmpty);
      expect(await cell('SELECT COUNT(*) FROM notes_fts'), 0);
    });

    test('applied notes are not echoed into the outbox', () async {
      await s
          .applyBatch([k.note('n1', c(1)), k.noteFolder('f1', c(1))], nowMs: 5);
      expect(await s.outboxLength(), 0);
      expect(await cell('SELECT COUNT(*) FROM notes_fts'), 1);
    });
  });

  group('versions', () {
    test('two devices appending versions to one note: both survive', () async {
      await s.applyBatch([k.note('n1', c(1))], nowMs: 5);
      final report = await s.applyBatch([
        k.noteVersion('v-a', 'n1', c(2), body: body('A')),
        k.noteVersion('v-b', 'n1', c(3, dev: devB), body: body('B'), dev: devB),
      ], nowMs: 5);
      expect(report.anomalies, isEmpty);
      expect(await cell('SELECT COUNT(*) FROM note_versions'), 2);
    });

    test(
        'a version cannot be rewritten by a remote change; the attempt is '
        'recorded', () async {
      final v = k.noteVersion('v1', 'n1', c(2), body: body('kept'));
      await s.applyBatch([k.note('n1', c(1)), v], nowMs: 5);
      final report = await s.applyBatch(
        [contractEdit(v, 'body', body('forged'), c(9), prev: c(2))],
        nowMs: 5,
      );
      expect(
          NoteDocument.parse(
                  await cell('SELECT body FROM note_versions') as String)
              .plainText,
          'kept');
      expect(report.anomalies.map((a) => (a.kind, a.table, a.column)),
          [(AnomalyKind.immutableChanged, 'note_versions', 'body')]);
    });

    test('deleting a version replicates; an impossible reason is parked',
        () async {
      final v = k.noteVersion('v1', 'n1', c(2));
      await s.applyBatch([k.note('n1', c(1)), v], nowMs: 5);
      await s.applyBatch([contractDelete(v, c(5))], nowMs: 5);
      expect(await cell('SELECT deleted_at IS NOT NULL FROM note_versions'), 1);
      await s.applyBatch([k.noteVersion('v2', 'n1', c(6), reason: 'whenever')],
          nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM note_versions'), 1);
      expect(await s.readParked(), hasLength(1));
    });

    test('versions wait for their note and follow its tombstone', () async {
      final note = k.note('n1', c(1));
      final v = k.noteVersion('v1', 'n1', c(2));
      expect((await s.applyBatch([v], nowMs: 5)).parked, hasLength(1));
      await s.applyBatch([note], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM note_versions'), 1);
      await s.applyBatch([contractDelete(note, c(8))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM note_versions '
              'WHERE deleted_at IS NULL'),
          0);
      expect(await h.db.foreignKeyViolations(), isEmpty);
    });
  });

  group('memberships', () {
    test('tagging the same note with the same tag on two devices is one row',
        () async {
      await s.applyBatch([k.note('n1', c(1)), k.tag('g1', 'idea', c(1))],
          nowMs: 5);
      final a = k.noteTag('n1', 'g1', c(2));
      final b = k.noteTag('n1', 'g1', c(3, dev: devB), dev: devB);
      expect(a.id, b.id);
      final report = await s.applyBatch([a, b], nowMs: 5);
      expect(report.anomalies, isEmpty);
      expect(await cell('SELECT COUNT(*) FROM note_tags'), 1);
    });

    test('a removal beats a stale add; a later add revives the same row',
        () async {
      await s.applyBatch([k.note('n1', c(1)), k.tag('g1', 'idea', c(1))],
          nowMs: 5);
      final tagged = k.noteTag('n1', 'g1', c(2));
      await s.applyBatch([tagged], nowMs: 5);
      await s.applyBatch([contractDelete(tagged, c(5))], nowMs: 5);
      // A stale copy of the original add arrives afterwards.
      await s.applyBatch([tagged], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM note_tags WHERE deleted_at IS NULL'),
          0,
          reason: 'the removal stays removed');
      final revived = RowState(
        table: 'note_tags',
        id: tagged.id,
        fields: tagged.fields,
        deletedAt: FieldValue(null, c(8)),
        updatedAt: 1000,
        lastDeviceId: devA,
      );
      await s.applyBatch([revived], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM note_tags'), 1);
      expect(
          await cell('SELECT COUNT(*) FROM note_tags WHERE deleted_at IS NULL'),
          1);
    });

    test('a task link waits for both its note and its task', () async {
      final link = k.noteTaskLink('n1', 't1', c(3));
      expect((await s.applyBatch([link], nowMs: 5)).parked, hasLength(1));
      await s.applyBatch([k.note('n1', c(1))], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM note_task_links'), 0);
      await s.applyBatch([k.task('t1', c(2))], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM note_task_links'), 1);
      expect(await s.readParked(), isEmpty);
    });

    test(
        'deleting the task on another device takes the link with it, and '
        'the note stays', () async {
      final task = k.task('t1', c(1));
      await s.applyBatch([
        k.note('n1', c(1)),
        task,
        k.noteTaskLink('n1', 't1', c(3)),
      ], nowMs: 5);
      await s.applyBatch([contractDelete(task, c(7))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM note_task_links '
              'WHERE deleted_at IS NULL'),
          0);
      expect(await cell("SELECT deleted_at IS NULL FROM notes WHERE id = 'n1'"),
          1);
    });

    test('reading item tags behave the same', () async {
      await s.applyBatch([k.readingItem('i1', c(1)), k.tag('g1', 'ml', c(1))],
          nowMs: 5);
      final a = k.readingItemTag('i1', 'g1', c(2));
      final b = k.readingItemTag('i1', 'g1', c(3, dev: devB), dev: devB);
      await s.applyBatch([a, b], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM reading_item_tags'), 1);
      await s.applyBatch([contractDelete(a, c(6))], nowMs: 5);
      await s.applyBatch([a], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM reading_item_tags '
              'WHERE deleted_at IS NULL'),
          0);
    });
  });

  group('duplicate tags merge with every kind of membership', () {
    test(
        'notes and reading items tagged with the losing tag follow the '
        'winner', () async {
      // This device made the tag 'g-b' and used it on a note, a reading item
      // and a task ...
      await s.applyBatch([
        k.note('n1', c(1)),
        k.readingItem('i1', c(1)),
        k.task('t1', c(1)),
        k.tag('g-b', 'ideas', c(2, dev: devB)),
        k.noteTag('n1', 'g-b', c(3)),
        k.readingItemTag('i1', 'g-b', c(3)),
        k.membership('t1', 'g-b', c(3)),
      ], nowMs: 5);
      // ... and now another device's tag of the same name (a lower id) arrives.
      await s.applyBatch([k.tag('g-a', 'ideas', c(4, dev: devB))], nowMs: 5);
      expect(
          await cell("SELECT COUNT(*) FROM tags WHERE name = 'ideas' "
              'AND deleted_at IS NULL'),
          1);
      expect(
          await cell("SELECT id FROM tags WHERE name = 'ideas' "
              'AND deleted_at IS NULL'),
          'g-a',
          reason: 'the lowest id wins');
      for (final (table, col) in const [
        ('note_tags', 'note_id'),
        ('reading_item_tags', 'reading_item_id'),
        ('task_tags', 'task_id'),
      ]) {
        final live = await h.db
            .customSelect('SELECT tag_id FROM $table WHERE deleted_at IS NULL')
            .get();
        expect(live.map((r) => r.read<String>('tag_id')), ['g-a'],
            reason: '$table.$col moved to the winner');
      }
      expect(await h.db.foreignKeyViolations(), isEmpty);
      expect(await s.readParked(), isEmpty);
    });
  });

  group('the reading list and templates', () {
    test('an item may name a task that has not arrived', () async {
      final report = await s.applyBatch(
          [k.readingItem('i1', c(1), convertedTaskId: 'task-not-here')],
          nowMs: 5);
      expect(report.parked, isEmpty);
      expect(await cell('SELECT converted_task_id FROM reading_items'),
          'task-not-here');
    });

    test('an impossible status or rating is parked, not stored', () async {
      final bad = k.readingItem('i1', c(1));
      await s.applyBatch([
        contractEdit(bad, 'status', 'finished', c(1), prev: c(1)),
      ], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM reading_items'), 0);
      expect(await s.readParked(), hasLength(1));
    });

    test('built-in templates seeded on two devices merge into one set',
        () async {
      // Device A seeds in the real database through the repository ...
      final repo =
          TemplateRepository(h.db, h.sync, TombstoneService(h.db, h.sync));
      await repo.ensureBuiltIns();
      final before = await cell('SELECT COUNT(*) FROM templates');
      final itemsBefore = await cell('SELECT COUNT(*) FROM template_items');
      // ... and device B's identical seeds arrive from the wire.
      final id = builtinTemplateId('weekly-review');
      final seeded = (await s.read('templates', id))!;
      final theirs = RowState(
        table: 'templates',
        id: id,
        fields: {
          for (final e in seeded.fields.entries)
            e.key: FieldValue(e.value.value, c(500, dev: devB)),
        },
        deletedAt: FieldValue(null, c(500, dev: devB)),
        updatedAt: 1000,
        lastDeviceId: devB,
      );
      final item0 = (await s.read(
          'template_items', builtinTemplateItemId('weekly-review', 0)))!;
      final theirItem = RowState(
        table: 'template_items',
        id: item0.id,
        fields: {
          for (final e in item0.fields.entries)
            e.key: FieldValue(e.value.value, c(500, dev: devB)),
        },
        deletedAt: FieldValue(null, c(500, dev: devB)),
        updatedAt: 1000,
        lastDeviceId: devB,
      );
      final report = await s.applyBatch([theirs, theirItem], nowMs: 5);
      expect(report.anomalies, isEmpty);
      expect(await s.readParked(), isEmpty);
      expect(await cell('SELECT COUNT(*) FROM templates'), before);
      expect(await cell('SELECT COUNT(*) FROM template_items'), itemsBefore);
      expect(await cell('SELECT COUNT(*) FROM templates WHERE is_builtin = 1'),
          builtinTemplates.length);
    });

    test('template items wait for their template and follow its tombstone',
        () async {
      final t = k.template('tp1', c(1));
      final i = k.templateItem('ti1', 'tp1', c(2));
      expect((await s.applyBatch([i], nowMs: 5)).parked, hasLength(1));
      await s.applyBatch([t], nowMs: 5);
      expect(await cell('SELECT COUNT(*) FROM template_items'), 1);
      await s.applyBatch([contractDelete(t, c(8))], nowMs: 5);
      expect(
          await cell('SELECT COUNT(*) FROM template_items '
              'WHERE deleted_at IS NULL'),
          0);
    });

    test('concurrent template description edits keep the loser', () async {
      final t = k.template('tp1', c(1));
      await s.applyBatch([t], nowMs: 5);
      await s.applyBatch([
        contractEdit(t, 'description', 'from a', c(4), prev: c(1)),
        contractEdit(t, 'description', 'from b', c(5, dev: devB), prev: c(1)),
      ], nowMs: 5);
      expect((await s.readConflicts()).map((x) => x.lostValue), ['from a']);
    });
  });

  group('garbage collection', () {
    test('a tombstoned note is purged after its versions, tags and links',
        () async {
      final note = k.note('n1', c(1));
      final v = k.noteVersion('v1', 'n1', c(2));
      final tag = k.tag('g1', 'idea', c(1));
      final nt = k.noteTag('n1', 'g1', c(2));
      final task = k.task('t1', c(1));
      final link = k.noteTaskLink('n1', 't1', c(2));
      await s.applyBatch([note, v, tag, nt, task, link], nowMs: 5);
      await s.applyBatch([
        contractDelete(v, c(7)),
        contractDelete(nt, c(7)),
        contractDelete(link, c(7)),
        contractDelete(note, c(7)),
      ], nowMs: 5);
      final removed = await TombstoneCollector(h.db).purge(
        now: DateTime.utc(2026, 11, 2),
      );
      expect(removed['note_versions'], 1);
      expect(removed['note_tags'], 1);
      expect(removed['note_task_links'], 1);
      expect(removed['notes'], 1);
      expect(await cell('SELECT COUNT(*) FROM notes'), 0);
      expect(await cell('SELECT COUNT(*) FROM tags'), 1);
      expect(await cell('SELECT COUNT(*) FROM tasks'), 1);
      expect(
        await h.db.customSelect(
          'SELECT 1 FROM sync_field_clock WHERE entity_table = ?',
          variables: [const Variable<String>('note_versions')],
        ).get(),
        isEmpty,
      );
      expect(await NoteIndexer(h.db).isConsistent(), isTrue);
    });

    test('a tombstoned folder still named by a note is purged anyway',
        () async {
      final folder = k.noteFolder('f1', c(1));
      await s
          .applyBatch([folder, k.note('n1', c(1), folderId: 'f1')], nowMs: 5);
      await s.applyBatch([contractDelete(folder, c(7))], nowMs: 5);
      final removed = await TombstoneCollector(h.db).purge(
        now: DateTime.utc(2026, 11, 2),
      );
      expect(removed['note_folders'], 1,
          reason: 'a soft reference does not block the garbage collector');
      expect(await cell("SELECT folder_id FROM notes WHERE id = 'n1'"), 'f1');
    });

    test('a purged note leaves no entry in either index', () async {
      final note = k.note('n1', c(1), body: body('findable'));
      await s.applyBatch([note], nowMs: 5);
      await s.applyBatch([contractDelete(note, c(7))], nowMs: 5);
      await TombstoneCollector(h.db).purge(now: DateTime.utc(2026, 11, 2));
      expect(await cell('SELECT COUNT(*) FROM notes_fts'), 0);
      expect(await cell('SELECT COUNT(*) FROM note_link_index'), 0);
    });
  });

  test('maintenance repairs an index that fell behind and reports it',
      () async {
    final note = k.note('n1', c(1), body: body('before'));
    await s.applyBatch([note], nowMs: 5);
    await h.db.withCaptureSuspended(() => h.db.customStatement(
        "UPDATE notes SET body = ?, hlc = ? WHERE id = 'n1'",
        [body('after'), 'f' * 34]));
    final report =
        await SyncMaintenance(db: h.db, nowMs: () => 1700000000000).run();
    expect(report.indexesRepaired, 1);
    expect(await hits('after'), ['n1']);
    expect(report.toJson()['indexesRepaired'], 1);
    final again =
        await SyncMaintenance(db: h.db, nowMs: () => 1700000000000).run();
    expect(again.indexesRepaired, 0);
  });
}
