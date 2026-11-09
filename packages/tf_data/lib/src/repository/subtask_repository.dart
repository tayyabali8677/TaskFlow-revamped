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

  /// The live subtasks of several tasks in one query, by task id, each list
  /// ordered by position. Tasks with none are absent.
  Future<Map<String, List<SubtaskRow>>> listForTasks(
    Iterable<String> taskIds,
  ) async {
    final ids = taskIds.toSet();
    if (ids.isEmpty) return const {};
    final rows = await (_db.select(_db.subtasks)
          ..where((s) => s.taskId.isIn(ids) & s.deletedAt.isNull())
          ..orderBy([
            (s) => OrderingTerm.asc(s.position),
            (s) => OrderingTerm.asc(s.id),
          ]))
        .get();
    final out = <String, List<SubtaskRow>>{};
    for (final r in rows) {
      (out[r.taskId] ??= []).add(r);
    }
    return out;
  }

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

  /// Flips the done flag of [id] and returns the row.
  Future<SubtaskRow> toggle(String id) async {
    final existing = await find(id);
    if (existing == null) {
      throw StateError('Subtask $id does not exist or is deleted.');
    }
    return update(id, done: Value(!existing.done));
  }

  /// Live subtasks of [taskId] by position, re-emitting on any change
  /// including soft delete.
  Stream<List<SubtaskRow>> watchForTask(String taskId) {
    final query = _db.select(_db.subtasks)
      ..where((s) => s.taskId.equals(taskId) & s.deletedAt.isNull())
      ..orderBy([(s) => OrderingTerm.asc(s.position)]);
    return query.watch();
  }

  /// Gives the subtasks in [orderedIds] positions 0..n-1 in that order, in one
  /// transaction with one clock reading; rows already in place are not
  /// rewritten. Throws [ArgumentError] on duplicates, or ids that are not live
  /// subtasks of [taskId].
  Future<void> reorder(String taskId, List<String> orderedIds) async {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.subtasks)
            ..where((s) =>
                s.taskId.equals(taskId) &
                s.id.isIn(orderedIds) &
                s.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final bad = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (bad.isNotEmpty) {
        throw ArgumentError.value(
            bad, 'orderedIds', 'are not live subtasks of $taskId');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.subtasks)
              ..where((s) => s.id.equals(orderedIds[i])))
            .write(
          SubtasksCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  /// Done / total over the live subtasks of [taskId].
  Future<SubtaskProgress> progress(String taskId) async {
    final rows = await _db.customSelect(_progressSql,
        variables: [Variable<String>(taskId)], readsFrom: {_db.subtasks}).get();
    return _parseProgress(rows.single);
  }

  /// [progress] as a live stream.
  Stream<SubtaskProgress> watchProgress(String taskId) => _db
      .customSelect(_progressSql,
          variables: [Variable<String>(taskId)], readsFrom: {_db.subtasks})
      .watch()
      .map((rows) => _parseProgress(rows.single));

  /// Progress for many tasks at once (list rows); tasks with no live
  /// subtasks are absent from the map.
  Future<Map<String, SubtaskProgress>> progressForTasks(
      Iterable<String> taskIds) async {
    final ids = taskIds.toList();
    if (ids.isEmpty) return const {};
    final rows = await _db.customSelect(
      'SELECT task_id, COUNT(*) AS total, COALESCE(SUM(done), 0) AS done '
      'FROM subtasks WHERE deleted_at IS NULL '
      'AND task_id IN (${List.filled(ids.length, '?').join(', ')}) '
      'GROUP BY task_id',
      variables: [for (final id in ids) Variable<String>(id)],
      readsFrom: {_db.subtasks},
    ).get();
    return {
      for (final r in rows)
        r.read<String>('task_id'): SubtaskProgress(
          done: r.read<int>('done'),
          total: r.read<int>('total'),
        ),
    };
  }

  static const _progressSql =
      'SELECT COUNT(*) AS total, COALESCE(SUM(done), 0) AS done '
      'FROM subtasks WHERE task_id = ? AND deleted_at IS NULL';

  SubtaskProgress _parseProgress(QueryRow r) =>
      SubtaskProgress(done: r.read<int>('done'), total: r.read<int>('total'));

  /// Soft-deletes [id]. Subtasks are leaves — see `table_registry.dart`'s
  /// `dependencyGraph`, which declares no edge with `subtasks` as a parent —
  /// so this tombstones exactly one row.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('subtasks', id);
}

/// Done / total of a task's live subtasks.
final class SubtaskProgress {
  const SubtaskProgress({required this.done, required this.total});

  final int done;
  final int total;

  /// 0..1; zero when there are no subtasks.
  double get fraction => total == 0 ? 0 : done / total;

  @override
  bool operator ==(Object other) =>
      other is SubtaskProgress && other.done == done && other.total == total;

  @override
  int get hashCode => Object.hash(done, total);

  @override
  String toString() => '$done/$total';
}
