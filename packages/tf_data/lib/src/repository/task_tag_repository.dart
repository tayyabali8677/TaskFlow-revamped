/// The task-tag repository, for the `task_tags` membership table.
///
/// A membership row, not a bare pair of foreign keys — see `Tags` in
/// `tables.dart` for why: without its own tombstone, removing a tag on one
/// device would lose to a stale addition on another and the tag would
/// silently reappear. That is also why [TaskTagRepository.setTagsForTask] is
/// a diff and not a wipe-and-reinsert: only the memberships that actually
/// change are written, each add and each remove its own row event, so the
/// causal history a merge needs survives and untouched tags are not rewritten.
library;

import 'package:drift/drift.dart';

import '../database.dart';
import 'membership_rows.dart';
import 'sync_context.dart';
import 'task_queries.dart';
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

    final id = await insertMembership(
      _db,
      _sync.stamp(),
      taskId: taskId,
      tagId: tagId,
    );
    return (await find(id))!;
  }

  /// Makes the live tags of [taskId] exactly [tagIds], writing only the
  /// difference, in one transaction.
  ///
  /// Memberships already present are untouched (no clock bump); missing ones
  /// are inserted; extra ones are tombstoned. Throws [ArgumentError], before
  /// writing anything, if the task or any tag is missing or deleted.
  Future<SetTagsResult> setTagsForTask(
    String taskId,
    Set<String> tagIds,
  ) {
    return _db.transaction(() async {
      final task = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (task == null) {
        throw ArgumentError.value(taskId, 'taskId', 'is not a live task');
      }
      if (tagIds.isNotEmpty) {
        final live = await (_db.select(_db.tags)
              ..where((t) => t.id.isIn(tagIds) & t.deletedAt.isNull()))
            .get();
        final missing = tagIds.difference({for (final t in live) t.id});
        if (missing.isNotEmpty) {
          throw ArgumentError.value(
              missing.toList(), 'tagIds', 'are not live tags');
        }
      }

      final current = await (_db.select(_db.taskTags)
            ..where((tt) => tt.taskId.equals(taskId) & tt.deletedAt.isNull()))
          .get();
      final currentIds = {for (final tt in current) tt.tagId};

      final toAdd = tagIds.difference(currentIds);
      final stamp = toAdd.isEmpty ? null : _sync.stamp();
      for (final tagId in toAdd) {
        await insertMembership(_db, stamp!, taskId: taskId, tagId: tagId);
      }
      var removed = 0;
      for (final row in current) {
        if (!tagIds.contains(row.tagId)) {
          await _tombstones.softDelete('task_tags', row.id);
          removed++;
        }
      }
      return SetTagsResult(
        added: toAdd.length,
        removed: removed,
        unchanged: currentIds.intersection(tagIds).length,
      );
    });
  }

  /// Live tags of [taskId] as rows, alphabetical; re-emits on any membership
  /// or tag change, including soft deletes.
  Stream<List<TagRow>> watchTagsForTask(String taskId) {
    final query = _db.select(_db.tags).join([
      innerJoin(_db.taskTags, _db.taskTags.tagId.equalsExp(_db.tags.id)),
    ])
      ..where(
        _db.taskTags.taskId.equals(taskId) &
            _db.taskTags.deletedAt.isNull() &
            _db.tags.deletedAt.isNull(),
      )
      ..orderBy([OrderingTerm.asc(_db.tags.name)]);
    return query.watch().map(
          (rows) => [for (final r in rows) r.readTable(_db.tags)],
        );
  }

  /// Live tags of every task as one stream: task id to its tags (alphabetical).
  /// Tasks without tags are absent. For lists, which would otherwise open one
  /// query per row; re-emits on any membership or tag change.
  Stream<Map<String, List<TagRow>>> watchTagsByTask() {
    final query = _db.select(_db.tags).join([
      innerJoin(_db.taskTags, _db.taskTags.tagId.equalsExp(_db.tags.id)),
    ])
      ..where(_db.taskTags.deletedAt.isNull() & _db.tags.deletedAt.isNull())
      ..orderBy([OrderingTerm.asc(_db.tags.name)]);
    return query.watch().map((rows) {
      final out = <String, List<TagRow>>{};
      for (final r in rows) {
        out
            .putIfAbsent(r.readTable(_db.taskTags).taskId, () => [])
            .add(r.readTable(_db.tags));
      }
      return out;
    });
  }

  /// Adds ([add] true) or removes [tagId] on every task in [taskIds], in ONE
  /// transaction, writing only real differences. Unknown tasks are
  /// [BulkFailureReason.notFound]; an unknown tag or a thrown write rolls
  /// everything back and fails every id with [BulkFailureReason.rolledBack].
  ///
  /// [onBeforeWrite] is a test seam called before each task's write.
  Future<BulkResult> bulkChangeTag(
    Set<String> taskIds,
    String tagId, {
    required bool add,
    void Function(String id)? onBeforeWrite,
  }) async {
    final order = taskIds.toList()..sort();
    try {
      return await _db.transaction(() async {
        final tag = await (_db.select(_db.tags)
              ..where((t) => t.id.equals(tagId) & t.deletedAt.isNull()))
            .getSingleOrNull();
        if (tag == null) throw ArgumentError.value(tagId, 'tagId', 'not live');
        final updated = <String>[];
        final failed = <BulkFailure>[];
        for (final id in order) {
          final task = await (_db.select(_db.tasks)
                ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
              .getSingleOrNull();
          if (task == null) {
            failed.add(BulkFailure(id, BulkFailureReason.notFound));
            continue;
          }
          onBeforeWrite?.call(id);
          if (add) {
            await this.add(taskId: id, tagId: tagId);
          } else {
            await remove(taskId: id, tagId: tagId);
          }
          updated.add(id);
        }
        return BulkResult(updated: updated, failed: failed);
      });
    } on Object catch (e) {
      return BulkResult(
        updated: const [],
        failed: [
          for (final id in order)
            BulkFailure(id, BulkFailureReason.rolledBack, '$e'),
        ],
      );
    }
  }

  /// Makes each task's tags exactly the given set, all in ONE transaction (the
  /// undo of [bulkChangeTag]). Rolls back and rethrows if any write fails.
  Future<void> restoreTags(Map<String, Set<String>> tagsByTask) =>
      _db.transaction(() async {
        for (final e in tagsByTask.entries) {
          await setTagsForTask(e.key, e.value);
        }
      });

  /// The undo of [bulkChangeTag], per task, in ONE transaction: a task's tags
  /// are put back to [before] only if they still equal [expectedNow] (what the
  /// change left). A task whose tags differ was edited elsewhere and is listed
  /// in [BulkResult.skipped], untouched.
  Future<BulkResult> restoreTagsGuarded(
    Map<String, Set<String>> before,
    Map<String, Set<String>> expectedNow,
  ) =>
      _db.transaction(() async {
        final updated = <String>[];
        final skipped = <String>[];
        for (final id in before.keys.toList()..sort()) {
          final now = (await tagIdsForTask(id)).toSet();
          final expected = expectedNow[id];
          if (expected == null ||
              now.length != expected.length ||
              !now.containsAll(expected)) {
            skipped.add(id);
            continue;
          }
          await setTagsForTask(id, before[id]!);
          updated.add(id);
        }
        return BulkResult(updated: updated, failed: const [], skipped: skipped);
      });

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

/// What [TaskTagRepository.setTagsForTask] changed.
final class SetTagsResult {
  const SetTagsResult({
    required this.added,
    required this.removed,
    required this.unchanged,
  });

  final int added;
  final int removed;
  final int unchanged;

  bool get changed => added > 0 || removed > 0;
}
