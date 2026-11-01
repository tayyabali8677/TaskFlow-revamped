/// Schema v1.
///
/// Every table here is assigned a [SyncClass] in `table_registry.dart`, and a
/// test fails the build if one is not. Every parent-child edge is declared
/// there too. Neither is discoverable from this file alone, and both are
/// load-bearing: see `docs/specs/04-SYNC-READINESS.md` sections 5.3 and 6.
///
/// Two rules govern the foreign keys:
///
/// * **No synchronisable table is the target of `ON DELETE CASCADE`.** A
///   physical cascade removes child rows without leaving tombstones, so the
///   other device never learns they were deleted and they come back as orphans.
///   Synchronisable children are `RESTRICT`, which makes an accidental hard
///   delete fail loudly instead of silently erasing history.
/// * **Local-only children may cascade**, because nothing replicates and so
///   nothing can be lost.
///
/// A schema assertion test checks both against the generated SQL rather than
/// against this comment.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import 'converters.dart';
import 'sync_columns.dart';

// ─── Local-only ───────────────────────────────────────────────────────────

/// This install. One row, written at first launch, never changed.
///
/// Local-only and never synced, per section 4.2. Regenerating the id would
/// orphan the provenance of every row already stamped with the old one, so
/// nothing offers to.
@DataClassName('DeviceRow')
class Device extends Table {
  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  /// User-visible name, for a future sync screen.
  TextColumn get label => text()();

  /// `windows` or `android`.
  TextColumn get platform => text()();

  IntColumn get createdAt => integer()();
}

/// Per-install settings that must not follow the user to another device.
///
/// Window size, last opened tab, which pane was collapsed. Syncing these would
/// make a phone impose its layout on a desktop.
///
/// This is the one place `ON DELETE CASCADE` is correct: the parent is
/// local-only, so a physical delete loses nothing that any other device needed
/// to hear about.
@DataClassName('DevicePreferenceRow')
class DevicePreferences extends Table {
  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  TextColumn get deviceId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES device(id) ON DELETE CASCADE')();

  /// Named `preference_key` rather than `key`, which is a keyword in enough
  /// SQL dialects and tools to be worth avoiding in a column name.
  TextColumn get preferenceKey => text()();
  TextColumn get preferenceValue => text()();

  @override
  List<String> get customConstraints => ['UNIQUE (device_id, preference_key)'];
}

// ─── Import ledger (schema v2) ────────────────────────────────────────────
//
// Local-only: these describe what THIS install did with a legacy export, so
// they never leave it. No tracking columns, no tombstone. The ledger is how a
// re-import tells "unchanged" from "changed in the source" from "edited here
// since" (P0 plan 2.G), and the target ids it records are deterministic, so two
// devices importing the same file end up with identical rows regardless.
//
// Deliberately no foreign keys: the ledger refers to rows by (table, id) text
// across many tables, and must outlive a tombstoned or purged target so a
// re-import can report "absent from this export" or revive instead of
// duplicating.

/// One execution of the importer.
@DataClassName('ImportRunRow')
class ImportRuns extends Table {
  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  /// Wall-clock millis. Display and ordering of runs only.
  IntColumn get startedAt => integer()();
  IntColumn get finishedAt => integer().nullable()();

  /// Hex sha256 of the ORIGINAL file bytes (before gunzip).
  TextColumn get sourceSha256 => text()();

  /// The export's own `exportedAt`, verbatim, as the old app wrote it.
  TextColumn get sourceExportedAt => text().nullable()();
  IntColumn get sourceVersion => integer().nullable()();

  /// The mapping rules that produced this run's rows. Bumped whenever a rule
  /// changes the output for existing input.
  IntColumn get mappingVersion => integer()();

  /// `completed`, `failed` or `cancelled`.
  TextColumn get status => text()();

  /// The full machine-readable report (`reportVersion` 1), as JSON text.
  TextColumn get reportJson => text()();
}

/// Source -> target record of every legacy row the importer has written.
@DataClassName('ImportRecordRow')
class ImportRecords extends Table {
  /// The `AppData` collection key, e.g. `tasks`, or a derived kind such as
  /// `tags` for rows the legacy data only implies.
  TextColumn get legacyCollection =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// The legacy row id (or derived natural key), verbatim.
  TextColumn get legacyId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {legacyCollection, legacyId};

  /// The destination table name.
  TextColumn get targetTable => text()();

  /// The destination primary key.
  TextColumn get targetId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// sha256 of the canonical JSON of the SOURCE record. Equal hash means the
  /// source did not change since the last run.
  TextColumn get contentHash => text()();

  /// The `hlc` the importer stamped on the target row. If the target's `hlc`
  /// differs, the row was edited in Flutter since and must not be overwritten.
  TextColumn get targetHlc =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// The run that last wrote or confirmed this row.
  TextColumn get runId => text()();
}

// ─── Organisation ─────────────────────────────────────────────────────────

/// A top-level area of life. The root of the deepest subtree in the app.
@DataClassName('AreaRow')
class Areas extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get colour => text().nullable()();
  TextColumn get icon => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
}

@DataClassName('ProjectRow')
class Projects extends Table with SyncColumns {
  /// Nullable: a project need not belong to an area.
  TextColumn get areaId => text().nullable().customConstraint(
      'NULL COLLATE BINARY REFERENCES areas(id) ON DELETE RESTRICT')();

  TextColumn get name => text()();
  TextColumn get description => text().nullable()();
  TextColumn get colour => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  /// Calendar dates, never instants. See [LocalDateConverter].
  TextColumn get startDate =>
      text().map(const LocalDateConverter()).nullable()();
  TextColumn get dueDate => text().map(const LocalDateConverter()).nullable()();
}

@DataClassName('TaskRow')
class Tasks extends Table with SyncColumns {
  TextColumn get projectId => text().nullable().customConstraint(
      'NULL COLLATE BINARY REFERENCES projects(id) ON DELETE RESTRICT')();

  /// Human-facing identifier, device-prefixed per section 4.3 (`A-42`).
  ///
  /// The prefix is hidden in the UI while only one device exists, so a
  /// single-device user sees exactly what they see today. A bare sequential
  /// counter cannot survive sync: two offline devices both allocate 42.
  ///
  /// Uniqueness is a **partial** index (`WHERE deleted_at IS NULL`) declared
  /// in `database.dart`, not a table constraint here. A soft-deleted task's
  /// row still physically exists, and a table-level `UNIQUE` cannot tell a
  /// live collision from a tombstoned one — it would refuse a legitimately
  /// available number just because a deleted task once held it.
  TextColumn get taskNumber => text()();

  TextColumn get title => text()();

  /// Class 6 long text. Last-writer-wins for the live value; a losing version
  /// is preserved rather than discarded.
  TextColumn get notes => text().nullable()();

  TextColumn get status => text().map(const TaskStatusConverter())();
  TextColumn get priority => text().map(const PriorityConverter())();

  TextColumn get dueDate => text().map(const LocalDateConverter()).nullable()();
  TextColumn get scheduledDate =>
      text().map(const LocalDateConverter()).nullable()();

  /// When the task was closed, as wall-clock millis. Display only.
  IntColumn get completedAt => integer().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();
}

@DataClassName('SubtaskRow')
class Subtasks extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

@DataClassName('TagRow')
class Tags extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get colour => text().nullable()();

  // Uniqueness is a partial index in database.dart, WHERE deleted_at IS
  // NULL — see the comment on Tasks.taskNumber for why a table-level
  // UNIQUE cannot express "unique among live rows".
}

/// Class 5 membership. A first-class row with its own id, clock and tombstone,
/// not a bare pair of foreign keys.
///
/// Without its own tombstone, removing a tag on one device loses to a stale
/// addition on another and the tag silently reappears.
@DataClassName('TaskTagRow')
class TaskTags extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();
  TextColumn get tagId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tags(id) ON DELETE RESTRICT')();

  // Uniqueness of the pair is a partial index in database.dart, WHERE
  // deleted_at IS NULL — see the comment on Tasks.taskNumber.
}

// ─── Habits ───────────────────────────────────────────────────────────────

@DataClassName('HabitRow')
class Habits extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get colour => text().nullable()();
  TextColumn get icon => text().nullable()();

  /// ISO weekdays this habit is scheduled on, as sorted digits: `1234567` for
  /// daily, `135` for Monday/Wednesday/Friday.
  ///
  /// A fixed small set stored as text rather than a join table, because it is
  /// never queried across habits and a `habit_target_days` table would add a
  /// Class 5 membership problem for no benefit.
  TextColumn get scheduleDays => text()();

  TextColumn get startDate => text().map(const LocalDateConverter())();

  /// How many missed days the user may bridge. A present-tense resource, not
  /// history: spending one never rewrites the longest streak.
  IntColumn get shieldsAvailable => integer().withDefault(const Constant(0))();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  // Note there is no `streak` or `longest_streak` column. Both are Class 3,
  // derived on demand from the completions below. The old app stored them and
  // they drifted from the history that produced them.
}

/// Class 2 append-only fact. Id is deterministic: `uuidv5(ns, "habit|date")`.
@DataClassName('HabitCompletionRow')
class HabitCompletions extends Table with SyncColumns {
  TextColumn get habitId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT')();

  TextColumn get date => text().map(const LocalDateConverter())();

  /// Wall-clock millis the completion was recorded. Display only; [date] is
  /// what any rule reads.
  IntColumn get recordedAt => integer()();

  /// The unique constraint and the primary key agree by construction, because
  /// the id is derived from exactly this pair. Two devices logging the same
  /// habit on the same day offline produce one row, not a collision.
  @override
  List<String> get customConstraints => ['UNIQUE (habit_id, date)'];
}

/// A deliberate pause. Neither credit nor penalty in a streak.
@DataClassName('HabitSkipRow')
class HabitSkips extends Table with SyncColumns {
  TextColumn get habitId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT')();

  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get reason => text().nullable()();

  @override
  List<String> get customConstraints => ['UNIQUE (habit_id, date)'];
}

// ─── Recurrence ───────────────────────────────────────────────────────────

/// A rule is a formula, not a list of rows. Occurrences are computed on demand
/// by `RecurrenceRule` in tf_domain; only exceptions are stored.
@DataClassName('RecurrenceRuleRow')
class RecurrenceRules extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  /// `daily`, `weekdays`, `weekly`, `biweekly`, `monthly`, `lastDayOfMonth`,
  /// `custom`.
  TextColumn get frequency => text()();

  /// Step size for `custom`, in days.
  IntColumn get interval => integer().withDefault(const Constant(1))();

  /// The anchor. Every occurrence is computed from this date by index, never
  /// by stepping from the previous one, so a rule anchored on the 31st clamps
  /// to 28 February and then returns to 31 March instead of drifting.
  TextColumn get startDate => text().map(const LocalDateConverter())();

  /// `never`, `onDate` or `afterOccurrences`. The old schema had no end
  /// condition at all, so every rule ran forever.
  TextColumn get endKind => text().withDefault(const Constant('never'))();
  TextColumn get endDate => text().map(const LocalDateConverter()).nullable()();
  IntColumn get endAfterOccurrences => integer().nullable()();
}

/// A single touched occurrence. Untouched occurrences are not stored.
@DataClassName('RecurrenceOverrideRow')
class RecurrenceOverrides extends Table with SyncColumns {
  TextColumn get ruleId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES recurrence_rules(id) ON DELETE RESTRICT')();

  /// Identity is the **scheduled** date, never the rescheduled one. Moving
  /// Tuesday's instance to Thursday must not collide with Thursday's own
  /// instance, and moving it again must update this row rather than add one.
  TextColumn get occurrenceDate => text().map(const LocalDateConverter())();

  TextColumn get rescheduledTo =>
      text().map(const LocalDateConverter()).nullable()();
  TextColumn get status => text().map(const TaskStatusConverter()).nullable()();
  TextColumn get priority => text().map(const PriorityConverter()).nullable()();
  TextColumn get notes => text().nullable()();

  @override
  List<String> get customConstraints => ['UNIQUE (rule_id, occurrence_date)'];
}

// ─── Finance ──────────────────────────────────────────────────────────────

@DataClassName('AccountRow')
class Accounts extends Table with SyncColumns {
  TextColumn get name => text()();

  /// `cash`, `bank`, `card`, `wallet`.
  TextColumn get kind => text()();

  TextColumn get currency => text().map(const CurrencyConverter())();

  /// What the account held before any recorded transaction. Set once at
  /// creation.
  ///
  /// This is **not** a running total. There is deliberately no `balance`
  /// column: a balance is `opening_balance + sum(live records)`, computed on
  /// demand. The old app stored one and updated it in place while also
  /// recomputing it from transactions, so the two drifted and `contributeToGoal`
  /// silently erased contributions.
  IntColumn get openingBalanceMinor => integer()();

  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();
}

@DataClassName('FinanceCategoryRow')
class FinanceCategories extends Table with SyncColumns {
  TextColumn get name => text()();

  /// `income` or `expense`.
  TextColumn get kind => text()();

  TextColumn get colour => text().nullable()();
  TextColumn get icon => text().nullable()();
}

/// Class 2 append-only fact, with the correction, reversal and void machinery
/// from section 6.1.
///
/// Amounts are integer minor units. Never a REAL: a float balance drifts, and
/// a drifting balance stops matching the transactions that produced it.
@DataClassName('TransactionRow')
class Transactions extends Table with SyncColumns, LedgerColumns {
  /// `RESTRICT` by policy, not only by sync class. Deleting an account that
  /// still has transactions must be refused; the user reassigns them first.
  TextColumn get accountId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT')();

  TextColumn get categoryId => text().nullable().customConstraint(
      'NULL COLLATE BINARY REFERENCES finance_categories(id) ON DELETE RESTRICT')();

  /// `income` or `expense`.
  TextColumn get entryType => text()();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();

  TextColumn get date => text().map(const LocalDateConverter())();

  /// Description and category are **not** money facts, so editing them happens
  /// in place and writes no supersession row. Recategorising a year of
  /// groceries must not produce 200 correction records.
  TextColumn get description => text().nullable()();

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (supersedes_id) REFERENCES transactions (id) ON DELETE RESTRICT',
        'FOREIGN KEY (superseded_by_id) REFERENCES transactions (id) ON DELETE RESTRICT',
        'FOREIGN KEY (reverses_id) REFERENCES transactions (id) ON DELETE RESTRICT',
      ];
}

/// Movement between two accounts.
@DataClassName('TransferRow')
class Transfers extends Table with SyncColumns, LedgerColumns {
  TextColumn get fromAccountId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT')();
  TextColumn get toAccountId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT')();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();

  /// A transfer fee, charged separately rather than folded into the amount, so
  /// it stays visible in spending analysis.
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  /// Which account bears the fee. Null means [fromAccountId].
  TextColumn get feeAccountId => text().nullable().customConstraint(
      'NULL COLLATE BINARY REFERENCES accounts(id) ON DELETE RESTRICT')();

  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get description => text().nullable()();

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (supersedes_id) REFERENCES transfers (id) ON DELETE RESTRICT',
        'FOREIGN KEY (superseded_by_id) REFERENCES transfers (id) ON DELETE RESTRICT',
        'FOREIGN KEY (reverses_id) REFERENCES transfers (id) ON DELETE RESTRICT',
        'CHECK (from_account_id <> to_account_id)',
      ];
}
