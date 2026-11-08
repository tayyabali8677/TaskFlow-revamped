/// The schema (currently v6; see `TaskFlowDatabase.schemaVersion`).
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

  /// Schema v3. The mapping version that produced the target row, so a later
  /// mapping bump can find records written by an older rule (P0 DEVIATIONS:
  /// "mapping version bumps are not applied to unchanged rows"). Rows from
  /// before v3 are backfilled from their run's `mapping_version`.
  IntColumn get mappingVersion => integer().withDefault(const Constant(0))();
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

  /// Schema v3.
  TextColumn get description => text().nullable()();

  /// Schema v3. Opaque JSON of old-app fields with no column here. The UI
  /// never reads it; import and export round-trip it. An ordinary Class 1
  /// field for sync.
  TextColumn get legacyJson => text().nullable()();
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

  /// Schema v3. `active`, `paused`, `completed` or `archived` (P1 D12).
  /// `status` is the source of truth; the repository keeps [archived]
  /// mirrored (true iff status is `archived`) until a later migration drops
  /// it. Validated by the repository, like the other enum-like text columns.
  TextColumn get status => text().withDefault(const Constant('active'))();

  /// Schema v3.
  TextColumn get icon => text().nullable()();

  /// Schema v3. See [Areas.legacyJson].
  TextColumn get legacyJson => text().nullable()();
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

  // ── Schema v3 ───────────────────────────────────────────────────────────
  // No stored counts or other derived values (04 Class 3).

  /// The first day the task can be worked on. Calendar date, not an instant.
  TextColumn get startDate =>
      text().map(const LocalDateConverter()).nullable()();

  /// Time of day the task is due, as minutes after local midnight. Floating
  /// local time (P1 R13): it means "that wall-clock time wherever the device
  /// is", never an instant. 0..1439.
  IntColumn get dueTimeMinute => integer()
      .nullable()
      .customConstraint('NULL CHECK (due_time_minute IS NULL OR '
          '(due_time_minute >= 0 AND due_time_minute <= 1439))')();

  IntColumn get estimateMinutes => integer().nullable()();

  BoolColumn get isSomeday => boolean().withDefault(const Constant(false))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();

  /// True for the host task of a recurring template (what the importer makes
  /// for a legacy recurring task). A template is not a task the user does:
  /// EVERY task list, count and smart view must filter it out (P1-T02). It is
  /// set explicitly by whoever creates the host, never inferred from "has a
  /// recurrence rule".
  BoolColumn get isTemplate => boolean().withDefault(const Constant(false))();

  /// The old app's free-text category (`#` in quick add). No category entity
  /// exists yet.
  TextColumn get category => text().nullable()();

  /// See [Areas.legacyJson].
  TextColumn get legacyJson => text().nullable()();

  // ── Schema v5 (P3) ──────────────────────────────────────────────────────

  /// When the task's time block starts, as minutes after local midnight on
  /// [scheduledDate]. Floating local time (like [dueTimeMinute]): "09:00
  /// wherever the device is", never an instant. 0..1439.
  ///
  /// A time block is `scheduled_date` + this + [estimateMinutes] (the length;
  /// the layout defaults a missing one). A task with a date but no start is
  /// all-day / unscheduled for the day. There is no separate blocks table: a
  /// block is a view of the task, so moving it is one Class 1 field edit that
  /// merges against a concurrent title edit.
  IntColumn get scheduledStartMinute => integer().nullable().customConstraint(
      'NULL CHECK (scheduled_start_minute IS NULL OR '
      '(scheduled_start_minute >= 0 AND scheduled_start_minute <= 1439))')();

  // ── Schema v6 (P4) ──────────────────────────────────────────────────────

  /// The milestone this task counts toward, if any (`milestones`, declared in
  /// `tables_p4.dart`). A Class 1 field of the task.
  ///
  /// **A soft reference: no foreign key and no dependency edge, on purpose.**
  /// The sync store applies a batch with foreign keys deferred, so a task that
  /// links a milestone which has not arrived yet (made on a third device)
  /// would fail the WHOLE batch at commit; and a restrict-style key would
  /// block the garbage collector from purging a milestone tombstone that a
  /// concurrent link still points at. Instead the milestone repository clears
  /// this column on the tasks when it deletes a milestone, and readers treat a
  /// link to a deleted or missing milestone as no link.
  TextColumn get milestoneId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  // ── Schema v9 (P7) ──────────────────────────────────────────────────────

  /// Who the task is given to (`assignees`, declared in `tables_p7.dart`). A
  /// Class 1 field of the task and a SOFT reference, like [milestoneId], for
  /// the same reason: no foreign key and no edge. The assignee repository
  /// clears this column on the tasks when it deletes an assignee, and readers
  /// treat a link to a deleted or missing assignee as unassigned.
  TextColumn get assigneeId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// Story points (the old app's 1, 2, 3, 5, 8, 13; any whole number up to
  /// 1000 is accepted). Null is unestimated.
  IntColumn get storyPoints => integer()
      .nullable()
      .customConstraint('NULL CHECK (story_points IS NULL OR '
          '(story_points >= 0 AND story_points <= 1000))')();
}

@DataClassName('SubtaskRow')
class Subtasks extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  TextColumn get title => text()();
  BoolColumn get done => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// Schema v3. See [Areas.legacyJson].
  TextColumn get legacyJson => text().nullable()();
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

  // ── Schema v6 (P4) ──────────────────────────────────────────────────────

  /// Class 6 long text (a concurrent edit keeps the loser in `sync_conflict`).
  TextColumn get description => text().nullable()();

  /// Local wall-clock time of day the habit is reminded at, `HH:mm`. Floating
  /// local time, like a task's due time. Scheduling is the reminder service's.
  TextColumn get reminderTime => text().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  /// Habit stacking ("after habit A"). **A soft reference: no foreign key**,
  /// for the reason given on `Tasks.milestoneId` (a stack that names a habit
  /// which has not arrived yet must not fail a sync batch, and a tombstone
  /// that something still names must stay purgeable). A stack that points at a
  /// deleted or missing habit is read as no stack; a delete writes nothing
  /// here, so a delete and its undo have nothing to put back. Cycles are
  /// refused by the repository; two devices can still close one by concurrent
  /// edits, which readers must tolerate (`findStackCycle`).
  TextColumn get stackAfterHabitId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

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

  /// Schema v3 (P1 D8). When the rule was paused, as wall-clock millis; null
  /// means active. A paused rule plans no occurrences.
  IntColumn get pausedAt => integer().nullable()();

  /// Schema v3. See [Areas.legacyJson].
  TextColumn get legacyJson => text().nullable()();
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

// ─── Reminders (schema v3) ────────────────────────────────────────────────

/// What the user asked to be reminded of. Class 1: this is intent, and it
/// syncs. Whether the OS was actually told is [ReminderRegistrations].
@DataClassName('ReminderRow')
class Reminders extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  /// `at_due`, `before_due` or `absolute`. Validated by the repository.
  TextColumn get mode => text()();

  /// Minutes before the due moment, for `before_due`.
  IntColumn get offsetMinutes => integer().nullable()();

  /// For `absolute`: the calendar date and minute after local midnight
  /// (floating local time, like [Tasks.dueTimeMinute]).
  TextColumn get remindDate =>
      text().map(const LocalDateConverter()).nullable()();
  IntColumn get remindMinute => integer().nullable()();

  /// When the user dismissed it, wall-clock millis. Null while pending.
  IntColumn get dismissedAt => integer().nullable()();

  // Uniqueness of an identical reminder on one task is a partial index in
  // database.dart, WHERE deleted_at IS NULL.
}

/// This device's record of what it registered with the OS for a reminder.
///
/// LOCAL-ONLY: another device's OS registrations mean nothing here, and the
/// reminders screen needs to show registration status and failures (P1 R3).
/// `reminder_id` deliberately has NO foreign key: garbage collection and
/// tombstones must never be blocked by a local cache, and a registration may
/// outlive its reminder just long enough to be cancelled.
@DataClassName('ReminderRegistrationRow')
class ReminderRegistrations extends Table {
  TextColumn get id => text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  Set<Column<Object>> get primaryKey => {id};

  TextColumn get reminderId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// For a recurring task, which occurrence this registration is for.
  TextColumn get occurrenceDate =>
      text().map(const LocalDateConverter()).nullable()();

  /// The instant it was set to fire, UTC millis.
  IntColumn get fireAtUtcMs => integer()();

  /// The id handed to the OS notification API.
  IntColumn get osId => integer()();

  /// `registered`, `failed`, `cancelled` or `fired`.
  TextColumn get status => text()();

  /// Why registration failed, for the status screen. Never a raw exception.
  TextColumn get error => text().nullable()();

  IntColumn get registeredAt => integer()();
}

// ─── Time (schema v5) ─────────────────────────────────────────────────────

/// One finished focus phase (work, short break or long break). Class 2
/// append-only: a fact, merged by union.
///
/// **`task_id` has no foreign key and no dependency edge, on purpose.** A
/// completed or deleted task must neither block its history nor erase it
/// (03 section 4.3: the placeholder rule); [taskTitleSnapshot] is what the
/// history shows once the task is gone.
///
/// Identity: `uuidv5(focus_sessions namespace, deviceId|<FocusRecord.id>)`.
/// The record id is `startedAt|taskId|kind`, so replaying a restart's restore
/// any number of times yields the same row, and two devices never share an id
/// for different sessions. Not a registry `naturalKey`: the key includes the
/// device, which is not a column of the table's own data.
@DataClassName('FocusSessionRow')
class FocusSessions extends Table with SyncColumns {
  /// The task worked on, if any. Not a reference the database checks.
  TextColumn get taskId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// The task's title when the phase ended.
  TextColumn get taskTitleSnapshot => text().nullable()();

  /// `work`, `short_break` or `long_break`. Validated by the repository.
  TextColumn get kind => text()();

  /// Wall-clock millis the phase started and ended. Display and ordering of
  /// the history only; never a sync ordering key.
  IntColumn get startedAt => integer()();
  IntColumn get endedAt => integer()();

  IntColumn get plannedSeconds => integer()();
  IntColumn get actualSeconds => integer()();

  /// True only when the phase ran to its end.
  BoolColumn get completed => boolean()();

  /// The date the phase STARTED on (D11): a session spanning midnight counts
  /// for the day it began.
  TextColumn get localDate => text().map(const LocalDateConverter())();

  /// Which ambient sound was playing, if any (P7).
  TextColumn get soundUsed => text().nullable()();

  @override
  List<String> get customConstraints => [
        'CHECK (planned_seconds >= 0 AND actual_seconds >= 0 '
            'AND ended_at >= started_at)',
      ];
}

/// One band of the daily energy profile. Class 1: edited per field.
///
/// Overlap is the repository's rule (`replaceProfile` refuses it); after a
/// merge of two devices' edits it can still appear, and readers repair it
/// with `EnergyProfile.normalise`.
@DataClassName('EnergyZoneRow')
class EnergyZones extends Table with SyncColumns {
  /// Minutes after local midnight; `start_minute < end_minute <= 1440`.
  IntColumn get startMinute => integer()();
  IntColumn get endMinute => integer()();

  /// `peak`, `good` or `low`.
  TextColumn get level => text()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        'CHECK (start_minute >= 0 AND end_minute <= 1440 '
            'AND start_minute < end_minute)',
      ];
}

/// The focus timer as this install left it (03 section 7.2: a timer must
/// survive process death). LOCAL-ONLY singleton: another device's running
/// timer means nothing here, and a restore must not resurrect one.
///
/// Mirrors `FocusTimer.toJson`. No foreign keys: `task_id` is a hint.
@DataClassName('FocusTimerStateRow')
class FocusTimerStates extends Table {
  @override
  String get tableName => 'focus_timer_state';

  TextColumn get id => text()
      .customConstraint("NOT NULL COLLATE BINARY CHECK (id = 'singleton')")();

  @override
  Set<Column<Object>> get primaryKey => {id};

  /// `idle`, `running`, `paused` or `overrun`.
  TextColumn get status => text()();

  /// `work`, `short_break` or `long_break`.
  TextColumn get phase => text()();

  TextColumn get taskId => text().nullable()();
  TextColumn get taskTitle => text().nullable()();

  IntColumn get phaseStartedAt => integer()();

  /// Absolute end of the running phase; remaining time is always derived from
  /// this, never from accumulated ticks.
  IntColumn get phaseEndsAt => integer()();
  IntColumn get phasePlannedMs => integer()();
  IntColumn get pausedRemainingMs => integer()();
  IntColumn get cycleIndex => integer()();
  IntColumn get lastSeenAt => integer()();

  /// `FocusSettings.toJson`, so a settings change cannot rewrite a session in
  /// flight.
  TextColumn get settingsJson => text()();
}

// ─── Finance ──────────────────────────────────────────────────────────────
//
// Schema v8 syncs the ledger. Two rules shape every table below and
// `tables_p6.dart`:
//
// * **Money links are soft references.** `account_id`, `category_id` and the
//   correction chain (`supersedes_id`, `superseded_by_id`, `reverses_id`) are
//   plain ids with NO foreign key, for the reason recorded as P4-D1: the sync
//   store applies a batch with foreign keys deferred and only cascading edges
//   are held back until their parent arrives, so a restrict key to a row made
//   on a third device that has not arrived yet would fail the WHOLE batch at
//   commit. The restrict-by-policy edges are still declared in
//   `dependencyGraph` (marked `softReference`), which is what refuses an
//   account delete while ledger rows name it and what keeps the garbage
//   collector from purging a row something still points at. The repository
//   checks the parent exists at write time.
// * **Strong CHECKs only on columns that cannot merge into a bad
//   combination.** The immutable columns (written once, at insert) carry the
//   strong checks (positive amount, known type, valid date, no self link). A
//   mutable column carries only a single-column check, because two devices'
//   per-field merge can pair values that no single writer wrote, and a failed
//   CHECK at apply time would fail the whole sync batch.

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

  /// Schema v8: presentation, both optional.
  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('cash', 'bank', 'card', 'wallet'))",
        'CHECK (position >= 0)',
        'CHECK (length(currency) = 3)',
      ];
}

@DataClassName('FinanceCategoryRow')
class FinanceCategories extends Table with SyncColumns {
  TextColumn get name => text()();

  /// `income` or `expense`.
  TextColumn get kind => text()();

  TextColumn get colour => text().nullable()();
  TextColumn get icon => text().nullable()();

  /// Schema v8: the order the pickers list them in.
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('income', 'expense'))",
        'CHECK (position >= 0)',
      ];
}

/// Class 2 append-only fact, with the correction, reversal and void machinery
/// from section 6.1.
///
/// Amounts are integer minor units. Never a REAL: a float balance drifts, and
/// a drifting balance stops matching the transactions that produced it.
@DataClassName('TransactionRow')
class Transactions extends Table with SyncColumns, LedgerColumns {
  /// Soft reference to `accounts` (restrict by policy; see the section
  /// comment).
  TextColumn get accountId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Soft reference to `finance_categories`. Mutable (classification).
  TextColumn get categoryId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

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
        "CHECK (entry_type IN ('income', 'expense'))",
        'CHECK (amount_minor > 0)',
        'CHECK (length(currency) = 3)',
        "CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
        'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
        'CHECK (superseded_by_id IS NULL OR superseded_by_id <> id)',
        'CHECK (reverses_id IS NULL OR reverses_id <> id)',
        'CHECK (voided_at IS NULL OR voided_at >= 0)',
      ];
}

/// Movement between two accounts.
@DataClassName('TransferRow')
class Transfers extends Table with SyncColumns, LedgerColumns {
  TextColumn get fromAccountId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();
  TextColumn get toAccountId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().map(const CurrencyConverter())();

  /// A transfer fee, charged separately rather than folded into the amount, so
  /// it stays visible in spending analysis.
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  /// Which account bears the fee. Null means [fromAccountId].
  TextColumn get feeAccountId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get description => text().nullable()();

  @override
  List<String> get customConstraints => [
        'CHECK (from_account_id <> to_account_id)',
        'CHECK (amount_minor > 0)',
        'CHECK (fee_minor >= 0)',
        'CHECK (length(currency) = 3)',
        "CHECK (date GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]')",
        'CHECK (supersedes_id IS NULL OR supersedes_id <> id)',
        'CHECK (superseded_by_id IS NULL OR superseded_by_id <> id)',
        'CHECK (reverses_id IS NULL OR reverses_id <> id)',
        'CHECK (voided_at IS NULL OR voided_at >= 0)',
      ];
}
