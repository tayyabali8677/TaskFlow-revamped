/// The only door the engine uses to touch a device's data.
library;

import 'merger.dart';
import 'row_state.dart';
import 'schema_descriptor.dart';

/// Identifies a row without its contents.
final class RowRef {
  const RowRef(this.table, this.id);
  final String table;
  final String id;

  @override
  bool operator ==(Object other) =>
      other is RowRef && other.table == table && other.id == id;

  @override
  int get hashCode => Object.hash(table, id);

  @override
  String toString() => '$table/$id';
}

/// Why a remote row was not applied (yet).
enum ParkReason {
  /// A clock more than the allowed skew ahead of local wall time. Retried on
  /// later syncs; shown in diagnostics.
  clockSkew,

  /// A parent the row points at is not here yet. Retried after every apply.
  missingParent,

  /// A tombstone that records a duplicate merge, held until the surviving row
  /// has arrived so the loser's dependants can be moved to it first.
  awaitingSurvivor,

  /// The row came from a device behind the group's garbage-collection epoch
  /// and is unknown here, so it might be a resurrection of a purged row.
  quarantine,

  /// The database refused the row (a unique index other than the ones a
  /// resolver handles). Kept for diagnostics, never retried by the engine.
  constraint,
}

/// A remote row held back, with the reason.
final class ParkedRow {
  const ParkedRow(this.row, this.reason, this.parkedAtMs);
  final RowState row;
  final ParkReason reason;
  final int parkedAtMs;

  RowRef get ref => RowRef(row.table, row.id);

  @override
  String toString() => 'ParkedRow($ref ${reason.name})';
}

/// Dirty rows ready to publish. [token] is passed back to
/// [ReplicaStore.clearOutbox]; a row written again after the read keeps its
/// place in the queue.
final class OutboxBatch {
  const OutboxBatch(this.rows, this.token);
  final List<RowState> rows;
  final int token;
  bool get isEmpty => rows.isEmpty;
}

/// How [ReplicaStore.applyBatch] should treat the rows.
final class ApplyOptions {
  const ApplyOptions({this.parkUnknown = false, this.capture = false});

  /// Park rows whose id is unknown locally instead of inserting them
  /// (quarantine of a device behind the GC epoch).
  final bool parkUnknown;

  /// Treat the rows as this device's own writes: queue them for publishing.
  /// Used for derived writes (unique-key losers, repointed memberships).
  final bool capture;
}

/// What an apply did.
final class ApplyReport {
  ApplyReport({
    required List<RowState> applied,
    required List<RowState> changed,
    required List<ConflictRecord> conflicts,
    required List<MergeAnomaly> anomalies,
    required List<ParkedRow> parked,
  })  : applied = List.unmodifiable(applied),
        changed = List.unmodifiable(changed),
        conflicts = List.unmodifiable(conflicts),
        anomalies = List.unmodifiable(anomalies),
        parked = List.unmodifiable(parked);

  /// The given rows that were merged in this call, as given, plus rows parked
  /// earlier for a missing parent that were merged now. Before the orphan
  /// guard touched them: this is what the other device sent.
  final List<RowState> applied;

  /// Rows whose stored state differs from before, as stored now (orphan guard
  /// writes included).
  final List<RowState> changed;

  /// Long text losers that were not already recorded.
  final List<ConflictRecord> conflicts;

  final List<MergeAnomaly> anomalies;

  /// Rows held back by this call.
  final List<ParkedRow> parked;
}

/// Storage the sync engine drives. Implementations: `InMemoryReplicaStore`
/// (simulation and tests) and a Drift store in tf_data.
///
/// Contract:
///
/// * [applyBatch] is atomic, merges field by field with the `Merger` rules,
///   never queues remote rows for publishing, feeds every applied clock into
///   the device's clock (so later local stamps order after them), applies rows
///   parents first, parks rows whose parent is missing, and runs the orphan
///   guard: a live row whose cascade parent is deleted is tombstoned by a
///   derived write that is queued for publishing.
/// * Applying the same rows again changes nothing.
/// * Nothing is ever removed except by [purgeTombstones] and [dropRows].
abstract interface class ReplicaStore {
  SyncSchemaDescriptor get schema;

  /// Rows written locally since the last [clearOutbox], current contents.
  Future<OutboxBatch> readOutbox();

  /// Forgets the queue entries read in [batch], except rows written again
  /// after the read.
  Future<void> clearOutbox(OutboxBatch batch);

  /// Merges remote (or derived, with [ApplyOptions.capture]) rows.
  Future<ApplyReport> applyBatch(
    List<RowState> rows, {
    ApplyOptions options = const ApplyOptions(),
    required int nowMs,
  });

  Future<RowState?> read(String table, String id);

  /// Every row, tombstones included. For snapshots and digests.
  Future<List<RowState>> readAll();

  /// Live rows of [table] whose [column] equals [value].
  Future<List<RowState>> findLive(String table, String column, Object? value);

  /// Rows of [table] whose [column] equals [value], deleted ones included.
  Future<List<RowState>> findRows(String table, String column, Object? value);

  Future<void> park(List<ParkedRow> rows);
  Future<List<ParkedRow>> readParked({ParkReason? reason});
  Future<void> unpark(Iterable<ParkedRow> rows);

  /// Every long text loser recorded so far.
  Future<List<ConflictRecord>> readConflicts();

  /// Small engine state (cursors, own sequence, epoch). Opaque strings.
  Future<String?> getState(String key);
  Future<void> setState(String key, String? value);

  /// Physically removes tombstoned rows for which [canPurge] says yes,
  /// children before parents, never a parent that still has a child row.
  /// Returns how many rows went.
  Future<int> purgeTombstones(bool Function(RowState tombstone) canPurge);

  /// Physically removes rows (resync after a garbage-collection epoch).
  Future<int> dropRows(Iterable<RowRef> refs);

  /// `stateDigest` of the current rows.
  Future<String> digest();
}
