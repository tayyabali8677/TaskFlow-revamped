/// Test fixtures.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// An in-memory database with the schema created and the pragmas applied.
TaskFlowDatabase openTestDatabase() =>
    TaskFlowDatabase(NativeDatabase.memory());

/// A [SyncContext] with a fixed device and a controllable wall clock.
///
/// The clock is injectable so tests can assert what happens when the device's
/// time moves backwards, which is an ordinary event — a user corrects the date,
/// or NTP adjusts a drift — and the case a wall-clock ordering scheme gets
/// wrong.
final class TestClock {
  TestClock([this.millis = 1700000000000]);

  int millis;

  int call() => millis;

  void advance(Duration by) => millis += by.inMilliseconds;
  void rewind(Duration by) => millis -= by.inMilliseconds;
}

/// Inserts rows the way a repository will: stamped, never by hand.
///
/// This exists so tests do not quietly write unstamped rows and then assert
/// things about a database no real code path could produce.
final class Fixture {
  Fixture(this.db, {DeviceId? device, TestClock? clock})
      : clock = clock ?? TestClock(),
        device = device ?? DeviceId.generate() {
    sync = SyncContext(deviceId: this.device, wallClock: this.clock.call);
  }

  final TaskFlowDatabase db;
  final TestClock clock;
  final DeviceId device;
  late final SyncContext sync;

  /// Writes the local device row. Required before anything else, because every
  /// row records which install wrote it.
  Future<void> installDevice() async {
    await db.into(db.device).insert(
          DeviceCompanion.insert(
            id: device.toString(),
            label: 'Test device',
            platform: 'windows',
            createdAt: clock.millis,
          ),
        );
  }

  /// Inserts a row into [table] with the given non-tracking [values], stamping
  /// the four tracking columns.
  ///
  /// Generic and SQL-driven rather than typed, because these tests are about
  /// the tracking columns and the constraint graph, which are identical across
  /// every table. Table and column names come from the test, never from data.
  Future<String> insert(
    String table,
    Map<String, Object?> values, {
    String? id,
  }) async {
    final stamp = sync.stamp();
    final rowId = id ?? Uuid.v7().toString();

    final all = <String, Object?>{
      'id': rowId,
      ...values,
      'hlc': stamp.hlcSql,
      'updated_at': stamp.updatedAt,
      'last_device_id': stamp.deviceSql,
    };

    final columns = all.keys.join(', ');
    final placeholders = List.filled(all.length, '?').join(', ');
    await db.customInsert(
      'INSERT INTO $table ($columns) VALUES ($placeholders)',
      variables: [for (final v in all.values) Variable(v)],
    );
    return rowId;
  }

  /// A small tree: one area, one project, one task, one subtask, one tag and
  /// the membership joining them.
  ///
  /// Deep enough that a subtree walk has to recurse three levels and handle a
  /// table reachable by two different parents (`task_tags`, from both `tasks`
  /// and `tags`).
  Future<TreeIds> seedTree() async {
    final areaId =
        await insert('areas', {'name': 'Work', 'position': 0, 'archived': 0});
    final projectId = await insert('projects', {
      'area_id': areaId,
      'name': 'Rewrite',
      'position': 0,
      'archived': 0,
    });
    final taskId = await insert('tasks', {
      'project_id': projectId,
      'task_number': 'A-1',
      'title': 'Audit the old app',
      'status': TaskStatus.values.first.dbValue,
      'priority': Priority.values.first.dbValue,
      'position': 0,
    });
    final subtaskId = await insert('subtasks', {
      'task_id': taskId,
      'title': 'Read the recurrence engine',
      'done': 0,
      'position': 0,
    });
    final tagId = await insert('tags', {'name': 'urgent'});
    final taskTagId =
        await insert('task_tags', {'task_id': taskId, 'tag_id': tagId});

    return TreeIds(
      areaId: areaId,
      projectId: projectId,
      taskId: taskId,
      subtaskId: subtaskId,
      tagId: tagId,
      taskTagId: taskTagId,
    );
  }

  /// Reads one column from one row, tombstoned or not.
  Future<T?> read<T extends Object>(
    String table,
    String id,
    String column,
  ) async {
    final rows = await db.customSelect(
      'SELECT $column AS v FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).get();
    if (rows.isEmpty) return null;
    return rows.single.read<T?>('v');
  }

  /// Whether a row is present at all, regardless of tombstone.
  Future<bool> exists(String table, String id) async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM $table WHERE id = ?',
      variables: [Variable<String>(id)],
    ).getSingle();
    return row.read<int>('n') > 0;
  }

  /// Whether a row is live: present and not tombstoned.
  Future<bool> isLive(String table, String id) async {
    final row = await db.customSelect(
      'SELECT COUNT(*) AS n FROM $table WHERE id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(id)],
    ).getSingle();
    return row.read<int>('n') > 0;
  }
}

final class TreeIds {
  const TreeIds({
    required this.areaId,
    required this.projectId,
    required this.taskId,
    required this.subtaskId,
    required this.tagId,
    required this.taskTagId,
  });

  final String areaId;
  final String projectId;
  final String taskId;
  final String subtaskId;
  final String tagId;
  final String taskTagId;
}
