/// Assignees and `tasks.assignee_id` (P7-T05).
///
/// A person in the single-user "people" list (D-05). A task points at one
/// through a SOFT reference (no foreign key, no edge; see the column), so:
///
/// * deleting an assignee KEEPS its tasks and clears the link on each of them
///   in the same transaction ([AssigneeDeletion] remembers which, with the
///   clock the clear left, so the undo puts the link back only on a task nobody
///   has touched since);
/// * a concurrent assignment on another device can still leave a task pointing
///   at a deleted assignee; every read here treats that as unassigned.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// What deleting an assignee did, for its undo.
final class AssigneeDeletion {
  const AssigneeDeletion(this.counts, this.unassignedTaskHlcs);

  final SubtreeCounts counts;

  /// Each task that was unassigned, with the hlc the unassign left on it.
  final Map<String, String> unassignedTaskHlcs;
}

/// What one assignment changed, for its undo.
final class AssignChange {
  const AssignChange({
    required this.taskId,
    required this.previousAssigneeId,
    required this.hlc,
  });

  final String taskId;
  final String? previousAssigneeId;

  /// The task's clock after the change; the undo applies only while it holds.
  final String hlc;
}

/// Reads and writes `assignees` and the `tasks.assignee_id` link.
final class AssigneeRepository {
  AssigneeRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<AssigneeRow> create({
    required String name,
    String? avatar,
    String? colour,
    int? position,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.assignees).insert(
            AssigneesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: trimmed,
              avatar: Value(avatar),
              colour: Value(colour),
              position: Value(position ?? await _nextPosition()),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<int> _nextPosition() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM assignees '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.assignees},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<AssigneeRow?> find(String id) => (_db.select(_db.assignees)
        ..where((a) => a.id.equals(id) & a.deletedAt.isNull()))
      .getSingleOrNull();

  Future<List<AssigneeRow>> list() => (_db.select(_db.assignees)
        ..where((a) => a.deletedAt.isNull())
        ..orderBy([
          (a) => OrderingTerm.asc(a.position),
          (a) => OrderingTerm.asc(a.name),
          (a) => OrderingTerm.asc(a.id),
        ]))
      .get();

  Future<AssigneeRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> avatar = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }
    return _db.transaction(() async {
      if (await find(id) == null) {
        throw StateError('Assignee $id does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.assignees)..where((a) => a.id.equals(id))).write(
        AssigneesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name.present ? Value(name.value.trim()) : const Value.absent(),
          avatar: avatar,
          colour: colour,
          position: position,
        ),
      );
      return (await find(id))!;
    });
  }

  // ── the link on a task ──────────────────────────────────────────────────

  /// Gives [taskId] to [assigneeId], or to nobody (null). Writes nothing when
  /// the task already has that value. Returns what the undo needs, or null
  /// when nothing changed.
  Future<AssignChange?> assign(String taskId, String? assigneeId) {
    return _db.transaction(() async {
      final task = await _liveTask(taskId);
      if (task == null) {
        throw StateError('Task $taskId does not exist or is deleted.');
      }
      if (assigneeId != null && await find(assigneeId) == null) {
        throw ArgumentError.value(
            assigneeId, 'assigneeId', 'is not a live assignee');
      }
      if (task.assigneeId == assigneeId) return null;
      final hlc = await _writeLink(taskId, assigneeId);
      return AssignChange(
        taskId: taskId,
        previousAssigneeId: task.assigneeId,
        hlc: hlc,
      );
    });
  }

  /// Undoes [assign]: puts the previous assignee back, only while the task
  /// still carries the clock [change] left. Returns whether it did.
  Future<bool> undoAssign(AssignChange change) {
    return _db.transaction(() async {
      final task = await _liveTask(change.taskId);
      if (task == null || task.hlc != change.hlc) return false;
      final previous = change.previousAssigneeId;
      if (previous != null && await find(previous) == null) return false;
      await _writeLink(change.taskId, previous);
      return true;
    });
  }

  Future<TaskRow?> _liveTask(String id) => (_db.select(_db.tasks)
        ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
      .getSingleOrNull();

  /// One stamped write of the link; returns the new clock.
  Future<String> _writeLink(String taskId, String? assigneeId) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        assigneeId: Value(assigneeId),
      ),
    );
    return stamp.hlcSql;
  }

  /// The assignee of [taskId], or null when unassigned, or when the assignee
  /// is deleted or missing.
  Future<AssigneeRow?> assigneeOf(String taskId) async {
    final task = await _liveTask(taskId);
    final id = task?.assigneeId;
    return id == null ? null : find(id);
  }

  /// The live tasks given to [assigneeId], by title.
  Future<List<TaskRow>> tasksOf(String assigneeId) async {
    final rows = await _db.customSelect(
      'SELECT * FROM tasks WHERE assignee_id = ? AND deleted_at IS NULL '
      'ORDER BY title, id',
      variables: [Variable<String>(assigneeId)],
      readsFrom: {_db.tasks},
    ).get();
    return [for (final r in rows) _db.tasks.map(r.data)];
  }

  /// How many live tasks each live assignee has (an assignee with none is
  /// listed with zero).
  Future<Map<String, int>> taskCounts() async {
    final rows = await _db.customSelect(
      'SELECT a.id AS id, COUNT(t.id) AS n FROM assignees a '
      'LEFT JOIN tasks t ON t.assignee_id = a.id AND t.deleted_at IS NULL '
      'WHERE a.deleted_at IS NULL GROUP BY a.id',
      readsFrom: {_db.assignees, _db.tasks},
    ).get();
    return {for (final r in rows) r.read<String>('id'): r.read<int>('n')};
  }

  // ── delete ──────────────────────────────────────────────────────────────

  /// How many live tasks deleting [id] would unassign.
  Future<int> deleteCount(String id) async => (await tasksOf(id)).length;

  /// Deletes an assignee and unassigns its tasks, in one transaction. The
  /// tasks stay.
  Future<AssigneeDeletion> delete(String id) {
    return _db.transaction(() async {
      final unassigned = <String, String>{};
      for (final task in await tasksOf(id)) {
        unassigned[task.id] = await _writeLink(task.id, null);
      }
      final counts = await _tombstones.softDelete('assignees', id);
      return AssigneeDeletion(counts, unassigned);
    });
  }

  /// Undoes [delete]: revives the assignee, then re-links each task that was
  /// unassigned and has not changed since. Returns the ids it re-linked.
  Future<List<String>> restore(String id, AssigneeDeletion deletion) {
    return _db.transaction(() async {
      await _tombstones.restore(
        'assignees',
        id,
        expectedHlc: deletion.counts.deleteHlc!,
      );
      final relinked = <String>[];
      for (final e in deletion.unassignedTaskHlcs.entries) {
        final task = await _liveTask(e.key);
        if (task == null || task.hlc != e.value) continue;
        await _writeLink(e.key, id);
        relinked.add(e.key);
      }
      return relinked;
    });
  }
}
