/// A schema-v2-format backup restored into the current app (P1-T01), and the
/// rule that `reminder_registrations` never travels in a backup.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

const _v3Columns = {
  'areas': ['description', 'legacy_json'],
  'projects': ['status', 'icon', 'legacy_json'],
  'tasks': [
    'start_date',
    'due_time_minute',
    'estimate_minutes',
    'is_someday',
    'is_pinned',
    'is_archived',
    'is_template',
    'category',
    'legacy_json',
    'scheduled_start_minute',
  ],
  'subtasks': ['legacy_json'],
  'recurrence_rules': ['paused_at', 'legacy_json'],
  'import_records': ['mapping_version'],
};

Uint8List _asV2(Uint8List bytes) {
  final doc =
      jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, Object?>;
  doc['schemaVersion'] = 2;
  final tables = doc['tables']! as Map<String, Object?>;
  final counts = doc['counts']! as Map<String, Object?>;
  for (final t in ['reminders', 'focus_sessions', 'energy_zones']) {
    tables.remove(t);
    counts.remove(t);
  }
  for (final e in _v3Columns.entries) {
    for (final row in tables[e.key]! as List<Object?>) {
      (row! as Map<String, Object?>).removeWhere((k, _) => e.value.contains(k));
    }
  }
  doc['sha256'] = crypto.sha256
      .convert(utf8.encode(canonicalJson(doc['tables'])))
      .toString();
  return Uint8List.fromList(gzip.encode(utf8.encode(jsonEncode(doc))));
}

BackupService _svc(TaskFlowDatabase db) =>
    BackupService(db, appVersion: 't', now: () => DateTime.utc(2026, 11, 1));

void main() {
  late TaskFlowDatabase source;
  late TaskFlowDatabase target;

  setUp(() async {
    source = openTestDatabase();
    target = openTestDatabase();
    await Fixture(source).installDevice();
    await Fixture(target).installDevice();
  });
  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('a v2 backup restores: status follows archived, hosts flagged',
      () async {
    final f = Fixture(source);
    final tree = await f.seedTree();
    final archived = await f.insert('projects', {
      'name': 'Old',
      'position': 1,
      'archived': 1,
    });
    final host = await f.insert('tasks', {
      'task_number': 'A-2',
      'title': 'Host',
      'status': 'todo',
      'priority': 'low',
    });
    await source.customInsert(
      'INSERT INTO import_runs (id, started_at, source_sha256, '
      'mapping_version, status, report_json) '
      "VALUES ('run', 1, 's', 4, 'completed', '{}')",
    );
    for (final r in [
      ['recurringTasks.host', 'h1', host],
      ['tasks', 't1', tree.taskId],
    ]) {
      await source.customInsert(
        'INSERT INTO import_records (legacy_collection, legacy_id, '
        'target_table, target_id, content_hash, target_hlc, run_id, '
        'mapping_version) '
        "VALUES ('${r[0]}', '${r[1]}', 'tasks', '${r[2]}', 'h', 'x', 'run', 4)",
      );
    }

    final v2 = _asV2(await _svc(source).createBackup());
    expect((await _svc(target).inspect(v2)).schemaVersion, 2);
    await _svc(target).restore(v2);

    Future<Object?> one(String sql) async =>
        (await target.customSelect(sql).getSingle()).data.values.first;

    expect(
      await one("SELECT status FROM projects WHERE id = '$archived'"),
      'archived',
    );
    expect(
      await one("SELECT status FROM projects WHERE id = '${tree.projectId}'"),
      'active',
    );
    expect(await one("SELECT is_template FROM tasks WHERE id = '$host'"), 1);
    expect(
      await one("SELECT is_template FROM tasks WHERE id = '${tree.taskId}'"),
      0,
    );
    expect(await one('SELECT COUNT(*) FROM tasks WHERE is_template = 1'), 1);
    expect(
      await one(
        "SELECT mapping_version FROM import_records WHERE legacy_id = 'h1'",
      ),
      4,
    );
    expect(await one('SELECT COUNT(*) FROM reminders'), 0);
    expect(await target.foreignKeyViolations(), isEmpty);
  });

  test('reminder_registrations is never backed up; restore leaves it alone',
      () async {
    expect(backupExcludedTables, contains('reminder_registrations'));
    await source.customInsert(
      'INSERT INTO reminder_registrations (id, reminder_id, fire_at_utc_ms, '
      "os_id, status, registered_at) VALUES ('src', 'r', 1, 1, 'registered', 1)",
    );
    await target.customInsert(
      'INSERT INTO reminder_registrations (id, reminder_id, fire_at_utc_ms, '
      "os_id, status, registered_at) VALUES ('mine', 'r', 2, 2, 'registered', 2)",
    );
    final bytes = await _svc(source).createBackup();
    final manifest = await _svc(target).inspect(bytes);
    expect(manifest.counts, isNot(contains('reminder_registrations')));

    await _svc(target).restore(bytes);
    final ids = (await target
            .customSelect('SELECT id FROM reminder_registrations')
            .get())
        .map((r) => r.data['id'])
        .toList();
    expect(ids, ['mine']);
  });
}
