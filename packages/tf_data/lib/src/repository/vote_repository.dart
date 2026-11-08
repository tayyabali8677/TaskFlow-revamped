/// Task votes (P7-T05, S-08 "Votes").
///
/// A vote is a Class 5 membership row, one per (task, voter), with a
/// deterministic id (`taskVoteId`). Casting is a create or a revive; taking
/// back is a tombstone, so a stale cast on another device cannot revive a vote
/// that was removed after it. **The count is derived** (live rows per task,
/// below) and is never a column: two devices that each add a vote cannot lose
/// one the way a stored counter would.
///
/// The voter is the device id for a new vote (an imported voter id is kept as
/// it was), so a single person using two devices can vote twice: the old app's
/// per-browser rule, kept on purpose.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'p7_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// What one vote action changed, for its undo.
final class VoteChange {
  const VoteChange({
    required this.taskId,
    required this.voterId,
    required this.added,
    required this.hlc,
  });

  final String taskId;
  final String voterId;

  /// True for a cast, false for a removal.
  final bool added;

  /// The vote row's clock after the change; the undo applies only while it
  /// holds.
  final String hlc;
}

/// Reads and writes `task_votes`.
final class VoteRepository {
  VoteRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// The voter id this install votes as.
  String get ownVoterId => _sync.deviceId.toString();

  /// Casts [voterId]'s vote (default: this device) on [taskId]. Idempotent:
  /// returns null when the vote is already live.
  Future<VoteChange?> add(String taskId, {String? voterId}) {
    final voter = voterId ?? ownVoterId;
    return _db.transaction(() async {
      if (!await _liveTask(taskId)) {
        throw ArgumentError.value(taskId, 'taskId', 'is not a live task');
      }
      final id = taskVoteId(taskId, voter);
      final existing = await _any(id);
      if (existing != null && existing.deletedAt == null) return null;
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.taskVotes).insert(
              TaskVotesCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                taskId: taskId,
                voterId: voter,
              ),
            );
      } else {
        await (_db.update(_db.taskVotes)..where((v) => v.id.equals(id))).write(
          TaskVotesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
          ),
        );
      }
      return VoteChange(
        taskId: taskId,
        voterId: voter,
        added: true,
        hlc: stamp.hlcSql,
      );
    });
  }

  /// Takes [voterId]'s vote (default: this device) back. Null when there is
  /// no live vote.
  Future<VoteChange?> remove(String taskId, {String? voterId}) async {
    final voter = voterId ?? ownVoterId;
    final id = taskVoteId(taskId, voter);
    final existing = await _any(id);
    if (existing == null || existing.deletedAt != null) return null;
    final counts = await _tombstones.softDelete('task_votes', id);
    return VoteChange(
      taskId: taskId,
      voterId: voter,
      added: false,
      hlc: counts.deleteHlc!,
    );
  }

  /// Casts or takes back this device's vote, whichever is the other of what it
  /// is now.
  Future<VoteChange> toggle(String taskId) async =>
      (await remove(taskId)) ?? (await add(taskId))!;

  /// Undoes [change] while the vote row still carries its clock. Returns
  /// whether it did. Undoing a cast removes the vote (a new tombstone); undoing
  /// a removal restores the same row.
  Future<bool> undo(VoteChange change) async {
    final id = taskVoteId(change.taskId, change.voterId);
    final row = await _any(id);
    if (row == null || row.hlc != change.hlc) return false;
    if (change.added) {
      if (row.deletedAt != null) return false;
      await _tombstones.softDelete('task_votes', id);
    } else {
      if (row.deletedAt == null) return false;
      await _tombstones.restore('task_votes', id, expectedHlc: change.hlc);
    }
    return true;
  }

  Future<TaskVoteRow?> _any(String id) =>
      (_db.select(_db.taskVotes)..where((v) => v.id.equals(id)))
          .getSingleOrNull();

  Future<bool> _liveTask(String id) async => (await _db.customSelect(
        'SELECT 1 FROM tasks WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;

  // ── derived reads ───────────────────────────────────────────────────────

  /// The vote count of [taskId]: live rows. Derived, never stored.
  Future<int> countFor(String taskId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM task_votes WHERE task_id = ? '
      'AND deleted_at IS NULL',
      variables: [Variable<String>(taskId)],
      readsFrom: {_db.taskVotes},
    ).getSingle();
    return row.read<int>('n');
  }

  /// The vote counts of every live task that has any (a task with none is not
  /// listed). The `task_vote_counts` view of the plan, as a query.
  Future<Map<String, int>> counts() async {
    final rows = await _db.customSelect(
      'SELECT v.task_id AS id, COUNT(*) AS n FROM task_votes v '
      'JOIN tasks t ON t.id = v.task_id AND t.deleted_at IS NULL '
      'WHERE v.deleted_at IS NULL GROUP BY v.task_id',
      readsFrom: {_db.taskVotes, _db.tasks},
    ).get();
    return {for (final r in rows) r.read<String>('id'): r.read<int>('n')};
  }

  /// Whether [voterId] (default: this device) has a live vote on [taskId].
  Future<bool> hasVoted(String taskId, {String? voterId}) async {
    final row = await _any(taskVoteId(taskId, voterId ?? ownVoterId));
    return row != null && row.deletedAt == null;
  }

  /// The voters of [taskId].
  Future<List<String>> votersOf(String taskId) async {
    final rows = await (_db.select(_db.taskVotes)
          ..where((v) => v.taskId.equals(taskId) & v.deletedAt.isNull())
          ..orderBy([(v) => OrderingTerm.asc(v.voterId)]))
        .get();
    return [for (final r in rows) r.voterId];
  }
}
