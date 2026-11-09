/// Adversarial audit of the v3 -> v4 upgrade on file databases.
library;

import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart' show Database, sqlite3;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../generated_migrations/schema_v3.dart' as v3;

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('tf_audit_mig_');
    file = File('${dir.path}/db.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> seedRealisticV3() async {
    final old = v3.DatabaseAtV3(NativeDatabase(file));
    final sync = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
    );
    await old.customStatement(
      'INSERT INTO device (id, label, platform, created_at) '
      "VALUES ('${sync.deviceId}', 'Old', 'windows', 1700000000000)",
    );
    Future<void> put(String table, Map<String, Object?> values) async {
      final s = sync.stamp();
      final all = {
        ...values,
        'hlc': s.hlcSql,
        'updated_at': s.updatedAt,
        'last_device_id': s.deviceSql,
      };
      await old.customInsert(
        'INSERT INTO $table (${all.keys.join(', ')}) '
        'VALUES (${List.filled(all.length, '?').join(', ')})',
        variables: [for (final v in all.values) Variable(v)],
      );
    }

    await old.transaction(() async {
      await put('areas', {'id': 'a1', 'name': 'Work'});
      await put('projects', {'id': 'p1', 'area_id': 'a1', 'name': 'P'});
      await put('projects', {
        'id': 'p2',
        'area_id': 'a1',
        'name': 'Dead',
        'deleted_at': 3,
      });
      for (var i = 0; i < 300; i++) {
        await put('tasks', {
          'id': 't$i',
          'project_id': i.isEven ? 'p1' : null,
          'task_number': 'A-$i',
          'title': "Task $i with 'quotes' and \"dq\" and é",
          'notes': i % 7 == 0 ? null : 'notes $i',
          'status': TaskStatus.values.first.dbValue,
          'priority': Priority.values.first.dbValue,
          if (i % 11 == 0) 'deleted_at': 10 + i,
        });
      }
      for (var g = 0; g < 20; g++) {
        await put('tags', {'id': 'g$g', 'name': 'tag$g'});
      }
      var n = 0;
      for (var i = 0; i < 300; i += 3) {
        for (var g = 0; g < 4; g++) {
          // two tombstones then (maybe) a live row for the same pair
          await put('task_tags', {
            'id': 'x${n++}',
            'task_id': 't$i',
            'tag_id': 'g$g',
            'deleted_at': 5,
          });
          await put('task_tags', {
            'id': 'x${n++}',
            'task_id': 't$i',
            'tag_id': 'g$g',
            'deleted_at': 6,
          });
          if (g.isEven) {
            await put('task_tags', {
              'id': 'x${n++}',
              'task_id': 't$i',
              'tag_id': 'g$g',
            });
          }
        }
      }
      await put('recurrence_rules', {
        'id': 'r1',
        'task_id': 't1',
        'frequency': 'daily',
        'start_date': '2026-03-01',
      });
      await put('recurrence_overrides', {
        'id': 'ov1',
        'rule_id': 'r1',
        'occurrence_date': '2026-03-02',
        'status': 'completed',
      });
      await put('reminders', {'id': 'rem1', 'task_id': 't1', 'mode': 'at_due'});
    });
    await old.close();
  }

  Map<String, Object?> raw() {
    final db = sqlite3.open(file.path);
    try {
      return {
        'v': db.select('PRAGMA user_version').first.values.first,
        'fk': db.select('PRAGMA foreign_key_check').length,
        'integrity': db.select('PRAGMA integrity_check').first.values.first,
        'triggers': db
            .select("SELECT COUNT(*) c FROM sqlite_master WHERE type='trigger'")
            .first['c'],
        'tt': db.select('SELECT COUNT(*) c FROM task_tags').first['c'],
        'ttLive': db
            .select('SELECT COUNT(*) c FROM task_tags WHERE deleted_at IS NULL')
            .first['c'],
        'clocks':
            db.select('SELECT COUNT(*) c FROM sync_field_clock').first['c'],
        'outbox': db.select('SELECT COUNT(*) c FROM sync_outbox').first['c'],
        'applying': db.select('SELECT applying FROM sync_apply_state').first[0],
      };
    } finally {
      db.dispose();
    }
  }

  test('a realistic file v3 database upgrades once, reopens without work',
      () async {
    await seedRealisticV3();
    final a = TaskFlowDatabase(NativeDatabase(file));
    await a.customSelect('SELECT 1').get();
    await a.close();
    final first = raw();
    expect(first['v'], 10);
    expect(first['fk'], 0);
    expect(first['integrity'], 'ok');
    expect(first['tt'], 100 * 4 * 2 + 100 * 2);
    expect(first['ttLive'], 200);
    expect(first['applying'], 0);

    // Reopen twice: nothing changes (no loop, no re-backfill, no re-queue).
    for (var i = 0; i < 2; i++) {
      final b = TaskFlowDatabase(NativeDatabase(file));
      await b.customSelect('SELECT 1').get();
      await b.close();
    }
    expect(raw(), first);
  });

  test(
      'two connections opening an upgraded database whose triggers were '
      'dropped both open', () async {
    await seedRealisticV3();
    final a = TaskFlowDatabase(NativeDatabase(file));
    await a.customSelect('SELECT 1').get();
    await a.close();
    final r = sqlite3.open(file.path);
    for (final row in r
        .select("SELECT name FROM sqlite_master WHERE type='trigger'")
        .toList()) {
      r.execute('DROP TRIGGER "${row['name']}"');
    }
    r.dispose();

    // A busy timeout, as any real second connection would set: without it the
    // race between the two opens can fail on a plain "database is locked" while
    // SQLite reads the schema version, before the installer even runs.
    void wait(Database db) => db.execute('PRAGMA busy_timeout = 10000');
    final c1 = TaskFlowDatabase(
      NativeDatabase.createInBackground(file, setup: wait),
    );
    final c2 = TaskFlowDatabase(
      NativeDatabase.createInBackground(file, setup: wait),
    );
    addTearDown(c1.close);
    addTearDown(c2.close);
    await Future.wait([
      c1.customSelect('SELECT 1').get(),
      c2.customSelect('SELECT 1').get(),
    ]);
    expect(raw()['triggers'], 311,
        reason: '284 capture + 12 ledger guards + 15 append-only guards');
  });
}
