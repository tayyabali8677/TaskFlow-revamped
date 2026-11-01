/// Allocation of device-prefixed task numbers (`A-42`), shared by the importer.
///
/// This duplicates the logic of `TaskRepository._nextTaskNumber` on purpose and
/// is slated to replace it. Extracting it from `task_repository.dart` now would
/// touch a file another lane is editing; the extraction is a mechanical
/// follow-up (see `docs/handoff/DEVIATIONS.md`).
library;

import 'package:drift/drift.dart';

import '../database.dart';
import '../repository/sync_context.dart';

/// Hands out `<prefix>-<n>` numbers for this device.
///
/// The prefix is the first two characters of the device's HLC discriminator,
/// upper-cased, exactly as `TaskRepository` derives it, so imported tasks and
/// tasks created by hand draw from the same sequence and cannot collide.
final class TaskNumberAllocator {
  TaskNumberAllocator(this._db, this._sync);

  final TaskFlowDatabase _db;
  final SyncContext _sync;

  int? _cachedMax;

  /// This device's prefix.
  String get prefix =>
      _sync.deviceId.hlcDiscriminator.substring(0, 2).toUpperCase();

  /// The next number, querying the database for the current maximum.
  ///
  /// Call inside the transaction that will insert the task.
  Future<String> next() async => '$prefix-${await _max() + 1}';

  /// The next number, from a counter cached after the first call.
  ///
  /// For bulk inserts: querying the maximum per row is a table scan, which is
  /// quadratic over a 20,000-task import. Valid only while nothing else
  /// inserts tasks on this connection, which holds inside one import
  /// transaction. Never keep an instance across transactions.
  Future<String> nextCached() async {
    final max = _cachedMax ??= await _max();
    _cachedMax = max + 1;
    return '$prefix-${max + 1}';
  }

  Future<int> _max() async {
    final row = await _db.customSelect(
      'SELECT MAX(CAST(SUBSTR(task_number, ?) AS INTEGER)) AS m '
      'FROM tasks WHERE task_number LIKE ?',
      variables: [
        Variable<int>(prefix.length + 2),
        Variable<String>('$prefix-%'),
      ],
    ).getSingle();
    return row.read<int?>('m') ?? 0;
  }
}
