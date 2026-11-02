/// Backup and restore of the schema v5 time tables (P3-T01): the scheduled
/// start, focus sessions and energy zones travel in a backup; the running
/// timer is this install's and does not.
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

BackupService _svc(TaskFlowDatabase db) =>
    BackupService(db, appVersion: 't', now: () => DateTime.utc(2026, 11, 2));

/// Turns a current backup into the shape a v4 build wrote.
Uint8List _asV4(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 4;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in ['focus_sessions', 'energy_zones']) {
    tables.remove(t);
    counts.remove(t);
  }
  for (final row in tables['tasks']! as List<Object?>) {
    (row! as Map<String, Object?>).remove('scheduled_start_minute');
  }
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;
  late Fixture sf;

  Future<Object?> one(TaskFlowDatabase db, String sql) async =>
      (await db.customSelect(sql).getSingle()).data.values.first;

  setUp(() async {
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

  Future<void> seedTime() async {
    final task = await sf.insert('tasks', {
      'task_number': 'A-1',
      'title': 'Plan',
      'status': 'todo',
      'priority': 'low',
      'scheduled_date': '2026-11-02',
      'scheduled_start_minute': 540,
      'estimate_minutes': 45,
    });
    await sf.insert('focus_sessions', {
      'task_id': task,
      'task_title_snapshot': 'Plan',
      'kind': 'work',
      'started_at': 1000,
      'ended_at': 2000,
      'planned_seconds': 1500,
      'actual_seconds': 1500,
      'completed': 1,
      'local_date': '2026-11-02',
    });
    await sf.insert('focus_sessions', {
      'kind': 'short_break',
      'started_at': 3000,
      'ended_at': 4000,
      'planned_seconds': 300,
      'actual_seconds': 300,
      'completed': 1,
      'local_date': '2026-11-02',
      'deleted_at': 5000,
    });
    await sf.insert('energy_zones', {
      'start_minute': 360,
      'end_minute': 720,
      'level': 'peak',
      'position': 0,
    });
  }

  test('the time tables are backed up, the running timer is not', () {
    final tables = backupTablesInInsertOrder();
    expect(tables, containsAll(<String>['focus_sessions', 'energy_zones']));
    expect(backupExcludedTables, contains('focus_timer_state'));
    expect(tables, isNot(contains('focus_timer_state')));
  });

  test('a restore is identical, tombstoned sessions included', () async {
    await seedTime();
    final bytes = await _svc(source).createBackup();
    await _svc(target).restore(bytes);
    expect(canonicalJson(await target.dumpAll()),
        canonicalJson(await source.dumpAll()));
    expect(await one(target, 'SELECT COUNT(*) FROM focus_sessions'), 2);
    expect(
      await one(target, "SELECT scheduled_start_minute FROM tasks LIMIT 1"),
      540,
    );
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('a restore leaves this install\'s running timer alone', () async {
    await seedTime();
    await target.customStatement(
      "INSERT INTO focus_timer_state (id, status, phase, phase_started_at, "
      "phase_ends_at, phase_planned_ms, paused_remaining_ms, cycle_index, "
      "last_seen_at, settings_json) VALUES ('singleton', 'running', 'work', "
      "1, 2, 3, 0, 0, 1, '{}')",
    );
    await _svc(target).restore(await _svc(source).createBackup());
    expect(await one(target, 'SELECT COUNT(*) FROM focus_timer_state'), 1);
    expect(
        await one(target, 'SELECT status FROM focus_timer_state'), 'running');
  });

  test('a restore rebuilds the sync clocks of the time tables', () async {
    await seedTime();
    await _svc(target).restore(await _svc(source).createBackup());
    for (final t in ['focus_sessions', 'energy_zones']) {
      final rows = await target.customSelect('SELECT id, hlc FROM $t').get();
      expect(rows, isNotEmpty, reason: t);
      for (final r in rows) {
        final clocks = await target.customSelect(
          'SELECT hlc FROM sync_field_clock WHERE entity_table = ? '
          'AND row_id = ?',
          variables: [
            Variable<String>(t),
            Variable<String>(r.read<String>('id')),
          ],
        ).get();
        expect(clocks, hasLength((await target.trackedColumns(t)).length));
        for (final c in clocks) {
          expect(c.read<String>('hlc'), r.read<String>('hlc'));
        }
      }
      expect(
        await one(
            target,
            "SELECT COUNT(*) FROM sync_outbox "
            "WHERE entity_table = '$t'"),
        rows.length,
        reason: '$t: the restored content is queued once',
      );
    }
  });

  test('a v4 backup restores: no sessions, no zones, no scheduled start',
      () async {
    await seedTime();
    final v4 = _asV4(await _svc(source).createBackup());
    expect((await _svc(target).inspect(v4)).schemaVersion, 4);
    await _svc(target).restore(v4);
    expect(await one(target, 'SELECT COUNT(*) FROM focus_sessions'), 0);
    expect(await one(target, 'SELECT COUNT(*) FROM energy_zones'), 0);
    expect(await one(target, 'SELECT COUNT(*) FROM tasks'), 1);
    expect(
      await one(target, 'SELECT scheduled_start_minute FROM tasks'),
      isNull,
    );
    expect(
      await one(target, 'SELECT scheduled_date FROM tasks'),
      '2026-11-02',
      reason: 'the date was already there at v4',
    );
    expect(await target.foreignKeyViolations(), isEmpty);
  });
}
