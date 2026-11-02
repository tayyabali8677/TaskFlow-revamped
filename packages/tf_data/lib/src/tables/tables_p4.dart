/// The P4 tables (schema v6): habit challenges, the daily routine, wellness
/// logs, goals with key results and milestones, and the ritual and weekly
/// review documents. `habits`, `habit_completions` and `habit_skips` already
/// exist in `tables.dart` (v6 adds columns to `habits`).
///
/// Every table here replicates and carries `SyncColumns`; the class of each is
/// in `table_registry.dart`. The rules of `tables.dart` apply unchanged:
/// synchronisable children are `ON DELETE RESTRICT`, with `COLLATE BINARY` on
/// every id and reference, and **uniqueness among live rows is a partial index
/// in `database.dart`**, not a table constraint, so a tombstoned row never
/// blocks a key that is free again.
///
/// Derived values are never columns (Class 3): streaks, challenge progress,
/// goal progress, "missed" milestones, sleep duration, word counts.
///
/// Naturally keyed rows (one routine log per item and day, one mood per day,
/// ...) have ids derived from the key (`life_ids.dart`), so two devices that
/// log the same thing offline write the same row.
library;

import 'package:drift/drift.dart';

import 'converters.dart';
import 'sync_columns.dart';

// ─── Habits ───────────────────────────────────────────────────────────────

/// A time-boxed commitment on a habit. Class 1. Days completed and remaining,
/// and whether the challenge failed, are derived from the habit's history
/// (`ChallengeProgress` in tf_domain); only the user's own decision
/// (`abandoned`, or a stored `completed`/`failed` outcome) is stored.
@DataClassName('HabitChallengeRow')
class HabitChallenges extends Table with SyncColumns {
  TextColumn get habitId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES habits(id) ON DELETE RESTRICT')();

  TextColumn get title => text()();

  IntColumn get targetDays => integer()();

  TextColumn get startDate => text().map(const LocalDateConverter())();
  TextColumn get endDate => text().map(const LocalDateConverter())();

  /// `active`, `completed`, `failed` or `abandoned`.
  TextColumn get status => text().withDefault(const Constant('active'))();

  @override
  List<String> get customConstraints => [
        'CHECK (target_days >= 1 AND end_date >= start_date)',
        "CHECK (status IN ('active', 'completed', 'failed', 'abandoned'))",
      ];
}

// ─── Routine ──────────────────────────────────────────────────────────────

/// One line of the daily routine. Class 1.
@DataClassName('RoutineItemRow')
class RoutineItems extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();

  /// `check` (done or not) or `counter` (reach [target]).
  TextColumn get kind => text().withDefault(const Constant('check'))();

  /// What counts as done: 1 for a check, the count for a counter.
  IntColumn get target => integer().withDefault(const Constant(1))();

  IntColumn get position => integer().withDefault(const Constant(0))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('check', 'counter'))",
        'CHECK (target >= 1)',
      ];
}

/// What was logged for a routine item on a day. Naturally keyed
/// (item, date); id `routineLogId`.
///
/// Registered `fieldLevelLww`, not append-only, on purpose (plan D-7): a
/// counter has to be editable. Two devices counting the same day concurrently
/// keep the later write of `value`; they do not add.
@DataClassName('RoutineLogRow')
class RoutineLogs extends Table with SyncColumns {
  TextColumn get itemId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES routine_items(id) ON DELETE RESTRICT')();

  TextColumn get date => text().map(const LocalDateConverter())();

  IntColumn get value => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => ['CHECK (value >= 0)'];
}

// ─── Wellness ─────────────────────────────────────────────────────────────

/// One mood per day, edited rather than added to (SI S-41). Id `moodLogId`.
@DataClassName('MoodLogRow')
class MoodLogs extends Table with SyncColumns {
  TextColumn get date => text().map(const LocalDateConverter())();

  /// 1 (lowest) to 5.
  IntColumn get level => integer()();

  /// Class 6 long text.
  TextColumn get note => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (level >= 1 AND level <= 5)'];
}

/// One night per date (the date the sleep ENDED on, i.e. the wake day).
/// Id `sleepLogId`.
///
/// Times are local wall-clock text, `HH:mm`, never instants: a night is
/// "23:30 to 07:00" wherever the device is, so a DST change or a time zone
/// cannot rewrite it. A wake time at or before the bedtime means the night
/// crossed midnight; the duration is derived (`SleepDuration`), never stored.
@DataClassName('SleepLogRow')
class SleepLogs extends Table with SyncColumns {
  TextColumn get date => text().map(const LocalDateConverter())();

  TextColumn get bedtime => text()();
  TextColumn get wakeTime => text()();

  /// 1 to 5, optional.
  IntColumn get quality => integer().nullable()();

  /// Class 6 long text.
  TextColumn get notes => text().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (bedtime GLOB '[0-2][0-9]:[0-5][0-9]' "
            "AND wake_time GLOB '[0-2][0-9]:[0-5][0-9]')",
        'CHECK (quality IS NULL OR (quality >= 1 AND quality <= 5))',
      ];
}

/// A gratitude line. Class 6 long text; one per (date, position), id
/// `gratitudeEntryId`. The column is `body`, not the plan's `text`: a column
/// named `text` makes the generated schema helper declare a member that
/// collides with `Table.text()` (the same trap as `table_name`, P2-T10-2).
@DataClassName('GratitudeEntryRow')
class GratitudeEntries extends Table with SyncColumns {
  TextColumn get date => text().map(const LocalDateConverter())();

  /// The slot within the day, from 0.
  IntColumn get position => integer().withDefault(const Constant(0))();

  TextColumn get body => text()();

  @override
  List<String> get customConstraints => ['CHECK (position >= 0)'];
}

/// Water and steps for one day. Id `wellnessDayId`. Counters are edited in
/// place (an increment is a write of the new total), so two devices counting
/// one day keep the later total; the wellness goals themselves are settings.
@DataClassName('WellnessDayRow')
class WellnessDays extends Table with SyncColumns {
  TextColumn get date => text().map(const LocalDateConverter())();

  IntColumn get waterCount => integer().withDefault(const Constant(0))();
  IntColumn get steps => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints =>
      ['CHECK (water_count >= 0 AND steps >= 0)'];
}

// ─── Goals ────────────────────────────────────────────────────────────────

/// A quarterly goal. Class 1. Progress is derived from its key results.
@DataClassName('GoalRow')
class Goals extends Table with SyncColumns {
  TextColumn get title => text()();

  /// Class 6 long text.
  TextColumn get description => text().nullable()();

  /// `YYYY-Qn`.
  TextColumn get quarter => text()();

  TextColumn get icon => text().nullable()();
  TextColumn get colour => text().nullable()();

  /// `active`, `achieved` or `abandoned`.
  TextColumn get status => text().withDefault(const Constant('active'))();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (quarter GLOB '[0-9][0-9][0-9][0-9]-Q[1-4]')",
        "CHECK (status IN ('active', 'achieved', 'abandoned'))",
      ];
}

/// A measurable result of a goal. Class 1. `REAL` is acceptable here: these
/// are counts and percentages, not money.
@DataClassName('KeyResultRow')
class KeyResults extends Table with SyncColumns {
  TextColumn get goalId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES goals(id) ON DELETE RESTRICT')();

  TextColumn get title => text()();

  RealColumn get currentValue => real().withDefault(const Constant(0))();
  RealColumn get targetValue => real().withDefault(const Constant(1))();
  TextColumn get unit => text().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints =>
      ['CHECK (current_value >= 0 AND target_value >= 0)'];
}

/// "This goal is served by that task, habit or project". Class 5 membership
/// with its own id and tombstone; id `goalLinkId`. The target is polymorphic,
/// so [targetId] is not a foreign key: a link to a deleted target is read as
/// no link.
@DataClassName('GoalLinkRow')
class GoalLinks extends Table with SyncColumns {
  TextColumn get goalId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES goals(id) ON DELETE RESTRICT')();

  /// `task`, `habit` or `project`.
  TextColumn get targetType => text()();

  TextColumn get targetId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints =>
      ["CHECK (target_type IN ('task', 'habit', 'project'))"];
}

/// A dated checkpoint of a project. Class 1. Only the user's own
/// `upcoming`/`in_progress`/`completed` is stored; "missed" and the days
/// remaining are derived from [dueDate] and today (`MilestoneState`).
@DataClassName('MilestoneRow')
class Milestones extends Table with SyncColumns {
  TextColumn get projectId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES projects(id) ON DELETE RESTRICT')();

  TextColumn get name => text()();

  /// Class 6 long text.
  TextColumn get description => text().nullable()();

  TextColumn get dueDate => text().map(const LocalDateConverter()).nullable()();

  /// `upcoming`, `in_progress`, `completed` or `missed` (the last is only ever
  /// derived, but the column accepts it so an imported value is not lost).
  TextColumn get status => text().withDefault(const Constant('upcoming'))();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (status IN ('upcoming', 'in_progress', 'completed', 'missed'))",
      ];
}

// ─── Reflection ───────────────────────────────────────────────────────────

/// One morning or evening ritual, a draft until [completedAt] is set. Class 6.
/// Id `ritualLogId` (kind, date), so a ritual restarted on another device the
/// same day is the same row.
///
/// The task ids are a SNAPSHOT (JSON) on purpose: a ritual is a historical
/// document and must not change when tasks later do.
@DataClassName('RitualLogRow')
class RitualLogs extends Table with SyncColumns {
  /// `morning` or `evening`.
  TextColumn get kind => text()();

  TextColumn get date => text().map(const LocalDateConverter())();

  TextColumn get intention => text().nullable()();
  TextColumn get reflection => text().nullable()();
  TextColumn get wins => text().nullable()();

  /// JSON list of task ids shown in the ritual (Top 3, unfinished).
  TextColumn get taskIdsJson => text().nullable()();

  /// The wizard step the user reached, so a draft resumes where it stopped.
  IntColumn get step => integer().withDefault(const Constant(0))();

  /// Wall-clock millis the ritual was completed; null while it is a draft.
  IntColumn get completedAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('morning', 'evening'))",
        'CHECK (step >= 0)',
      ];
}

/// The weekly review, a draft until [completedAt] is set. Class 6. Id
/// `weeklyReviewId` (the week's Monday). The JSON columns are snapshots: a
/// review is a historical document.
@DataClassName('WeeklyReviewRow')
class WeeklyReviews extends Table with SyncColumns {
  /// The Monday the week starts on.
  TextColumn get weekStart => text().map(const LocalDateConverter())();

  TextColumn get reflection => text().nullable()();
  TextColumn get nextPrioritiesJson => text().nullable()();
  TextColumn get carriedOverJson => text().nullable()();
  TextColumn get goalsSnapshotJson => text().nullable()();

  IntColumn get step => integer().withDefault(const Constant(0))();
  IntColumn get completedAt => integer().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (step >= 0)'];
}
