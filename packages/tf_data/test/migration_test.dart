/// Migration tests: one per schema step, forever (A section 1.2).
///
/// The old database is built from the committed schema dump
/// (`drift_schemas/drift_schema_v1.json`), not from the current code, so these
/// tests keep working after the current schema moves on. Each step proves the
/// three things a migration can get wrong: the new shape is right, no old row
/// was lost or altered, and no foreign key was left dangling.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;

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
}
