/// Sprints, their tasks and story points (P7-T05).
///
/// A sprint is a Class 1 row; a task's place in one is a Class 5 membership
/// with a deterministic id (`sprintTaskId`). `tasks.story_points` is a Class 1
/// field of the task. Everything a sprint "holds" (task count, done count,
/// points) is derived ([statsOf]), never stored.
///
/// A task belongs to at most one OPEN sprint (planned or active): adding it to
/// another moves it, in one transaction, and the move remembers what it
/// removed so the undo can put it back. A completed sprint keeps its tasks as
/// history. Two devices that move one task at the same time can leave two live
/// memberships (a uniqueness no database index can state across devices);
/// [sprintOfTask] resolves it to the newest.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'p7_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Called inside the transaction that completes a sprint (the award pipeline).
typedef SprintCompletedHook = Future<void> Function(SprintRow sprint);

/// Thrown by [SprintRepository.reopen] when another sprint is active: a
/// second active sprint is never created by a reopen (P7-U8).
final class SprintAlreadyActive extends StateError {
  SprintAlreadyActive(this.activeSprintId)
      : super('Sprint $activeSprintId is active; finish it first.');

  final String activeSprintId;
}

/// What a sprint's tasks add up to.
final class SprintStats {
  const SprintStats({
    required this.taskCount,
    required this.doneCount,
    required this.points,
    required this.donePoints,
  });

  final int taskCount;
  final int doneCount;

  /// Story points of the live tasks (an unestimated task adds none).
  final int points;
  final int donePoints;

  /// 0..1; zero when the sprint holds nothing.
  double get completeness => taskCount == 0 ? 0 : doneCount / taskCount;
}

/// What moving a task into a sprint changed, for its undo.
final class SprintMove {
  const SprintMove({
    required this.sprintId,
    required this.taskId,
    required this.addedHlc,
    required this.removed,
  });

  final String sprintId;
  final String taskId;

  /// The new membership's clock (null when the task was already in the sprint
  /// and nothing was written).
  final String? addedHlc;

  /// The open-sprint memberships this move removed: sprint id to the delete's
  /// clock.
  final Map<String, String> removed;

  bool get changedAnything => addedHlc != null || removed.isNotEmpty;
}

/// Reads and writes `sprints`, `sprint_tasks` and `tasks.story_points`.
final class SprintRepository {
  SprintRepository(this._db, this._sync, this._tombstones, {this.onCompleted});

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Runs inside the completing transaction (the award pipeline).
  final SprintCompletedHook? onCompleted;

  static const _statuses = {'planned', 'active', 'completed'};

  // ── sprints ─────────────────────────────────────────────────────────────

  Future<SprintRow> create({
    required String name,
    required LocalDate startDate,
    required LocalDate endDate,
    String? goal,
    String status = 'planned',
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    if (endDate.isBefore(startDate)) {
      throw ArgumentError('A sprint cannot end before it starts.');
    }
    if (!_statuses.contains(status) || status == 'completed') {
      throw ArgumentError.value(status, 'status', 'must be planned or active');
    }
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.sprints).insert(
            SprintsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: trimmed,
              goal: Value(goal),
              startDate: startDate,
              endDate: endDate,
              status: Value(status),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<SprintRow?> find(String id) => (_db.select(_db.sprints)
        ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live sprints, newest start first; [status] narrows.
  Future<List<SprintRow>> list({String? status}) => (_db.select(_db.sprints)
        ..where((s) =>
            s.deletedAt.isNull() &
            (status == null ? const Constant(true) : s.status.equals(status)))
        ..orderBy([
          (s) => OrderingTerm.desc(s.startDate),
          (s) => OrderingTerm.asc(s.id),
        ]))
      .get();

  /// Edits a sprint's name, goal or dates. The status moves with [start],
  /// [complete] and [reopen].
  Future<SprintRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> goal = const Value.absent(),
    Value<LocalDate> startDate = const Value.absent(),
    Value<LocalDate> endDate = const Value.absent(),
  }) {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Sprint $id does not exist or is deleted.');
      }
      final start = startDate.present ? startDate.value : existing.startDate;
      final end = endDate.present ? endDate.value : existing.endDate;
      if (end.isBefore(start)) {
        throw ArgumentError('A sprint cannot end before it starts.');
      }
      await _write(
        id,
        SprintsCompanion(
          name: name.present ? Value(name.value.trim()) : const Value.absent(),
          goal: goal,
          startDate: startDate,
          endDate: endDate,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<void> _write(String id, SprintsCompanion patch) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.sprints)..where((s) => s.id.equals(id))).write(
      patch.copyWith(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
      ),
    );
  }

  /// planned -> active. Anything else is refused.
  Future<SprintRow> start(String id) => _transition(
        id,
        from: 'planned',
        to: 'active',
      );

  /// active -> completed, stamping the time; runs the award hook in the same
  /// transaction. Completing a planned sprint is refused (start it first).
  Future<SprintRow> complete(String id) => _transition(
        id,
        from: 'active',
        to: 'completed',
        completedAt: true,
      );

  /// completed -> active (undoing a completion). Refused with
  /// [SprintAlreadyActive] while another sprint is active.
  Future<SprintRow> reopen(String id) => _transition(
        id,
        from: 'completed',
        to: 'active',
        clearCompleted: true,
        exclusive: true,
      );

  Future<SprintRow> _transition(
    String id, {
    required String from,
    required String to,
    bool completedAt = false,
    bool clearCompleted = false,
    bool exclusive = false,
  }) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Sprint $id does not exist or is deleted.');
      }
      if (existing.status != from) {
        throw StateError(
            'Sprint $id is ${existing.status}, not $from; cannot make it $to.');
      }
      if (exclusive) {
        final other = (await list(status: 'active'))
            .where((s) => s.id != id)
            .firstOrNull;
        if (other != null) throw SprintAlreadyActive(other.id);
      }
      await _write(
        id,
        SprintsCompanion(
          status: Value(to),
          completedAt: completedAt
              ? Value(_sync.nowMillis)
              : clearCompleted
                  ? const Value(null)
                  : const Value.absent(),
        ),
      );
      final row = (await find(id))!;
      if (completedAt) await onCompleted?.call(row);
      return row;
    });
  }

  /// How many memberships deleting [id] would tombstone.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('sprints', id);

  /// Deletes a sprint and its memberships (the tasks stay).
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('sprints', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('sprints', id, expectedHlc: expectedHlc);

  // ── membership ──────────────────────────────────────────────────────────

  /// Puts [taskId] in [sprintId], taking it out of any other open sprint.
  /// Idempotent. Refuses a completed sprint (its list is history).
  Future<SprintMove> addTask(String sprintId, String taskId) {
    return _db.transaction(() async {
      final sprint = await find(sprintId);
      if (sprint == null) {
        throw StateError('Sprint $sprintId does not exist or is deleted.');
      }
      if (sprint.status == 'completed') {
        throw StateError('Sprint $sprintId is completed; it keeps its tasks.');
      }
      if (!await _liveTask(taskId)) {
        throw ArgumentError.value(taskId, 'taskId', 'is not a live task');
      }
      final removed = <String, String>{};
      final others = await _db.customSelect(
        'SELECT m.id AS id, m.sprint_id AS sprint FROM sprint_tasks m '
        'JOIN sprints s ON s.id = m.sprint_id AND s.deleted_at IS NULL '
        "AND s.status <> 'completed' "
        'WHERE m.task_id = ? AND m.deleted_at IS NULL AND m.sprint_id <> ? '
        'ORDER BY m.id',
        variables: [Variable<String>(taskId), Variable<String>(sprintId)],
        readsFrom: {_db.sprintTasks, _db.sprints},
      ).get();
      for (final o in others) {
        final counts =
            await _tombstones.softDelete('sprint_tasks', o.read<String>('id'));
        removed[o.read<String>('sprint')] = counts.deleteHlc!;
      }
      final id = sprintTaskId(sprintId, taskId);
      final existing = await _any(id);
      String? addedHlc;
      if (existing == null || existing.deletedAt != null) {
        final stamp = _sync.stamp();
        addedHlc = stamp.hlcSql;
        if (existing == null) {
          await _db.into(_db.sprintTasks).insert(
                SprintTasksCompanion.insert(
                  id: id,
                  hlc: stamp.hlcSql,
                  updatedAt: stamp.updatedAt,
                  lastDeviceId: stamp.deviceSql,
                  sprintId: sprintId,
                  taskId: taskId,
                ),
              );
        } else {
          await (_db.update(_db.sprintTasks)..where((m) => m.id.equals(id)))
              .write(
            SprintTasksCompanion(
              hlc: Value(stamp.hlcSql),
              updatedAt: Value(stamp.updatedAt),
              lastDeviceId: Value(stamp.deviceSql),
              deletedAt: const Value(null),
            ),
          );
        }
      }
      return SprintMove(
        sprintId: sprintId,
        taskId: taskId,
        addedHlc: addedHlc,
        removed: removed,
      );
    });
  }

  /// Undoes [addTask]: takes the task back out of the sprint (if the
  /// membership still carries the clock the move wrote) and puts it back in
  /// the sprints it was moved out of (each only while its tombstone still
  /// carries the clock the move wrote). Returns whether anything was undone.
  Future<bool> undoAddTask(SprintMove move) {
    return _db.transaction(() async {
      var did = false;
      final id = sprintTaskId(move.sprintId, move.taskId);
      final row = await _any(id);
      if (move.addedHlc != null &&
          row != null &&
          row.deletedAt == null &&
          row.hlc == move.addedHlc) {
        await _tombstones.softDelete('sprint_tasks', id);
        did = true;
      }
      for (final e in move.removed.entries) {
        try {
          await _tombstones.restore(
            'sprint_tasks',
            sprintTaskId(e.key, move.taskId),
            expectedHlc: e.value,
          );
          did = true;
        } on StateError {
          // Changed again, or its sprint is gone: leave it.
        }
      }
      return did;
    });
  }

  /// Removes [taskId] from [sprintId]. Returns what the undo needs, or null.
  Future<SubtreeCounts?> removeTask(String sprintId, String taskId) async {
    final id = sprintTaskId(sprintId, taskId);
    final row = await _any(id);
    if (row == null || row.deletedAt != null) return null;
    return _tombstones.softDelete('sprint_tasks', id);
  }

  Future<SubtreeCounts> restoreTask(
    String sprintId,
    String taskId, {
    required String expectedHlc,
  }) =>
      _tombstones.restore(
        'sprint_tasks',
        sprintTaskId(sprintId, taskId),
        expectedHlc: expectedHlc,
      );

  Future<SprintTaskRow?> _any(String id) =>
      (_db.select(_db.sprintTasks)..where((m) => m.id.equals(id)))
          .getSingleOrNull();

  Future<bool> _liveTask(String id) async => (await _db.customSelect(
        'SELECT 1 FROM tasks WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;

  /// The live tasks in [sprintId], by position then title.
  Future<List<TaskRow>> tasksOf(String sprintId) async {
    final rows = await _db.customSelect(
      'SELECT t.* FROM sprint_tasks m JOIN tasks t ON t.id = m.task_id '
      'WHERE m.sprint_id = ? AND m.deleted_at IS NULL '
      'AND t.deleted_at IS NULL ORDER BY t.position, t.title, t.id',
      variables: [Variable<String>(sprintId)],
      readsFrom: {_db.sprintTasks, _db.tasks},
    ).get();
    return [for (final r in rows) _db.tasks.map(r.data)];
  }

  /// The sprint [taskId] is in: its open sprint, else the newest completed
  /// one; null when it is in none. Two concurrent moves resolve to the newest
  /// membership.
  Future<SprintRow?> sprintOfTask(String taskId) async {
    final rows = await _db.customSelect(
      'SELECT s.* FROM sprint_tasks m JOIN sprints s ON s.id = m.sprint_id '
      'WHERE m.task_id = ? AND m.deleted_at IS NULL AND s.deleted_at IS NULL '
      "ORDER BY (s.status = 'completed'), m.hlc DESC, m.id LIMIT 1",
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.sprintTasks, _db.sprints},
    ).get();
    return rows.isEmpty ? null : _db.sprints.map(rows.first.data);
  }

  /// What the sprint's tasks add up to (derived).
  Future<SprintStats> statsOf(String sprintId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(t.id) AS n, '
      "COALESCE(SUM(t.status = 'completed'), 0) AS done, "
      'COALESCE(SUM(t.story_points), 0) AS pts, '
      "COALESCE(SUM(CASE WHEN t.status = 'completed' THEN t.story_points "
      'ELSE 0 END), 0) AS donePts '
      'FROM sprint_tasks m JOIN tasks t ON t.id = m.task_id '
      'WHERE m.sprint_id = ? AND m.deleted_at IS NULL '
      'AND t.deleted_at IS NULL',
      variables: [Variable<String>(sprintId)],
      readsFrom: {_db.sprintTasks, _db.tasks},
    ).getSingle();
    return SprintStats(
      taskCount: row.read<int>('n'),
      doneCount: row.read<int>('done'),
      points: row.read<int>('pts'),
      donePoints: row.read<int>('donePts'),
    );
  }

  // ── story points ────────────────────────────────────────────────────────

  /// Sets [taskId]'s story points (null clears them). Returns the previous
  /// value and the task's new clock for an undo, or null when unchanged.
  Future<({int? previous, String hlc})?> setStoryPoints(
    String taskId,
    int? points,
  ) {
    if (points != null && (points < 0 || points > 1000)) {
      throw ArgumentError.value(points, 'points', 'must be 0..1000');
    }
    return _db.transaction(() async {
      final task = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (task == null) {
        throw StateError('Task $taskId does not exist or is deleted.');
      }
      if (task.storyPoints == points) return null;
      final stamp = _sync.stamp();
      await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
        TasksCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          storyPoints: Value(points),
        ),
      );
      return (previous: task.storyPoints, hlc: stamp.hlcSql);
    });
  }
}
