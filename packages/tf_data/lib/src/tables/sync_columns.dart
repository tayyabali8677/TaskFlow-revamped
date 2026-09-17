/// The tracking columns every synchronisable table carries, implementing
/// `docs/specs/04-SYNC-READINESS.md` section 5.
library;

import 'package:drift/drift.dart';

/// The four change-tracking columns plus the primary key.
///
/// Declared once and mixed into every replicating table, rather than repeated
/// per table. That is not only brevity: repeating them seventeen times is how
/// table eighteen ends up missing one, and a table missing `deleted_at` cannot
/// represent a delete at all.
///
/// **No feature code ever writes these.** The repository layer stamps them on
/// every write and filters on them on every read, and tests assert that no
/// other path can. See section 11: if writing a feature requires remembering to
/// stamp a clock, it will eventually be forgotten, and one forgotten call site
/// is enough to corrupt a merge.
mixin SyncColumns on Table {
  /// Client-generated UUID, v7 for ordinary rows and v5 for the naturally-keyed
  /// ones. Never an autoincrementing integer: two offline devices both allocate
  /// 42 and neither knows.
  ///
  /// `COLLATE BINARY` is explicit here for the same reason it is on [hlc].
  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Declared explicitly rather than spelled into the column constraint, so
  /// that drift emits exactly one PRIMARY KEY clause per table.
  @override
  Set<Column<Object>> get primaryKey => {id};

  /// Hybrid logical clock of the last write. **The ordering key.**
  ///
  /// `COLLATE BINARY` is required and stated explicitly per section 5.1.2.
  /// SQLite's default for TEXT is already BINARY, so this line changes nothing
  /// today; it exists so that an inherited or accidentally applied `NOCASE`
  /// cannot silently make ordering case-insensitive and break the tie-break
  /// component. Indexes inherit the column collation, so this covers them too.
  TextColumn get hlc => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Wall-clock milliseconds UTC. **Display only. Never used for ordering.**
  ///
  /// Device clocks disagree, so ordering by this lets an older edit win. The
  /// rule is: `hlc` orders, `updatedAt` displays, and they are never swapped.
  IntColumn get updatedAt => integer()();

  /// Which install made the last write. Answers "where did this come from".
  ///
  /// **Deliberately not a foreign key to `device`.** That table is local-only
  /// and holds exactly one row, this install. A row arriving from another
  /// device carries a device id this install has never seen, so a foreign key
  /// here would reject precisely the merge the column exists to support. The
  /// constraint would also have to be dropped by migration the moment sync
  /// landed, which is the sort of thing section 7 says to get right in v1.
  TextColumn get lastDeviceId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Tombstone marker. Null means live.
  ///
  /// A delete sets this and advances [hlc]; the row stays. Without it a delete
  /// on one device cannot beat a concurrent edit on another, and the row
  /// resurrects — the most common and most confusing sync bug there is.
  IntColumn get deletedAt => integer().nullable()();
}

/// The extra columns the four money tables carry, per section 6.1.
///
/// Money records are append-only facts. A user-facing Edit writes a correction
/// that supersedes the original; a user-facing Delete is a void. Neither
/// mutates a money-bearing field, because a ledger merges by union and a
/// mutated fact does not merge at all.
mixin LedgerColumns on Table {
  /// The row this one corrects, if it is a correction.
  ///
  /// The foreign key is declared per table rather than here, because each money
  /// table's correction chain stays inside itself: a corrected transfer
  /// supersedes a transfer, never a transaction. See each table's
  /// [Table.customConstraints].
  TextColumn get supersedesId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// The inverse of [supersedesId]. Set on the row that has been corrected.
  ///
  /// Balance queries filter on this being null, so computing a total never has
  /// to walk the chain.
  TextColumn get supersededById =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// The row this one reverses, if it is a reversal.
  ///
  /// A reversal is not a correction. The original really happened and stays
  /// counted; the two net to zero and both remain visible. Refunds are common
  /// enough in a personal finance app to deserve their own path.
  TextColumn get reversesId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// Void marker: excluded from every total, retained in the audit view.
  ///
  /// Deliberately **not** the sync tombstone. `deleted_at` means gone and will
  /// be purged; `voided_at` means this fact does not count but the record of it
  /// does. Reconciling against a real bank statement months later needs to see
  /// what was voided and when.
  IntColumn get voidedAt => integer().nullable()();

  /// Optional user note explaining the void.
  TextColumn get voidReason => text().nullable()();
}
