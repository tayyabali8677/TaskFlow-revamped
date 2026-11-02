/// A [DriftReplicaStore] over a fresh in-memory database, for the shared
/// store contract and for the store's own tests.
library;

import 'package:drift/drift.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart';

import '../../support/fixture.dart';

const String devA = 'aaaaaaaaaaaaaaaa';

/// Rows in the shape of the real tables: every replicated column present.
final class RealRows implements ContractRows {
  RowState _row(
    String table,
    String id,
    String at,
    Map<String, Object?> values, {
    String dev = devA,
  }) =>
      RowState(
        table: table,
        id: id,
        fields: {
          for (final e in values.entries) e.key: FieldValue(e.value, at)
        },
        deletedAt: FieldValue(null, at),
        updatedAt: 1000,
        lastDeviceId: dev,
      );

  @override
  RowState area(String id, String name, String at, {String dev = devA}) => _row(
        'areas',
        id,
        at,
        {
          'name': name,
          'colour': null,
          'icon': null,
          'position': 0,
          'archived': 0,
          'description': null,
          'legacy_json': null,
        },
        dev: dev,
      );

  @override
  RowState project(String id, String at, {String? areaId}) =>
      _row('projects', id, at, {
        'area_id': areaId,
        'name': 'p',
        'description': 'd',
        'colour': null,
        'position': 0,
        'archived': 0,
        'start_date': null,
        'due_date': null,
        'status': 'active',
        'icon': null,
        'legacy_json': null,
      });

  @override
  RowState task(String id, String at, {String? projectId}) =>
      _row('tasks', id, at, {
        'project_id': projectId,
        'task_number': 'T-$id',
        'title': 't',
        'notes': 'n',
        'status': TaskStatus.values.first.dbValue,
        'priority': Priority.values.first.dbValue,
        'due_date': null,
        'scheduled_date': null,
        'completed_at': null,
        'position': 0,
        'start_date': null,
        'due_time_minute': null,
        'estimate_minutes': null,
        'scheduled_start_minute': null,
        'is_someday': 0,
        'is_pinned': 0,
        'is_archived': 0,
        'is_template': 0,
        'category': null,
        'legacy_json': null,
      });

  @override
  RowState subtask(String id, String taskId, String at) =>
      _row('subtasks', id, at, {
        'task_id': taskId,
        'title': 's',
        'done': 0,
        'position': 0,
        'legacy_json': null,
      });

  RowState tag(String id, String name, String at) => _row('tags', id, at, {
        'name': name,
        'colour': null,
      });

  RowState membership(String taskId, String tagId, String at) =>
      _row('task_tags', taskTagId(taskId, tagId).toString(), at, {
        'task_id': taskId,
        'tag_id': tagId,
      });

  RowState focusSession(
    String id,
    String at, {
    String? taskId,
    String kind = 'work',
    int seconds = 1500,
    String dev = devA,
  }) =>
      _row(
        'focus_sessions',
        id,
        at,
        {
          'task_id': taskId,
          'task_title_snapshot': taskId == null ? null : 'snapshot',
          'kind': kind,
          'started_at': 1000,
          'ended_at': 1000 + seconds * 1000,
          'planned_seconds': seconds,
          'actual_seconds': seconds,
          'completed': 1,
          'local_date': '2026-11-02',
          'sound_used': null,
        },
        dev: dev,
      );

  RowState energyZone(
    String id,
    String at, {
    int start = 360,
    int end = 720,
    String level = 'peak',
    int position = 0,
  }) =>
      _row('energy_zones', id, at, {
        'start_minute': start,
        'end_minute': end,
        'level': level,
        'position': position,
      });

  RowState rule(String id, String taskId, String at) =>
      _row('recurrence_rules', id, at, {
        'task_id': taskId,
        'frequency': 'daily',
        'interval': 1,
        'start_date': '2026-01-01',
        'end_kind': 'never',
        'end_date': null,
        'end_after_occurrences': null,
        'paused_at': null,
        'legacy_json': null,
      });
}

final class DriftHarness implements ReplicaStoreHarness {
  DriftHarness._(this.db, this.sync, this.store, this.realRows);

  static Future<DriftHarness> open({
    List<UniqueResolver>? resolvers,
    SyncContext? context,
  }) async {
    final db = openTestDatabase();
    final sync = context ??
        SyncContext(deviceId: DeviceId.generate(), wallClock: () => 1);
    final adapter = await SyncSchemaAdapter.build(db);
    return DriftHarness._(
      db,
      sync,
      DriftReplicaStore(
        db: db,
        adapter: adapter,
        sync: sync,
        resolvers: resolvers ?? taskDomainResolvers(),
      ),
      RealRows(),
    );
  }

  final TaskFlowDatabase db;
  final SyncContext sync;
  final RealRows realRows;

  @override
  final DriftReplicaStore store;

  @override
  ContractRows get rows => realRows;

  @override
  String issueClock() => sync.stamp().hlcSql;

  /// Writes rows the way a repository does: plain SQL with the capture
  /// triggers live, so field clocks and the outbox come from the database.
  @override
  Future<void> writeLocal(List<RowState> rows) async {
    for (final r in rows) {
      final cols = store.adapter.dataColumns(r.table);
      final values = [for (final c in cols) r.fields[c]?.value];
      final exists = (await db.customSelect(
        'SELECT 1 FROM ${r.table} WHERE id = ?',
        variables: [Variable<String>(r.id)],
      ).get())
          .isNotEmpty;
      if (!exists) {
        final names = [
          'id',
          'hlc',
          'updated_at',
          'last_device_id',
          'deleted_at',
          ...cols,
        ];
        await db.customStatement(
          'INSERT INTO ${r.table} (${names.join(', ')}) '
          'VALUES (${List.filled(names.length, '?').join(', ')})',
          [
            r.id,
            r.hlc,
            r.updatedAt,
            r.lastDeviceId,
            r.deletedAt.value,
            ...values,
          ],
        );
      } else {
        await db.customStatement(
          'UPDATE ${r.table} SET hlc = ?, updated_at = ?, last_device_id = ?, '
          'deleted_at = ?, ${cols.map((c) => '$c = ?').join(', ')} '
          'WHERE id = ?',
          [
            r.hlc,
            r.updatedAt,
            r.lastDeviceId,
            r.deletedAt.value,
            ...values,
            r.id,
          ],
        );
      }
    }
  }

  @override
  Future<int> outboxLength() => store.outboxLength();

  @override
  Future<void> dispose() => db.close();
}
