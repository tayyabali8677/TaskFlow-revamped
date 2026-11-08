/// The read-only health questions behind Database health (P7-T43, S-95):
/// row counts split live from deleted, the integrity check with real progress,
/// broken links found by table, and compacting that never changes content.
library;

import 'package:tf_data/tf_data.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

/// Deletes an area out from under its projects, the way a damaged file would
/// look: foreign keys are enforced and physical deletes are guarded, so both
/// are lifted for the moment.
Future<void> _breakLink(TaskFlowDatabase db, String areaId) async {
  await db.customStatement('PRAGMA foreign_keys = OFF');
  await db.withPhysicalDeleteAllowed(
    () => db.customStatement('DELETE FROM areas WHERE id = ?', [areaId]),
  );
  await db.customStatement('PRAGMA foreign_keys = ON');
}

void main() {
  late TaskFlowDatabase db;
  late Fixture fixture;
  late DatabaseHealth health;

  setUp(() async {
    db = openTestDatabase();
    await db.customSelect('SELECT 1').get();
    fixture = Fixture(db);
    await fixture.installDevice();
    health = DatabaseHealth(db);
  });

  tearDown(() => db.close());

  test('the schema version is the one the database was built at', () {
    expect(health.schemaVersion, db.schemaVersion);
    expect(health.schemaVersion, greaterThan(0));
  });

  group('table names', () {
    test('lists the real tables, not SQLite internals or the search index',
        () async {
      final names = await health.tableNames();
      expect(names, contains('tasks'));
      expect(names, contains('device'));
      expect(names.any((n) => n.startsWith('sqlite_')), isFalse);
      expect(names.any((n) => n.startsWith('notes_fts')), isFalse);
      expect(names, orderedEquals([...names]..sort()));
    });

    test('every registered table that exists is listed', () async {
      final names = (await health.tableNames()).toSet();
      for (final spec in schemaTables) {
        if (spec.name == 'notes_fts') continue;
        expect(names, contains(spec.name), reason: spec.name);
      }
    });
  });

  group('counts', () {
    Future<TableCount> countOf(String table) async =>
        (await health.tableCounts()).firstWhere((c) => c.table == table);

    test('an empty table counts zero live and zero deleted', () async {
      final c = await countOf('tasks');
      expect((c.live, c.deleted, c.total), (0, 0, 0));
    });

    test('live and deleted rows are counted apart', () async {
      final tree = await fixture.seedTree();
      await fixture.insert('tasks', {
        'project_id': tree.projectId,
        'task_number': 'A-2',
        'title': 'Second',
        'status': 'not_started',
        'priority': 'medium',
        'position': 1,
      });
      var c = await countOf('tasks');
      expect((c.live, c.deleted), (2, 0));

      // A real tombstone, written the way a repository would, under the
      // capture switch a test needs for a raw edit.
      await db.withCaptureSuspended(
        () => db.customStatement(
          'UPDATE tasks SET deleted_at = 1 WHERE id = ?',
          [tree.taskId],
        ),
      );
      c = await countOf('tasks');
      expect((c.live, c.deleted, c.total), (1, 1, 2));
    });

    test('a table without tombstones counts every row as live', () async {
      final c = await countOf('device');
      expect((c.live, c.deleted), (1, 0));
    });

    test('every table is counted', () async {
      final counts = await health.tableCounts();
      expect(
          counts.map((c) => c.table), orderedEquals(await health.tableNames()));
    });
  });

  group('integrity check', () {
    test('a fresh database is healthy', () async {
      final report = await health.integrityCheck();
      expect(report.structureProblems, 0);
      expect(report.brokenLinks, isEmpty);
      expect(report.brokenLinkCount, 0);
      expect(report.isHealthy, isTrue);
    });

    test('progress runs from one to the known total, once per step', () async {
      final tables = await health.tableNames();
      final steps = <(int, int)>[];
      await health.integrityCheck(onProgress: (d, t) => steps.add((d, t)));
      expect(steps, hasLength(1 + tables.length));
      expect(steps.first, (1, 1 + tables.length));
      expect(steps.last, (1 + tables.length, 1 + tables.length));
      for (var i = 0; i < steps.length; i++) {
        expect(steps[i].$1, i + 1);
        expect(steps[i].$2, 1 + tables.length);
      }
    });

    test('a row pointing at a row that is gone is found, by table', () async {
      final tree = await fixture.seedTree();
      // Foreign keys are enforced, so break the link the way a damaged file
      // would: with enforcement off for the moment.
      await _breakLink(db, tree.areaId);

      final report = await health.integrityCheck();
      expect(report.structureProblems, 0);
      expect(report.brokenLinks, {'projects': 1});
      expect(report.brokenLinkCount, 1);
      expect(report.isHealthy, isFalse);
    });

    test('the report carries counts and table names, never SQLite text',
        () async {
      final tree = await fixture.seedTree();
      await _breakLink(db, tree.areaId);
      final report = await health.integrityCheck();
      expect(
          report.brokenLinks.keys
              .every((k) => RegExp(r'^[a-z_]+$').hasMatch(k)),
          isTrue);
    });
  });

  group('compact', () {
    test('keeps every row and runs outside a transaction', () async {
      await fixture.seedTree();
      final before = await health.tableCounts();
      await health.compact();
      final after = await health.tableCounts();
      expect(
        after.map((c) => (c.table, c.live, c.deleted)),
        before.map((c) => (c.table, c.live, c.deleted)),
      );
      expect((await health.integrityCheck()).isHealthy, isTrue);
    });
  });
}
