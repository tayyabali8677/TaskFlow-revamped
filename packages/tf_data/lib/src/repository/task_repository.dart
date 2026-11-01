/// The task repository: the first per-entity repository in `tf_data`, and the
/// pattern every later one follows.
///
/// This is the boundary `README.md`'s architecture table calls `tf_data`:
/// "the only thing features may call for persistence." Nothing above this
/// file may touch Drift directly. Two rules make that enforceable rather than
/// aspirational, per `docs/specs/04-SYNC-READINESS.md` section 11:
///
/// * **Every write stamps the tracking columns here, and nowhere else.** A
///   caller supplies domain fields; this file supplies `hlc`, `updated_at`
///   and `last_device_id` from [SyncContext]. There is no code path that lets
///   a caller pass its own.
/// * **Every read filters tombstones here, and nowhere else.** A caller
///   cannot forget to add `deleted_at IS NULL`, because it never writes the
///   query.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../import/task_number_allocator.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `tasks` table.
final class TaskRepository {
  TaskRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Creates a task, stamping its tracking columns and allocating its
  /// human-facing number.
  ///
  /// Wrapped in a transaction because number allocation reads the current
  /// maximum and then writes past it: without one, two creates racing on the
  /// same device could read the same maximum and collide on the `UNIQUE
  /// (task_number)` constraint.
  Future<TaskRow> create({
    String? projectId,
    required String title,
    String? notes,
    TaskStatus status = TaskStatus.notStarted,
    Priority priority = Priority.medium,
    LocalDate? dueDate,
    LocalDate? scheduledDate,
    int position = 0,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }

    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      final taskNumber = await _numbers.next();

      await _db.into(_db.tasks).insert(
            TasksCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              projectId: Value(projectId),
              taskNumber: taskNumber,
              title: title,
              notes: Value(notes),
              status: status,
              priority: priority,
              dueDate: Value(dueDate),
              scheduledDate: Value(scheduledDate),
              position: Value(position),
            ),
          );
      return (await find(id))!;
    });
  }

  /// The live task with [id], or null if it does not exist or is tombstoned.
  Future<TaskRow?> find(String id) => (_db.select(_db.tasks)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live task in [projectId], ordered by position.
  ///
  /// [projectId] null returns tasks that belong to **no** project — the
  /// inbox/someday case — never every task regardless of project. An
  /// unfiltered listing is a different query and should ask for one
  /// explicitly rather than this silently becoming it.
  Future<List<TaskRow>> listForProject(String? projectId) {
    final query = _db.select(_db.tasks)
      ..where(
        (t) =>
            (projectId == null
                ? t.projectId.isNull()
                : t.projectId.equals(projectId)) &
            t.deletedAt.isNull(),
      )
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    return query.get();
  }

  /// Every live, unfinished task due on or before [today], most urgent first.
  ///
  /// "Unfinished" means status other than `completed` and `cancelled`. Tasks
  /// with no due date are not included: overdue is a statement about a date.
  /// Ordered by due date, then priority rank (most urgent first), then
  /// `position`.
  ///
  /// The comparison is on the stored ISO text, which sorts lexicographically in
  /// calendar order (see `LocalDateConverter`), so no `DateTime` is involved
  /// and the result cannot shift with the device timezone.
  Future<List<TaskRow>> listDueOrOverdue(LocalDate today) =>
      _dueOrOverdueQuery(today).get();

  /// [listDueOrOverdue] as a live stream: emits the current result, then again
  /// whenever a write to `tasks` changes it (a task completed, deleted, moved
  /// to another date, or created). Same filter and ordering as the one-shot.
  Stream<List<TaskRow>> watchDueOrOverdue(LocalDate today) =>
      _dueOrOverdueQuery(today).watch();

  /// Live count of tasks that were completed at or after [sinceMillis] and are
  /// due on or before [dueOnOrBefore]. The Today screen uses it to tell "all
  /// done" (work was finished today) from "nothing due".
  ///
  /// [sinceMillis] is a UTC instant; the caller derives it from the start of
  /// the local day, since only the caller knows the device's timezone.
  Stream<int> watchCompletedSince({
    required LocalDate dueOnOrBefore,
    required int sinceMillis,
  }) {
    final count = _db.tasks.id.count();
    final query = _db.selectOnly(_db.tasks)
      ..addColumns([count])
      ..where(
        _db.tasks.deletedAt.isNull() &
            _db.tasks.status.equalsValue(TaskStatus.completed) &
            _db.tasks.dueDate.isNotNull() &
            _db.tasks.dueDate
                .isSmallerOrEqual(Variable<String>(dueOnOrBefore.toString())) &
            _db.tasks.completedAt.isBiggerOrEqualValue(sinceMillis),
      );
    return query.map((row) => row.read(count) ?? 0).watchSingle();
  }

  /// Live "does any live task exist at all", in any status. Distinguishes a
  /// brand-new install from one where everything is simply not due.
  Stream<bool> watchHasAnyTask() {
    final query = _db.select(_db.tasks)
      ..where((t) => t.deletedAt.isNull())
      ..limit(1);
    return query.watch().map((rows) => rows.isNotEmpty);
  }

  SimpleSelectStatement<$TasksTable, TaskRow> _dueOrOverdueQuery(
    LocalDate today,
  ) {
    return _db.select(_db.tasks)
      ..where(
        (t) =>
            t.deletedAt.isNull() &
            t.dueDate.isNotNull() &
            t.dueDate.isSmallerOrEqual(Variable<String>(today.toString())) &
            t.status.isNotInValues([
              TaskStatus.completed,
              TaskStatus.cancelled,
            ]),
      )
      ..orderBy([
        (t) => OrderingTerm.asc(t.dueDate),
        (t) => OrderingTerm.asc(_priorityRank(t)),
        (t) => OrderingTerm.asc(t.position),
        (t) => OrderingTerm.asc(t.taskNumber),
      ]);
  }

  /// Priority as its rank (0 most urgent), so SQL orders by urgency rather
  /// than by the alphabetical order of the stored text.
  Expression<int> _priorityRank($TasksTable t) {
    return CustomExpression<int>(
      "CASE ${t.priority.name} WHEN 'very_high' THEN 0 WHEN 'high' THEN 1 "
      "WHEN 'medium' THEN 2 WHEN 'low' THEN 3 ELSE 4 END",
    );
  }

  /// Moves [id] to [status], keeping `completed_at` consistent with it:
  /// stamped with now when completing, cleared when reopening.
  ///
  /// Re-selecting `completed` keeps an existing `completed_at` rather than
  /// moving it, so completing an already-completed task does not rewrite when
  /// it was finished.
  Future<TaskRow> setStatus(String id, TaskStatus status) {
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }
      final Value<int?> completedAt;
      if (status == TaskStatus.completed) {
        completedAt = Value(existing.completedAt ?? _sync.nowMillis);
      } else {
        completedAt = const Value(null);
      }
      return update(id, status: Value(status), completedAt: completedAt);
    });
  }

  /// Applies a partial edit, re-stamping the tracking columns.
  ///
  /// Every field defaults to [Value.absent], Drift's own "leave unchanged"
  /// marker, so a caller that means to change only the title cannot
  /// accidentally null out everything else. To clear a nullable field on
  /// purpose, pass `Value(null)` explicitly — that is a different thing from
  /// not mentioning the field at all, and the two must stay distinguishable.
  ///
  /// Throws [StateError] if [id] does not exist or is already tombstoned:
  /// editing a deleted task must never be the thing that silently revives it.
  Future<TaskRow> update(
    String id, {
    Value<String?> projectId = const Value.absent(),
    Value<String> title = const Value.absent(),
    Value<String?> notes = const Value.absent(),
    Value<TaskStatus> status = const Value.absent(),
    Value<Priority> priority = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
    Value<LocalDate?> scheduledDate = const Value.absent(),
    Value<int?> completedAt = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    if (title.present && (title.value.trim().isEmpty)) {
      throw ArgumentError.value(title.value, 'title', 'cannot be blank');
    }

    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Task $id does not exist or is deleted.');
      }

      final stamp = _sync.stamp();
      await (_db.update(_db.tasks)..where((t) => t.id.equals(id))).write(
        TasksCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          projectId: projectId,
          title: title,
          notes: notes,
          status: status,
          priority: priority,
          dueDate: dueDate,
          scheduledDate: scheduledDate,
          completedAt: completedAt,
          position: position,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Soft-deletes [id] and everything the dependency graph says a task owns —
  /// its subtasks, tags and recurrence rule — in one causally-coherent
  /// subtree. Never a SQL `DELETE`; see `tombstones.dart` for why a physical
  /// cascade would lose the delete on every other device.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('tasks', id);

  late final TaskNumberAllocator _numbers = TaskNumberAllocator(_db, _sync);
}
