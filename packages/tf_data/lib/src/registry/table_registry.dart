/// The declared shape of the schema, implementing
/// `docs/specs/04-SYNC-READINESS.md` sections 5.3 and 6.
///
/// Two things are declared here that cannot be read off the table definitions:
/// which conflict class each table belongs to, and which parent-child edges
/// propagate a tombstone.
///
/// **Declared, not discovered.** Drift knows the foreign keys, so a subtree
/// walk could in principle be derived from them. It deliberately is not,
/// because the foreign keys cannot say whether an edge *should* cascade a
/// tombstone. Deleting a project should tombstone its tasks; deleting an
/// account must refuse while transactions still point at it, even though both
/// are foreign keys pointing the same direction. Only a person can decide that,
/// so a person writes it down and a test checks nothing was forgotten.
///
/// The coverage tests over this file are what keep the strategy honest. Without
/// them, table forty-one gets added in Phase 6 with no class, nobody notices,
/// and the whole design has quietly lapsed years before anyone tries to sync.
library;

import 'package:tf_domain/tf_domain.dart';

/// One table's declaration.
final class TableSpec {
  const TableSpec(
    this.name,
    this.syncClass, {
    this.naturalKey,
    this.syncEnabled = false,
    this.immutableColumns = const [],
    this.longTextColumns = const [],
    this.localColumns = const [],
  });

  /// The SQL table name, exactly as it appears in the generated schema.
  final String name;

  /// Which conflict class resolves this table's rows.
  final SyncClass syncClass;

  /// The columns forming this table's natural uniqueness key, if it has one.
  ///
  /// Present exactly when the table's ids are derived rather than generated.
  /// The unique constraint and the primary key then agree by construction.
  final List<String>? naturalKey;

  /// Whether this table takes part in sync NOW (P2 recipe step 6).
  ///
  /// Distinct from [replicates]: every Class 1, 2, 4 and 5 table carries the
  /// tracking columns from day one, but only the enabled ones get the capture
  /// triggers, field clocks and outbox rows, and (from T12) travel to peers.
  /// A table is enabled in the phase that ships its repository and its
  /// simulation. Always false for a table that does not [replicates].
  final bool syncEnabled;

  /// Class 2 money-bearing columns. A remote change to one is quarantined as
  /// an anomaly, never applied (04-SR 6.1).
  final List<String> immutableColumns;

  /// Class 6 long-text columns: a concurrent edit keeps the loser in
  /// `sync_conflict` instead of discarding it (plan 2.4).
  final List<String> longTextColumns;

  /// Cache columns that stay on this install: no field clock, no wire.
  final List<String> localColumns;

  /// Whether rows here need the four tracking columns and a tombstone.
  bool get replicates => syncClass.replicates;

  @override
  String toString() => '$name (${syncClass.name})';
}

/// One parent-child relationship.
final class DependencyEdge {
  const DependencyEdge({
    required this.parent,
    required this.child,
    required this.childColumn,
    required this.cascadesTombstone,
    this.softReference = false,
  });

  /// The table being deleted.
  final String parent;

  /// The table holding the reference.
  final String child;

  /// The referencing column on [child].
  final String childColumn;

  /// Whether tombstoning a [parent] row must also tombstone the [child] rows
  /// that point at it.
  ///
  /// False means the relationship is restrict-by-policy: the delete is refused
  /// while children exist, and the user reassigns them first. Deleting an
  /// account does not delete its transactions; it is refused, because the
  /// money really moved and erasing the record of it is never what was meant.
  final bool cascadesTombstone;

  /// True when [childColumn] is a plain id with NO database foreign key (the
  /// P4-D1 rule for links that cross devices and must not fail a sync batch
  /// that arrives out of order). The edge still drives the delete refusal, the
  /// purge guard, the index and the purge order; only the schema tests differ:
  /// they assert such a column has no foreign key instead of one.
  final bool softReference;

  @override
  String toString() => '$parent -> $child.$childColumn'
      '${cascadesTombstone ? '' : ' (restrict)'}';
}

/// The columns of each ledger table that are written once, at insert, and never
/// again: the money-bearing columns of 04-SR 6.1 plus the two links a record
/// is born with. (`superseded_by_id`, `voided_at`, `void_reason`, the category
/// and the annotations are the only things that change afterwards.) Used by the
/// registry, the database guard triggers and the tests.
const Map<String, List<String>> ledgerImmutableColumns = {
  'transactions': _transactionsImmutable,
  'transfers': _transfersImmutable,
  'savings_contributions': _contributionsImmutable,
  'debt_repayments': _repaymentsImmutable,
};

const List<String> _transactionsImmutable = [
  'account_id',
  'entry_type',
  'amount_minor',
  'currency',
  'date',
  'supersedes_id',
  'reverses_id',
];
const List<String> _transfersImmutable = [
  'from_account_id',
  'to_account_id',
  'amount_minor',
  'currency',
  'fee_minor',
  'fee_account_id',
  'date',
  'supersedes_id',
  'reverses_id',
];
const List<String> _contributionsImmutable = [
  'goal_id',
  'account_id',
  'kind',
  'amount_minor',
  'currency',
  'date',
  'supersedes_id',
  'reverses_id',
];
const List<String> _repaymentsImmutable = [
  'debt_id',
  'account_id',
  'kind',
  'amount_minor',
  'currency',
  'date',
  'supersedes_id',
  'reverses_id',
];

/// Every table in the current schema, with its class.
///
/// A table missing from this list fails `table_registry_test.dart`, which
/// compares it against the tables Drift actually generated.
const List<TableSpec> schemaTables = [
  // Local-only. Never leaves this install, so it needs no tracking columns and
  // its children may cascade physically.
  TableSpec('device', SyncClass.localOnly),
  TableSpec('device_preferences', SyncClass.localOnly),
  // Schema v2: what this install did with a legacy export. See tables.dart.
  TableSpec('import_runs', SyncClass.localOnly),
  TableSpec('import_records', SyncClass.localOnly),
  // Schema v3: this device's OS notification registrations. Local cache.
  TableSpec('reminder_registrations', SyncClass.localOnly),
  // Schema v4: sync bookkeeping. What this install has seen, queued and
  // parked. See sync_tables.dart.
  TableSpec('sync_field_clock', SyncClass.localOnly),
  TableSpec('sync_outbox', SyncClass.localOnly),
  TableSpec('sync_apply_state', SyncClass.localOnly),
  TableSpec('sync_state', SyncClass.localOnly),
  TableSpec('sync_peer', SyncClass.localOnly),
  TableSpec('sync_conflict', SyncClass.localOnly),
  TableSpec('sync_parked', SyncClass.localOnly),
  // Schema v5: where this install's focus timer stood. A singleton.
  TableSpec('focus_timer_state', SyncClass.localOnly),
  // Schema v7: derived indexes over note bodies, rebuilt from the notes
  // themselves (never synced, never backed up). `notes_fts` is an FTS5 virtual
  // table; its shadow tables (`notes_fts_*`) are SQLite's and are not listed.
  TableSpec('note_link_index', SyncClass.localOnly),
  TableSpec('notes_fts', SyncClass.localOnly),

  // Class 1: mutable records, resolved per field.
  TableSpec('areas', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'projects',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description'],
  ),
  TableSpec(
    'tasks',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['notes'],
  ),
  TableSpec('subtasks', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec('tags', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'habits',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description'],
  ),
  TableSpec('recurrence_rules', SyncClass.fieldLevelLww, syncEnabled: true),
  // Schema v3.
  TableSpec('reminders', SyncClass.fieldLevelLww, syncEnabled: true),
  // Schema v8 (P6): the finance tables sync.
  TableSpec('accounts', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec('finance_categories', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'recurrence_overrides',
    SyncClass.fieldLevelLww,
    naturalKey: ['rule_id', 'occurrence_date'],
    syncEnabled: true,
  ),

  // Schema v5 (P3).
  TableSpec('energy_zones', SyncClass.fieldLevelLww, syncEnabled: true),

  // Schema v6 (P4).
  TableSpec('habit_challenges', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec('routine_items', SyncClass.fieldLevelLww, syncEnabled: true),
  // Plan D-7: a counter must be editable, so a routine log is Class 1, not an
  // append-only fact. Two devices counting one day keep the later value.
  TableSpec(
    'routine_logs',
    SyncClass.fieldLevelLww,
    naturalKey: ['item_id', 'date'],
    syncEnabled: true,
  ),
  // Editable once-a-day records: logging again edits (SI S-41).
  TableSpec(
    'mood_logs',
    SyncClass.fieldLevelLww,
    naturalKey: ['date'],
    syncEnabled: true,
    longTextColumns: ['note'],
  ),
  TableSpec(
    'sleep_logs',
    SyncClass.fieldLevelLww,
    naturalKey: ['date'],
    syncEnabled: true,
    longTextColumns: ['notes'],
  ),
  TableSpec(
    'wellness_days',
    SyncClass.fieldLevelLww,
    naturalKey: ['date'],
    syncEnabled: true,
  ),
  TableSpec(
    'goals',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description'],
  ),
  TableSpec('key_results', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'milestones',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description'],
  ),

  // Schema v7 (P5). The note body is Class 6 text inside a Class 1 row: the
  // title, folder, pin and colour merge per field, and two devices editing the
  // body keep the later one with the loser recoverable in `sync_conflict`.
  TableSpec('note_folders', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'notes',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['body'],
  ),
  TableSpec(
    'reading_items',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['notes'],
  ),
  TableSpec(
    'templates',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description', 'body'],
  ),
  TableSpec('template_items', SyncClass.fieldLevelLww, syncEnabled: true),

  // Class 6: prose a person wrote in a sitting. The loser of a concurrent
  // edit is kept in `sync_conflict`, not discarded.
  TableSpec(
    'gratitude_entries',
    SyncClass.longText,
    naturalKey: ['date', 'position'],
    syncEnabled: true,
    longTextColumns: ['body'],
  ),
  TableSpec(
    'ritual_logs',
    SyncClass.longText,
    naturalKey: ['kind', 'date'],
    syncEnabled: true,
    longTextColumns: ['intention', 'reflection', 'wins'],
  ),
  TableSpec(
    'weekly_reviews',
    SyncClass.longText,
    naturalKey: ['week_start'],
    syncEnabled: true,
    longTextColumns: ['reflection'],
  ),

  // Class 5: membership rows, each with its own id, clock and tombstone.
  // Schema v8 (P6).
  TableSpec('savings_goals', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'debts',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['description'],
  ),
  TableSpec(
    'budgets',
    SyncClass.fieldLevelLww,
    naturalKey: ['category_id', 'period_month'],
    syncEnabled: true,
  ),

  TableSpec('task_tags', SyncClass.setMembership, syncEnabled: true),
  TableSpec(
    'transaction_receipts',
    SyncClass.setMembership,
    naturalKey: ['transaction_id', 'file_id'],
    syncEnabled: true,
  ),
  // Schema v6 (P4).
  TableSpec(
    'goal_links',
    SyncClass.setMembership,
    naturalKey: ['goal_id', 'target_type', 'target_id'],
    syncEnabled: true,
  ),

  // Schema v7 (P5).
  TableSpec(
    'note_tags',
    SyncClass.setMembership,
    naturalKey: ['note_id', 'tag_id'],
    syncEnabled: true,
  ),
  TableSpec(
    'note_task_links',
    SyncClass.setMembership,
    naturalKey: ['note_id', 'task_id'],
    syncEnabled: true,
  ),
  TableSpec(
    'reading_item_tags',
    SyncClass.setMembership,
    naturalKey: ['reading_item_id', 'tag_id'],
    syncEnabled: true,
  ),

  // Class 2: append-only facts, merged by union.
  // Schema v6 (P4). Un-completing tombstones the row and completing again
  // revives the same deterministic id, so the only fields that ever change are
  // the tombstone and the display `recorded_at` (two devices that complete the
  // same day offline write different `recorded_at` values for one row, which
  // must merge rather than be quarantined). The key columns are what the id is
  // derived from and cannot differ. A skip's `reason` is editable.
  TableSpec(
    'habit_completions',
    SyncClass.appendOnly,
    naturalKey: ['habit_id', 'date'],
    syncEnabled: true,
    immutableColumns: ['habit_id', 'date'],
  ),
  TableSpec(
    'habit_skips',
    SyncClass.appendOnly,
    naturalKey: ['habit_id', 'date'],
    syncEnabled: true,
    immutableColumns: ['habit_id', 'date'],
  ),
  // Schema v7 (P5). A version is a snapshot: its content never changes after
  // the append (a person deleting one is a tombstone). Ids are random, so two
  // devices never write the same version with different content; a differing
  // remote copy of one is quarantined as an anomaly, not applied.
  TableSpec(
    'note_versions',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: [
      'note_id',
      'title',
      'body',
      'body_format',
      'saved_at',
      'reason',
    ],
  ),
  // Schema v8 (P6): the ledger. Every money-bearing column and both chain
  // links written at insert are immutable (a remote change to one is
  // quarantined as an anomaly, never applied). What can change after the
  // append: the category and description (classification and annotation, per
  // 04-SR 6.1), `superseded_by_id` (the original learns it was corrected) and
  // `voided_at` / `void_reason`.
  TableSpec(
    'transactions',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: _transactionsImmutable,
  ),
  TableSpec(
    'transfers',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: _transfersImmutable,
  ),
  TableSpec(
    'savings_contributions',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: _contributionsImmutable,
  ),
  TableSpec(
    'debt_repayments',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: _repaymentsImmutable,
  ),
  // The file index: content addressed, so the id is derived from the hash and
  // two devices that add the same bytes write the same row.
  TableSpec(
    'files',
    SyncClass.appendOnly,
    naturalKey: ['sha256'],
    syncEnabled: true,
    immutableColumns: ['sha256', 'size_bytes', 'mime_type', 'storage_key'],
  ),
  // Schema v5 (P3). A finished focus phase is a fact: every measured column
  // is immutable (a remote change to one is quarantined, never applied), so
  // only the tombstone can change after the append.
  TableSpec(
    'focus_sessions',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: [
      'task_id',
      'task_title_snapshot',
      'kind',
      'started_at',
      'ended_at',
      'planned_seconds',
      'actual_seconds',
      'completed',
      'local_date',
      'sound_used',
    ],
  ),

  // ═══ Schema v9 (P7). ═══════════════════════════════════════════════════
  // A: custom fields, assignees, votes, relations, sprints.
  TableSpec('custom_field_defs', SyncClass.fieldLevelLww, syncEnabled: true),
  // Naturally keyed (task, field): one row per task and field, so two devices
  // that set the same field offline merge per field.
  TableSpec(
    'custom_field_values',
    SyncClass.fieldLevelLww,
    naturalKey: ['task_id', 'field_id'],
    syncEnabled: true,
  ),
  TableSpec('assignees', SyncClass.fieldLevelLww, syncEnabled: true),
  // The vote COUNT is Class 3 (derived from the live rows) and is never a
  // column; the row is a Class 5 membership: remove = tombstone, so a stale
  // add cannot revive a vote this device never saw removed.
  TableSpec(
    'task_votes',
    SyncClass.setMembership,
    naturalKey: ['task_id', 'voter_id'],
    syncEnabled: true,
  ),
  TableSpec(
    'task_relations',
    SyncClass.setMembership,
    naturalKey: ['from_task_id', 'to_task_id', 'kind'],
    syncEnabled: true,
  ),
  TableSpec(
    'sprints',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['goal'],
  ),
  TableSpec(
    'sprint_tasks',
    SyncClass.setMembership,
    naturalKey: ['sprint_id', 'task_id'],
    syncEnabled: true,
  ),

  // B: the whiteboard. One row per element, so edits to different elements,
  // or to different fields of one, all merge.
  TableSpec('whiteboards', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'whiteboard_elements',
    SyncClass.fieldLevelLww,
    syncEnabled: true,
    longTextColumns: ['content'],
  ),

  // C: the RPG record. Awards, badges and cards are Class 2 facts with
  // deterministic ids; only what DEFINES the fact is immutable, so the same
  // event written on two devices at different instants merges instead of
  // being quarantined (the later write wins every field; the fold is the
  // same on every device). The database guards (`tf_append_*`) are stricter
  // than the wire: a local write never changes any column.
  TableSpec(
    'xp_events',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: [
      'kind',
      'source_kind',
      'source_id',
      'direction',
      'ordinal',
    ],
  ),
  TableSpec(
    'badges',
    SyncClass.appendOnly,
    naturalKey: ['badge_key'],
    syncEnabled: true,
    immutableColumns: ['badge_key'],
  ),
  TableSpec(
    'rpg_cards',
    SyncClass.appendOnly,
    naturalKey: ['card_key'],
    syncEnabled: true,
    immutableColumns: ['card_key'],
  ),
  // Class 4: one row with a fixed id; per-field last writer wins.
  TableSpec('rpg_profiles', SyncClass.singleton, syncEnabled: true),
  TableSpec('rpg_programs', SyncClass.fieldLevelLww, syncEnabled: true),
  // Class 1, not Class 2 (a deviation from 04 section 6): the note is
  // editable (S-72).
  TableSpec(
    'rpg_program_days',
    SyncClass.fieldLevelLww,
    naturalKey: ['program_id', 'day'],
    syncEnabled: true,
    longTextColumns: ['note'],
  ),

  // D: automation and the activity log.
  TableSpec('automation_rules', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'automation_logs',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: ['rule_id', 'event_key', 'action_index'],
  ),
  TableSpec('scheduled_triggers', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'activity_log',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: [
      'action_kind',
      'entity_type',
      'entity_id',
      'entity_label',
      'at_ms',
      'occurred_on',
      'meta_json',
    ],
  ),

  // E: student mode and dashboard widgets.
  TableSpec('subjects', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec('assignments', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec('exams', SyncClass.fieldLevelLww, syncEnabled: true),
  TableSpec(
    'study_logs',
    SyncClass.appendOnly,
    syncEnabled: true,
    immutableColumns: ['subject_id', 'minutes', 'on_date', 'focus_session_id'],
  ),
  TableSpec('dashboard_widgets', SyncClass.fieldLevelLww, syncEnabled: true),
];

/// The append-only tables of schema v9 that get database guard triggers
/// (`tf_append_<table>_{im,ni,nd}`, see
/// `TaskFlowDatabase.installAppendOnlyGuards`), with the columns a local write
/// may never change and whether the row may be tombstoned.
///
/// Stricter than the registry's `immutableColumns`, which only lists what the
/// sync merge quarantines: the repositories never UPDATE any of these columns,
/// so the database refuses it. The guards are inert while sync applies or a
/// backup restores (`sync_apply_state.applying`).
const Map<String, AppendOnlyGuard> appendOnlyGuards = {
  'xp_events': AppendOnlyGuard(
    [
      'kind',
      'source_kind',
      'source_id',
      'direction',
      'ordinal',
      'xp',
      'stat',
      'stat_xp',
      'occurred_on',
      'occurred_at_ms',
    ],
    allowTombstone: false,
  ),
  'badges': AppendOnlyGuard(
    ['badge_key', 'earned_on', 'earned_at_ms'],
    allowTombstone: false,
  ),
  'rpg_cards': AppendOnlyGuard(
    ['card_key', 'earned_on', 'earned_at_ms'],
    allowTombstone: false,
  ),
  'automation_logs': AppendOnlyGuard([
    'rule_id',
    'rule_name',
    'event_key',
    'action_index',
    'status',
    'message',
    'at_ms',
    'occurred_on',
    'task_id',
    'depth',
  ]),
  'activity_log': AppendOnlyGuard([
    'action_kind',
    'entity_type',
    'entity_id',
    'entity_label',
    'at_ms',
    'occurred_on',
    'meta_json',
  ]),
  'study_logs': AppendOnlyGuard([
    'subject_id',
    'minutes',
    'on_date',
    'focus_session_id',
  ]),
};

/// See [appendOnlyGuards].
final class AppendOnlyGuard {
  const AppendOnlyGuard(this.columns, {this.allowTombstone = true});

  /// The columns an UPDATE may not change.
  final List<String> columns;

  /// Whether `deleted_at` may be set (clearing old entries). False for a fact
  /// that is only ever taken back by a new record.
  final bool allowTombstone;
}

/// Every parent-child edge in the current schema.
///
/// `reminder_registrations.reminder_id` has no edge on purpose: it has no
/// foreign key (a local cache must never block a tombstone or a purge).
///
/// A table with a foreign key but no edge here fails
/// `table_registry_test.dart`. That check is what stops a new child table from
/// being silently left out of its parent's subtree walk, which would produce
/// exactly the orphan state tombstoning exists to prevent.
const List<DependencyEdge> dependencyGraph = [
  // Deleting an area deletes what it contains, all the way down.
  DependencyEdge(
    parent: 'areas',
    child: 'projects',
    childColumn: 'area_id',
    cascadesTombstone: true,
  ),
  // `tasks.milestone_id` and `habits.stack_after_habit_id` are soft references
  // with no edge (see their columns): a foreign key to a row that may not have
  // arrived yet would fail a whole sync batch.
  DependencyEdge(
    parent: 'projects',
    child: 'milestones',
    childColumn: 'project_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'projects',
    child: 'tasks',
    childColumn: 'project_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'subtasks',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'task_tags',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'recurrence_rules',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'reminders',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'recurrence_rules',
    child: 'recurrence_overrides',
    childColumn: 'rule_id',
    cascadesTombstone: true,
  ),

  // Deleting a tag removes its memberships, but never the tasks carrying it.
  DependencyEdge(
    parent: 'tags',
    child: 'task_tags',
    childColumn: 'tag_id',
    cascadesTombstone: true,
  ),

  // Schema v6 (P4).
  DependencyEdge(
    parent: 'habits',
    child: 'habit_challenges',
    childColumn: 'habit_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'routine_items',
    child: 'routine_logs',
    childColumn: 'item_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'goals',
    child: 'key_results',
    childColumn: 'goal_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'goals',
    child: 'goal_links',
    childColumn: 'goal_id',
    cascadesTombstone: true,
  ),

  // Deleting a habit takes its history with it. The completions are meaningless
  // without the habit they belong to.
  DependencyEdge(
    parent: 'habits',
    child: 'habit_completions',
    childColumn: 'habit_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'habits',
    child: 'habit_skips',
    childColumn: 'habit_id',
    cascadesTombstone: true,
  ),

  // Restrict-by-policy. Money that moved really moved, so deleting the account
  // it moved through is refused rather than quietly erasing the record. These
  // are soft references (no foreign key; see the finance section comment in
  // tables.dart): the refusal is `TombstoneService`'s, and the garbage
  // collector's child guard keeps a row something still names.
  DependencyEdge(
    parent: 'accounts',
    child: 'transactions',
    childColumn: 'account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'accounts',
    child: 'transfers',
    childColumn: 'from_account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'accounts',
    child: 'transfers',
    childColumn: 'to_account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'accounts',
    child: 'transfers',
    childColumn: 'fee_account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'finance_categories',
    child: 'transactions',
    childColumn: 'category_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  // Schema v8 (P6).
  DependencyEdge(
    parent: 'accounts',
    child: 'savings_contributions',
    childColumn: 'account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'savings_goals',
    child: 'savings_contributions',
    childColumn: 'goal_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'accounts',
    child: 'debt_repayments',
    childColumn: 'account_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'debts',
    child: 'debt_repayments',
    childColumn: 'debt_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'files',
    child: 'transaction_receipts',
    childColumn: 'file_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  // A budget belongs to its category and a receipt link to its transaction:
  // cascading, so real foreign keys (the sync store parks the child until the
  // parent arrives).
  DependencyEdge(
    parent: 'finance_categories',
    child: 'budgets',
    childColumn: 'category_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'transactions',
    child: 'transaction_receipts',
    childColumn: 'transaction_id',
    cascadesTombstone: true,
  ),

  // Schema v7 (P5). `note_folders.parent_id`, `notes.folder_id` and
  // `reading_items.converted_task_id` are soft references with no edge (see
  // tables_p5.dart). Deleting a note takes its history, tags and task links
  // with it; deleting a tag or a task takes only the membership.
  DependencyEdge(
    parent: 'notes',
    child: 'note_versions',
    childColumn: 'note_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'notes',
    child: 'note_tags',
    childColumn: 'note_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'notes',
    child: 'note_task_links',
    childColumn: 'note_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tags',
    child: 'note_tags',
    childColumn: 'tag_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'note_task_links',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'reading_items',
    child: 'reading_item_tags',
    childColumn: 'reading_item_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tags',
    child: 'reading_item_tags',
    childColumn: 'tag_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'templates',
    child: 'template_items',
    childColumn: 'template_id',
    cascadesTombstone: true,
  ),

  // Schema v9 (P7). `tasks.assignee_id` is a soft reference with no edge (see
  // its column). A custom field value, a vote, a relation and a sprint
  // membership belong to their task (and a value to its field, a membership to
  // its sprint): cascading, so real foreign keys (the sync store parks the
  // child until the parent arrives). Deleting an assignee leaves the tasks.
  DependencyEdge(
    parent: 'tasks',
    child: 'custom_field_values',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'custom_field_defs',
    child: 'custom_field_values',
    childColumn: 'field_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'task_votes',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'task_relations',
    childColumn: 'from_task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'task_relations',
    childColumn: 'to_task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'sprints',
    child: 'sprint_tasks',
    childColumn: 'sprint_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'tasks',
    child: 'sprint_tasks',
    childColumn: 'task_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'whiteboards',
    child: 'whiteboard_elements',
    childColumn: 'whiteboard_id',
    cascadesTombstone: true,
  ),
  DependencyEdge(
    parent: 'rpg_programs',
    child: 'rpg_program_days',
    childColumn: 'program_id',
    cascadesTombstone: true,
  ),
  // Restrict-by-policy: a subject with work is archived, not deleted. Soft
  // references (a subject that arrives after its work must not fail a batch).
  DependencyEdge(
    parent: 'subjects',
    child: 'assignments',
    childColumn: 'subject_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'subjects',
    child: 'exams',
    childColumn: 'subject_id',
    cascadesTombstone: false,
    softReference: true,
  ),
  DependencyEdge(
    parent: 'subjects',
    child: 'study_logs',
    childColumn: 'subject_id',
    cascadesTombstone: false,
    softReference: true,
  ),

  // Local-only, so this is the one edge where a physical cascade is correct.
  DependencyEdge(
    parent: 'device',
    child: 'device_preferences',
    childColumn: 'device_id',
    cascadesTombstone: true,
  ),
];

/// The seven local-only tables sync keeps about this install (schema v4).
///
/// Neither backed up nor part of an import report: they describe THIS device's
/// relationship with its peers, and are rebuilt from the rows after a restore.
const Set<String> syncBookkeepingTables = {
  'sync_field_clock',
  'sync_outbox',
  'sync_apply_state',
  'sync_state',
  'sync_peer',
  'sync_conflict',
  'sync_parked',
};

/// The tables that take part in sync now, in registry order.
///
/// P2 scope (plan 1.3, D4): the task domain. P3 adds `focus_sessions` and
/// `energy_zones` (schema v5); the running timer stays local. P4 adds the
/// habits, routine, wellness, goals and reflection tables (schema v6); P5 adds
/// the notes, reading list and template tables (schema v7). `reminders` is included although
/// the plan's list predates it: it is a tombstoning child of `tasks`, and the
/// plan's own rationale (a parent's tombstone cascades into its children, so
/// syncing the parent alone diverges the cascade) applies to it unchanged.
List<TableSpec> get syncEnabledTables => [
      for (final s in schemaTables)
        if (s.syncEnabled) s,
    ];

/// Looks up a table's declaration.
///
/// Throws for an unregistered table rather than assuming a default. A default
/// would let an unclassified table reach production looking fine.
TableSpec specFor(String tableName) {
  for (final spec in schemaTables) {
    if (spec.name == tableName) return spec;
  }
  throw StateError(
    'Table "$tableName" has no sync class. Every table must be assigned one in '
    'schemaTables. See docs/specs/04-SYNC-READINESS.md section 6.',
  );
}

/// The edges whose children must be tombstoned when a [parent] row is deleted.
List<DependencyEdge> cascadingChildrenOf(String parent) => dependencyGraph
    .where((e) => e.parent == parent && e.cascadesTombstone)
    .toList(growable: false);

/// The edges that must be empty before a [parent] row can be deleted.
List<DependencyEdge> restrictingChildrenOf(String parent) => dependencyGraph
    .where((e) => e.parent == parent && !e.cascadesTombstone)
    .toList(growable: false);

/// Every table reachable from [root] by cascading edges, deepest first.
///
/// Deepest first is what garbage collection needs: purging a descendant before
/// its ancestor never violates a foreign key, whereas the reverse always does.
/// Tombstoning does not care about order, because it writes one transaction,
/// but sharing the traversal keeps the two from disagreeing about what the
/// subtree contains.
///
/// Throws on a cycle rather than looping forever. A cycle in the deletion graph
/// means the schema has a structure nobody intended.
List<String> tombstoneOrderFrom(String root) {
  final ordered = <String>[];
  final visiting = <String>{};

  void visit(String table, List<String> path) {
    if (visiting.contains(table)) {
      throw StateError(
        'Cycle in the tombstone graph: ${[...path, table].join(' -> ')}. '
        'A deletion that can reach itself has no well-defined subtree.',
      );
    }
    visiting.add(table);
    for (final edge in cascadingChildrenOf(table)) {
      visit(edge.child, [...path, table]);
    }
    visiting.remove(table);
    // Post-order: a table is appended only after everything below it, and only
    // once, even when two parents reach it (task_tags has two).
    if (!ordered.contains(table)) ordered.add(table);
  }

  visit(root, const []);
  return List.unmodifiable(ordered);
}

/// Every table, ordered so that a child always precedes its parent.
///
/// This is the order garbage collection must purge in. Purging a parent first
/// leaves its children pointing at a row that no longer exists, which
/// `ON DELETE RESTRICT` correctly refuses, so the wrong order does not corrupt
/// anything — it just fails. Getting it right means GC never has to retry.
///
/// Ordering uses **every** edge, not only the cascading ones: a foreign key
/// restricts regardless of whether a tombstone propagates along it, so
/// transactions must be purged before the account they reference even though
/// deleting that account would have been refused outright.
List<String> purgeOrder() {
  final ordered = <String>[];
  final visiting = <String>{};

  void visit(String table, List<String> path) {
    if (ordered.contains(table)) return;
    if (visiting.contains(table)) {
      throw StateError(
        'Cycle in the foreign key graph: ${[...path, table].join(' -> ')}. '
        'No purge order exists that satisfies every constraint.',
      );
    }
    visiting.add(table);
    for (final edge in dependencyGraph) {
      if (edge.parent == table && edge.child != table) {
        visit(edge.child, [...path, table]);
      }
    }
    visiting.remove(table);
    if (!ordered.contains(table)) ordered.add(table);
  }

  for (final spec in schemaTables) {
    visit(spec.name, const []);
  }
  return List.unmodifiable(ordered);
}
