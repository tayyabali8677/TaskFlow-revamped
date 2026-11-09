/// Task relations (P7-T05, S-32): related, duplicate, parent of, blocked by.
///
/// A relation is a Class 5 membership row with a deterministic id
/// (`taskRelationId`: from, to, kind). Linking twice, on one device or two, is
/// one row; unlinking is a tombstone and linking again revives it. Deleting
/// either task tombstones the relation (two cascading edges), and undoing the
/// task delete brings it back while the other end is alive.
///
/// `related` and `duplicate` are symmetric and stored ONCE, with the smaller
/// task id first (a CHECK enforces the orientation), so "A related to B" and
/// "B related to A" cannot be two rows. `parent_of` and `blocked_by` are
/// directed and refuse a cycle on this device (two devices can still each add
/// one half; readers use [dependencyEdges] and do not loop on it).
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../tables/tables_p7.dart';
import 'live_read.dart';
import 'p7_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Why a relation was refused.
enum RelationRefusal { sameTask, unknownKind, taskMissing, wouldCycle }

/// Thrown before anything is written.
final class RelationRefused extends StateError {
  RelationRefused(this.reason, String message) : super(message);

  final RelationRefusal reason;
}

/// A relation as seen from one task.
final class TaskRelationView {
  const TaskRelationView({
    required this.row,
    required this.otherTaskId,
    required this.outgoing,
  });

  final TaskRelationRow row;

  /// The task at the other end.
  final String otherTaskId;

  /// True when the viewed task is `from_task_id`. Meaningless for a symmetric
  /// kind.
  final bool outgoing;

  String get kind => row.kind;
}

/// Reads and writes `task_relations`.
final class TaskRelationRepository {
  TaskRelationRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  static const _symmetric = {'related', 'duplicate'};

  /// Whether [kind] reads the same from both ends.
  static bool isSymmetric(String kind) => _symmetric.contains(kind);

  /// Links [fromTaskId] to [toTaskId] as [kind] (`blocked_by`: from is blocked
  /// by to; `parent_of`: from is the parent of to). Idempotent: an existing
  /// live link is returned, a removed one is revived.
  Future<TaskRelationRow> add(
    String fromTaskId,
    String toTaskId,
    String kind,
  ) {
    if (!taskRelationKinds.contains(kind)) {
      throw RelationRefused(
          RelationRefusal.unknownKind, '"$kind" is not a relation kind.');
    }
    if (fromTaskId == toTaskId) {
      throw RelationRefused(
          RelationRefusal.sameTask, 'A task cannot be related to itself.');
    }
    var from = fromTaskId;
    var to = toTaskId;
    if (isSymmetric(kind) && from.compareTo(to) > 0) {
      (from, to) = (to, from);
    }
    return _db.transaction(() async {
      for (final t in [from, to]) {
        if (!await _liveTask(t)) {
          throw RelationRefused(
              RelationRefusal.taskMissing, 'Task $t does not exist.');
        }
      }
      final id = taskRelationId(from, to, kind);
      final existing = await _any(id);
      if (existing != null && existing.deletedAt == null) return existing;
      if (!isSymmetric(kind) && await _reaches(kind, to, from)) {
        throw RelationRefused(
          RelationRefusal.wouldCycle,
          'That would make "$kind" circular.',
        );
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.taskRelations).insert(
              TaskRelationsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                fromTaskId: from,
                toTaskId: to,
                kind: kind,
              ),
            );
      } else {
        await (_db.update(_db.taskRelations)..where((r) => r.id.equals(id)))
            .write(
          TaskRelationsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
          ),
        );
      }
      return (await _any(id))!;
    });
  }

  /// Whether [start] reaches [goal] along live [kind] edges.
  Future<bool> _reaches(String kind, String start, String goal) async {
    final seen = <String>{start};
    final queue = [start];
    while (queue.isNotEmpty) {
      final node = queue.removeLast();
      if (node == goal) return true;
      final rows = await _db.customSelect(
        'SELECT to_task_id AS t FROM task_relations WHERE from_task_id = ? '
        'AND kind = ? AND deleted_at IS NULL',
        variables: [Variable<String>(node), Variable<String>(kind)],
        readsFrom: {_db.taskRelations},
      ).get();
      for (final r in rows) {
        final next = r.read<String>('t');
        if (seen.add(next)) queue.add(next);
      }
    }
    return false;
  }

  /// Removes the live link between the two tasks of [kind]. Returns what the
  /// undo needs, or null when there was none.
  Future<SubtreeCounts?> remove(
    String fromTaskId,
    String toTaskId,
    String kind,
  ) async {
    var from = fromTaskId;
    var to = toTaskId;
    if (isSymmetric(kind) && from.compareTo(to) > 0) {
      (from, to) = (to, from);
    }
    final id = taskRelationId(from, to, kind);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return null;
    return _tombstones.softDelete('task_relations', id);
  }

  /// Undoes [remove]; [expectedHlc] is `SubtreeCounts.deleteHlc`.
  Future<SubtreeCounts> restore(
    String fromTaskId,
    String toTaskId,
    String kind, {
    required String expectedHlc,
  }) {
    var from = fromTaskId;
    var to = toTaskId;
    if (isSymmetric(kind) && from.compareTo(to) > 0) {
      (from, to) = (to, from);
    }
    return _tombstones.restore(
      'task_relations',
      taskRelationId(from, to, kind),
      expectedHlc: expectedHlc,
    );
  }

  Future<TaskRelationRow?> _any(String id) =>
      (_db.select(_db.taskRelations)..where((r) => r.id.equals(id)))
          .getSingleOrNull();

  Future<bool> _liveTask(String id) async => (await _db.customSelect(
        'SELECT 1 FROM tasks WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;

  /// Every live relation of [taskId] whose other end is a live task, oldest
  /// first.
  Future<List<TaskRelationView>> relationsOf(String taskId) async {
    final rows = await _db.customSelect(
      'SELECT r.* FROM task_relations r '
      'JOIN tasks a ON a.id = r.from_task_id AND a.deleted_at IS NULL '
      'JOIN tasks b ON b.id = r.to_task_id AND b.deleted_at IS NULL '
      'WHERE (r.from_task_id = ?1 OR r.to_task_id = ?1) '
      'AND r.deleted_at IS NULL ORDER BY r.updated_at, r.id',
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.taskRelations, _db.tasks},
    ).get();
    return [
      for (final r in rows)
        () {
          final row = _db.taskRelations.map(r.data);
          final outgoing = row.fromTaskId == taskId;
          return TaskRelationView(
            row: row,
            otherTaskId: outgoing ? row.toTaskId : row.fromTaskId,
            outgoing: outgoing,
          );
        }(),
    ];
  }

  /// The open tasks that block [taskId] (it is `blocked_by` them): the live
  /// tasks at the far end of its `blocked_by` links that are not completed or
  /// cancelled.
  Future<List<TaskRow>> openBlockersOf(String taskId) async {
    final rows = await _db.customSelect(
      'SELECT t.* FROM task_relations r JOIN tasks t ON t.id = r.to_task_id '
      "WHERE r.from_task_id = ? AND r.kind = 'blocked_by' "
      'AND r.deleted_at IS NULL AND t.deleted_at IS NULL '
      "AND t.status NOT IN ('completed', 'cancelled') ORDER BY t.title, t.id",
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.taskRelations, _db.tasks},
    ).get();
    return [for (final r in rows) _db.tasks.map(r.data)];
  }

  /// Live query: the edges of one relation [kind] between live tasks as
  /// (from, to) pairs, sorted. For `blocked_by` the first is the blocked
  /// task; for `parent_of` the first is the parent. Re-emits when a relation
  /// or a task changes.
  Stream<List<({String from, String to})>> watchEdges(String kind) {
    Future<List<({String from, String to})>> read() async {
      final rows = await _db.customSelect(
        'SELECT r.from_task_id AS f, r.to_task_id AS t FROM task_relations r '
        'JOIN tasks a ON a.id = r.from_task_id AND a.deleted_at IS NULL '
        'JOIN tasks b ON b.id = r.to_task_id AND b.deleted_at IS NULL '
        'WHERE r.kind = ? AND r.deleted_at IS NULL '
        'ORDER BY r.from_task_id, r.to_task_id',
        variables: [Variable<String>(kind)],
        readsFrom: {_db.taskRelations, _db.tasks},
      ).get();
      return [
        for (final r in rows)
          (from: r.read<String>('f'), to: r.read<String>('t')),
      ];
    }

    return liveRead(_db, [_db.taskRelations, _db.tasks], read);
  }

  /// Every live `blocked_by` edge between live tasks (from is blocked by to):
  /// the dependency graph (S-32).
  Future<List<({String blocked, String blocker})>> dependencyEdges() async {
    final rows = await _db.customSelect(
      'SELECT r.from_task_id AS f, r.to_task_id AS t FROM task_relations r '
      'JOIN tasks a ON a.id = r.from_task_id AND a.deleted_at IS NULL '
      'JOIN tasks b ON b.id = r.to_task_id AND b.deleted_at IS NULL '
      "WHERE r.kind = 'blocked_by' AND r.deleted_at IS NULL "
      'ORDER BY r.from_task_id, r.to_task_id',
      readsFrom: {_db.taskRelations, _db.tasks},
    ).get();
    return [
      for (final r in rows)
        (blocked: r.read<String>('f'), blocker: r.read<String>('t')),
    ];
  }
}
