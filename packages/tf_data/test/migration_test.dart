/// Migration tests: one per schema step, forever (A section 1.2).
///
/// The old database is built from the committed schema dump
/// (`drift_schemas/drift_schema_v1.json`), not from the current code, so these
/// tests keep working after the current schema moves on. Each step proves the
/// three things a migration can get wrong: the new shape is right, no old row
/// was lost or altered, and no foreign key was left dangling.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:tf_data/src/sync/membership_ids.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;
import 'package:test/test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;
import 'generated_migrations/schema_v3.dart' as v3;
import 'generated_migrations/schema_v4.dart' as v4;
import 'generated_migrations/schema_v5.dart' as v5;
import 'generated_migrations/schema_v6.dart' as v6;
import 'generated_migrations/schema_v7.dart' as v7;
import 'generated_migrations/schema_v8.dart' as v8;
import 'generated_migrations/schema_v9.dart' as v9;
import 'support/fixture.dart';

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

    test('a fresh install and an install upgraded from v2 end up identical',
        () async {
      // Custom-statement indexes are invisible to the schema dump, so compare
      // every index (name and definition) directly.
      final schema = await verifier.schemaAt(2);
      final upgraded = TaskFlowDatabase(schema.newConnection());
      addTearDown(upgraded.close);
      await verifier.migrateAndValidate(upgraded, 9);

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
      await verifier.migrateAndValidate(upgraded, 9);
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

  group('v3 -> v4 (sync tables, capture backfill, deterministic task_tags)',
      () {
    const enabled = [
      'areas',
      'projects',
      'tasks',
      'subtasks',
      'tags',
      'task_tags',
      'recurrence_rules',
      'recurrence_overrides',
      'reminders',
    ];

    // A populated v3 database. Returns the sync context used for stamps.
    Future<SyncContext> seedV3(DatabaseConnectionUser oldDb) async {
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
      await put('areas', {
        'id': 'a2',
        'name': 'Gone',
        'deleted_at': 1700000000001,
      });
      await put('projects', {'id': 'p1', 'area_id': 'a1', 'name': 'Live'});
      for (final n in [1, 2]) {
        await put('tasks', {
          'id': 't$n',
          'project_id': 'p1',
          'task_number': 'A-$n',
          'title': 'Task $n',
          'notes': 'body $n',
          'status': TaskStatus.values.first.dbValue,
          'priority': Priority.values.first.dbValue,
        });
      }
      await put('subtasks', {'id': 's1', 'task_id': 't1', 'title': 'Step'});
      await put('tags', {'id': 'g1', 'name': 'urgent'});
      await put('tags', {'id': 'g2', 'name': 'later'});
      // Pair (t1, g1): removed, re-added, removed, re-added: one live row and
      // two tombstones.
      await put('task_tags', {
        'id': 'ttB',
        'task_id': 't1',
        'tag_id': 'g1',
        'deleted_at': 5,
      });
      await put('task_tags', {
        'id': 'ttC',
        'task_id': 't1',
        'tag_id': 'g1',
        'deleted_at': 6,
      });
      await put('task_tags', {'id': 'ttA', 'task_id': 't1', 'tag_id': 'g1'});
      // Pair (t1, g2): only tombstones; the newer one must win the id.
      await put('task_tags', {
        'id': 'ttD',
        'task_id': 't1',
        'tag_id': 'g2',
        'deleted_at': 7,
      });
      await put('task_tags', {
        'id': 'ttE',
        'task_id': 't1',
        'tag_id': 'g2',
        'deleted_at': 8,
      });
      // Pair (t2, g1): a plain single row.
      await put('task_tags', {'id': 'ttF', 'task_id': 't2', 'tag_id': 'g1'});
      await put('recurrence_rules', {
        'id': 'r1',
        'task_id': 't1',
        'frequency': 'daily',
        'start_date': '2026-03-01',
      });
      await put('reminders', {
        'id': 'rem1',
        'task_id': 't1',
        'mode': 'at_due',
      });
      await put('habits', {
        'id': 'h1',
        'name': 'Read',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
        'shields_available': 0,
        'archived': 0,
      });
      await oldDb.customInsert(
        'INSERT INTO import_runs (id, started_at, source_sha256, '
        'mapping_version, status, report_json) '
        "VALUES ('run1', 1, 'abc', 7, 'completed', '{}')",
      );
      for (final (legacy, target) in [('l1', 'ttA'), ('l2', 'ttB')]) {
        await oldDb.customInsert(
          'INSERT INTO import_records (legacy_collection, legacy_id, '
          'target_table, target_id, content_hash, target_hlc, run_id, '
          'mapping_version) '
          "VALUES ('tasks.tags', '$legacy', 'task_tags', '$target', 'h', "
          "'hlc', 'run1', 7)",
        );
      }
      return sync;
    }

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r in await db
              .customSelect('SELECT * FROM $table ORDER BY 1, 2')
              .get())
            r.data,
        ];

    test('keeps every row, renames memberships deterministically, FK clean',
        () async {
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await seedV3(oldDb);
      final before = {
        for (final t in [...enabled, 'habits', 'device', 'import_records'])
          t: await rows(oldDb, t),
      };
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
      final after = {
        for (final t in [...enabled, 'habits', 'device', 'import_records'])
          t: await rows(db, t),
      };

      // Nothing but task_tags ids (and the ledger pointing at them) changed;
      // in particular no row was re-stamped.
      for (final t in before.keys) {
        if (t == 'task_tags' || t == 'import_records') continue;
        expect(after[t], before[t], reason: '$t changed');
      }

      String ttId(String task, String tag) => taskTagId(task, tag).toString();
      final expectedIds = {
        'ttA': ttId('t1', 'g1'),
        'ttB': 'ttB',
        'ttC': 'ttC',
        'ttE': ttId('t1', 'g2'),
        'ttD': 'ttD',
        'ttF': ttId('t2', 'g1'),
      };
      final old = {for (final r in before['task_tags']!) r['id']: r};
      expect(after['task_tags'], hasLength(old.length));
      for (final e in expectedIds.entries) {
        final row = after['task_tags']!.singleWhere((r) => r['id'] == e.value);
        expect(
          {...row, 'id': e.key},
          old[e.key],
          reason: '${e.key} -> ${e.value}: only the id may differ',
        );
      }
      // The live membership carries the deterministic id; losers stay
      // tombstoned and are not live.
      final live = after['task_tags']!.where((r) => r['deleted_at'] == null);
      expect(live.map((r) => r['id']).toSet(), {
        ttId('t1', 'g1'),
        ttId('t2', 'g1'),
      });
      expect(
        [for (final r in after['import_records']!) r['target_id']]..sort(),
        [expectedIds['ttA']!, 'ttB']..sort(),
        reason: 'the ledger follows a renamed membership',
      );

      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);
    });

    test('a field clock for every column of every row, an outbox row per row',
        () async {
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await seedV3(oldDb);
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);

      var expectedClocks = 0;
      for (final spec
          in syncEnabledTables.where((s) => enabled.contains(s.name))) {
        final tracked = await db.trackedColumns(spec.name);
        final data = await rows(db, spec.name);
        for (final row in data) {
          for (final c in tracked) {
            expectedClocks++;
            final clock = await db.customSelect(
              'SELECT hlc, prev_hlc FROM sync_field_clock '
              'WHERE entity_table = ? AND row_id = ? AND column_name = ?',
              variables: [
                Variable<String>(spec.name),
                Variable<String>(row['id']! as String),
                Variable<String>(c),
              ],
            ).getSingleOrNull();
            expect(clock, isNotNull, reason: '${spec.name}/${row['id']}.$c');
            expect(clock!.read<String>('hlc'), row['hlc'],
                reason: 'the backfilled clock is the row hlc');
            expect(clock.read<String?>('prev_hlc'), isNull);
          }
        }
        final queued = (await db.customSelect(
          'SELECT row_id FROM sync_outbox WHERE entity_table = ?',
          variables: [Variable<String>(spec.name)],
        ).get())
            .map((r) => r.read<String>('row_id'))
            .toList()
          ..sort();
        expect(queued, [for (final r in data) r['id']! as String]..sort(),
            reason: '${spec.name}: every row (tombstones too) is queued once');
      }
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM sync_field_clock')
                .getSingle())
            .read<int>('n'),
        expectedClocks,
        reason: 'no clock for a table that does not sync',
      );
      expect(
        (await db
                .customSelect("SELECT COUNT(*) AS n FROM sync_outbox "
                    "WHERE entity_table = 'habits'")
                .getSingle())
            .read<int>('n'),
        0,
      );
      // The tombstone is a field with a clock of its own.
      final tomb = await db
          .customSelect(
            "SELECT hlc FROM sync_field_clock WHERE entity_table = 'areas' "
            "AND row_id = 'a2' AND column_name = 'deleted_at'",
          )
          .getSingle();
      expect(tomb.read<String>('hlc'),
          (await rows(db, 'areas')).singleWhere((r) => r['id'] == 'a2')['hlc']);
    });

    test(
        'the other bookkeeping tables start empty, the apply switch is off, '
        'and triggers are in place', () async {
      final schema = await verifier.schemaAt(3);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);

      for (final t in ['sync_peer', 'sync_conflict', 'sync_parked']) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      expect(await rows(db, 'sync_apply_state'), [
        {'id': 1, 'applying': 0},
      ]);
      // `habits`, its history and the four finance tables exist at v4 and sync
      // from v6 and v8, so the installer (which follows the registry) already
      // covers them here.
      expect(
        await SyncTriggerInstaller(db).installedNames(),
        SyncTriggerInstaller(db).expectedNames([
          ...enabled,
          'habits',
          'habit_completions',
          'habit_skips',
          'accounts',
          'finance_categories',
          'transactions',
          'transfers',
        ]).toSet(),
      );
      expect(
        (await db
                .customSelect(
                    "SELECT value FROM sync_state WHERE key = 'trigger_hash'")
                .getSingleOrNull())
            ?.read<String>('value'),
        isNotNull,
      );
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('the upgraded database captures new writes (triggers are live)',
        () async {
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await seedV3(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      // To the current version: `maxHlc` reads every replicating table of the
      // registry, including the ones v5 adds.
      await verifier.migrateAndValidate(db, 9);

      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1800000000000,
        last: await db.maxHlc(),
      );
      final tombstones = TombstoneService(db, sync);
      final areas = AreaRepository(db, sync, tombstones);
      await areas.update('a1', name: const Value('Work 2'));
      final clock = await db
          .customSelect(
            "SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = "
            "'areas' AND row_id = 'a1' AND column_name = 'name'",
          )
          .getSingle();
      expect(clock.read<String>('hlc'), sync.lastIssued.toString());
      expect(clock.read<String?>('prev_hlc'), isNotNull);
      await expectLater(
        db.customStatement("UPDATE areas SET name = 'x' WHERE id = 'a1'"),
        throwsA(anything),
        reason: 'the stamp guard is on after an upgrade too',
      );
    });

    test('a fresh install and an install upgraded from v3 are identical',
        () async {
      final schema = await verifier.schemaAt(3);
      final upgraded = TaskFlowDatabase(schema.newConnection());
      addTearDown(upgraded.close);
      await verifier.migrateAndValidate(upgraded, 9);
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();

      // Tables, columns, foreign keys, views and TRIGGERS.
      expect(await _shape(upgraded), await _shape(fresh));
      // The apply switch row exists on both paths.
      expect(await rows(upgraded, 'sync_apply_state'),
          await rows(fresh, 'sync_apply_state'));
      // And the sync tables' own indexes (none beyond the primary keys).
      Future<Set<String>> indexes(TaskFlowDatabase db) async => {
            for (final r in await db
                .customSelect(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND tbl_name LIKE 'sync\\_%' ESCAPE '\\' "
                  "AND name NOT LIKE 'sqlite_autoindex%'",
                )
                .get())
              r.read<String>('name'),
          };
      expect(await indexes(upgraded), await indexes(fresh));
    });

    test('the deterministic ids are stable across a second run', () async {
      // A re-run of the id rewrite (a restored v3 backup, a future repair)
      // must change nothing.
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await seedV3(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
      final once = await rows(db, 'task_tags');
      final again = membershipIdRewrites([
        for (final r in once)
          MembershipRow(
            id: r['id']! as String,
            taskId: r['task_id']! as String,
            tagId: r['tag_id']! as String,
            isLive: r['deleted_at'] == null,
            hlc: r['hlc']! as String,
          ),
      ]);
      expect(again, isEmpty);
    });

    test('a v1 database walks all three steps (to v4)', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 4);
      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await rows(db, 'sync_apply_state'), [
        {'id': 1, 'applying': 0},
      ]);
    });
  });

  group('v4 upgrade is atomic', () {
    for (final entry in openers.entries) {
      final open = entry.value;
      test(
          'a failure after the tables exist rolls everything back and a '
          'retry succeeds (${entry.key})', () async {
        final dir = Directory.systemTemp.createTempSync('tf_migration_v4_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/db.sqlite');

        final old = v3.DatabaseAtV3(NativeDatabase(file));
        await old.customSelect('SELECT 1').get();
        for (final stmt in [
          "INSERT INTO tasks (id, task_number, title, status, priority, hlc, "
              "updated_at, last_device_id) VALUES ('t1', 'A-1', 'T', "
              "'${TaskStatus.values.first.dbValue}', "
              "'${Priority.values.first.dbValue}', 'h1', 1, 'd')",
          "INSERT INTO tags (id, name, hlc, updated_at, last_device_id) "
              "VALUES ('g1', 'x', 'h2', 1, 'd')",
          "INSERT INTO task_tags (id, task_id, tag_id, hlc, updated_at, "
              "last_device_id) VALUES ('tt1', 't1', 'g1', 'h3', 1, 'd')",
          // Sabotage: the id rewrite (step 2 of the v4 step, AFTER the seven
          // tables were created) will hit this and fail.
          'CREATE TRIGGER sabotage BEFORE UPDATE OF id ON task_tags BEGIN '
              "SELECT RAISE(ABORT, 'sabotage'); END",
        ]) {
          await old.customStatement(stmt);
        }
        await old.close();

        List<String> state() {
          final raw = sqlite3.open(file.path);
          try {
            return [
              'v=${raw.select('PRAGMA user_version').first.values.first}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name LIKE 'sync\\_%' ESCAPE '\\' ORDER BY name",
              ))
                'table:${r['name']}',
              for (final r in raw.select('SELECT id FROM task_tags'))
                'tt:${r['id']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                "AND name LIKE 'tf\\_sync\\_%' ESCAPE '\\'",
              ))
                'trigger:${r['name']}',
            ];
          } finally {
            raw.dispose();
          }
        }

        final before = state();
        expect(before, ['v=3', 'tt:tt1']);

        final failing = TaskFlowDatabase(open(file));
        await expectLater(
          failing.customSelect('SELECT 1').get(),
          throwsA(anything),
        );
        await failing.close();
        expect(state(), before,
            reason: 'tables, ids, version and triggers all rolled back');

        final fix = sqlite3.open(file.path);
        fix.execute('DROP TRIGGER sabotage');
        fix.dispose();

        final retry = TaskFlowDatabase(open(file));
        addTearDown(retry.close);
        await retry.customSelect('SELECT 1').get();
        final after = state();
        // The retry walks v3 -> v4 -> v5 -> v6 -> v7 in one open.
        expect(after.first, 'v=10');
        expect(after, contains('table:sync_field_clock'));
        expect(after, contains('tt:${taskTagId('t1', 'g1')}'));
        expect(after, isNot(contains('tt:tt1')));
        expect(after.where((s) => s.startsWith('trigger:')), hasLength(284));
        expect(await retry.foreignKeyViolations(), isEmpty);
      });
    }
  });

  group('v4 -> v5 (P3 time: scheduled start, focus sessions, energy zones)',
      () {
    // A populated v4 database as the v4 triggers would have left it: a field
    // clock for every tracked column of every row and one outbox entry per
    // row.
    Future<void> seedV4(DatabaseConnectionUser oldDb) async {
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
        const envelope = {'id', 'hlc', 'updated_at', 'last_device_id'};
        final cols =
            await oldDb.customSelect('PRAGMA table_info($table)').get();
        for (final c in cols) {
          final name = c.read<String>('name');
          if (envelope.contains(name)) continue;
          await oldDb.customInsert(
            'INSERT INTO sync_field_clock (entity_table, row_id, column_name, '
            'hlc, prev_hlc) VALUES (?, ?, ?, ?, NULL)',
            variables: [
              Variable<String>(table),
              Variable<String>(values['id']! as String),
              Variable<String>(name),
              Variable<String>(stamp.hlcSql),
            ],
          );
        }
        await oldDb.customInsert(
          'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
          ],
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
      for (final n in [1, 2, 3]) {
        await put('tasks', {
          'id': 't$n',
          'task_number': 'A-$n',
          'title': 'Task $n',
          'status': TaskStatus.values.first.dbValue,
          'priority': Priority.values.first.dbValue,
          'scheduled_date': n == 1 ? '2026-11-02' : null,
          'estimate_minutes': n == 1 ? 45 : null,
          if (n == 3) 'deleted_at': 1700000000001,
        });
      }
      await put('reminders', {'id': 'rem1', 'task_id': 't1', 'mode': 'at_due'});
    }

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r
              in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
            Map<String, Object?>.of(r.data),
        ];

    Future<TaskFlowDatabase> upgraded({int to = 5}) async {
      final schema = await verifier.schemaAt(4);
      final oldDb = v4.DatabaseAtV4(schema.newConnection());
      await seedV4(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, to);
      return db;
    }

    test('keeps every row, adds the scheduled start as null, FK clean',
        () async {
      final schema = await verifier.schemaAt(4);
      final oldDb = v4.DatabaseAtV4(schema.newConnection());
      await seedV4(oldDb);
      final before = {
        for (final t in ['tasks', 'reminders', 'device', 'sync_outbox'])
          t: await rows(oldDb, t),
      };
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 5);

      final tasks = await rows(db, 'tasks');
      expect(tasks, hasLength(3));
      for (final row in tasks) {
        expect(row.remove('scheduled_start_minute'), isNull,
            reason: 'the new column defaults to null');
      }
      expect(tasks, before['tasks'], reason: 'nothing else changed');
      expect(await rows(db, 'reminders'), before['reminders']);
      expect(await rows(db, 'device'), before['device']);
      expect(await rows(db, 'sync_outbox'), before['sync_outbox'],
          reason: 'the upgrade queues nothing: no row changed meaning');
      for (final t in ['focus_sessions', 'energy_zones', 'focus_timer_state']) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);
    });

    test('every task row gets a field clock for the new column (= row hlc)',
        () async {
      final db = await upgraded();
      final tasks = await rows(db, 'tasks');
      for (final row in tasks) {
        final clock = await db.customSelect(
          'SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = '
          "'tasks' AND row_id = ? AND column_name = 'scheduled_start_minute'",
          variables: [Variable<String>(row['id']! as String)],
        ).getSingleOrNull();
        expect(clock, isNotNull, reason: 'task ${row['id']}');
        expect(clock!.read<String>('hlc'), row['hlc']);
        expect(clock.read<String?>('prev_hlc'), isNull);
      }
      // Every tracked column of every task has exactly one clock.
      final tracked = await db.trackedColumns('tasks');
      expect(tracked, contains('scheduled_start_minute'));
      for (final row in tasks) {
        final n = (await db.customSelect(
          'SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = '
          "'tasks' AND row_id = ?",
          variables: [Variable<String>(row['id']! as String)],
        ).getSingle())
            .read<int>('n');
        expect(n, tracked.length, reason: 'task ${row['id']}');
      }
    });

    test('the new tables are registered, indexed and have all triggers',
        () async {
      final db = await upgraded();
      final installer = SyncTriggerInstaller(db);
      // The v5 set: v4's nine tables plus the two time tables (the habit
      // tables exist but only sync from v6).
      const v5Tables = [
        'areas',
        'projects',
        'tasks',
        'subtasks',
        'tags',
        'task_tags',
        'recurrence_rules',
        'recurrence_overrides',
        'reminders',
        'focus_sessions',
        'energy_zones',
      ];
      expect(await installer.installedNames(),
          containsAll(installer.expectedNames(v5Tables)));
      expect(installer.expectedNames(v5Tables), hasLength(44));
      for (final t in ['focus_sessions', 'energy_zones']) {
        for (final k in ['ai', 'au', 'bu', 'bd']) {
          expect(await installer.installedNames(), contains('tf_sync_${t}_$k'));
        }
      }
      final names = {
        for (final r in await db
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get())
          r.read<String>('name'),
      };
      expect(
        names,
        containsAll(<String>[
          'idx_focus_sessions_deleted_at',
          'idx_focus_sessions_hlc',
          'idx_focus_sessions_local_date',
          'idx_focus_sessions_task_id',
          'idx_energy_zones_deleted_at',
          'idx_energy_zones_hlc',
          'idx_tasks_scheduled_date',
        ]),
      );
    });

    test('writes to the new column and the new tables are captured', () async {
      // To the current version: `maxHlc` reads every replicating table.
      final db = await upgraded(to: 9);
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1800000000000,
        last: await db.maxHlc(),
      );
      final before = (await db
              .customSelect("SELECT hlc FROM tasks WHERE id = 't1'")
              .getSingle())
          .read<String>('hlc');
      final stamp = sync.stamp();
      await db.customStatement(
        'UPDATE tasks SET scheduled_start_minute = 540, hlc = ?, '
        "updated_at = ?, last_device_id = ? WHERE id = 't1'",
        [stamp.hlcSql, stamp.updatedAt, stamp.deviceSql],
      );
      final clock = await db
          .customSelect(
            "SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = "
            "'tasks' AND row_id = 't1' AND column_name = 'scheduled_start_minute'",
          )
          .getSingle();
      expect(clock.read<String>('hlc'), stamp.hlcSql);
      expect(clock.read<String?>('prev_hlc'), before);

      await expectLater(
        db.customStatement(
          "UPDATE tasks SET scheduled_start_minute = 600 WHERE id = 't1'",
        ),
        throwsA(anything),
        reason: 'the stamp guard covers the new column',
      );

      final s2 = sync.stamp();
      await db.customStatement(
        'INSERT INTO energy_zones (id, start_minute, end_minute, level, '
        "position, hlc, updated_at, last_device_id) VALUES ('z1', 360, 720, "
        "'peak', 0, ?, ?, ?)",
        [s2.hlcSql, s2.updatedAt, s2.deviceSql],
      );
      final s3 = sync.stamp();
      await db.customStatement(
        'INSERT INTO focus_sessions (id, kind, started_at, ended_at, '
        'planned_seconds, actual_seconds, completed, local_date, hlc, '
        "updated_at, last_device_id) VALUES ('f1', 'work', 1, 2, 60, 60, 1, "
        "'2026-11-02', ?, ?, ?)",
        [s3.hlcSql, s3.updatedAt, s3.deviceSql],
      );
      for (final (table, id) in [
        ('energy_zones', 'z1'),
        ('focus_sessions', 'f1'),
      ]) {
        final n = (await db.customSelect(
          'SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = ? '
          'AND row_id = ?',
          variables: [Variable<String>(table), Variable<String>(id)],
        ).getSingle())
            .read<int>('n');
        expect(n, (await db.trackedColumns(table)).length, reason: table);
        expect(
          (await db.customSelect(
            'SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = ? '
            'AND row_id = ?',
            variables: [Variable<String>(table), Variable<String>(id)],
          ).getSingle())
              .read<int>('n'),
          1,
          reason: table,
        );
      }
      await expectLater(
        db.customStatement("DELETE FROM focus_sessions WHERE id = 'f1'"),
        throwsA(anything),
        reason: 'no hard delete outside garbage collection',
      );
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('a fresh install and an install upgraded from v4 are identical',
        () async {
      final db = await upgraded(to: 9);
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();
      expect(await _shape(db), await _shape(fresh));

      Future<Map<String, String?>> indexes(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
                  "AND (tbl_name IN ('focus_sessions', 'energy_zones', "
                  "'focus_timer_state') OR name = 'idx_tasks_scheduled_date')",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      expect(await indexes(db), await indexes(fresh));
      expect(await indexes(db), isNotEmpty);
    });

    test('a v1 database walks all four steps', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 5);
      expect(await db.foreignKeyViolations(), isEmpty);
    });
  });

  group('v5 upgrade is atomic', () {
    for (final entry in openers.entries) {
      final open = entry.value;
      test(
          'a failure after the new column and the first new table rolls '
          'everything back and a retry succeeds (${entry.key})', () async {
        final dir = Directory.systemTemp.createTempSync('tf_migration_v5_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/db.sqlite');

        final old = v4.DatabaseAtV4(NativeDatabase(file));
        await old.customSelect('SELECT 1').get();
        for (final stmt in [
          "INSERT INTO tasks (id, task_number, title, status, priority, hlc, "
              "updated_at, last_device_id) VALUES ('t1', 'A-1', 'T', "
              "'${TaskStatus.values.first.dbValue}', "
              "'${Priority.values.first.dbValue}', 'h1', 1, 'd')",
          // Sabotage: a table the v5 step will try to create AFTER it added
          // the tasks column and created focus_sessions.
          'CREATE TABLE energy_zones (sabotage INTEGER)',
        ]) {
          await old.customStatement(stmt);
        }
        await old.close();

        List<String> state() {
          final raw = sqlite3.open(file.path);
          try {
            return [
              'v=${raw.select('PRAGMA user_version').first.values.first}',
              for (final r in raw.select('PRAGMA table_xinfo(tasks)'))
                'tasks.${r['name']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name IN ('focus_sessions', 'energy_zones', "
                "'focus_timer_state') ORDER BY name",
              ))
                'table:${r['name']}',
              for (final r in raw.select(
                'SELECT COUNT(*) AS n FROM sync_field_clock',
              ))
                'clocks:${r['n']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                "AND name LIKE 'tf\\_sync\\_%' ESCAPE '\\'",
              ))
                'trigger:${r['name']}',
            ];
          } finally {
            raw.dispose();
          }
        }

        final before = state();
        expect(before.first, 'v=4');
        expect(before, isNot(contains('tasks.scheduled_start_minute')));
        expect(before, contains('table:energy_zones'));

        final failing = TaskFlowDatabase(open(file));
        await expectLater(
          failing.customSelect('SELECT 1').get(),
          throwsA(anything),
        );
        await failing.close();
        expect(state(), before,
            reason: 'column, tables, clocks, version and triggers rolled back');

        final fix = sqlite3.open(file.path);
        fix.execute('DROP TABLE energy_zones');
        fix.dispose();

        final retry = TaskFlowDatabase(open(file));
        addTearDown(retry.close);
        await retry.customSelect('SELECT 1').get();
        final after = state();
        expect(after.first, 'v=10');
        expect(after, contains('tasks.scheduled_start_minute'));
        expect(
          after,
          containsAll(<String>[
            'table:energy_zones',
            'table:focus_sessions',
            'table:focus_timer_state',
          ]),
        );
        // Only the new columns' clocks for the one task (scheduled start and,
        // from v6, milestone): the raw v4 insert above carried none of its own.
        expect(after, contains('clocks:4'));
        expect(after.where((s) => s.startsWith('trigger:')), hasLength(284));
        expect(await retry.foreignKeyViolations(), isEmpty);
      });
    }
  });

  group('v5 -> v6 (P4: habits, routine, wellness, goals, reflection)', () {
    const newTables = [
      'habit_challenges',
      'routine_items',
      'routine_logs',
      'mood_logs',
      'sleep_logs',
      'gratitude_entries',
      'wellness_days',
      'goals',
      'key_results',
      'goal_links',
      'milestones',
      'ritual_logs',
      'weekly_reviews',
    ];

    // A populated v5 database as the v5 triggers left it for the synced
    // tables (a clock per tracked column, one outbox entry per row), and as
    // v5 left the habit tables: rows with no clocks and no queue entries,
    // because they did not sync yet.
    Future<void> seedV5(DatabaseConnectionUser oldDb) async {
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1700000000000,
      );
      Future<void> put(
        String table,
        Map<String, Object?> values, {
        required bool synced,
      }) async {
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
        if (!synced) return;
        const envelope = {'id', 'hlc', 'updated_at', 'last_device_id'};
        final cols =
            await oldDb.customSelect('PRAGMA table_info($table)').get();
        for (final c in cols) {
          final name = c.read<String>('name');
          if (envelope.contains(name)) continue;
          await oldDb.customInsert(
            'INSERT INTO sync_field_clock (entity_table, row_id, column_name, '
            'hlc, prev_hlc) VALUES (?, ?, ?, ?, NULL)',
            variables: [
              Variable<String>(table),
              Variable<String>(values['id']! as String),
              Variable<String>(name),
              Variable<String>(stamp.hlcSql),
            ],
          );
        }
        await oldDb.customInsert(
          'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
          ],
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
      for (final n in [1, 2]) {
        await put(
          'tasks',
          {
            'id': 't$n',
            'task_number': 'A-$n',
            'title': 'Task $n',
            'status': TaskStatus.values.first.dbValue,
            'priority': Priority.values.first.dbValue,
            if (n == 2) 'deleted_at': 1700000000001,
          },
          synced: true,
        );
      }
      for (final n in [1, 2]) {
        await put(
          'habits',
          {
            'id': 'h$n',
            'name': 'Habit $n',
            'schedule_days': '1234567',
            'start_date': '2026-01-01',
            if (n == 2) 'deleted_at': 1700000000001,
          },
          synced: false,
        );
      }
      for (final (id, habit, date) in [
        ('hc1', 'h1', '2026-01-02'),
        ('hc2', 'h1', '2026-01-03'),
        ('hc3', 'h2', '2026-01-02'),
      ]) {
        await put(
          'habit_completions',
          {
            'id': id,
            'habit_id': habit,
            'date': date,
            'recorded_at': 1700000000000,
          },
          synced: false,
        );
      }
      await put(
        'habit_skips',
        {'id': 'hs1', 'habit_id': 'h1', 'date': '2026-01-04', 'reason': 'sick'},
        synced: false,
      );
    }

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r
              in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
            Map<String, Object?>.of(r.data),
        ];

    Future<TaskFlowDatabase> upgraded() async {
      final schema = await verifier.schemaAt(5);
      final oldDb = v5.DatabaseAtV5(schema.newConnection());
      await seedV5(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      return db;
    }

    test('keeps every row, defaults the new columns, FK clean', () async {
      final schema = await verifier.schemaAt(5);
      final oldDb = v5.DatabaseAtV5(schema.newConnection());
      await seedV5(oldDb);
      final before = {
        for (final t in [
          'tasks',
          'habits',
          'habit_completions',
          'habit_skips',
          'device',
        ])
          t: await rows(oldDb, t),
      };
      final outboxBefore = await rows(oldDb, 'sync_outbox');
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 6);

      final tasks = await rows(db, 'tasks');
      expect(tasks, hasLength(2));
      for (final row in tasks) {
        expect(row.remove('milestone_id'), isNull);
      }
      expect(tasks, before['tasks'], reason: 'nothing else changed');

      final habits = await rows(db, 'habits');
      expect(habits, hasLength(2));
      for (final row in habits) {
        expect(row.remove('description'), isNull);
        expect(row.remove('reminder_time'), isNull);
        expect(row.remove('position'), 0);
        expect(row.remove('stack_after_habit_id'), isNull);
      }
      expect(habits, before['habits']);
      expect(await rows(db, 'habit_completions'), before['habit_completions']);
      expect(await rows(db, 'habit_skips'), before['habit_skips']);
      expect(await rows(db, 'device'), before['device']);

      for (final t in newTables) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      // The old queue is intact; the four habit rows and the three history
      // rows were appended, once each.
      final outbox = await rows(db, 'sync_outbox');
      expect(outbox.take(outboxBefore.length).toList(), outboxBefore);
      final queued = [
        for (final r in outbox.skip(outboxBefore.length))
          '${r['entity_table']}/${r['row_id']}',
      ]..sort();
      expect(queued, [
        'habit_completions/hc1',
        'habit_completions/hc2',
        'habit_completions/hc3',
        'habit_skips/hs1',
        'habits/h1',
        'habits/h2',
      ]);
      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);
    });

    test(
        'a clock (= the row hlc) for every tracked column of the newly '
        'synced rows and for tasks.milestone_id', () async {
      final db = await upgraded();
      for (final t in ['habits', 'habit_completions', 'habit_skips']) {
        final tracked = await db.trackedColumns(t);
        expect(tracked, contains('deleted_at'));
        for (final row in await rows(db, t)) {
          final n = (await db.customSelect(
            'SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = ? '
            'AND row_id = ?',
            variables: [
              Variable<String>(t),
              Variable<String>(row['id']! as String),
            ],
          ).getSingle())
              .read<int>('n');
          expect(n, tracked.length, reason: '$t/${row['id']}');
          for (final c in tracked) {
            final clock = await db.customSelect(
              'SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = '
              '? AND row_id = ? AND column_name = ?',
              variables: [
                Variable<String>(t),
                Variable<String>(row['id']! as String),
                Variable<String>(c),
              ],
            ).getSingle();
            expect(clock.read<String>('hlc'), row['hlc'], reason: '$t.$c');
            expect(clock.read<String?>('prev_hlc'), isNull);
          }
        }
      }
      expect(
          await db.trackedColumns('habits'),
          containsAll([
            'description',
            'reminder_time',
            'position',
            'stack_after_habit_id',
          ]));
      for (final row in await rows(db, 'tasks')) {
        final tracked = await db.trackedColumns('tasks');
        expect(tracked, contains('milestone_id'));
        final n = (await db.customSelect(
          "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = "
          "'tasks' AND row_id = ?",
          variables: [Variable<String>(row['id']! as String)],
        ).getSingle())
            .read<int>('n');
        expect(n, tracked.length, reason: 'task ${row['id']}');
      }
    });

    test(
        'all forty-seven synced tables have all four triggers; the new '
        'tables are indexed', () async {
      final db = await upgraded();
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
      expect(installer.expectedNames(), hasLength(284));
      for (final t in [...newTables, 'habits', 'habit_completions']) {
        for (final k in ['ai', 'au', 'bu', 'bd']) {
          expect(await installer.installedNames(), contains('tf_sync_${t}_$k'));
        }
      }
      final names = {
        for (final r in await db
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get())
          r.read<String>('name'),
      };
      expect(
        names,
        containsAll(<String>[
          'idx_tasks_milestone_id',
          'idx_habit_challenges_habit_id',
          'idx_routine_logs_item_id',
          'idx_key_results_goal_id',
          'idx_goal_links_goal_id',
          'idx_milestones_project_id',
          'idx_mood_logs_deleted_at',
          'idx_weekly_reviews_hlc',
          'uq_mood_logs_date',
          'uq_goal_links_target',
          'idx_goals_quarter',
        ]),
      );
    });

    test('writes to the new columns and tables are captured and guarded',
        () async {
      final db = await upgraded();
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1800000000000,
        last: await db.maxHlc(),
      );
      final s1 = sync.stamp();
      await db.customStatement(
        "UPDATE habits SET stack_after_habit_id = NULL, description = 'd', "
        "hlc = ?, updated_at = ?, last_device_id = ? WHERE id = 'h1'",
        [s1.hlcSql, s1.updatedAt, s1.deviceSql],
      );
      final clock = await db
          .customSelect(
            "SELECT hlc, prev_hlc FROM sync_field_clock WHERE entity_table = "
            "'habits' AND row_id = 'h1' AND column_name = 'description'",
          )
          .getSingle();
      expect(clock.read<String>('hlc'), s1.hlcSql);
      expect(clock.read<String?>('prev_hlc'), isNotNull);
      await expectLater(
        db.customStatement("UPDATE habits SET name = 'x' WHERE id = 'h1'"),
        throwsA(anything),
        reason: 'the stamp guard now covers habits',
      );
      await expectLater(
        db.customStatement("DELETE FROM habit_skips WHERE id = 'hs1'"),
        throwsA(anything),
        reason: 'no hard delete outside garbage collection',
      );

      final s2 = sync.stamp();
      await db.customStatement(
        'INSERT INTO mood_logs (id, date, level, hlc, updated_at, '
        "last_device_id) VALUES ('m1', '2026-11-02', 4, ?, ?, ?)",
        [s2.hlcSql, s2.updatedAt, s2.deviceSql],
      );
      final s3 = sync.stamp();
      await db.customStatement(
        "UPDATE tasks SET milestone_id = NULL, title = 'T', hlc = ?, "
        "updated_at = ?, last_device_id = ? WHERE id = 't1'",
        [s3.hlcSql, s3.updatedAt, s3.deviceSql],
      );
      expect(
        (await db
                .customSelect(
                  "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = "
                  "'mood_logs' AND row_id = 'm1'",
                )
                .getSingle())
            .read<int>('n'),
        (await db.trackedColumns('mood_logs')).length,
      );
      expect(
        (await db
                .customSelect(
                  "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = "
                  "'mood_logs' AND row_id = 'm1'",
                )
                .getSingle())
            .read<int>('n'),
        1,
      );
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('a fresh install and an install upgraded from v5 are identical',
        () async {
      final db = await upgraded();
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();
      expect(await _shape(db), await _shape(fresh));

      Future<Map<String, String?>> indexes(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
                  "AND (tbl_name IN (${[
                    for (final t in newTables) "'$t'",
                  ].join(', ')}) OR name = 'idx_tasks_milestone_id')",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      expect(await indexes(db), await indexes(fresh));
      expect(await indexes(db), isNotEmpty);
    });

    test('a v1 database walks every step', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      expect(await db.foreignKeyViolations(), isEmpty);
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
    });

    test('a v3 database with habit rows is queued once, not twice', () async {
      final schema = await verifier.schemaAt(3);
      final oldDb = v3.DatabaseAtV3(schema.newConnection());
      await oldDb.customStatement(
        "INSERT INTO habits (id, name, schedule_days, start_date, hlc, "
        "updated_at, last_device_id) VALUES ('h1', 'Read', '1234567', "
        "'2026-01-01', 'a', 1, 'd')",
      );
      await oldDb.customStatement(
        "INSERT INTO habit_completions (id, habit_id, date, recorded_at, hlc, "
        "updated_at, last_device_id) VALUES ('c1', 'h1', '2026-01-02', 1, 'b', "
        "1, 'd')",
      );
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      for (final (t, id) in [('habits', 'h1'), ('habit_completions', 'c1')]) {
        expect(
          (await db.customSelect(
            'SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = ? '
            'AND row_id = ?',
            variables: [Variable<String>(t), Variable<String>(id)],
          ).getSingle())
              .read<int>('n'),
          1,
          reason: t,
        );
        expect(
          (await db.customSelect(
            'SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = ? '
            'AND row_id = ?',
            variables: [Variable<String>(t), Variable<String>(id)],
          ).getSingle())
              .read<int>('n'),
          (await db.trackedColumns(t)).length,
          reason: t,
        );
      }
    });
  });

  group('v6 upgrade is atomic', () {
    for (final entry in openers.entries) {
      final open = entry.value;
      test(
          'a failure after the new columns and the first new tables rolls '
          'everything back and a retry succeeds (${entry.key})', () async {
        final dir = Directory.systemTemp.createTempSync('tf_migration_v6_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final file = File('${dir.path}/db.sqlite');

        final old = v5.DatabaseAtV5(NativeDatabase(file));
        await old.customSelect('SELECT 1').get();
        for (final stmt in [
          "INSERT INTO tasks (id, task_number, title, status, priority, hlc, "
              "updated_at, last_device_id) VALUES ('t1', 'A-1', 'T', "
              "'${TaskStatus.values.first.dbValue}', "
              "'${Priority.values.first.dbValue}', 'h1', 1, 'd')",
          "INSERT INTO habits (id, name, schedule_days, start_date, hlc, "
              "updated_at, last_device_id) VALUES ('hb1', 'Read', '1234567', "
              "'2026-01-01', 'h2', 1, 'd')",
          "INSERT INTO habit_completions (id, habit_id, date, recorded_at, hlc, "
              "updated_at, last_device_id) VALUES ('c1', 'hb1', '2026-01-02', "
              "1, 'h3', 1, 'd')",
          // Sabotage: a table the v6 step creates AFTER it added the habits
          // columns, created milestones and added the tasks column.
          'CREATE TABLE goals (sabotage INTEGER)',
        ]) {
          await old.customStatement(stmt);
        }
        await old.close();

        List<String> state() {
          final raw = sqlite3.open(file.path);
          try {
            return [
              'v=${raw.select('PRAGMA user_version').first.values.first}',
              for (final r in raw.select('PRAGMA table_xinfo(tasks)'))
                'tasks.${r['name']}',
              for (final r in raw.select('PRAGMA table_xinfo(habits)'))
                'habits.${r['name']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'table' "
                "AND name IN ('habit_challenges', 'milestones', 'goals', "
                "'key_results', 'mood_logs', 'weekly_reviews') ORDER BY name",
              ))
                'table:${r['name']}',
              for (final r in raw.select(
                'SELECT COUNT(*) AS n FROM sync_field_clock',
              ))
                'clocks:${r['n']}',
              for (final r in raw.select(
                'SELECT COUNT(*) AS n FROM sync_outbox',
              ))
                'outbox:${r['n']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'index' "
                "AND name LIKE 'idx\\_tasks\\_milestone%' ESCAPE '\\'",
              ))
                'index:${r['name']}',
              for (final r in raw.select(
                "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                "AND name LIKE 'tf\\_sync\\_%' ESCAPE '\\'",
              ))
                'trigger:${r['name']}',
            ];
          } finally {
            raw.dispose();
          }
        }

        final before = state();
        expect(before.first, 'v=5');
        expect(before, isNot(contains('tasks.milestone_id')));
        expect(before, isNot(contains('habits.stack_after_habit_id')));
        expect(before, contains('table:goals'));
        expect(before, isNot(contains('table:milestones')));
        expect(before, contains('clocks:0'));

        final failing = TaskFlowDatabase(open(file));
        await expectLater(
          failing.customSelect('SELECT 1').get(),
          throwsA(anything),
        );
        await failing.close();
        expect(state(), before,
            reason: 'columns, tables, indexes, clocks, queue, version and '
                'triggers all rolled back');

        final fix = sqlite3.open(file.path);
        fix.execute('DROP TABLE goals');
        fix.dispose();

        final retry = TaskFlowDatabase(open(file));
        addTearDown(retry.close);
        await retry.customSelect('SELECT 1').get();
        final after = state();
        expect(after.first, 'v=10');
        expect(after, contains('tasks.milestone_id'));
        expect(
          after,
          containsAll(<String>[
            'habits.description',
            'habits.reminder_time',
            'habits.position',
            'habits.stack_after_habit_id',
            'table:goals',
            'table:milestones',
            'table:key_results',
            'table:mood_logs',
            'table:weekly_reviews',
            'table:habit_challenges',
            'index:idx_tasks_milestone_id',
          ]),
        );
        // The task's milestone clock, then every tracked column of the habit
        // (name, colour, icon, schedule_days, start_date, shields, archived,
        // deleted_at and the four new ones) and of the completion.
        final tracked = [
          for (final t in ['habits', 'habit_completions'])
            (await retry.trackedColumns(t)).length,
        ];
        expect(after, contains('clocks:${3 + tracked[0] + tracked[1]}'));
        expect(after, contains('outbox:2'));
        expect(after.where((s) => s.startsWith('trigger:')), hasLength(284));
        expect(await retry.foreignKeyViolations(), isEmpty);
      });
    }
  });

  group('v6 -> v7 (P5: notes, reading list, templates, search index)', () {
    const newTables = [
      'note_folders',
      'notes',
      'note_versions',
      'note_tags',
      'note_task_links',
      'note_link_index',
      'reading_items',
      'reading_item_tags',
      'templates',
      'template_items',
    ];
    const syncedNew = [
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

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r
              in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
            Map<String, Object?>.of(r.data),
        ];

    // A populated v6 database: a device, two tasks, a tag and a membership,
    // a habit, and the sync bookkeeping v6 would hold (clocks, queue).
    Future<void> seedV6(DatabaseConnectionUser oldDb) async {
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
        await oldDb.customInsert(
          'INSERT INTO sync_field_clock (entity_table, row_id, column_name, '
          'hlc, prev_hlc) VALUES (?, ?, ?, ?, NULL)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
            const Variable<String>('name'),
            Variable<String>(stamp.hlcSql),
          ],
        );
        await oldDb.customInsert(
          'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
          ],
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
      for (final n in [1, 2]) {
        await put('tasks', {
          'id': 't$n',
          'task_number': 'A-$n',
          'title': 'Task $n',
          'status': TaskStatus.values.first.dbValue,
          'priority': Priority.values.first.dbValue,
          if (n == 2) 'deleted_at': 1700000000001,
        });
      }
      await put('tags', {'id': 'g1', 'name': 'idea'});
      await put('task_tags', {'id': 'tt1', 'task_id': 't1', 'tag_id': 'g1'});
      await put('habits', {
        'id': 'h1',
        'name': 'Read',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
      });
    }

    Future<TaskFlowDatabase> upgraded() async {
      final schema = await verifier.schemaAt(6);
      final oldDb = v6.DatabaseAtV6(schema.newConnection());
      await seedV6(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      return db;
    }

    test('keeps every row and every clock, adds nothing to the queue, FK clean',
        () async {
      final schema = await verifier.schemaAt(6);
      final oldDb = v6.DatabaseAtV6(schema.newConnection());
      await seedV6(oldDb);
      final tables = [
        'device',
        'tasks',
        'tags',
        'task_tags',
        'habits',
        'sync_field_clock',
        'sync_outbox',
      ];
      final before = {for (final t in tables) t: await rows(oldDb, t)};
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 7);

      for (final t in tables) {
        expect(await rows(db, t), before[t], reason: '$t is untouched');
      }
      for (final t in newTables) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      expect(await db.foreignKeyViolations(), isEmpty);
      expect(await db.foreignKeysEnabled(), isTrue);
    });

    test('creates the FTS5 search index, empty, and it works', () async {
      final db = await upgraded();
      final fts = await db
          .customSelect(
            "SELECT sql FROM sqlite_master WHERE name = 'notes_fts'",
          )
          .getSingle();
      expect(fts.read<String>('sql').toLowerCase(), contains('fts5'));
      expect(await rows(db, 'notes_fts'), isEmpty);
      await db.customStatement(
        "INSERT INTO notes_fts (title, body, note_id, hlc) "
        "VALUES ('Alpha', 'hello world', 'n1', 'h')",
      );
      final hit = await db
          .customSelect("SELECT note_id FROM notes_fts WHERE notes_fts MATCH "
              "'\"ello wor\"'")
          .get();
      expect(hit.map((r) => r.read<String>('note_id')), ['n1']);
    });

    test('every synced new table has all four triggers and the new indexes',
        () async {
      final db = await upgraded();
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
      for (final t in syncedNew) {
        for (final k in ['ai', 'au', 'bu', 'bd']) {
          expect(await installer.installedNames(), contains('tf_sync_${t}_$k'));
        }
      }
      for (final t in ['note_link_index', 'notes_fts']) {
        expect(
          (await installer.installedNames()).where((n) => n.contains(t)),
          isEmpty,
          reason: '$t is local-only: no capture triggers',
        );
      }
      for (final name in [
        'uq_note_tags_pair',
        'uq_note_task_links_pair',
        'uq_reading_item_tags_pair',
        'uq_templates_builtin_key',
        'idx_notes_folder_id',
        'idx_note_folders_parent_id',
        'idx_note_versions_note_saved',
        'idx_note_link_index_target',
        'idx_reading_items_status',
        'idx_templates_kind',
        'idx_notes_deleted_at',
        'idx_notes_hlc',
        'idx_note_tags_note_id',
        'idx_note_task_links_task_id',
      ]) {
        final row = await db.customSelect(
          "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).get();
        expect(row, isNotEmpty, reason: name);
      }
    });

    test('writes to the new tables are captured; derived tables are not',
        () async {
      final db = await upgraded();
      final f = Fixture(db);
      final note = await f.insert('notes', {'created_at': 1, 'title': 'n'});
      final clocks = await db.customSelect(
        'SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = ? '
        'AND row_id = ?',
        variables: [const Variable<String>('notes'), Variable<String>(note)],
      ).getSingle();
      expect(clocks.read<int>('n'), (await db.trackedColumns('notes')).length);
      final queued = await db.customSelect(
        'SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = ? '
        'AND row_id = ?',
        variables: [const Variable<String>('notes'), Variable<String>(note)],
      ).getSingle();
      expect(queued.read<int>('n'), 1);
      await db.customStatement(
        "INSERT INTO note_link_index VALUES ('a', 'task', 'b')",
      );
      expect(
        (await db
                .customSelect(
                  "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table IN "
                  "('note_link_index', 'notes_fts')",
                )
                .getSingle())
            .read<int>('n'),
        0,
      );
      // The unstamped-write guard covers the new tables too.
      await expectLater(
        db.customStatement("UPDATE notes SET title = 'sneaky' WHERE id = ?", [
          note,
        ]),
        throwsA(anything),
      );
    });

    test('a fresh install and an install upgraded from v6 are identical',
        () async {
      final db = await upgraded();
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();
      expect(await _shape(db), await _shape(fresh));

      Future<Map<String, String?>> indexes(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
                  "AND (tbl_name IN (${[
                    for (final t in newTables) "'$t'",
                  ].join(', ')}))",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      expect(await indexes(db), await indexes(fresh));
      expect(await indexes(db), isNotEmpty);
    });

    test('a v1 database walks every step to v7', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      expect(await db.foreignKeyViolations(), isEmpty);
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
    });
  });

  group('v7 upgrade is atomic', () {
    // Two sabotages: one that fails the table creation half-way, and one that
    // fails only after every table and index exist, at the FTS5 statement.
    final sabotages = <String, String>{
      'a table clash after the first new tables':
          'CREATE TABLE templates (sabotage INTEGER)',
      'a clash with an FTS5 shadow table (after the tables and indexes)':
          'CREATE TABLE notes_fts_data (sabotage INTEGER)',
    };
    for (final sabotage in sabotages.entries) {
      for (final entry in openers.entries) {
        final open = entry.value;
        test(
            '${sabotage.key} rolls everything back and a retry succeeds '
            '(${entry.key})', () async {
          final dir = Directory.systemTemp.createTempSync('tf_migration_v7_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/db.sqlite');

          final old = v6.DatabaseAtV6(NativeDatabase(file));
          await old.customSelect('SELECT 1').get();
          for (final stmt in [
            "INSERT INTO tasks (id, task_number, title, status, priority, "
                "hlc, updated_at, last_device_id) VALUES ('t1', 'A-1', 'T', "
                "'${TaskStatus.values.first.dbValue}', "
                "'${Priority.values.first.dbValue}', 'h1', 1, 'd')",
            sabotage.value,
          ]) {
            await old.customStatement(stmt);
          }
          await old.close();

          List<String> state() {
            final raw = sqlite3.open(file.path);
            try {
              return [
                'v=${raw.select('PRAGMA user_version').first.values.first}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'table' "
                  "AND name IN ('note_folders', 'notes', 'note_versions', "
                  "'note_tags', 'note_task_links', 'note_link_index', "
                  "'reading_items', 'reading_item_tags', 'templates', "
                  "'template_items', 'notes_fts', 'notes_fts_data') "
                  'ORDER BY name',
                ))
                  'table:${r['name']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND (name LIKE 'idx\\_notes\\_%' ESCAPE '\\' "
                  "OR name LIKE 'uq\\_note\\_%' ESCAPE '\\' "
                  "OR name LIKE 'idx\\_templates\\_%' ESCAPE '\\') "
                  'ORDER BY name',
                ))
                  'index:${r['name']}',
                for (final r in raw.select(
                  'SELECT COUNT(*) AS n FROM sync_field_clock',
                ))
                  'clocks:${r['n']}',
                for (final r in raw.select(
                  'SELECT COUNT(*) AS n FROM sync_outbox',
                ))
                  'outbox:${r['n']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                  "AND name LIKE 'tf\\_sync\\_%' ESCAPE '\\'",
                ))
                  'trigger:${r['name']}',
              ];
            } finally {
              raw.dispose();
            }
          }

          final before = state();
          expect(before.first, 'v=6');
          expect(before, isNot(contains('table:notes')));
          expect(before.where((s) => s.startsWith('index:')), isEmpty);

          final failing = TaskFlowDatabase(open(file));
          await expectLater(
            failing.customSelect('SELECT 1').get(),
            throwsA(anything),
          );
          await failing.close();
          expect(state(), before,
              reason: 'tables, indexes, FTS index, version and triggers all '
                  'rolled back');

          final fix = sqlite3.open(file.path);
          fix.execute(sabotage.value.contains('templates')
              ? 'DROP TABLE templates'
              : 'DROP TABLE notes_fts_data');
          fix.dispose();

          final retry = TaskFlowDatabase(open(file));
          addTearDown(retry.close);
          await retry.customSelect('SELECT 1').get();
          final after = state();
          expect(after.first, 'v=10');
          expect(
            after,
            containsAll(<String>[
              'table:note_folders',
              'table:notes',
              'table:note_versions',
              'table:note_tags',
              'table:note_task_links',
              'table:note_link_index',
              'table:reading_items',
              'table:reading_item_tags',
              'table:templates',
              'table:template_items',
              'table:notes_fts',
              'index:uq_note_tags_pair',
              'index:idx_notes_folder_id',
            ]),
          );
          expect(after.where((s) => s.startsWith('trigger:')), hasLength(284));
          expect(await retry.foreignKeyViolations(), isEmpty);
        });
      }
    }
  });

  group('v7 -> v8 (P6: the ledger syncs, savings, debts, budgets, receipts)',
      () {
    const rebuilt = [
      'accounts',
      'finance_categories',
      'transactions',
      'transfers'
    ];
    const newTables = [
      'savings_goals',
      'savings_contributions',
      'debts',
      'debt_repayments',
      'budgets',
      'files',
      'transaction_receipts',
    ];

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r
              in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
            Map<String, Object?>.of(r.data),
        ];

    // A populated v7 database: two accounts (one archived and tombstoned),
    // two categories, transactions in every lifecycle state (a correction
    // chain, a void, a reversal), two transfers (one with a fee), plus tasks
    // that already sync, with their clocks and queue.
    Future<void> seedV7(DatabaseConnectionUser oldDb) async {
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1700000000000,
      );
      Future<void> put(String table, Map<String, Object?> values,
          {bool clocks = false}) async {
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
        if (clocks) {
          await oldDb.customInsert(
            'INSERT INTO sync_field_clock (entity_table, row_id, column_name, '
            'hlc, prev_hlc) VALUES (?, ?, ?, ?, NULL)',
            variables: [
              Variable<String>(table),
              Variable<String>(values['id']! as String),
              const Variable<String>('title'),
              Variable<String>(stamp.hlcSql),
            ],
          );
          await oldDb.customInsert(
            'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
            variables: [
              Variable<String>(table),
              Variable<String>(values['id']! as String),
            ],
          );
        }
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
      await put(
          'tasks',
          {
            'id': 't1',
            'task_number': 'A-1',
            'title': 'Task',
            'status': TaskStatus.values.first.dbValue,
            'priority': Priority.values.first.dbValue,
          },
          clocks: true);
      await put('accounts', {
        'id': 'acc1',
        'name': 'Cash',
        'kind': 'cash',
        'currency': 'PKR',
        'opening_balance_minor': 100000,
        'archived': 0,
        'position': 0,
      });
      await put('accounts', {
        'id': 'acc2',
        'name': 'Bank',
        'kind': 'bank',
        'currency': 'PKR',
        'opening_balance_minor': -2500,
        'archived': 1,
        'position': 3,
        'deleted_at': 1700000000009,
      });
      await put('finance_categories', {
        'id': 'cat1',
        'name': 'Food',
        'kind': 'expense',
        'colour': '#ff0000',
      });
      await put('finance_categories',
          {'id': 'cat2', 'name': 'Pay', 'kind': 'income', 'icon': 'cash'});
      Map<String, Object?> tx(String id, Map<String, Object?> over) => {
            'id': id,
            'account_id': 'acc1',
            'category_id': 'cat1',
            'entry_type': 'expense',
            'amount_minor': 1250,
            'currency': 'PKR',
            'date': '2026-03-04',
            'description': 'row $id',
            ...over,
          };
      await put('transactions', tx('tx1', {'superseded_by_id': 'tx2'}));
      await put('transactions',
          tx('tx2', {'supersedes_id': 'tx1', 'amount_minor': 1500}));
      await put('transactions',
          tx('tx3', {'voided_at': 1700000000100, 'void_reason': 'dup'}));
      await put(
          'transactions',
          tx('tx4', {
            'entry_type': 'income',
            'category_id': 'cat2',
            'reverses_id': 'tx2',
          }));
      await put('transfers', {
        'id': 'tr1',
        'from_account_id': 'acc1',
        'to_account_id': 'acc2',
        'amount_minor': 5000,
        'currency': 'PKR',
        'fee_minor': 25,
        'fee_account_id': 'acc1',
        'date': '2026-03-05',
        'description': 'move',
      });
      await put('transfers', {
        'id': 'tr2',
        'from_account_id': 'acc2',
        'to_account_id': 'acc1',
        'amount_minor': 100,
        'currency': 'PKR',
        'date': '2026-03-06',
        'voided_at': 1700000000200,
      });
    }

    Future<TaskFlowDatabase> upgraded() async {
      final schema = await verifier.schemaAt(7);
      final oldDb = v7.DatabaseAtV7(schema.newConnection());
      await seedV7(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      return db;
    }

    test('keeps every finance row byte for byte; new columns take defaults',
        () async {
      final schema = await verifier.schemaAt(7);
      final oldDb = v7.DatabaseAtV7(schema.newConnection());
      await seedV7(oldDb);
      final before = {for (final t in rebuilt) t: await rows(oldDb, t)};
      expect(before['transactions'], hasLength(4));
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);

      for (final t in rebuilt) {
        final after = await rows(db, t);
        expect(after, hasLength(before[t]!.length), reason: t);
        for (var i = 0; i < after.length; i++) {
          for (final column in before[t]![i].keys) {
            expect(after[i][column], before[t]![i][column],
                reason: '$t row $i $column');
          }
        }
      }
      for (final r in await rows(db, 'accounts')) {
        expect(r['icon'], isNull);
        expect(r['colour'], isNull);
      }
      for (final r in await rows(db, 'finance_categories')) {
        expect(r['position'], 0);
      }
      for (final t in newTables) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      expect(await db.foreignKeyViolations(), isEmpty);
      // No scaffolding is left behind.
      final leftovers = await db
          .customSelect("SELECT name FROM sqlite_master "
              "WHERE name LIKE '%\\_pre\\_v8' ESCAPE '\\'")
          .get();
      expect(leftovers, isEmpty);
    });

    test('the rebuilt tables have the final shape: checks, no money keys',
        () async {
      final db = await upgraded();
      for (final t in ['transactions', 'transfers']) {
        final sql = (await db
                .customSelect(
                  "SELECT sql FROM sqlite_master WHERE type = 'table' AND name = '$t'",
                )
                .getSingle())
            .read<String>('sql');
        expect(sql, contains('CHECK (amount_minor > 0)'), reason: t);
        expect(sql, isNot(contains('REFERENCES')), reason: t);
        expect(
            await db.customSelect('PRAGMA foreign_key_list($t)').get(), isEmpty,
            reason: t);
      }
      final accounts = (await db
              .customSelect(
                "SELECT sql FROM sqlite_master WHERE name = 'accounts'",
              )
              .getSingle())
          .read<String>('sql');
      expect(accounts, contains("CHECK (kind IN ('cash'"));
      // An impossible row is now refused.
      await expectLater(
        db.customStatement(
          'INSERT INTO transactions (id, hlc, updated_at, last_device_id, '
          "account_id, entry_type, amount_minor, currency, date) VALUES "
          "('bad', 'h', 1, 'd', 'acc1', 'expense', 0, 'PKR', '2026-01-01')",
        ),
        throwsA(anything),
      );
    });

    test(
        'every pre-existing finance row gets clocks and one outbox entry, '
        'unstamped', () async {
      final db = await upgraded();
      for (final t in rebuilt) {
        final rowsOf = await rows(db, t);
        final columns = await db.trackedColumns(t);
        for (final r in rowsOf) {
          final id = r['id']! as String;
          final clocks = await db.customSelect(
            'SELECT column_name, hlc, prev_hlc FROM sync_field_clock '
            'WHERE entity_table = ? AND row_id = ?',
            variables: [Variable<String>(t), Variable<String>(id)],
          ).get();
          expect({
            for (final c in clocks) c.read<String>('column_name')
          }, columns.toSet(), reason: '$t $id');
          for (final c in clocks) {
            expect(c.read<String>('hlc'), r['hlc'], reason: '$t $id');
            expect(c.read<String?>('prev_hlc'), isNull);
          }
          final queued = await db.customSelect(
            'SELECT COUNT(*) AS n FROM sync_outbox '
            'WHERE entity_table = ? AND row_id = ?',
            variables: [Variable<String>(t), Variable<String>(id)],
          ).getSingle();
          expect(queued.read<int>('n'), 1, reason: '$t $id');
        }
      }
      // The task that already synced is untouched: one clock, one queue row.
      final task = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = 'tasks'",
          )
          .getSingle();
      expect(task.read<int>('n'), 1);
    });

    test(
        'all forty-seven synced tables have all four triggers; the guards '
        'and new indexes exist', () async {
      final db = await upgraded();
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
      expect(installer.expectedNames(), hasLength(284));
      for (final t in [...newTables, ...rebuilt]) {
        for (final k in ['ai', 'au', 'bu', 'bd']) {
          expect(await installer.installedNames(), contains('tf_sync_${t}_$k'));
        }
      }
      final guards = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'trigger' "
              "AND name LIKE 'tf\\_ledger\\_%' ESCAPE '\\'")
          .get();
      expect(guards, hasLength(12));
      for (final name in [
        'uq_budgets_category_month',
        'uq_transaction_receipts_pair',
        'uq_files_sha256',
        'idx_transactions_account_date',
        'idx_transactions_account_id',
        'idx_transactions_reverses_id',
        'idx_transfers_fee_account_id',
        'idx_savings_contributions_goal_id',
        'idx_debt_repayments_debt_id',
        'idx_accounts_deleted_at',
        'idx_finance_categories_hlc',
      ]) {
        final r = await db.customSelect(
          "SELECT 1 FROM sqlite_master WHERE type = 'index' AND name = ?",
          variables: [Variable<String>(name)],
        ).get();
        expect(r, hasLength(1), reason: name);
      }
    });

    test('writes to the ledger are captured and guarded after the upgrade',
        () async {
      final db = await upgraded();
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1800000000000,
        last: await db.maxHlc(),
      );
      final stamp = sync.stamp();
      await db.customStatement(
        'INSERT INTO transactions (id, hlc, updated_at, last_device_id, '
        'account_id, entry_type, amount_minor, currency, date) VALUES '
        "('new1', ?, ?, ?, 'acc1', 'expense', 700, 'PKR', '2026-04-01')",
        [stamp.hlcSql, stamp.updatedAt, stamp.deviceSql],
      );
      final queued = await db
          .customSelect(
            "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = "
            "'transactions' AND row_id = 'new1'",
          )
          .getSingle();
      expect(queued.read<int>('n'), 1);
      final next = sync.stamp();
      await expectLater(
        db.customStatement(
          'UPDATE transactions SET amount_minor = 1, hlc = ? '
          "WHERE id = 'new1'",
          [next.hlcSql],
        ),
        throwsA(anything),
        reason: 'a money column is immutable after an upgrade too',
      );
      await expectLater(
        db.customStatement(
          "UPDATE transactions SET description = 'x' WHERE id = 'tx1'",
        ),
        throwsA(anything),
        reason: 'the stamp guard is on after an upgrade too',
      );
    });

    test('a fresh install and an install upgraded from v7 are identical',
        () async {
      final db = await upgraded();
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();
      // The schema dump of v7 cannot declare the FTS5 table (a real v7
      // database has it, made by the v7 step); add it so the two compare.
      await db.createNoteSearchIndex();
      final a = await _shape(db) as Map<String, Object>;
      final b = await _shape(fresh) as Map<String, Object>;
      expect(a.keys.toSet(), b.keys.toSet());
      for (final key in a.keys) {
        expect(a[key], b[key], reason: key);
      }

      Future<Map<String, String?>> indexes(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
                  "AND sql IS NOT NULL AND tbl_name IN (${[
                    for (final t in [...rebuilt, ...newTables]) "'$t'",
                  ].join(', ')})",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      // (The v7 dump holds no raw-SQL indexes of earlier steps, so only the
      // tables this step creates or rebuilds are comparable.)
      expect(await indexes(db), await indexes(fresh));
      expect((await indexes(db)).length, greaterThan(40));

      Future<Map<String, String?>> triggers(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'trigger'",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      expect(await triggers(db), await triggers(fresh));
    });

    test('a v1 database walks every step to v8', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      expect(await db.foreignKeyViolations(), isEmpty);
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
    });

    test('a row that breaks a new CHECK aborts the step and loses nothing',
        () async {
      final dir = Directory.systemTemp.createTempSync('tf_migration_v8c_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/db.sqlite');
      final old = v7.DatabaseAtV7(NativeDatabase(file));
      await old.customSelect('SELECT 1').get();
      await old.customStatement(
        'INSERT INTO transactions (id, hlc, updated_at, last_device_id, '
        "account_id, entry_type, amount_minor, currency, date) VALUES "
        "('zero', 'h1', 1, 'd', 'a', 'expense', 0, 'PKR', '2026-01-01')",
      );
      await old.close();

      final failing = TaskFlowDatabase(NativeDatabase(file));
      await expectLater(
          failing.customSelect('SELECT 1').get(), throwsA(anything));
      await failing.close();

      final raw = sqlite3.open(file.path);
      try {
        expect(raw.select('PRAGMA user_version').first.values.first, 7);
        expect(raw.select('SELECT id FROM transactions').single['id'], 'zero');
        expect(
            raw.select("SELECT name FROM sqlite_master WHERE name LIKE "
                "'%pre_v8'"),
            isEmpty);
      } finally {
        raw.dispose();
      }
    });
  });

  group('v8 upgrade is atomic', () {
    // Sabotages that fail the step at different depths. The second one fails
    // only after `transactions` and `transfers` have been rebuilt, so the
    // rollback has real work to undo; the first fails when the new tables are
    // created, after all four rebuilds.
    final sabotages = <String, String>{
      'a clash with the first new table (after all four rebuilds)':
          'CREATE TABLE savings_goals (sabotage INTEGER)',
      'a clash with the aside name of the third rebuilt table':
          'CREATE TABLE accounts_pre_v8 (sabotage INTEGER)',
    };
    for (final sabotage in sabotages.entries) {
      for (final entry in openers.entries) {
        final open = entry.value;
        test(
            '${sabotage.key} rolls everything back and a retry succeeds '
            '(${entry.key})', () async {
          final dir = Directory.systemTemp.createTempSync('tf_migration_v8_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/db.sqlite');

          final old = v7.DatabaseAtV7(NativeDatabase(file));
          await old.customSelect('SELECT 1').get();
          for (final stmt in [
            "INSERT INTO accounts (id, hlc, updated_at, last_device_id, name, "
                "kind, currency, opening_balance_minor) VALUES ('acc1', 'h1', "
                "1, 'd', 'Cash', 'cash', 'PKR', 500)",
            "INSERT INTO transactions (id, hlc, updated_at, last_device_id, "
                "account_id, entry_type, amount_minor, currency, date) VALUES "
                "('tx1', 'h2', 1, 'd', 'acc1', 'expense', 100, 'PKR', "
                "'2026-01-01')",
            sabotage.value,
          ]) {
            await old.customStatement(stmt);
          }
          await old.close();

          List<String> state() {
            final raw = sqlite3.open(file.path);
            try {
              return [
                'v=${raw.select('PRAGMA user_version').first.values.first}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'table' "
                  "AND name IN ('accounts', 'accounts_pre_v8', "
                  "'transactions', 'transactions_pre_v8', 'transfers', "
                  "'transfers_pre_v8', 'finance_categories', "
                  "'savings_goals', 'savings_contributions', 'debts', "
                  "'debt_repayments', 'budgets', 'files', "
                  "'transaction_receipts') ORDER BY name",
                ))
                  'table:${r['name']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND (name LIKE 'uq\\_budgets%' ESCAPE '\\' "
                  "OR name LIKE 'uq\\_files%' ESCAPE '\\' "
                  "OR name LIKE 'idx\\_transactions\\_%' ESCAPE '\\' "
                  "OR name LIKE 'idx\\_accounts\\_%' ESCAPE '\\') "
                  'ORDER BY name',
                ))
                  'index:${r['name']}',
                for (final r in raw.select(
                  'SELECT id, amount_minor FROM transactions',
                ))
                  'tx:${r['id']}=${r['amount_minor']}',
                for (final r in raw.select(
                  'SELECT COUNT(*) AS n FROM sync_field_clock',
                ))
                  'clocks:${r['n']}',
                for (final r in raw.select(
                  'SELECT COUNT(*) AS n FROM sync_outbox',
                ))
                  'outbox:${r['n']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                  "AND (name LIKE 'tf\\_sync\\_%' ESCAPE '\\' "
                  "OR name LIKE 'tf\\_ledger\\_%' ESCAPE '\\')",
                ))
                  'trigger:${r['name']}',
              ];
            } finally {
              raw.dispose();
            }
          }

          final before = state();
          expect(before.first, 'v=7');
          expect(before, contains('tx:tx1=100'));
          expect(before, isNot(contains('table:budgets')));

          final failing = TaskFlowDatabase(open(file));
          await expectLater(
            failing.customSelect('SELECT 1').get(),
            throwsA(anything),
          );
          await failing.close();
          expect(state(), before,
              reason: 'rebuilt tables, new tables, indexes, rows, clocks, '
                  'version and triggers all rolled back');

          final fix = sqlite3.open(file.path);
          fix.execute(sabotage.value.contains('savings_goals')
              ? 'DROP TABLE savings_goals'
              : 'DROP TABLE accounts_pre_v8');
          fix.dispose();

          final retry = TaskFlowDatabase(open(file));
          addTearDown(retry.close);
          await retry.customSelect('SELECT 1').get();
          final after = state();
          expect(after.first, 'v=10');
          expect(
            after,
            containsAll(<String>[
              'table:accounts',
              'table:transactions',
              'table:transfers',
              'table:finance_categories',
              'table:savings_goals',
              'table:savings_contributions',
              'table:debts',
              'table:debt_repayments',
              'table:budgets',
              'table:files',
              'table:transaction_receipts',
              'index:uq_budgets_category_month',
              'tx:tx1=100',
            ]),
          );
          expect(after, isNot(contains('table:transactions_pre_v8')));
          expect(after, isNot(contains('table:accounts_pre_v8')));
          expect(after.where((s) => s.startsWith('trigger:')), hasLength(296));
          expect(await retry.foreignKeyViolations(), isEmpty);
          // The account and its transaction were backfilled into the queue.
          expect(after, contains('outbox:2'));
        });
      }
    }
  });
  group(
      'v8 -> v9 (P7: custom fields, whiteboard, RPG record, automation, '
      'student mode)', () {
    const newTables = [
      'custom_field_defs',
      'custom_field_values',
      'assignees',
      'task_votes',
      'task_relations',
      'sprints',
      'sprint_tasks',
      'whiteboards',
      'whiteboard_elements',
      'xp_events',
      'badges',
      'rpg_cards',
      'rpg_profiles',
      'rpg_programs',
      'rpg_program_days',
      'automation_rules',
      'automation_logs',
      'scheduled_triggers',
      'activity_log',
      'subjects',
      'assignments',
      'exams',
      'study_logs',
      'dashboard_widgets',
    ];

    Future<List<Map<String, Object?>>> rows(
      DatabaseConnectionUser db,
      String table,
    ) async =>
        [
          for (final r
              in await db.customSelect('SELECT * FROM $table ORDER BY 1').get())
            Map<String, Object?>.of(r.data),
        ];

    // A populated v8 database: three tasks that already sync (with their
    // clocks and queue entries), one tombstoned, plus a finance row, so the
    // step has real rows to leave alone.
    Future<void> seedV8(DatabaseConnectionUser oldDb) async {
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
        await oldDb.customInsert(
          'INSERT INTO sync_field_clock (entity_table, row_id, column_name, '
          'hlc, prev_hlc) VALUES (?, ?, ?, ?, NULL)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
            const Variable<String>('title'),
            Variable<String>(stamp.hlcSql),
          ],
        );
        await oldDb.customInsert(
          'INSERT INTO sync_outbox (entity_table, row_id) VALUES (?, ?)',
          variables: [
            Variable<String>(table),
            Variable<String>(values['id']! as String),
          ],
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
      for (final n in [1, 2, 3]) {
        await put('tasks', {
          'id': 'task$n',
          'task_number': 'AA-$n',
          'title': 'Task $n',
          'status': 'not_started',
          'priority': 'medium',
          'position': n,
          if (n == 3) 'deleted_at': 1700000000999,
        });
      }
    }

    Future<TaskFlowDatabase> upgraded() async {
      final schema = await verifier.schemaAt(8);
      final oldDb = v8.DatabaseAtV8(schema.newConnection());
      await seedV8(oldDb);
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);
      return db;
    }

    test('keeps every task row; the new columns are null; new tables empty',
        () async {
      final schema = await verifier.schemaAt(8);
      final oldDb = v8.DatabaseAtV8(schema.newConnection());
      await seedV8(oldDb);
      final before = await rows(oldDb, 'tasks');
      expect(before, hasLength(3));
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 9);

      final after = await rows(db, 'tasks');
      expect(after, hasLength(3));
      for (var i = 0; i < after.length; i++) {
        for (final c in before[i].keys) {
          expect(after[i][c], before[i][c], reason: 'task $i $c');
        }
        expect(after[i]['assignee_id'], isNull);
        expect(after[i]['story_points'], isNull);
      }
      for (final t in newTables) {
        expect(await rows(db, t), isEmpty, reason: t);
      }
      expect(await db.foreignKeyViolations(), isEmpty);
    });

    test('every task gets a clock for each new column, unqueued', () async {
      final db = await upgraded();
      for (final c in ['assignee_id', 'story_points']) {
        final clocks = await db
            .customSelect(
              "SELECT row_id, hlc FROM sync_field_clock WHERE entity_table = "
              "'tasks' AND column_name = '$c' ORDER BY row_id",
            )
            .get();
        expect(clocks.map((r) => r.read<String>('row_id')),
            ['task1', 'task2', 'task3'],
            reason: c);
        for (final r in clocks) {
          final task = await db
              .customSelect('SELECT hlc FROM tasks WHERE id = ?', variables: [
            Variable<String>(r.read<String>('row_id'))
          ]).getSingle();
          expect(r.read<String>('hlc'), task.read<String>('hlc'),
              reason: 'the clock is the row hlc');
        }
      }
      final outbox = await db
          .customSelect('SELECT COUNT(*) AS n FROM sync_outbox')
          .getSingle();
      expect(outbox.read<int>('n'), 3,
          reason: 'only the seeded entries: nothing was stamped or queued');
    });

    test('a fresh install and an install upgraded from v8 are identical',
        () async {
      final upgradedDb = await upgraded();
      final fresh = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(fresh.close);
      await fresh.customSelect('SELECT 1').get();
      // The dump of v8 cannot declare the FTS5 table (a real v8 database has
      // it, made by the v7 step); add it so the two compare.
      await upgradedDb.createNoteSearchIndex();
      final a = await _shape(upgradedDb) as Map<String, Object>;
      final b = await _shape(fresh) as Map<String, Object>;
      expect(a.keys.toSet(), b.keys.toSet());
      for (final k in b.keys) {
        expect(a[k], b[k], reason: k);
      }
      Future<Map<String, String?>> indexes(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'index' "
                  "AND name NOT LIKE 'sqlite_autoindex%'",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      final ia = await indexes(upgradedDb);
      final ib = await indexes(fresh);
      const v9Indexes = [
        'uq_custom_field_values_pair',
        'uq_task_votes_pair',
        'uq_task_relations_triple',
        'uq_sprint_tasks_pair',
        'uq_badges_key',
        'uq_rpg_cards_key',
        'uq_rpg_program_days_day',
        'idx_tasks_assignee_id',
        'idx_task_votes_voter',
        'idx_custom_field_defs_position',
        'idx_sprints_status',
        'idx_whiteboards_project',
        'idx_whiteboard_elements_z',
        'idx_xp_events_source',
        'idx_xp_events_occurred_on',
        'idx_automation_logs_rule',
        'idx_automation_logs_at',
        'idx_activity_log_day',
        'idx_activity_log_entity',
        'idx_assignments_due',
        'idx_exams_date',
        'idx_study_logs_subject_date',
        'idx_dashboard_widgets_position',
        'idx_xp_events_deleted_at',
        'idx_xp_events_hlc',
        'idx_custom_field_values_task_id',
        'idx_custom_field_values_field_id',
        'idx_task_relations_from_task_id',
        'idx_task_relations_to_task_id',
        'idx_sprint_tasks_sprint_id',
        'idx_sprint_tasks_task_id',
        'idx_whiteboard_elements_whiteboard_id',
        'idx_rpg_program_days_program_id',
        'idx_assignments_subject_id',
        'idx_exams_subject_id',
        'idx_study_logs_subject_id',
      ];
      for (final k in v9Indexes) {
        expect(ib, contains(k), reason: 'fresh has $k');
        expect(ia[k], ib[k], reason: 'index $k differs');
      }
      Future<Map<String, String?>> triggers(TaskFlowDatabase d) async => {
            for (final r in await d
                .customSelect(
                  "SELECT name, sql FROM sqlite_master WHERE type = 'trigger'",
                )
                .get())
              r.read<String>('name'): r.read<String?>('sql'),
          };
      expect(await triggers(upgradedDb), await triggers(fresh));
    });

    test(
        'all seventy-one synced tables have all four triggers; the append-only '
        'guards and the new indexes exist', () async {
      final db = await upgraded();
      final installer = SyncTriggerInstaller(db);
      expect(installer.expectedNames(), hasLength(284));
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
      final guards = {
        for (final r in await db
            .customSelect(
              "SELECT name FROM sqlite_master WHERE type = 'trigger' "
              "AND name LIKE 'tf\\_append\\_%' ESCAPE '\\'",
            )
            .get())
          r.read<String>('name'),
      };
      expect(guards, appendOnlyGuardStatements().keys.toSet());
      expect(guards, hasLength(15));
      expect(guards, contains('tf_append_xp_events_ni'));
      expect(guards, isNot(contains('tf_append_automation_logs_nd')),
          reason: 'old log entries may be cleared');
      final names = {
        for (final r in await db
            .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
            .get())
          r.read<String>('name'),
      };
      expect(
        names,
        containsAll(<String>[
          'uq_custom_field_values_pair',
          'uq_task_votes_pair',
          'uq_task_relations_triple',
          'uq_sprint_tasks_pair',
          'uq_badges_key',
          'uq_rpg_cards_key',
          'uq_rpg_program_days_day',
          'idx_tasks_assignee_id',
          'idx_whiteboard_elements_z',
          'idx_xp_events_source',
          'idx_custom_field_values_task_id',
          'idx_task_relations_from_task_id',
          'idx_task_relations_to_task_id',
          'idx_xp_events_deleted_at',
          'idx_xp_events_hlc',
        ]),
      );
    });

    test('writes after the upgrade are captured and the guards are live',
        () async {
      final db = await upgraded();
      final sync = SyncContext(
        deviceId: DeviceId.generate(),
        wallClock: () => 1800000000000,
        last: await db.maxHlc(),
      );
      final stamp = sync.stamp();
      await db.customInsert(
        'INSERT INTO assignees (id, hlc, updated_at, last_device_id, name, '
        'position) VALUES (?, ?, ?, ?, ?, 0)',
        variables: [
          const Variable<String>('as1'),
          Variable<String>(stamp.hlcSql),
          Variable<int>(stamp.updatedAt),
          Variable<String>(stamp.deviceSql),
          const Variable<String>('Ana'),
        ],
      );
      final queued = await db
          .customSelect(
              "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = "
              "'assignees'")
          .getSingle();
      expect(queued.read<int>('n'), 1);
      final clocks = await db
          .customSelect(
              "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = "
              "'assignees'")
          .getSingle();
      expect(clocks.read<int>('n'), greaterThan(3));
      // An award cannot be rewritten.
      final s2 = sync.stamp();
      await db.customInsert(
        'INSERT INTO xp_events (id, hlc, updated_at, last_device_id, kind, '
        'source_kind, source_id, direction, ordinal, xp, stat_xp, occurred_on, '
        'occurred_at_ms) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 0, 10, 0, ?, 1)',
        variables: [
          const Variable<String>('ev1'),
          Variable<String>(s2.hlcSql),
          Variable<int>(s2.updatedAt),
          Variable<String>(s2.deviceSql),
          const Variable<String>('task_complete'),
          const Variable<String>('task'),
          const Variable<String>('task1'),
          const Variable<String>('grant'),
          const Variable<String>('2026-01-01'),
        ],
      );
      await expectLater(
        () => db.customStatement("UPDATE xp_events SET xp = 99"),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
    });

    test('a v1 database walks every step to v10', () async {
      final schema = await verifier.schemaAt(1);
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 10);
      expect(await db.foreignKeyViolations(), isEmpty);
      final installer = SyncTriggerInstaller(db);
      expect(
          await installer.installedNames(), installer.expectedNames().toSet());
    });
  });

  group('v9 -> v10 (P9-T05: the search index holds folded text)', () {
    Future<void> seedV9(DatabaseConnectionUser oldDb) async {
      await oldDb.customStatement('PRAGMA foreign_keys = OFF');
      // The generated v9 schema has no virtual tables; the v7 step made this.
      await oldDb.customStatement(
        'CREATE VIRTUAL TABLE notes_fts USING fts5(title, body, '
        "note_id UNINDEXED, hlc UNINDEXED, tokenize = 'trigram')",
      );
      Future<void> note(String id, String title, String body, int n) =>
          oldDb.customStatement(
            'INSERT INTO notes (id, hlc, updated_at, last_device_id, '
            'created_at, title, body, body_format) '
            "VALUES (?, ?, 1, 'dev', 1, ?, ?, 'plain')",
            [id, 'h$n', title, body],
          );
      await note('n1', 'Canción', 'كِتَابٌ مَرْحَباً', 1);
      await note('n2', 'Zwei', 'ہماری کتاب', 2);
      // The v9 index held the text as typed.
      for (final n in [
        ('n1', 'h1', 'Canción', 'كِتَابٌ مَرْحَباً'),
        ('n2', 'h2', 'Zwei', 'ہماری کتاب'),
      ]) {
        await oldDb.customStatement(
          'INSERT INTO notes_fts (title, body, note_id, hlc) '
          'VALUES (?, ?, ?, ?)',
          [n.$3, n.$4, n.$1, n.$2],
        );
      }
    }

    test('rewrites every index entry folded and keeps the clocks', () async {
      final schema = await verifier.schemaAt(9);
      final oldDb = v9.DatabaseAtV9(schema.newConnection());
      await seedV9(oldDb);
      final notesBefore =
          await oldDb.customSelect('SELECT * FROM notes ORDER BY id').get();
      await oldDb.close();

      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 10);

      final fts = await db
          .customSelect('SELECT note_id, title, body, hlc FROM notes_fts '
              'ORDER BY note_id')
          .get();
      expect(
          [for (final r in fts) r.read<String>('title')], ['cancion', 'zwei']);
      // Tashkeel gone, Arabic kaf (U+0643) and teh/heh forms unified.
      expect(
          fts.first.read<String>('body'),
          'کتاب '
          'مرحبا');
      expect(fts.last.read<String>('body'), foldText('ہماری کتاب'));
      expect([for (final r in fts) r.read<String>('hlc')], ['h1', 'h2']);
      final notesAfter =
          await db.customSelect('SELECT * FROM notes ORDER BY id').get();
      expect([
        for (final r in notesAfter) r.data
      ], [
        for (final r in notesBefore) r.data
      ], reason: 'notes are untouched');
      expect(await NoteIndexer(db).isConsistent(), isTrue);
      expect(await db.foreignKeyViolations(), isEmpty);

      final f = Fixture(db);
      await f.installDevice();
      final search =
          NoteSearchRepository(db, f.sync, TombstoneService(db, f.sync));
      expect([for (final h in await search.search('كتاب')) h.note.id]..sort(),
          ['n1', 'n2']);
      expect(
          [for (final h in await search.search('cancion')) h.note.id], ['n1']);
    });

    test('a database without FTS5 or without notes migrates untouched',
        () async {
      final schema = await verifier.schemaAt(9);
      final oldDb = v9.DatabaseAtV9(schema.newConnection());
      await oldDb.close();
      final db = TaskFlowDatabase(schema.newConnection());
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      final gone = await db
          .customSelect("SELECT 1 FROM sqlite_master WHERE name = 'notes_fts'")
          .get();
      expect(gone, isEmpty);
      expect(await NoteIndexer(db).isConsistent(), isTrue);
    });
  });

  group('v9 upgrade is atomic', () {
    // The first fails right after the two `tasks` columns were added, the
    // second only on the LAST new table, so the rollback has the columns and
    // twenty-three tables to undo.
    final sabotages = <String, String>{
      'a clash with the first new table (after the two column adds)':
          'CREATE TABLE custom_field_defs (sabotage INTEGER)',
      'a clash with the last new table (after twenty-three were created)':
          'CREATE TABLE dashboard_widgets (sabotage INTEGER)',
    };
    for (final sabotage in sabotages.entries) {
      for (final entry in openers.entries) {
        final open = entry.value;
        test(
            '${sabotage.key} rolls everything back and a retry succeeds '
            '(${entry.key})', () async {
          final dir = Directory.systemTemp.createTempSync('tf_migration_v9_');
          addTearDown(() => dir.deleteSync(recursive: true));
          final file = File('${dir.path}/db.sqlite');

          final old = v8.DatabaseAtV8(NativeDatabase(file));
          await old.customSelect('SELECT 1').get();
          for (final stmt in [
            "INSERT INTO tasks (id, hlc, updated_at, last_device_id, "
                "task_number, title, status, priority, position) VALUES "
                "('t1', 'h1', 1, 'd', 'AA-1', 'One', 'not_started', "
                "'medium', 0)",
            sabotage.value,
          ]) {
            await old.customStatement(stmt);
          }
          await old.close();

          List<String> state() {
            final raw = sqlite3.open(file.path);
            try {
              return [
                'v=${raw.select('PRAGMA user_version').first.values.first}',
                for (final r in raw.select("PRAGMA table_info('tasks')"))
                  if (r['name'] == 'assignee_id' || r['name'] == 'story_points')
                    'column:${r['name']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'table' "
                  "AND name IN ('custom_field_defs', 'custom_field_values', "
                  "'assignees', 'task_votes', 'task_relations', 'sprints', "
                  "'sprint_tasks', 'whiteboards', 'whiteboard_elements', "
                  "'xp_events', 'badges', 'rpg_cards', 'rpg_profiles', "
                  "'rpg_programs', 'rpg_program_days', 'automation_rules', "
                  "'automation_logs', 'scheduled_triggers', 'activity_log', "
                  "'subjects', 'assignments', 'exams', 'study_logs', "
                  "'dashboard_widgets') ORDER BY name",
                ))
                  'table:${r['name']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'index' "
                  "AND (name LIKE 'uq\\_badges%' ESCAPE '\\' "
                  "OR name LIKE 'idx\\_xp\\_events%' ESCAPE '\\' "
                  "OR name LIKE 'idx\\_tasks\\_assignee%' ESCAPE '\\') "
                  'ORDER BY name',
                ))
                  'index:${r['name']}',
                for (final r in raw.select('SELECT id FROM tasks'))
                  'task:${r['id']}',
                for (final r in raw.select(
                  'SELECT COUNT(*) AS n FROM sync_field_clock',
                ))
                  'clocks:${r['n']}',
                for (final r in raw.select(
                  "SELECT name FROM sqlite_master WHERE type = 'trigger' "
                  "AND (name LIKE 'tf\\_sync\\_%' ESCAPE '\\' "
                  "OR name LIKE 'tf\\_ledger\\_%' ESCAPE '\\' "
                  "OR name LIKE 'tf\\_append\\_%' ESCAPE '\\')",
                ))
                  'trigger:${r['name']}',
              ];
            } finally {
              raw.dispose();
            }
          }

          final before = state();
          expect(before.first, 'v=8');
          expect(before, contains('task:t1'));
          expect(before, isNot(contains('column:assignee_id')));

          final failing = TaskFlowDatabase(open(file));
          await expectLater(
            failing.customSelect('SELECT 1').get(),
            throwsA(anything),
          );
          await failing.close();
          expect(state(), before,
              reason: 'columns, tables, indexes, rows, clocks, version and '
                  'triggers all rolled back');

          final fix = sqlite3.open(file.path);
          fix.execute(sabotage.value.contains('custom_field_defs')
              ? 'DROP TABLE custom_field_defs'
              : 'DROP TABLE dashboard_widgets');
          fix.dispose();

          final retry = TaskFlowDatabase(open(file));
          addTearDown(retry.close);
          await retry.customSelect('SELECT 1').get();
          final after = state();
          expect(after.first, 'v=10');
          expect(
            after,
            containsAll(<String>[
              'column:assignee_id',
              'column:story_points',
              'table:custom_field_defs',
              'table:dashboard_widgets',
              'table:xp_events',
              'index:uq_badges_key',
              'task:t1',
              'trigger:tf_append_xp_events_ni',
              'trigger:tf_sync_dashboard_widgets_ai',
            ]),
          );
          expect(after.where((s) => s.startsWith('table:')), hasLength(24));
          expect(after.where((s) => s.startsWith('trigger:')),
              hasLength(284 + 12 + 15));
          expect(await retry.foreignKeyViolations(), isEmpty);
        });
      }
    }
  });
}

/// Every non-index object (tables, views, TRIGGERS), plus each table's columns
/// and foreign keys, as comparable text.
Future<Object> _shape(TaskFlowDatabase db) async {
  final objs = await db
      .customSelect(
        "SELECT type, name FROM sqlite_master WHERE type != 'index' "
        "AND name NOT LIKE 'sqlite_%' ORDER BY type, name",
      )
      .get();
  final out = <String, Object>{
    'objects': [for (final o in objs) '${o.data['type']}:${o.data['name']}'],
  };
  for (final o in objs.where((o) => o.data['type'] == 'table')) {
    final t = o.data['name']! as String;
    final cols = await db.customSelect('PRAGMA table_xinfo($t)').get();
    final fks = await db.customSelect('PRAGMA foreign_key_list($t)').get();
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
