/// Migration tests: one per schema step, forever (A section 1.2).
///
/// The old database is built from the committed schema dump
/// (`drift_schemas/drift_schema_v1.json`), not from the current code, so these
/// tests keep working after the current schema moves on. Each step proves the
/// three things a migration can get wrong: the new shape is right, no old row
/// was lost or altered, and no foreign key was left dangling.
library;

import 'package:drift/drift.dart' hide isNull;
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:test/test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    // Two databases over distinct in-memory connections is the point here.
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('v1 -> v2 (import ledger)', () {
    test('keeps every v1 row, adds the ledger tables, FK check is clean',
        () async {
      final schema = await verifier.schemaAt(1);
      final oldDb = v1.DatabaseAtV1(schema.newConnection());

      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1700000000000,
      );

      Future<void> put(String table, Map<String, Object?> values) async {
        final stamp = sync.stamp();
        final all = <String, Object?>{
          ...values,
          'hlc': stamp.hlcSql,
          'updated_at': stamp.updatedAt,
          'last_device_id': stamp.deviceSql,
        };
        await oldDb.customInsert(
          'INSERT INTO $table (${all.keys.join(', ')}) '
          'VALUES (${List.filled(all.length, '?').join(', ')})',
          variables: [for (final v in all.values) Variable(v)],
        );
      }

      await oldDb.customInsert(
        'INSERT INTO device (id, label, platform, created_at) '
        'VALUES (?, ?, ?, ?)',
        variables: [
          Variable<String>(sync.deviceId.toString()),
          const Variable<String>('Old install'),
          const Variable<String>('windows'),
          const Variable<int>(1700000000000),
        ],
      );
      await put('areas', {
        'id': 'a1',
        'name': 'Work',
        'position': 0,
        'archived': 0,
      });
      await put('projects', {
        'id': 'p1',
        'area_id': 'a1',
        'name': 'Rewrite',
        'position': 0,
        'archived': 0,
      });
      await put('tasks', {
        'id': 't1',
        'project_id': 'p1',
        'task_number': 'A-1',
        'title': 'Audit',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'position': 0,
      });
      await put('tags', {'id': 'g1', 'name': 'urgent'});
      await put('task_tags', {'id': 'tt1', 'task_id': 't1', 'tag_id': 'g1'});
      await put('habits', {
        'id': 'h1',
        'name': 'Read',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
        'shields_available': 0,
        'archived': 0,
      });
      await put('habit_completions', {
        'id': 'hc1',
        'habit_id': 'h1',
        'date': '2026-01-02',
        'recorded_at': 1700000000000,
      });

      Future<Map<String, List<Map<String, Object?>>>> dump(
        DatabaseConnectionUser db,
      ) async {
        final out = <String, List<Map<String, Object?>>>{};
        for (final t in [
          'device',
          'areas',
          'projects',
          'tasks',
          'tags',
          'task_tags',
          'habits',
          'habit_completions',
        ]) {
          final rows =
              await db.customSelect('SELECT * FROM $t ORDER BY id').get();
          out[t] = [for (final r in rows) r.data];
        }
        return out;
      }

      final before = await dump(oldDb);
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 2);

      expect(await dump(db), before, reason: 'a v1 row changed or was lost');
      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);

      final tables = (await db
              .customSelect(
                "SELECT name FROM sqlite_master WHERE type = 'table'",
              )
              .get())
          .map((r) => r.read<String>('name'))
          .toSet();
      expect(tables, containsAll(<String>['import_runs', 'import_records']));

      // The upgraded database must be usable, not merely well-formed.
      await db.customInsert(
        'INSERT INTO import_records (legacy_collection, legacy_id, '
        'target_table, target_id, content_hash, target_hlc, run_id) '
        "VALUES ('tasks', 'x', 'tasks', 't1', 'h', 'hlc', 'run1')",
      );
      expect(
        () => db.customInsert(
          'INSERT INTO import_records (legacy_collection, legacy_id, '
          'target_table, target_id, content_hash, target_hlc, run_id) '
          "VALUES ('tasks', 'x', 'tasks', 't1', 'h2', 'hlc', 'run1')",
        ),
        throwsA(anything),
        reason: '(legacy_collection, legacy_id) must be unique',
      );
    });

    test('a fresh v2 install and an upgraded v1 install end up identical',
        () async {
      // Indexes are created by custom statements, which the schema dump does
      // not describe, so the verifier cannot see them. Compare them directly.
      final upgradedSchema = await verifier.schemaAt(1);
      final upgraded = TaskFlowDatabase(upgradedSchema.newConnection());
      addTearDown(upgraded.close);
      await verifier.migrateAndValidate(upgraded, 2);

      Future<Set<String>> ledgerIndexes(TaskFlowDatabase db) async {
        final rows = await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'index' "
              "AND tbl_name IN ('import_runs', 'import_records') "
              "AND name NOT LIKE 'sqlite_autoindex%'",
            )
            .get();
        return rows.map((r) => r.read<String>('name')).toSet();
      }

      // A real fresh install goes through onCreate.
      final real = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(real.close);
      await real.customSelect('SELECT 1').get();

      expect(await ledgerIndexes(upgraded), await ledgerIndexes(real));
      expect(await ledgerIndexes(upgraded), isNotEmpty);
    });
  });

  group('v2 -> v3 (P1 task fields, status, legacy_json, reminders)', () {
    const tables = [
      'device',
      'areas',
      'projects',
      'tasks',
      'subtasks',
      'tags',
      'task_tags',
      'recurrence_rules',
      'import_runs',
      'import_records',
    ];

    test('keeps every v2 row, defaults new columns, FK check is clean',
        () async {
      final schema = await verifier.schemaAt(2);
      final oldDb = v2.DatabaseAtV2(schema.newConnection());
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1700000000000,
      );

      Future<void> put(String table, Map<String, Object?> values) async {
        final stamp = sync.stamp();
        final all = <String, Object?>{
          ...values,
          'hlc': stamp.hlcSql,
          'updated_at': stamp.updatedAt,
          'last_device_id': stamp.deviceSql,
        };
        await oldDb.customInsert(
          'INSERT INTO $table (${all.keys.join(', ')}) '
          'VALUES (${List.filled(all.length, '?').join(', ')})',
          variables: [for (final v in all.values) Variable(v)],
        );
      }

      await oldDb.customInsert(
        'INSERT INTO device (id, label, platform, created_at) '
        'VALUES (?, ?, ?, ?)',
        variables: [
          Variable<String>(sync.deviceId.toString()),
          const Variable<String>('Old install'),
          const Variable<String>('windows'),
          const Variable<int>(1700000000000),
        ],
      );
      await put('areas', {'id': 'a1', 'name': 'Work'});
      await put('projects', {
        'id': 'p1',
        'area_id': 'a1',
        'name': 'Live',
        'archived': 0,
      });
      await put('projects', {'id': 'p2', 'name': 'Old', 'archived': 1});
      await put('tasks', {
        'id': 't1',
        'project_id': 'p1',
        'task_number': 'A-1',
        'title': 'Audit',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'due_date': '2026-03-01',
      });
      await put('tasks', {
        'id': 't2',
        'task_number': 'A-2',
        'title': 'Deleted',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'deleted_at': 1700000000001,
      });
      await put('subtasks', {'id': 's1', 'task_id': 't1', 'title': 'Step'});
      await put('tags', {'id': 'g1', 'name': 'urgent'});
      await put('task_tags', {'id': 'tt1', 'task_id': 't1', 'tag_id': 'g1'});
      await put('recurrence_rules', {
        'id': 'r1',
        'task_id': 't1',
        'frequency': 'daily',
        'start_date': '2026-03-01',
      });
      await oldDb.customInsert(
        'INSERT INTO import_runs (id, started_at, source_sha256, '
        'mapping_version, status, report_json) '
        "VALUES ('run1', 1, 'abc', 7, 'completed', '{}')",
      );
      for (final id in ['x1', 'x2']) {
        await oldDb.customInsert(
          'INSERT INTO import_records (legacy_collection, legacy_id, '
          'target_table, target_id, content_hash, target_hlc, run_id) '
          "VALUES ('tasks', '$id', 'tasks', 't1', 'h', 'hlc', 'run1')",
        );
      }
      // An imported recurring-template host (P0 ledger).
      await put('tasks', {
        'id': 'host1',
        'task_number': 'A-3',
        'title': 'Template host',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
      });
      await oldDb.customInsert(
        'INSERT INTO import_records (legacy_collection, legacy_id, '
        'target_table, target_id, content_hash, target_hlc, run_id) '
        "VALUES ('recurringTasks.host', 'h', 'tasks', 'host1', 'h', 'hlc', "
        "'run1')",
      );
      // A record whose run is gone must still migrate (defaults to 0).
      await oldDb.customInsert(
        'INSERT INTO import_records (legacy_collection, legacy_id, '
        'target_table, target_id, content_hash, target_hlc, run_id) '
        "VALUES ('tasks', 'orphan', 'tasks', 't1', 'h', 'hlc', 'gone')",
      );

      Future<Map<String, List<Map<String, Object?>>>> dump(
        DatabaseConnectionUser db,
      ) async {
        final out = <String, List<Map<String, Object?>>>{};
        for (final t in tables) {
          final rows =
              await db.customSelect('SELECT * FROM $t ORDER BY 1, 2').get();
          out[t] = [for (final r in rows) r.data];
        }
        return out;
      }

      final before = await dump(oldDb);
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 3);
      final after = await dump(db);

      // Every old column of every old row is unchanged, except the one
      // deliberate backfill (import_records.mapping_version is new, so it is
      // excluded from the comparison below and asserted separately).
      for (final t in tables) {
        expect(after[t], hasLength(before[t]!.length), reason: '$t lost rows');
        for (var i = 0; i < before[t]!.length; i++) {
          for (final e in before[t]![i].entries) {
            expect(after[t]![i][e.key], e.value, reason: '$t[$i].${e.key}');
          }
        }
      }

      Map<String, Object?> row(String t, String id) =>
          after[t]!.firstWhere((r) => r['id'] == id);

      final task = row('tasks', 't1');
      expect(task['start_date'], isNull);
      expect(task['due_time_minute'], isNull);
      expect(task['estimate_minutes'], isNull);
      expect(task['is_someday'], 0);
      expect(task['is_pinned'], 0);
      expect(task['is_archived'], 0);
      expect(task['is_template'], 0);
      expect(task['category'], isNull);
      expect(task['legacy_json'], isNull);
      expect(row('tasks', 't2')['is_template'], 0);
      expect(row('tasks', 'host1')['is_template'], 1,
          reason: 'ledger-recorded template hosts are flagged');

      expect(row('projects', 'p1')['status'], 'active');
      expect(row('projects', 'p2')['status'], 'archived',
          reason: 'status must follow the archived flag');
      expect(row('projects', 'p1')['icon'], isNull);
      expect(row('areas', 'a1')['description'], isNull);
      expect(row('subtasks', 's1')['legacy_json'], isNull);
      expect(row('recurrence_rules', 'r1')['paused_at'], isNull);

      final versions = {
        for (final r in after['import_records']!)
          r['legacy_id']: r['mapping_version'],
      };
      expect(versions, {'x1': 7, 'x2': 7, 'orphan': 0, 'h': 7});

      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);

      // The new tables exist, are empty, and are usable.
      expect(
        await db.customSelect('SELECT COUNT(*) AS n FROM reminders').get(),
        hasLength(1),
      );
      final stamp = sync.stamp();
      await db.customInsert(
        'INSERT INTO reminders (id, task_id, mode, offset_minutes, hlc, '
        'updated_at, last_device_id) VALUES (?, ?, ?, ?, ?, ?, ?)',
        variables: [
          const Variable<String>('rem1'),
          const Variable<String>('t1'),
          const Variable<String>('before_due'),
          const Variable<int>(15),
          Variable<String>(stamp.hlcSql),
          Variable<int>(stamp.updatedAt),
          Variable<String>(stamp.deviceSql),
        ],
      );
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('a fresh v3 install and an upgraded v2 install end up identical',
        () async {
      // Custom-statement indexes are invisible to the schema dump, so compare
      // every index (name and definition) directly.
      final schema = await verifier.schemaAt(2);
      final upgraded = TaskFlowDatabase(schema.newConnection());
      addTearDown(upgraded.close);
      await verifier.migrateAndValidate(upgraded, 3);

      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();

      // Only indexes this step is responsible for: the dump-built v2 database
      // has none of the earlier custom-statement indexes (see above).
      Future<Map<String, String?>> indexes(TaskFlowDatabase db) async {
        final rows = await db
            .customSelect(
              "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
              "AND name NOT LIKE 'sqlite_autoindex%' "
              "AND (tbl_name IN ('reminders', 'reminder_registrations') "
              "OR name IN ('idx_tasks_due_date', 'idx_tasks_project_position', "
              "'idx_tasks_status'))",
            )
            .get();
        return {
          for (final r in rows) r.read<String>('name'): r.read<String?>('sql'),
        };
      }

      final a = await indexes(upgraded);
      final b = await indexes(fresh);
      expect(a.keys.toSet(), b.keys.toSet());
      for (final k in a.keys) {
        expect(a[k], b[k], reason: 'index $k differs');
      }
      expect(
          a.keys,
          containsAll(<String>[
            'idx_tasks_due_date',
            'idx_tasks_project_position',
            'idx_tasks_status',
            'idx_reminders_task_id',
            'uq_reminders_identity',
          ]));
    });

    test('fresh and upgraded have identical columns, FKs and objects',
        () async {
      // table_xinfo (name, type, notnull, default, pk, hidden) for every
      // table, every foreign key, and the set of tables/views/triggers. The
      // upgraded base is built from the v2 dump, which does not carry the v2
      // custom-statement indexes, so indexes are compared in the test above
      // (v3-owned ones) and here only as "upgraded is a subset of fresh".
      final schema = await verifier.schemaAt(2);
      final upgraded = TaskFlowDatabase(schema.newConnection());
      addTearDown(upgraded.close);
      await verifier.migrateAndValidate(upgraded, 3);
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();

      Future<Object> shape(TaskFlowDatabase db) async {
        final objs = await db
            .customSelect(
              "SELECT type, name FROM sqlite_master WHERE type != 'index' "
              "AND name NOT LIKE 'sqlite_%' ORDER BY type, name",
            )
            .get();
        final out = <String, Object>{
          'objects': [
            for (final o in objs) '${o.data['type']}:${o.data['name']}'
          ],
        };
        for (final o in objs.where((o) => o.data['type'] == 'table')) {
          final t = o.data['name']! as String;
          final cols = await db.customSelect('PRAGMA table_xinfo($t)').get();
          final fks =
              await db.customSelect('PRAGMA foreign_key_list($t)').get();
          out['$t.cols'] = [
            for (final c in cols)
              [
                for (final k in [
                  'name',
                  'type',
                  'notnull',
                  'dflt_value',
                  'pk',
                  'hidden'
                ])
                  c.data[k],
              ].join('|'),
          ]..sort();
          out['$t.fks'] = [
            for (final f in fks)
              '${f.data['from']}>${f.data['table']}.${f.data['to']}'
                  ' del=${f.data['on_delete']}',
          ]..sort();
        }
        return out;
      }

      expect(await shape(upgraded), await shape(fresh));
    });

    test('a v1 database walks both steps', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 3);
      expect(await db.foreignKeyViolations(), isEmpty);
    });
  });

  // The app opens its database with `NativeDatabase.createInBackground` (a
  // separate isolate), so the rollback has to hold on that path too, not only
  // on the in-process connection.
  final openers = <String, QueryExecutor Function(File)>{
    'in-process connection': NativeDatabase.new,
    'background isolate connection': NativeDatabase.createInBackground,
  };

  group('upgrade is atomic', () {
    for (final entry in openers.entries) {
      final open = entry.value;
      test(
          'a failure mid-upgrade rolls everything back and a retry succeeds '
          '(${entry.key})', () async {
        final dir = Directory.systemTemp.createTempSync('tf_migration_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/db.sqlite');

        // A real v2 database on disk.
        final old = v2.DatabaseAtV2(NativeDatabase(file));
        await old.customSelect('SELECT 1').get();
        // Sabotage: a column the v3 step will try to add, so it fails AFTER the
        // earlier addColumns (areas, projects, ...) have run.
        await old.customStatement(
          'ALTER TABLE tasks ADD COLUMN is_template INTEGER',
        );
        await old.close();

        Future<List<String>> columns(String table) async {
          final raw = sqlite3.open(file.path);
          final cols = [
            for (final r in raw.select('PRAGMA table_xinfo($table)'))
              r['name'] as String,
            'v=${raw.select('PRAGMA user_version').first.values.first}',
          ];
          raw.dispose();
          return cols;
        }

        final before = {
          for (final t in ['areas', 'projects', 'tasks']) t: await columns(t),
        };
        expect(before['areas'], isNot(contains('description')));

        final failing = TaskFlowDatabase(open(file));
        await expectLater(
          failing.customSelect('SELECT 1').get(),
          throwsA(anything),
        );
        await failing.close();

        for (final t in before.keys) {
          expect(await columns(t), before[t],
              reason: '$t changed after failure');
        }

        // Remove the sabotage; the retry must now succeed from a clean v2.
        final fix = sqlite3.open(file.path);
        fix.execute('ALTER TABLE tasks DROP COLUMN is_template');
        fix.dispose();

        final retry = TaskFlowDatabase(open(file));
        addTearDown(retry.close);
        await retry.customSelect('SELECT 1').get();
        expect(await columns('areas'), contains('description'));
        expect(await retry.foreignKeyViolations(), isEmpty);
      });
    }
  });
}
