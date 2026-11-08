/// The P7 tables (schema v9), in five groups: A custom fields, assignees,
/// votes, relations and sprints; B the whiteboard; C the RPG record; D
/// automation and the activity log; E student mode and dashboard widgets.
///
/// The rules of `tables.dart` and `tables_p4.dart` apply unchanged:
/// `COLLATE BINARY` on every id and reference, derived values are never
/// columns (a vote count, a total XP, a level, a streak, a rank, an automation
/// run count, a GPA), and uniqueness among live rows is a partial index in
/// `database.dart`.
///
/// **Foreign keys.** Only where the child belongs to the parent and its
/// tombstone must follow it (a cascading edge: the sync store parks the child
/// until the parent arrives). Every other link is a plain nullable id with no
/// foreign key (P4-D1): `tasks.assignee_id`, `whiteboards.project_id`, the
/// element references, the log links, `assignments.task_id`, the study log's
/// focus session. Readers treat a link to a deleted or missing row as no link.
///
/// **Column names.** None is called `text` or `table_name` (the generated
/// schema helper collides with `Table.text()` and `Table.tableName`): a
/// whiteboard element's words are `content`.
library;

import 'package:drift/drift.dart';

import 'converters.dart';
import 'sync_columns.dart';

// ═══ A: custom fields, assignees, votes, relations, sprints ═══════════════

/// The kinds of custom field (S-89, 00 section 2.1.1).
const List<String> customFieldTypes = [
  'text',
  'number',
  'url',
  'checkbox',
  'select',
  'rating',
  'date',
  'world_clock',
  'location',
  'button',
];

/// The relation kinds between two tasks.
const List<String> taskRelationKinds = [
  'related',
  'duplicate',
  'parent_of',
  'blocked_by',
];

/// What a custom field is. Class 1.
@DataClassName('CustomFieldDefRow')
class CustomFieldDefs extends Table with SyncColumns {
  TextColumn get name => text()();

  /// One of [customFieldTypes].
  TextColumn get fieldType => text()();

  /// The choices of a `select`, or the button's actions: JSON the domain's
  /// field strategy reads.
  TextColumn get optionsJson => text().withDefault(const Constant('[]'))();

  /// The value a new task gets, as JSON, or null for none.
  TextColumn get defaultJson => text().nullable()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  /// The views the field shows in, as JSON (empty: all).
  TextColumn get visibleViewsJson => text().withDefault(const Constant('[]'))();

  @override
  List<String> get customConstraints => [
        "CHECK (name <> '')",
        'CHECK (position >= 0)',
        "CHECK (field_type IN ('text', 'number', 'url', 'checkbox', 'select', 'rating', 'date', 'world_clock', 'location', 'button'))",
      ];
}

/// One task's value of one field. Class 1, naturally keyed (task, field): id
/// `customFieldValueId`, so two devices that set the same field offline write
/// one row and the merge is per field. Clearing a value is a tombstone.
@DataClassName('CustomFieldValueRow')
class CustomFieldValues extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  TextColumn get fieldId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES custom_field_defs(id) '
      'ON DELETE RESTRICT')();

  /// The value as JSON, typed by the field's kind.
  TextColumn get valueJson => text()();
}

/// A person a task can be given to (single-user "people" list, D-05). Class 1.
/// `tasks.assignee_id` is a soft reference to a row here.
@DataClassName('AssigneeRow')
class Assignees extends Table with SyncColumns {
  TextColumn get name => text()();

  /// An emoji or a short mark.
  TextColumn get avatar => text().nullable()();
  TextColumn get colour => text().nullable()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints =>
      ["CHECK (name <> '')", 'CHECK (position >= 0)'];
}

/// One voter's vote on a task. Class 5 membership, id `taskVoteId` (task,
/// voter): adding is a create or a revive, removing is a tombstone, so a stale
/// add on another device cannot revive a removed vote it never saw. **The
/// count is derived** (live rows per task); no column holds it.
@DataClassName('TaskVoteRow')
class TaskVotes extends Table with SyncColumns {
  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  /// The device id for a new vote; an imported voter id is kept as it was.
  TextColumn get voterId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints => ["CHECK (voter_id <> '')"];
}

/// A link between two tasks. Class 5 membership, id `taskRelationId` (from, to,
/// kind). `related` and `duplicate` are symmetric and stored once with the
/// smaller task id first; `parent_of` and `blocked_by` are directed.
@DataClassName('TaskRelationRow')
class TaskRelations extends Table with SyncColumns {
  TextColumn get fromTaskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  TextColumn get toTaskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();

  /// One of [taskRelationKinds].
  TextColumn get kind => text()();

  @override
  List<String> get customConstraints => [
        'CHECK (from_task_id <> to_task_id)',
        "CHECK (kind IN ('related', 'duplicate', 'parent_of', 'blocked_by'))",
        // Symmetric kinds are stored in one orientation.
        "CHECK (kind NOT IN ('related', 'duplicate') OR "
            'from_task_id < to_task_id)',
      ];
}

/// A sprint. Class 1. Whether one is overdue or how many points it holds is
/// derived.
@DataClassName('SprintRow')
class Sprints extends Table with SyncColumns {
  TextColumn get name => text()();

  /// Class 6 text.
  TextColumn get goal => text().nullable()();

  TextColumn get startDate => text().map(const LocalDateConverter())();
  TextColumn get endDate => text().map(const LocalDateConverter())();

  /// `planned`, `active` or `completed`.
  TextColumn get status => text().withDefault(const Constant('planned'))();

  /// Wall-clock millis the person completed it, or null.
  IntColumn get completedAt => integer().nullable()();

  @override
  List<String> get customConstraints => [
        "CHECK (name <> '')",
        'CHECK (end_date >= start_date)',
        "CHECK (status IN ('planned', 'active', 'completed'))",
      ];
}

/// A task in a sprint. Class 5 membership, id `sprintTaskId` (sprint, task).
@DataClassName('SprintTaskRow')
class SprintTasks extends Table with SyncColumns {
  TextColumn get sprintId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES sprints(id) ON DELETE RESTRICT')();

  TextColumn get taskId => text().customConstraint(
      'NOT NULL COLLATE BINARY REFERENCES tasks(id) ON DELETE RESTRICT')();
}

// ═══ B: the whiteboard (data layer only) ══════════════════════════════════

/// The element kinds of a whiteboard (T14).
const List<String> whiteboardElementKinds = [
  'sticky',
  'text',
  'rectangle',
  'rounded',
  'ellipse',
  'diamond',
  'connector',
  'stroke',
  'frame',
  'linked_card',
  'image',
];

/// A whiteboard. Class 1. The viewport (pan and zoom) is a per-device
/// preference, never a column.
@DataClassName('WhiteboardRow')
class Whiteboards extends Table with SyncColumns {
  TextColumn get title => text().withDefault(const Constant(''))();

  /// The project the board belongs to; null is a standalone board. A soft
  /// reference: a board of a deleted project reads as standalone.
  TextColumn get projectId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();
}

/// One element of a board: one row each, so concurrent edits to different
/// elements, or to different fields of one, all survive. Class 1.
@DataClassName('WhiteboardElementRow')
class WhiteboardElements extends Table with SyncColumns {
  TextColumn get whiteboardId => text()
      .customConstraint('NOT NULL COLLATE BINARY REFERENCES whiteboards(id) '
          'ON DELETE RESTRICT')();

  /// One of [whiteboardElementKinds].
  TextColumn get kind => text()();

  RealColumn get x => real().withDefault(const Constant(0.0))();
  RealColumn get y => real().withDefault(const Constant(0.0))();
  RealColumn get w => real().withDefault(const Constant(0.0))();
  RealColumn get h => real().withDefault(const Constant(0.0))();
  RealColumn get rotation => real().withDefault(const Constant(0.0))();

  /// The stacking key (`FractionalIndex`): reordering one element writes this
  /// one column of this one row.
  TextColumn get zIndex => text().customConstraint('NOT NULL COLLATE BINARY')();

  /// Colours, font, stroke width: JSON.
  TextColumn get styleJson => text().withDefault(const Constant('{}'))();

  /// The words of a sticky, text, frame title or shape label. Class 6.
  TextColumn get content => text().withDefault(const Constant(''))();

  /// What a `linked_card` shows (`task` or `note`) or an `image` is (`file`),
  /// with the id. Soft references.
  TextColumn get refKind => text().nullable()();
  TextColumn get refId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// A freehand stroke's points as a JSON array of numbers `[x0, y0, x1, ...]`
  /// (text, not a blob: the sync wire is JSON). Replaced whole.
  TextColumn get pointsJson => text().nullable()();

  /// Elements that move together.
  TextColumn get groupId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  /// A connector's ends: soft references to other elements of the board.
  TextColumn get fromElementId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();
  TextColumn get toElementId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints => [
        "CHECK (kind IN ('sticky', 'text', 'rectangle', 'rounded', 'ellipse', 'diamond', 'connector', 'stroke', 'frame', 'linked_card', 'image'))",
        'CHECK (w >= 0 AND h >= 0)',
        "CHECK (z_index <> '')",
        "CHECK (ref_kind IS NULL OR ref_kind IN ('task', 'note', 'file'))",
        'CHECK ((ref_kind IS NULL) = (ref_id IS NULL))',
      ];
}

// ═══ C: the RPG record ════════════════════════════════════════════════════

/// One XP award, take-back or state marker. Class 2, append-only, with a
/// deterministic id (`awardId`: the tf_domain `AwardRecord.id`, a uuidv5 of
/// source, kind, direction and ordinal), so the same event on two devices is
/// one row, and re-completing a task cannot award twice. Never edited or
/// deleted: un-completing writes a **revoke** with the same key and ordinal;
/// completing again writes the next grant. Every total, level, streak, stat,
/// season and the hard-mode state is folded from these rows (`AwardLedger`) and
/// is never a column.
@DataClassName('XpEventRow')
class XpEvents extends Table with SyncColumns {
  /// `AwardKind.wire`.
  TextColumn get kind => text()();
  TextColumn get sourceKind => text()();
  TextColumn get sourceId => text()();

  /// `grant` or `revoke`.
  TextColumn get direction => text()();

  /// Which grant or revoke of the key this is, from 0.
  IntColumn get ordinal => integer().withDefault(const Constant(0))();

  /// Account XP, a magnitude (a deduction kind subtracts it).
  IntColumn get xp => integer().withDefault(const Constant(0))();

  /// `RpgStat.dbValue` or null.
  TextColumn get stat => text().nullable()();
  IntColumn get statXp => integer().withDefault(const Constant(0))();

  /// The person's local calendar day of the event.
  TextColumn get occurredOn => text().map(const LocalDateConverter())();

  /// The instant, milliseconds since the Unix epoch.
  IntColumn get occurredAtMs => integer()();

  @override
  List<String> get customConstraints => [
        "CHECK (kind <> '' AND source_kind <> '' AND source_id <> '')",
        "CHECK (direction IN ('grant', 'revoke'))",
        'CHECK (ordinal >= 0 AND xp >= 0 AND stat_xp >= 0)',
        "CHECK (stat IS NULL OR stat IN ('strength', 'intelligence', "
            "'discipline', 'wisdom', 'focus'))",
        'CHECK (stat_xp = 0 OR stat IS NOT NULL)',
      ];
}

/// A badge earned. Class 2, naturally keyed by the badge: id
/// `NaturallyKeyedTable.badges`. A badge is earned once for ever; the XP it
/// paid is the `xp_events` row with source `badge`.
@DataClassName('BadgeRow')
class Badges extends Table with SyncColumns {
  TextColumn get badgeKey => text()();
  TextColumn get earnedOn => text().map(const LocalDateConverter())();
  IntColumn get earnedAtMs => integer()();

  @override
  List<String> get customConstraints => ["CHECK (badge_key <> '')"];
}

/// A card unlocked. Class 2, naturally keyed by the card: id
/// `NaturallyKeyedTable.rpgCards`.
@DataClassName('RpgCardRow')
class RpgCards extends Table with SyncColumns {
  TextColumn get cardKey => text()();
  TextColumn get earnedOn => text().map(const LocalDateConverter())();
  IntColumn get earnedAtMs => integer()();

  @override
  List<String> get customConstraints => ["CHECK (card_key <> '')"];
}

/// The character's identity. Class 4 singleton: ONE row, with a fixed
/// deterministic id so two devices that first write it write the same row.
/// Only the name and the avatar are stored; level and hard mode are derived.
@DataClassName('RpgProfileRow')
class RpgProfiles extends Table with SyncColumns {
  TextColumn get displayName => text().withDefault(const Constant(''))();
  TextColumn get avatar => text().nullable()();

  /// One row by construction: the id is `rpgProfileId()`, written out here
  /// (a test pins the two together).
  @override
  List<String> get customConstraints =>
      ["CHECK (id = '55a5d40a-5f07-58cb-ad0e-37ccc37493ae')"];
}

/// A 66-day program. Class 1. Whether it is running, completed or ended is
/// derived from its start date and its days; only the person's own reset
/// (`archived_at`) is stored.
@DataClassName('RpgProgramRow')
class RpgPrograms extends Table with SyncColumns {
  TextColumn get title =>
      text().withDefault(const Constant('The 66-Day Reset'))();
  TextColumn get startDate => text().map(const LocalDateConverter())();

  /// Wall-clock millis the person reset (archived) it, or null while current.
  IntColumn get archivedAt => integer().nullable()();
}

/// One checked-in day of a program. Class 1 (not Class 2: the note is
/// editable, S-72), naturally keyed (program, day): id `programDayId`, so two
/// devices checking in the same day write one row.
@DataClassName('RpgProgramDayRow')
class RpgProgramDays extends Table with SyncColumns {
  TextColumn get programId => text()
      .customConstraint('NOT NULL COLLATE BINARY REFERENCES rpg_programs(id) '
          'ON DELETE RESTRICT')();

  /// 1..66.
  IntColumn get day => integer()();
  TextColumn get date => text().map(const LocalDateConverter())();

  /// Class 6 text.
  TextColumn get note => text().nullable()();

  @override
  List<String> get customConstraints => ['CHECK (day >= 1 AND day <= 66)'];
}

// ═══ D: automation and the activity log ═══════════════════════════════════

/// An automation rule (S-79, S-80). Class 1. The trigger, the conditions and
/// the actions are the domain model's JSON (`AutomationRule.toJson`), one
/// column each, so editing the actions does not clash with renaming. The run
/// count and last run are derived from `automation_logs`.
@DataClassName('AutomationRuleRow')
class AutomationRules extends Table with SyncColumns {
  TextColumn get name => text()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  TextColumn get triggerJson => text()();
  TextColumn get conditionsJson => text().withDefault(const Constant('[]'))();
  TextColumn get actionsJson => text().withDefault(const Constant('[]'))();

  @override
  List<String> get customConstraints => ["CHECK (name <> '')"];
}

/// One action of one rule run. Class 2, append-only, id the domain
/// `AutomationLogEntry.id` (uuidv5 of rule, event key and action index): two
/// devices that run the same rule for the same event write the same row. The
/// rule is a soft reference (a log outlives its rule); the name is a snapshot.
@DataClassName('AutomationLogRow')
class AutomationLogs extends Table with SyncColumns {
  TextColumn get ruleId => text().customConstraint('NOT NULL COLLATE BINARY')();
  TextColumn get ruleName => text()();
  TextColumn get eventKey => text()();
  IntColumn get actionIndex => integer()();

  /// `success` or `failed`.
  TextColumn get status => text()();
  TextColumn get message => text().withDefault(const Constant(''))();
  IntColumn get atMs => integer()();
  TextColumn get occurredOn => text().map(const LocalDateConverter())();

  /// The task the event was about (soft reference), or null.
  TextColumn get taskId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();
  IntColumn get depth => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (status IN ('success', 'failed'))",
        'CHECK (action_index >= 0 AND depth >= 0)',
      ];
}

/// A time-of-day trigger a person scheduled (S-81). Class 1. Whether it fired
/// today (`last_fired_date`) is a per-device preference, never a column, so two
/// devices cannot race on it.
@DataClassName('ScheduledTriggerRow')
class ScheduledTriggers extends Table with SyncColumns {
  TextColumn get name => text()();

  /// Minutes after local midnight, 0..1439.
  IntColumn get minuteOfDay => integer()();

  /// ISO weekdays as a bit mask: bit 0 Monday .. bit 6 Sunday. 127 is daily.
  IntColumn get weekdaysMask => integer().withDefault(const Constant(127))();

  /// The notification text.
  TextColumn get message => text().withDefault(const Constant(''))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
        'CHECK (minute_of_day >= 0 AND minute_of_day <= 1439)',
        'CHECK (weekdays_mask >= 1 AND weekdays_mask <= 127)',
      ];
}

/// One thing the person (or an automation) did, for the activity log (S-78).
/// Class 2, append-only; a random id (two devices never write the same entry);
/// written by the repository layer, never by feature code, and not for a
/// change that arrived by sync (the device that made it logged it). Clearing
/// old entries is a tombstone.
@DataClassName('ActivityLogRow')
class ActivityLog extends Table with SyncColumns {
  /// `ActivityAction.wire`.
  TextColumn get actionKind => text()();
  TextColumn get entityType => text()();
  TextColumn get entityId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// The entity's name when it happened (it may be gone later).
  TextColumn get entityLabel => text().withDefault(const Constant(''))();
  IntColumn get atMs => integer()();
  TextColumn get occurredOn => text().map(const LocalDateConverter())();
  TextColumn get metaJson => text().withDefault(const Constant('{}'))();

  @override
  List<String> get customConstraints => [
        "CHECK (action_kind IN ('created', 'completed', 'updated', 'deleted', "
            "'restored'))",
        "CHECK (entity_type <> '')",
      ];
}

// ═══ E: student mode and dashboard widgets ════════════════════════════════

/// The assignment kinds.
const List<String> assignmentTypes = [
  'homework',
  'quiz',
  'exam',
  'project',
  'lab',
];

/// A subject (a course). Class 1. Deleting one that has work is refused (the
/// person archives it): the edges to its assignments, exams and study logs are
/// restrict-by-policy.
@DataClassName('SubjectRow')
class Subjects extends Table with SyncColumns {
  TextColumn get name => text()();
  TextColumn get colour => text().nullable()();
  TextColumn get icon => text().nullable()();
  TextColumn get teacher => text().nullable()();

  /// Credits in tenths (3.5 credits is 35). Never a float.
  IntColumn get creditsTenths => integer().withDefault(const Constant(0))();

  /// A label the semesters are ordered by (`2026 Fall`).
  TextColumn get semester => text().nullable()();

  /// The final letter, or null while the subject is not graded.
  TextColumn get letterGrade => text().nullable()();

  /// The letter the student is aiming for.
  TextColumn get targetGrade => text().nullable()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        "CHECK (name <> '')",
        'CHECK (credits_tenths >= 0 AND credits_tenths <= 1000)',
        'CHECK (position >= 0)',
      ];
}

/// A piece of coursework. Class 1. The optional `task_id` is a soft reference
/// to the task made for it.
@DataClassName('AssignmentRow')
class Assignments extends Table with SyncColumns {
  /// A soft reference to the subject (restrict-by-policy edge in the
  /// registry): a subject that arrives after its work must not fail a batch.
  TextColumn get subjectId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();
  TextColumn get title => text()();

  /// One of [assignmentTypes].
  TextColumn get assignmentType =>
      text().withDefault(const Constant('homework'))();
  TextColumn get dueDate => text().nullable().map(const LocalDateConverter())();

  /// `todo` or `done`.
  TextColumn get status => text().withDefault(const Constant('todo'))();

  /// The score in hundredths of a percent (85.5% is 8550), or null.
  IntColumn get gradeBp => integer().nullable()();

  /// The share of the course grade in hundredths of a percent.
  IntColumn get weightBp => integer().withDefault(const Constant(0))();
  TextColumn get taskId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints => [
        "CHECK (title <> '')",
        "CHECK (assignment_type IN ('homework', 'quiz', 'exam', 'project', 'lab'))",
        "CHECK (status IN ('todo', 'done'))",
        'CHECK (grade_bp IS NULL OR (grade_bp >= 0 AND grade_bp <= 100000))',
        'CHECK (weight_bp >= 0 AND weight_bp <= 10000)',
      ];
}

/// An exam. Class 1.
@DataClassName('ExamRow')
class Exams extends Table with SyncColumns {
  TextColumn get subjectId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get examDate => text().map(const LocalDateConverter())();
  IntColumn get gradeBp => integer().nullable()();
  IntColumn get weightBp => integer().withDefault(const Constant(0))();

  @override
  List<String> get customConstraints => [
        'CHECK (grade_bp IS NULL OR (grade_bp >= 0 AND grade_bp <= 100000))',
        'CHECK (weight_bp >= 0 AND weight_bp <= 10000)',
      ];
}

/// Study time logged. Class 2, append-only (a correction is a tombstone and a
/// new row); random id. `focus_session_id` is a soft reference.
@DataClassName('StudyLogRow')
class StudyLogs extends Table with SyncColumns {
  TextColumn get subjectId =>
      text().customConstraint('NOT NULL COLLATE BINARY')();
  IntColumn get minutes => integer()();
  TextColumn get onDate => text().map(const LocalDateConverter())();
  TextColumn get focusSessionId =>
      text().nullable().customConstraint('NULL COLLATE BINARY')();

  @override
  List<String> get customConstraints =>
      ['CHECK (minutes >= 1 AND minutes <= 1440)'];
}

/// A widget on the Today dashboard (T29). Class 1: the layout is shared as an
/// order and a size hint; the column count is decided by the breakpoint.
@DataClassName('DashboardWidgetRow')
class DashboardWidgets extends Table with SyncColumns {
  TextColumn get kind => text()();
  TextColumn get configJson => text().withDefault(const Constant('{}'))();

  /// The order key (`FractionalIndex`).
  TextColumn get position =>
      text().customConstraint('NOT NULL COLLATE BINARY')();

  /// `small`, `medium` or `large`.
  TextColumn get size => text().withDefault(const Constant('medium'))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  @override
  List<String> get customConstraints => [
        "CHECK (kind <> '')",
        "CHECK (size IN ('small', 'medium', 'large'))",
      ];
}
