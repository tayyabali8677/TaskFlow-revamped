/// The daily routine: items and what was logged for them each day (P4-T06).
///
/// A routine log is one row per (item, date) with the deterministic id
/// `routineLogId`. It is Class 1 on purpose (plan D-7): a counter has to be
/// editable, so a write replaces `value` and two devices counting the same day
/// keep the later write rather than adding. Removing a log tombstones that
/// row; setting a value again REVIVES it (same id, new clock).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'life_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// One item's state on one day, derived.
final class RoutineDayEntry {
  const RoutineDayEntry({required this.item, required this.value});

  final RoutineItemRow item;

  /// What is logged, 0 when nothing is.
  final int value;

  /// Done when the value reaches the target.
  bool get complete => value >= item.target;

  /// A counter past its target (a check never exceeds 1).
  bool get overTarget => value > item.target;

  /// Progress toward the target, 0..1.
  double get fraction =>
      item.target <= 0 ? 0 : (value / item.target).clamp(0, 1).toDouble();
}

/// A day of the routine, derived from the entries.
final class RoutineDay {
  const RoutineDay(this.date, this.entries);

  final LocalDate date;
  final List<RoutineDayEntry> entries;

  int get completeCount => entries.where((e) => e.complete).length;

  /// Share of items done, 0..1; 0 for a day with no items (not 100).
  double get completion => entries.isEmpty ? 0 : completeCount / entries.length;
}

/// Reads and writes `routine_items` and `routine_logs`.
final class RoutineRepository {
  RoutineRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ── items ───────────────────────────────────────────────────────────────

  /// Creates an item. A `check` item always has target 1; a `counter` needs
  /// [target] >= 1.
  Future<RoutineItemRow> createItem({
    required String name,
    String kind = 'check',
    int target = 1,
    String? icon,
    String? colour,
    int? position,
  }) {
    _checkName(name);
    _checkKind(kind);
    if (target < 1) throw ArgumentError.value(target, 'target', '< 1');
    return _db.transaction(() async {
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.routineItems).insert(
            RoutineItemsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              name: name,
              kind: Value(kind),
              target: Value(kind == 'check' ? 1 : target),
              icon: Value(icon),
              colour: Value(colour),
              position: Value(position ?? await _nextPosition()),
            ),
          );
      return (await findItem(id))!;
    });
  }

  Future<int> _nextPosition() async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM routine_items '
      'WHERE deleted_at IS NULL',
      readsFrom: {_db.routineItems},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<RoutineItemRow?> findItem(String id) => (_db.select(_db.routineItems)
        ..where((i) => i.id.equals(id) & i.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live items by position; archived ones only with [includeArchived].
  Future<List<RoutineItemRow>> listItems({bool includeArchived = false}) =>
      _itemsQuery(includeArchived).get();

  Stream<List<RoutineItemRow>> watchItems({bool includeArchived = false}) =>
      _itemsQuery(includeArchived).watch();

  SimpleSelectStatement<$RoutineItemsTable, RoutineItemRow> _itemsQuery(
    bool includeArchived,
  ) =>
      _db.select(_db.routineItems)
        ..where((i) =>
            i.deletedAt.isNull() &
            (includeArchived ? const Constant(true) : i.archived.equals(false)))
        ..orderBy([
          (i) => OrderingTerm.asc(i.position),
          (i) => OrderingTerm.asc(i.name),
          (i) => OrderingTerm.asc(i.id),
        ]);

  /// Edits the given fields; a change that alters nothing is not stamped.
  /// Turning an item into a `check` forces its target to 1.
  Future<RoutineItemRow> updateItem(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String> kind = const Value.absent(),
    Value<int> target = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<String?> colour = const Value.absent(),
  }) {
    if (name.present) _checkName(name.value);
    if (kind.present) _checkKind(kind.value);
    if (target.present && target.value < 1) {
      throw ArgumentError.value(target.value, 'target', '< 1');
    }
    return _db.transaction(() async {
      final existing = await findItem(id);
      if (existing == null) {
        throw StateError('Routine item $id does not exist or is deleted.');
      }
      final newKind = kind.present ? kind.value : existing.kind;
      final newTarget = newKind == 'check'
          ? 1
          : (target.present ? target.value : existing.target);
      final changed = (name.present && name.value != existing.name) ||
          newKind != existing.kind ||
          newTarget != existing.target ||
          (icon.present && icon.value != existing.icon) ||
          (colour.present && colour.value != existing.colour);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.routineItems)..where((i) => i.id.equals(id))).write(
        RoutineItemsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name,
          kind: Value(newKind),
          target: Value(newTarget),
          icon: icon,
          colour: colour,
        ),
      );
      return (await findItem(id))!;
    });
  }

  Future<RoutineItemRow> archiveItem(String id) => _setArchived(id, true);

  Future<RoutineItemRow> unarchiveItem(String id) => _setArchived(id, false);

  Future<RoutineItemRow> _setArchived(String id, bool archived) {
    return _db.transaction(() async {
      final existing = await findItem(id);
      if (existing == null) {
        throw StateError('Routine item $id does not exist or is deleted.');
      }
      if (existing.archived == archived) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.routineItems)..where((i) => i.id.equals(id))).write(
        RoutineItemsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          archived: Value(archived),
        ),
      );
      return (await findItem(id))!;
    });
  }

  /// Gives the items in [orderedIds] the positions 0..n-1 in that order, in
  /// one transaction with one clock reading; unmoved items are not rewritten.
  Future<void> reorder(List<String> orderedIds) {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.routineItems)
            ..where((i) => i.id.isIn(orderedIds) & i.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(
            missing, 'orderedIds', 'are not live routine items');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.routineItems)
              ..where((r) => r.id.equals(orderedIds[i])))
            .write(
          RoutineItemsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  /// What deleting [id] would tombstone (the item and its logs).
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('routine_items', id);

  /// Soft-deletes the item with all its logs in one transaction.
  Future<SubtreeCounts> deleteItem(String id) =>
      _tombstones.softDelete('routine_items', id);

  /// Undoes [deleteItem] ([expectedHlc] is `SubtreeCounts.deleteHlc`).
  Future<SubtreeCounts> restoreItem(String id, {required String expectedHlc}) =>
      _tombstones.restore('routine_items', id, expectedHlc: expectedHlc);

  // ── logs ────────────────────────────────────────────────────────────────

  /// Sets what is logged for [itemId] on [date]. One row per item and day: it
  /// is created, edited in place, or revived if it had been removed. A write
  /// that changes nothing is not stamped. A `check` item stores 0 or 1.
  ///
  /// Throws [ArgumentError] for a negative [value] and [StateError] when the
  /// item is not live.
  Future<RoutineLogRow> setValue(String itemId, LocalDate date, int value) {
    if (value < 0) throw ArgumentError.value(value, 'value', '< 0');
    return _db.transaction(() async {
      final item = await findItem(itemId);
      if (item == null) {
        throw StateError('Routine item $itemId does not exist or is deleted.');
      }
      final v = item.kind == 'check' ? (value > 0 ? 1 : 0) : value;
      final id = routineLogId(itemId, date);
      final existing = await _logAny(id);
      if (existing != null &&
          existing.deletedAt == null &&
          existing.value == v) {
        return existing;
      }
      final stamp = _sync.stamp();
      if (existing == null) {
        await _db.into(_db.routineLogs).insert(
              RoutineLogsCompanion.insert(
                id: id,
                hlc: stamp.hlcSql,
                updatedAt: stamp.updatedAt,
                lastDeviceId: stamp.deviceSql,
                itemId: itemId,
                date: date,
                value: Value(v),
              ),
            );
      } else {
        await (_db.update(_db.routineLogs)..where((l) => l.id.equals(id)))
            .write(
          RoutineLogsCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            deletedAt: const Value(null),
            value: Value(v),
          ),
        );
      }
      return (await _logAny(id))!;
    });
  }

  /// Adds [by] to the day's value.
  Future<RoutineLogRow> increment(String itemId, LocalDate date,
          {int by = 1}) =>
      _step(itemId, date, by);

  /// Subtracts [by] from the day's value, never below 0.
  Future<RoutineLogRow> decrement(String itemId, LocalDate date,
          {int by = 1}) =>
      _step(itemId, date, -by);

  Future<RoutineLogRow> _step(String itemId, LocalDate date, int delta) {
    return _db.transaction(() async {
      final current = await valueOn(itemId, date);
      final next = current + delta;
      return setValue(itemId, date, next < 0 ? 0 : next);
    });
  }

  /// Removes the day's log (a tombstone). Returns whether there was one.
  Future<bool> clear(String itemId, LocalDate date) {
    return _db.transaction(() async {
      final id = routineLogId(itemId, date);
      final existing = await _logAny(id);
      if (existing == null || existing.deletedAt != null) return false;
      await _tombstones.softDelete('routine_logs', id);
      return true;
    });
  }

  Future<RoutineLogRow?> _logAny(String id) =>
      (_db.select(_db.routineLogs)..where((l) => l.id.equals(id)))
          .getSingleOrNull();

  /// The value logged for [itemId] on [date]; 0 when nothing is.
  Future<int> valueOn(String itemId, LocalDate date) async {
    final row = await (_db.select(_db.routineLogs)
          ..where((l) =>
              l.id.equals(routineLogId(itemId, date)) & l.deletedAt.isNull()))
        .getSingleOrNull();
    return row?.value ?? 0;
  }

  /// Live logs in [from]..[to] (inclusive), oldest first; one item's with
  /// [itemId].
  Future<List<RoutineLogRow>> logsBetween(
    LocalDate from,
    LocalDate to, {
    String? itemId,
  }) =>
      _logsQuery(from, to, itemId).get();

  Stream<List<RoutineLogRow>> watchLogsBetween(
    LocalDate from,
    LocalDate to, {
    String? itemId,
  }) =>
      _logsQuery(from, to, itemId).watch();

  SimpleSelectStatement<$RoutineLogsTable, RoutineLogRow> _logsQuery(
    LocalDate from,
    LocalDate to,
    String? itemId,
  ) =>
      _db.select(_db.routineLogs)
        ..where((l) =>
            l.deletedAt.isNull() &
            l.date.isBiggerOrEqual(Variable<String>(from.toString())) &
            l.date.isSmallerOrEqual(Variable<String>(to.toString())) &
            (itemId == null ? const Constant(true) : l.itemId.equals(itemId)))
        ..orderBy([
          (l) => OrderingTerm.asc(l.date),
          (l) => OrderingTerm.asc(l.itemId),
        ]);

  /// [date] of the routine: every live, non-archived item with its value.
  Future<RoutineDay> day(LocalDate date) async {
    final items = await listItems();
    final values = {
      for (final l in await logsBetween(date, date)) l.itemId: l.value,
    };
    return RoutineDay(date, [
      for (final i in items) RoutineDayEntry(item: i, value: values[i.id] ?? 0),
    ]);
  }

  /// [day] as a live stream.
  Stream<RoutineDay> watchDay(LocalDate date) => _db
      .customSelect(
        'SELECT 1 AS watch_routine_day',
        readsFrom: {_db.routineItems, _db.routineLogs},
      )
      .watch()
      .asyncMap((_) => day(date));

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }

  static void _checkKind(String kind) {
    if (kind != 'check' && kind != 'counter') {
      throw ArgumentError.value(kind, 'kind', 'must be check or counter');
    }
  }
}
