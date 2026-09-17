/// Conflict classification, implementing `docs/specs/04-SYNC-READINESS.md`
/// section 6.
///
/// Every table is assigned exactly one class, and a test asserts that no table
/// is unassigned. That test is what keeps this strategy honest: without it,
/// table 41 gets added in Phase 6 with no class, nobody notices, and the design
/// quietly lapses years before anyone tries to sync anything.
library;

/// How a table's rows are reconciled when two devices have both changed them.
///
/// The classes are not merely descriptive. Each one implies a different schema
/// shape, and picking the wrong one is not a runtime bug that shows up in
/// testing, it is silent data loss months later on someone's second device.
enum SyncClass {
  /// Class 1. Mutable records, resolved per field.
  ///
  /// Tasks, projects, areas, goals, habits, accounts, tags. If one device
  /// edits the title and another the due date, both survive. Row-level
  /// last-writer-wins would discard one of them for no reason.
  ///
  /// v1 stores a row-level clock only. The field-level layer is additive and
  /// needs no change to these tables, which is why it can wait.
  fieldLevelLww(replicates: true),

  /// Class 2. Immutable facts, merged by union.
  ///
  /// Transactions, transfers, repayments, habit completions, focus sessions,
  /// XP awards. The safest data in the app: an entry is written once and never
  /// edited, so two devices can never disagree about one. Correcting a mistake
  /// writes a new record; it does not mutate the original.
  appendOnly(replicates: true),

  /// Class 3. Computed on demand, never stored as a synced column.
  ///
  /// Balances, streaks, debt remaining, XP totals, budget spent. Syncing one of
  /// these guarantees corruption, because two devices each applying a delta to
  /// the same total lose one of them silently. The old app managed to hit this
  /// failure with no sync at all.
  ///
  /// A table carries this class only when it exists purely as a cache of
  /// derived values. Such a table is local-only by definition: see
  /// [replicates].
  derived(replicates: false),

  /// Class 4. Exactly one row, resolved per field like Class 1.
  ///
  /// Settings, the RPG profile, player state.
  singleton(replicates: true),

  /// Class 5. Membership rows in a join table.
  ///
  /// Each row is a first-class record with its own id, clock and tombstone,
  /// never a bare pair of foreign keys. Without its own tombstone, removing a
  /// tag loses to a stale addition and the tag reappears.
  setMembership(replicates: true),

  /// Class 6. Long prose, where losing a writing session is the worst outcome.
  ///
  /// Note bodies, journal entries, task descriptions. Last-writer-wins decides
  /// the live value, but the losing version is preserved into version history
  /// rather than discarded. Character-level merging is out of scope: it is a
  /// large amount of machinery for a single-user two-device case.
  longText(replicates: true),

  /// Not synchronised at all.
  ///
  /// The `device` table, caches, local indexes. These are the only tables whose
  /// children may declare `ON DELETE CASCADE`, and the only ones a hard
  /// `DELETE` may touch, because nothing replicates so nothing can be lost.
  localOnly(replicates: false);

  const SyncClass({required this.replicates});

  /// Whether rows of this class cross a device boundary.
  ///
  /// This is the predicate the schema assertions use. A replicating table must
  /// carry the four tracking columns, must never be the target of a cascading
  /// delete, and must never be hard-deleted outside garbage collection.
  final bool replicates;

  /// Whether a user-facing delete on this table must be a tombstone.
  ///
  /// True for everything that replicates. A physical delete of a replicating
  /// row leaves no evidence for the other device, so the row comes back on the
  /// next merge, which is the single most common and most confusing sync bug.
  bool get requiresTombstone => replicates;
}
