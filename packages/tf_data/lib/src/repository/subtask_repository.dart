/// The subtask repository. Same pattern as `TaskRepository`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `subtasks` table.
final class SubtaskRepository {
  SubtaskRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<SubtaskRow> create({
    required String taskId,
    required String title,
    int position = 0,
  }) async {
    if (title.trim().isEmpty) {
      throw ArgumentError.value(title, 'title', 'cannot be blank');
    }

    final stamp = _sync.stamp();
    final id = Uuid.v7().toString();
    await _db.into(_db.subtasks).insert(
          SubtasksCompanion.insert(
            id: id,
            hlc: stamp.hlcSql,
            updatedAt: stamp.updatedAt,
            lastDeviceId: stamp.deviceSql,
            taskId: taskId,
            title: title,
            position: Value(position),
          ),
        );
    return (await find(id))!;
  }

  Future<SubtaskRow?> find(String id) => (_db.select(_db.subtasks)
        ..where((s) => s.id.equals(id) & s.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live subtask of [taskId], ordered by position. Unlike
  /// `TaskRepository.listForProject`, there is no "no task" case — a subtask
  /// without a task cannot exist, the column is `NOT NULL`.
  Future<List<SubtaskRow>> listForTask(String taskId) {
    final query = _db.select(_db.subtasks)
      ..where((s) => s.taskId.equals(taskId) & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.position)]);
    return query.get();
  }

  Future<SubtaskRow> update(
    String id, {
    Value<String> title = const Value.absent(),
    Value<bool> done = const Value.absent(),
    Value<int> position = const Value.absent(),
  }) async {
    if (title.present && title.value.trim().isEmpty) {
      throw ArgumentError.value(title.value, 'title', 'cannot be blank');
    }

    final existing = await find(id);
    if (existing == null) {
      throw StateError('Subtask $id does not exist or is deleted.');
    }

    final stamp = _sync.stamp();
    await (_db.update(_db.subtasks)..where((s) => s.id.equals(id))).write(
      SubtasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        title: title,
        done: done,
        position: position,
      ),
    );
    return (await find(id))!;
  }

  /// Soft-deletes [id]. Subtasks are leaves — see `table_registry.dart`'s
  /// `dependencyGraph`, which declares no edge with `subtasks` as a parent —
  /// so this tombstones exactly one row.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('subtasks', id);
}
