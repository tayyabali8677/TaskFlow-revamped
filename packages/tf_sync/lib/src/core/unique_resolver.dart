/// Uniqueness that only collides at merge time.
library;

import 'derive.dart';
import 'field_value.dart';
import 'replica_store.dart';
import 'row_state.dart';

/// Resolves live rows that two devices created independently and that now
/// break a unique key (two tags named "work", two recurrence rules for one
/// task). The answer must be the same on every device.
abstract interface class UniqueResolver {
  /// The table this resolver guards.
  String get table;

  /// Writes that fix any collision [changed] is part of: tombstones for the
  /// losers plus whatever the table needs to keep the losers' dependants.
  /// Empty when there is no collision. The engine applies the result as the
  /// device's own writes, so it reaches every peer.
  Future<List<RowState>> resolve(RowState changed, ReplicaStore store);

  /// Called before a tombstone for a guarded row that is live here is applied
  /// (another device merged a duplicate away): writes that keep the row's
  /// dependants alive on the survivor, which the tombstone's cascade would
  /// otherwise kill. Empty when there is no survivor.
  Future<List<RowState>> rescue(RowState tombstone, ReplicaStore store);

  /// Whether a row other than [tombstone] shares its key and did not itself
  /// lose a merge: the survivor of the merge the tombstone records has reached
  /// this device (or was deleted by a person since).
  Future<bool> survivorPresent(RowState tombstone, ReplicaStore store);

  /// Writes that carry [incoming], a row another device just sent, over to
  /// the surviving row when it points at a loser that was already resolved
  /// here. Without this a membership added to a duplicate tag after the
  /// duplicates were merged would die with the loser. Applied by the engine
  /// as the device's own writes. Empty for most rows.
  Future<List<RowState>> adopt(RowState incoming, ReplicaStore store);
}

/// Orders two colliding rows; the smaller one wins.
typedef WinnerOrder = int Function(RowState a, RowState b);

/// Lowest id wins. Ids are the same everywhere, so is the answer.
int lowestId(RowState a, RowState b) => a.id.compareTo(b.id);

/// Oldest row clock wins, then lowest id (recurrence rules: the rule created
/// first is the one that stays).
int lowestHlcThenId(RowState a, RowState b) {
  final c = a.hlc.compareTo(b.hlc);
  return c != 0 ? c : a.id.compareTo(b.id);
}

/// Rows of a membership table that point at a guarded row and should follow
/// the winner when the row they point at loses.
final class Dependents {
  const Dependents({
    required this.table,
    required this.parentColumn,
    required this.otherColumn,
    required this.idFor,
  });

  /// The membership table (`task_tags`).
  final String table;

  /// Its column holding the guarded row's id (`tag_id`).
  final String parentColumn;

  /// Its other key column (`task_id`).
  final String otherColumn;

  /// The deterministic id of the membership of [other] with [winnerId].
  final String Function(Object? other, String winnerId) idFor;

  /// [m] re-created on [winnerId]. The new row takes the clock of the
  /// membership it replaces (its `deleted_at` clock, the last assertion that it
  /// was live), so a removal of the winner's own membership made after that
  /// stays removed.
  RowState moved(RowState m, String winnerId) {
    final c = m.deletedAt.hlc;
    final other = m.fields[otherColumn]!.value;
    return RowState(
      table: table,
      id: idFor(other, winnerId),
      fields: {
        otherColumn: FieldValue(other, c),
        parentColumn: FieldValue(winnerId, c),
      },
      deletedAt: FieldValue(null, c),
      updatedAt: clockMillis(c),
      lastDeviceId: clockDevice(c),
    );
  }
}

/// One winner per key; every other live row with that key is tombstoned.
final class KeyedWinnerResolver implements UniqueResolver {
  KeyedWinnerResolver({
    required this.table,
    required this.keyColumns,
    this.order = lowestId,
    this.dependents,
  }) {
    if (keyColumns.isEmpty) {
      throw ArgumentError.value(keyColumns, 'keyColumns', 'is empty');
    }
  }

  @override
  final String table;
  final List<String> keyColumns;
  final WinnerOrder order;
  final Dependents? dependents;

  @override
  Future<List<RowState>> resolve(RowState changed, ReplicaStore store) async {
    if (changed.table != table || changed.isDeleted) return const [];
    final key = [for (final c in keyColumns) changed.fields[c]?.value];
    if (key.any((v) => v == null)) return const [];
    final group = [
      for (final r in await store.findLive(table, keyColumns.first, key.first))
        if (_sameKey(r, key)) r,
    ];
    if (group.length < 2) return const [];
    group.sort(order);
    final winner = group.first;
    final out = <RowState>[];
    for (final loser in group.skip(1)) {
      // Dependants first: once the loser is tombstoned its children are too.
      final d = dependents;
      if (d != null) {
        for (final m
            in await store.findLive(d.table, d.parentColumn, loser.id)) {
          out.add(d.moved(m, winner.id));
        }
      }
      out.add(derivedTombstone(loser, mergedAway: true));
    }
    return out;
  }

  @override
  Future<bool> survivorPresent(RowState tombstone, ReplicaStore store) async {
    if (tombstone.table != table) return true;
    final key = [for (final c in keyColumns) tombstone.fields[c]?.value];
    if (key.any((v) => v == null)) return true;
    for (final r in await store.findRows(table, keyColumns.first, key.first)) {
      if (r.id == tombstone.id || !_sameKey(r, key)) continue;
      // Another loser is no survivor. A row a person deleted is: the merge
      // is then moot and the tombstone can go ahead.
      if (r.isDeleted && r.deletedAt.value == mergedAwayMarker) continue;
      return true;
    }
    return false;
  }

  @override
  Future<List<RowState>> rescue(RowState tombstone, ReplicaStore store) async {
    final d = dependents;
    if (d == null || tombstone.table != table) return const [];
    final key = [for (final c in keyColumns) tombstone.fields[c]?.value];
    if (key.any((v) => v == null)) return const [];
    final group = [
      for (final r in await store.findLive(table, keyColumns.first, key.first))
        if (r.id != tombstone.id && _sameKey(r, key)) r,
    ]..sort(order);
    if (group.isEmpty) return const [];
    return [
      for (final m
          in await store.findLive(d.table, d.parentColumn, tombstone.id))
        d.moved(m, group.first.id),
    ];
  }

  @override
  Future<List<RowState>> adopt(RowState incoming, ReplicaStore store) async {
    final d = dependents;
    if (d == null || incoming.table != d.table || incoming.isDeleted) {
      return const [];
    }
    final pid = incoming.fields[d.parentColumn]?.value;
    if (pid is! String) return const [];
    final parent = await store.read(table, pid);
    if (parent == null || !parent.isDeleted) return const [];
    final key = [for (final c in keyColumns) parent.fields[c]?.value];
    if (key.any((v) => v == null)) return const [];
    final group = [
      for (final r in await store.findLive(table, keyColumns.first, key.first))
        if (_sameKey(r, key)) r,
    ]..sort(order);
    if (group.isEmpty) return const [];
    return [d.moved(incoming, group.first.id)];
  }

  bool _sameKey(RowState r, List<Object?> key) {
    for (var i = 0; i < keyColumns.length; i++) {
      if (r.fields[keyColumns[i]]?.value != key[i]) return false;
    }
    return true;
  }
}
