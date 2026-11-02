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

  // ── Schema v6 (P4) ──────────────────────────────────────────────────────

  RowState habit(String id, String at, {String name = 'Read'}) =>
      _row('habits', id, at, {
        'name': name,
        'colour': null,
        'icon': null,
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
        'shields_available': 0,
        'archived': 0,
        'description': 'd',
        'reminder_time': null,
        'position': 0,
        'stack_after_habit_id': null,
      });

  /// The completion of [habitId] on [date], under its deterministic id.
  RowState completion(
    String habitId,
    String date,
    String at, {
    int recordedAt = 1000,
    String dev = devA,
  }) =>
      _row(
        'habit_completions',
        habitCompletionId(habitId, LocalDate.parse(date)).toString(),
        at,
        {'habit_id': habitId, 'date': date, 'recorded_at': recordedAt},
        dev: dev,
      );

  RowState mood(
    String date,
    String at, {
    int level = 3,
    String? note,
    String? id,
    String dev = devA,
  }) =>
      _row(
        'mood_logs',
        id ?? moodLogId(LocalDate.parse(date)).toString(),
        at,
        {'date': date, 'level': level, 'note': note},
        dev: dev,
      );

  RowState goal(String id, String at, {String quarter = '2026-Q4'}) =>
      _row('goals', id, at, {
        'title': 'Ship',
        'description': null,
        'quarter': quarter,
        'icon': null,
        'colour': null,
        'status': 'active',
        'position': 0,
      });

  RowState keyResult(String id, String goalId, String at) =>
      _row('key_results', id, at, {
        'goal_id': goalId,
        'title': 'Users',
        'current_value': 2.0,
        'target_value': 10.0,
        'unit': null,
        'position': 0,
      });

  RowState milestone(String id, String projectId, String at) =>
      _row('milestones', id, at, {
        'project_id': projectId,
        'name': 'Beta',
        'description': null,
        'due_date': null,
        'status': 'upcoming',
        'position': 0,
      });

  RowState ritual(String kind, String date, String at, {String? intention}) =>
      _row(
        'ritual_logs',
        ritualLogId(kind, LocalDate.parse(date)),
        at,
        {
          'kind': kind,
          'date': date,
          'intention': intention,
          'reflection': null,
          'wins': null,
          'task_ids_json': null,
          'step': 0,
          'completed_at': null,
        },
      );

  RowState goalLink(String goalId, String targetId, String at) => _row(
        'goal_links',
        goalLinkId(goalId, 'task', targetId),
        at,
        {'goal_id': goalId, 'target_type': 'task', 'target_id': targetId},
      );

  // ── schema v7 (P5) ──────────────────────────────────────────────────────

  RowState noteFolder(String id, String at,
          {String name = 'Folder', String? parentId, String dev = devA}) =>
      _row(
        'note_folders',
        id,
        at,
        {
          'name': name,
          'parent_id': parentId,
          'icon': null,
          'colour': null,
          'position': 0,
        },
        dev: dev,
      );

  RowState note(
    String id,
    String at, {
    String title = 'Note',
    String body = '[{"insert":"hello\\n"}]',
    String? folderId,
    String dev = devA,
  }) =>
      _row(
        'notes',
        id,
        at,
        {
          'folder_id': folderId,
          'title': title,
          'icon': null,
          'colour': null,
          'pinned': 0,
          'body': body,
          'body_format': 'delta_v1',
          'created_at': 1000,
        },
        dev: dev,
      );

  RowState noteVersion(
    String id,
    String noteId,
    String at, {
    String body = '[{"insert":"v\\n"}]',
    String reason = 'autosave',
    String dev = devA,
  }) =>
      _row(
        'note_versions',
        id,
        at,
        {
          'note_id': noteId,
          'title': 'Note',
          'body': body,
          'body_format': 'delta_v1',
          'saved_at': 1000,
          'reason': reason,
        },
        dev: dev,
      );

  RowState noteTag(String noteId, String tagId, String at,
          {String dev = devA}) =>
      _row(
        'note_tags',
        noteTagId(noteId, tagId),
        at,
        {'note_id': noteId, 'tag_id': tagId},
        dev: dev,
      );

  RowState noteTaskLink(String noteId, String taskId, String at,
          {String dev = devA}) =>
      _row(
        'note_task_links',
        noteTaskLinkId(noteId, taskId),
        at,
        {'note_id': noteId, 'task_id': taskId},
        dev: dev,
      );

  RowState readingItem(String id, String at,
          {String title = 'Paper',
          String? convertedTaskId,
          String dev = devA}) =>
      _row(
        'reading_items',
        id,
        at,
        {
          'title': title,
          'url': 'https://example.com',
          'notes': null,
          'status': 'to_read',
          'priority': null,
          'est_minutes': 20,
          'rating': null,
          'added_at': 1000,
          'status_changed_at': null,
          'converted_task_id': convertedTaskId,
        },
        dev: dev,
      );

  RowState readingItemTag(String itemId, String tagId, String at,
          {String dev = devA}) =>
      _row(
        'reading_item_tags',
        readingItemTagId(itemId, tagId),
        at,
        {'reading_item_id': itemId, 'tag_id': tagId},
        dev: dev,
      );

  RowState template(String id, String at,
          {String kind = 'task',
          String name = 'Template',
          String dev = devA}) =>
      _row(
        'templates',
        id,
        at,
        {
          'kind': kind,
          'name': name,
          'emoji': null,
          'description': null,
          'category': null,
          'default_priority': null,
          'estimated_days': null,
          'body': null,
          'body_format': 'delta_v1',
          'is_builtin': 0,
          'builtin_key': null,
        },
        dev: dev,
      );

  RowState templateItem(String id, String templateId, String at,
          {String dev = devA}) =>
      _row(
        'template_items',
        id,
        at,
        {
          'template_id': templateId,
          'item_kind': 'task',
          'title': 'Step',
          'day_offset': 0,
          'priority': null,
          'estimate_minutes': null,
          'position': 0,
        },
        dev: dev,
      );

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
