/// The task-tag repository, for the `task_tags` membership table.
///
/// A membership row, not a bare pair of foreign keys — see `Tags` in
/// `tables.dart` for why: without its own tombstone, removing a tag on one
/// device would lose to a stale addition on another and the tag would
/// silently reappear. That is also why this repository does not offer a
/// "set the tags for this task" bulk replace: each add and each remove is
/// its own tombstoned event, which a bulk diff-and-replace would collapse
/// into one, losing the causal history a merge needs.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `task_tags` table.
final class TaskTagRepository {
  TaskTagRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// Tags [tagId] onto [taskId]. Returns the existing membership row rather
  /// than a duplicate if the pair is already tagged — the `UNIQUE (task_id,
  /// tag_id)` constraint means a second insert would fail, and "tag it again"
  /// is not a meaningful distinct action for the caller to have to guard
  /// against itself.
  Future<TaskTagRow> add(
      {required String taskId, required String tagId}) async {
    final existing = await _findPair(taskId, tagId);
    if (existing != null) return existing;

    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.taskTags).insert(
          TaskTagsCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            taskId: taskId,
            tagId: tagId,
          ),
        );
    return (await find(id))!;
  }

  /// Removes [tagId] from [taskId]. A no-op if the pair is not currently
  /// tagged, rather than an error — removing a tag that is already gone is
  /// not a failure from the caller's point of view.
  Future<void> remove({required String taskId, required String tagId}) async {
    final existing = await _findPair(taskId, tagId);
    if (existing == null) return;
    await _tombstones.softDelete('task_tags', existing.id);
  }

  Future<TaskTagRow?> find(String id) => (_db.select(_db.taskTags)
        ..where((tt) => tt.id.equals(id) & tt.deletedAt.isNull()))
      .getSingleOrNull();

  Future<TaskTagRow?> _findPair(String taskId, String tagId) =>
      (_db.select(_db.taskTags)
            ..where(
              (tt) =>
                  tt.taskId.equals(taskId) &
                  tt.tagId.equals(tagId) &
                  tt.deletedAt.isNull(),
            ))
          .getSingleOrNull();

  /// Every live tag id attached to [taskId].
  Future<List<String>> tagIdsForTask(String taskId) async {
    final query = _db.select(_db.taskTags)
      ..where((tt) => tt.taskId.equals(taskId) & tt.deletedAt.isNull());
    final rows = await query.get();
    return [for (final row in rows) row.tagId];
  }

  /// Every live task id carrying [tagId].
  Future<List<String>> taskIdsForTag(String tagId) async {
    final query = _db.select(_db.taskTags)
      ..where((tt) => tt.tagId.equals(tagId) & tt.deletedAt.isNull());
    final rows = await query.get();
    return [for (final row in rows) row.taskId];
  }
}
