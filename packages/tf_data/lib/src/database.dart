/// The database, its pragmas and its migrations.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import 'registry/table_registry.dart';
import 'sync/membership_ids.dart';
import 'sync/sync_capture.dart';
import 'sync/sync_trigger_installer.dart';
import 'tables/converters.dart';
import 'tables/sync_tables.dart';
import 'tables/tables.dart';
import 'tables/tables_p4.dart';
import 'tables/tables_p5.dart';
import 'tables/tables_p6.dart';
import 'tables/tables_p7.dart';

part 'database.g.dart';

/// Schema v9: v8 plus the P7 tables, in five groups, all sync-enabled. A:
/// `custom_field_defs`, `custom_field_values`, `assignees`, `task_votes`,
/// `task_relations`, `sprints`, `sprint_tasks` and two new `tasks` columns
/// (`assignee_id`, `story_points`). B: `whiteboards` and `whiteboard_elements`.
/// C: `xp_events`, `badges`, `rpg_cards`, `rpg_profiles`, `rpg_programs` and
/// `rpg_program_days` (every total, level, streak, rank and the hard-mode
/// state is derived from the award rows and never stored). D:
/// `automation_rules`, `automation_logs`, `scheduled_triggers` and
/// `activity_log`. E: `subjects`, `assignments`, `exams`, `study_logs` and
/// `dashboard_widgets`. Guard triggers keep the append-only facts immutable at
/// the database level.
///
/// Schema v8: v7 plus the P6 ledger. `accounts`, `finance_categories`,
/// `transactions` and `transfers` (which have existed since v1 but did not
/// sync) are rebuilt with their final shape (new `accounts.icon`/`colour` and
/// `finance_categories.position`, CHECK constraints, and soft references in
/// place of the foreign keys that would fail an out-of-order sync batch), and
/// sync is enabled for them. New: `savings_goals`, `savings_contributions`,
/// `debts`, `debt_repayments`, `budgets`, `files` and `transaction_receipts`,
/// all sync-enabled. Four guard triggers keep the ledger facts immutable at
/// the database level.
///
/// Schema v7: v6 plus the P5 tables (notes, note folders, note versions, note
/// tags, note-task links, the reading list, templates and their items), all
/// sync-enabled, plus the local-only `note_link_index` and the FTS5 search
/// index `notes_fts` (derived from the note bodies; never synced or backed up).
///
/// Schema v6: v5 plus the P4 tables (habit challenges, routine, wellness,
/// goals with key results and links, milestones, rituals, weekly reviews), four
/// new `habits` columns, `tasks.milestone_id`, and sync enabled for `habits`,
/// `habit_completions` and `habit_skips`.
///
/// Schema v5: v4 (v3 (v2, which is v1 plus the local-only import ledger, plus
/// the P1 task fields, project status, `legacy_json`, reminders and their
/// local-only OS registrations) plus the seven local-only sync tables, the
/// capture triggers over the sync-enabled tables, and deterministic
/// `task_tags` ids) plus the P3 time tables: `tasks.scheduled_start_minute`,
/// `focus_sessions`, `energy_zones` and the local-only `focus_timer_state`.
///
/// The connection is supplied by the caller, because it differs per platform
/// and this package must not know which platform it is on. Tests pass an
/// in-memory native connection; the app passes its own.
@DriftDatabase(
  tables: [
    Device,
    DevicePreferences,
    Areas,
    Projects,
    Tasks,
    Subtasks,
    Tags,
    TaskTags,
    Habits,
    HabitCompletions,
    HabitSkips,
    RecurrenceRules,
    RecurrenceOverrides,
    Accounts,
    FinanceCategories,
    Transactions,
    Transfers,
    ImportRuns,
    ImportRecords,
    Reminders,
    ReminderRegistrations,
    SyncFieldClocks,
    SyncOutboxEntries,
    SyncApplyStates,
    SyncStateEntries,
    SyncPeers,
    SyncConflicts,
    SyncParkedRows,
    FocusSessions,
    EnergyZones,
    FocusTimerStates,
    HabitChallenges,
    RoutineItems,
    RoutineLogs,
    MoodLogs,
    SleepLogs,
    GratitudeEntries,
    WellnessDays,
    Goals,
    KeyResults,
    GoalLinks,
    Milestones,
    RitualLogs,
    WeeklyReviews,
    NoteFolders,
    Notes,
    NoteVersions,
    NoteTags,
    NoteTaskLinks,
    NoteLinkIndex,
    ReadingItems,
    ReadingItemTags,
    Templates,
    TemplateItems,
    SavingsGoals,
    SavingsContributions,
    Debts,
    DebtRepayments,
    Budgets,
    Files,
    TransactionReceipts,
    CustomFieldDefs,
    CustomFieldValues,
    Assignees,
    TaskVotes,
    TaskRelations,
    Sprints,
    SprintTasks,
    Whiteboards,
    WhiteboardElements,
    XpEvents,
    Badges,
    RpgCards,
    RpgProfiles,
    RpgPrograms,
    RpgProgramDays,
    AutomationRules,
    AutomationLogs,
    ScheduledTriggers,
    ActivityLog,
    Subjects,
    Assignments,
    Exams,
    StudyLogs,
    DashboardWidgets,
  ],
)
class TaskFlowDatabase extends _$TaskFlowDatabase {
  TaskFlowDatabase(super.e);

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          for (final statement in _indexStatements) {
            await customStatement(statement);
          }
          await createNoteSearchIndex();
          await seedSyncApplyState();
        },
        onUpgrade: (m, from, to) async {
          // ATOMIC. Drift does not wrap onUpgrade in a transaction and only
          // writes `user_version` after it returns, so without this a crash,
          // kill or full disk half-way leaves the earlier ALTERs committed
          // with the old version number, and every later launch fails with
          // "duplicate column" (a bricked app). SQLite DDL is transactional,
          // so one transaction around every step rolls it all back instead.
          await transaction(() async {
            // One step per version, forever (A section 1.2): a user on v1 runs
            // exactly the steps between their version and the current one.
            // `to >= N` lets a migration test stop at an intermediate version
            // (`migrateAndValidate(db, 2)`) and see exactly that step's result.
            if (from < 2 && to >= 2) {
              await m.createTable(importRuns);
              // Frozen v2 DDL, NOT `m.createTable(importRecords)`: that emits
              // today's definition, which has later columns, and a v1 database
              // would then fail the v2 -> v3 step with a duplicate column.
              await customStatement(_importRecordsV2Ddl);
              for (final statement in _importLedgerIndexStatements) {
                await customStatement(statement);
              }
            }
            if (from < 3 && to >= 3) {
              await _migrateV2ToV3(m);
            }
            if (from < 4 && to >= 4) {
              await _migrateV3ToV4(m);
            }
            if (from < 5 && to >= 5) {
              await _migrateV4ToV5(m);
            }
            if (from < 6 && to >= 6) {
              await _migrateV5ToV6(m);
            }
            if (from < 7 && to >= 7) {
              await _migrateV6ToV7(m);
            }
            if (from < 8 && to >= 8) {
              await _migrateV7ToV8(m);
            }
            if (from < 9 && to >= 9) {
              await _migrateV8ToV9(m);
            }
            if (from < 10 && to >= 10) {
              await _migrateV9ToV10();
            }
          });
        },
        beforeOpen: (details) async {
          // ── The pragma the whole design rests on ──────────────────────────
          //
          // SQLite ships with foreign key enforcement OFF, per connection, for
          // backwards compatibility. Without this line every FOREIGN KEY in the
          // schema is a comment: RESTRICT restricts nothing, a delete that
          // should be refused succeeds, and orphan rows accumulate silently.
          //
          // It has to run on every connection, not once at creation, and it
          // cannot be set inside a transaction — hence beforeOpen. A test
          // asserts it is actually on, because a typo here fails silently and
          // would not show up until data was already corrupt.
          await customStatement('PRAGMA foreign_keys = ON');

          // Write-ahead logging: readers do not block the writer. The old app
          // froze the UI during finance recalculation for exactly this reason.
          await customStatement('PRAGMA journal_mode = WAL');

          // Wait rather than throw when another connection holds the write
          // lock. The default is to fail instantly with SQLITE_BUSY.
          await customStatement('PRAGMA busy_timeout = 5000');

          // The capture and hardening triggers (sync P2-T11). After the
          // pragmas, and after any upgrade, so they always describe the
          // columns the database has NOW. Idempotent, hash-gated.
          //
          // Skipped when a test deliberately stops the upgrade before v4
          // (`migrateAndValidate(db, 2)`): the sync tables do not exist yet.
          // Tables enabled by a later version (v5: the time tables) are
          // skipped by the installer while they do not exist.
          if (details.versionNow >= 4) {
            await SyncTriggerInstaller(this).install();
          }
          // The ledger guards (v8): idempotent, after the pragmas and after
          // any upgrade, like the sync triggers.
          if (details.versionNow >= 8) {
            await installLedgerGuards();
          }
          // The append-only guards of the P7 record tables (v9).
          if (details.versionNow >= 9) {
            await installAppendOnlyGuards();
          }

          if (details.wasCreated) {
            // Nothing to seed yet. The device row is written by the app on
            // first launch, because only it knows the platform and label.
          }
        },
      );

  /// v2 -> v3. Append-only: never edit once released.
  ///
  /// Every added column is nullable or has a constant default, so SQLite's
  /// `ALTER TABLE ADD COLUMN` rewrites nothing and no existing row changes
  /// meaning. Two backfills follow: `projects.status` must agree with the
  /// existing `archived` flag, and `import_records.mapping_version` takes the
  /// value of the run that wrote the record.
  Future<void> _migrateV2ToV3(Migrator m) async {
    await m.addColumn(areas, areas.description);
    await m.addColumn(areas, areas.legacyJson);

    await m.addColumn(projects, projects.status);
    await m.addColumn(projects, projects.icon);
    await m.addColumn(projects, projects.legacyJson);

    await m.addColumn(tasks, tasks.startDate);
    await m.addColumn(tasks, tasks.dueTimeMinute);
    await m.addColumn(tasks, tasks.estimateMinutes);
    await m.addColumn(tasks, tasks.isSomeday);
    await m.addColumn(tasks, tasks.isPinned);
    await m.addColumn(tasks, tasks.isArchived);
    await m.addColumn(tasks, tasks.isTemplate);
    await m.addColumn(tasks, tasks.category);
    await m.addColumn(tasks, tasks.legacyJson);

    await m.addColumn(subtasks, subtasks.legacyJson);

    await m.addColumn(recurrenceRules, recurrenceRules.pausedAt);
    await m.addColumn(recurrenceRules, recurrenceRules.legacyJson);

    await m.addColumn(importRecords, importRecords.mappingVersion);

    // Backfills. Plain SQL, not a repository: a migration must not stamp new
    // clocks (as far as sync is concerned the rows did not change: `status`
    // and `archived` already agree by definition of the mirror).
    await customStatement(
      "UPDATE projects SET status = 'archived' WHERE archived = 1",
    );
    // Recurring-template hosts the P0 importer already created: the ledger
    // records them under `recurringTasks.host`. Only the importer ever made
    // such rows, so this is exact (never "has a rule").
    await customStatement(
      'UPDATE tasks SET is_template = 1 WHERE id IN ('
      'SELECT target_id FROM import_records '
      "WHERE legacy_collection = 'recurringTasks.host' "
      "AND target_table = 'tasks')",
    );
    await customStatement(
      'UPDATE import_records SET mapping_version = COALESCE('
      '(SELECT mapping_version FROM import_runs '
      'WHERE import_runs.id = import_records.run_id), 0)',
    );

    await m.createTable(reminders);
    await m.createTable(reminderRegistrations);

    for (final statement in _v3IndexStatements) {
      await customStatement(statement);
    }
    for (final statement in _indexStatementsFor('reminders')) {
      await customStatement(statement);
    }
  }

  /// v4. Append-only: never edit once released.
  ///
  /// 1. Creates the seven local-only sync tables (no entity table changes).
  /// 2. Rewrites `task_tags.id` to the deterministic `taskTagId` (P2 D5) and
  ///    collapses duplicate pairs: per (task, tag) one row takes the
  ///    deterministic id, the live row if there is one, else the newest
  ///    tombstone; the others keep their old id and stay tombstoned (a live
  ///    duplicate cannot exist, the partial unique index forbids it). Ledger
  ///    rows pointing at a renamed membership follow it. Nothing is
  ///    re-stamped: as far as the clocks are concerned the memberships did not
  ///    change.
  /// 3. Backfills a field clock (= the row's `hlc`) for every tracked column of
  ///    every row of the sync-enabled tables, and queues every such row in the
  ///    outbox. That queue is the initial sync payload.
  ///
  /// The triggers are NOT installed here: `beforeOpen` does that after the
  /// upgrade, so none of the statements above is captured twice. A later
  /// migration that adds a column to a sync-enabled table, or edits its rows,
  /// runs with the triggers installed: it must add the column's field clocks
  /// itself and wrap row edits in `withCaptureSuspended` if they are not
  /// meant to be stamped changes.
  Future<void> _migrateV3ToV4(Migrator m) async {
    await m.createTable(syncFieldClocks);
    await m.createTable(syncOutboxEntries);
    await m.createTable(syncApplyStates);
    await m.createTable(syncStateEntries);
    await m.createTable(syncPeers);
    await m.createTable(syncConflicts);
    await m.createTable(syncParkedRows);
    await seedSyncApplyState();

    await _rewriteMembershipIds();
    // Frozen at the tables that synced in v4. `habits` and its history exist
    // by now but are enabled by v6, whose step backfills them.
    await rebuildSyncCapture(only: _v4SyncTables);
  }

  /// v5. Append-only: never edit once released.
  ///
  /// 1. `tasks.scheduled_start_minute` (nullable, so nothing is rewritten).
  /// 2. The time tables: `focus_sessions`, `energy_zones` (both sync-enabled)
  ///    and the local-only `focus_timer_state`, with their indexes. All three
  ///    are new, so `createTable` (which emits today's definition) is correct
  ///    here; a later change to one needs its own step with frozen DDL.
  /// 3. A field clock for the new column of every existing task (= the row's
  ///    `hlc`, like the v4 backfill), so "a clock for every tracked column of
  ///    every row" keeps holding. Written to `sync_field_clock` directly: the
  ///    triggers do not see an ALTER, and nothing is queued, because as far as
  ///    sync is concerned no task changed (the new field is null everywhere,
  ///    which is also what a v4 peer's row means).
  ///
  /// The triggers for the new tables, and the rebuilt ones for `tasks`, are
  /// installed by `beforeOpen` after this returns.
  Future<void> _migrateV4ToV5(Migrator m) async {
    await m.addColumn(tasks, tasks.scheduledStartMinute);
    await m.createTable(focusSessions);
    await m.createTable(energyZones);
    await m.createTable(focusTimerStates);
    for (final statement in [
      ..._indexStatementsFor('focus_sessions'),
      ..._indexStatementsFor('energy_zones'),
      ..._v5IndexStatements,
    ]) {
      await customStatement(statement);
    }
    await customStatement(
      'INSERT OR IGNORE INTO sync_field_clock '
      '(entity_table, row_id, column_name, hlc, prev_hlc) '
      "SELECT 'tasks', id, 'scheduled_start_minute', hlc, NULL FROM tasks",
    );
  }

  /// v6. Append-only: never edit once released.
  ///
  /// 1. Four new `habits` columns and `tasks.milestone_id` (all nullable or
  ///    constant-default, so nothing is rewritten).
  /// 2. The thirteen P4 tables, all new, so `createTable` (today's definition)
  ///    is correct here; a later change to one needs its own step with frozen
  ///    DDL. Their generic and partial-unique indexes follow.
  /// 3. Sync is enabled for `habits`, `habit_completions` and `habit_skips`,
  ///    which have existed since v1 but had no field clocks or outbox rows:
  ///    a clock (= the row's `hlc`) for every tracked column of every row, and
  ///    one outbox entry per row, which is the initial sync payload. Written
  ///    to the sync tables directly, with `NOT EXISTS` / `OR IGNORE`, so a
  ///    walk from v3 (whose v4 step already built clocks for these tables)
  ///    neither duplicates nor overwrites.
  /// 4. A field clock for the new `tasks` column of every task (queued
  ///    nothing: the column is null everywhere, which is what a v5 peer's row
  ///    means).
  ///
  /// The triggers for the newly enabled tables, and the rebuilt ones for
  /// `tasks`, are installed by `beforeOpen` after this returns, so none of the
  /// statements above is captured twice.
  Future<void> _migrateV5ToV6(Migrator m) async {
    await m.addColumn(habits, habits.description);
    await m.addColumn(habits, habits.reminderTime);
    await m.addColumn(habits, habits.position);
    await m.addColumn(habits, habits.stackAfterHabitId);

    await m.addColumn(tasks, tasks.milestoneId);
    await m.createTable(milestones);
    for (final table in <TableInfo<Table, dynamic>>[
      habitChallenges,
      routineItems,
      routineLogs,
      moodLogs,
      sleepLogs,
      gratitudeEntries,
      wellnessDays,
      goals,
      keyResults,
      goalLinks,
      ritualLogs,
      weeklyReviews,
    ]) {
      await m.createTable(table);
    }
    for (final statement in [
      for (final t in _v6NewTables) ..._indexStatementsFor(t),
      ..._v6IndexStatements,
    ]) {
      await customStatement(statement);
    }

    for (final t in const ['habits', 'habit_completions', 'habit_skips']) {
      for (final c in await trackedColumns(t)) {
        await customStatement(
          'INSERT OR IGNORE INTO sync_field_clock '
          '(entity_table, row_id, column_name, hlc, prev_hlc) '
          "SELECT '$t', id, '$c', hlc, NULL FROM \"$t\"",
        );
      }
      await customStatement(
        'INSERT INTO sync_outbox (entity_table, row_id) '
        "SELECT '$t', id FROM \"$t\" WHERE NOT EXISTS (SELECT 1 FROM "
        "sync_outbox o WHERE o.entity_table = '$t' AND o.row_id = \"$t\".id) "
        'ORDER BY id',
      );
    }
    await customStatement(
      'INSERT OR IGNORE INTO sync_field_clock '
      '(entity_table, row_id, column_name, hlc, prev_hlc) '
      "SELECT 'tasks', id, 'milestone_id', hlc, NULL FROM tasks",
    );
  }

  /// v10 (P9-T05). No table or column changes: the derived search index
  /// `notes_fts` now holds `foldText` of the title and body (tashkeel, Arabic
  /// and Urdu variants, Latin accents folded), and queries fold the same way,
  /// so every existing entry must be rewritten once. The index is local-only
  /// and derived, so nothing is synced or backed up. Raw SQL on purpose
  /// (frozen: it names the v9 columns, not today's table classes). Without
  /// FTS5 there is no index and nothing to do.
  Future<void> _migrateV9ToV10() async {
    final fts = await customSelect(
      "SELECT 1 AS x FROM sqlite_master WHERE type = 'table' "
      "AND name = 'notes_fts'",
    ).get();
    if (fts.isEmpty) return;
    await customStatement('DELETE FROM notes_fts');
    final rows = await customSelect(
      'SELECT id, title, body, body_format, hlc FROM notes '
      'WHERE deleted_at IS NULL',
    ).get();
    for (final r in rows) {
      final body = r.read<String>('body');
      final doc = NoteDocument.tryParse(
            body,
            format: r.read<String>('body_format'),
          ) ??
          NoteDocument.fromPlainText(body);
      await customInsert(
        'INSERT INTO notes_fts (title, body, note_id, hlc) '
        'VALUES (?, ?, ?, ?)',
        variables: [
          Variable<String>(foldText(r.read<String>('title'))),
          Variable<String>(foldText(doc.plainText)),
          Variable<String>(r.read<String>('id')),
          Variable<String>(r.read<String>('hlc')),
        ],
      );
    }
  }

  /// v7. Append-only: never edit once released.
  ///
  /// 1. The ten P5 tables, all new, so `createTable` (today's definition) is
  ///    correct here; a later change to one needs its own step with frozen DDL.
  ///    Their generic and partial-unique indexes follow.
  /// 2. The FTS5 search index `notes_fts` (raw SQL: Drift cannot declare a
  ///    virtual table). It starts empty because no notes exist yet. If this
  ///    SQLite build has no FTS5 the step goes on without it and search falls
  ///    back to scanning (`NoteIndexer.ftsAvailable`).
  ///
  /// Nothing is backfilled: every table is new, so there are no rows to give a
  /// field clock or an outbox entry, and no existing table gained a column.
  /// The triggers for the new sync-enabled tables are installed by
  /// `beforeOpen` after this returns, so none of the statements above is
  /// captured. The whole step runs inside the one upgrade transaction.
  Future<void> _migrateV6ToV7(Migrator m) async {
    for (final table in <TableInfo<Table, dynamic>>[
      noteFolders,
      notes,
      noteVersions,
      noteTags,
      noteTaskLinks,
      noteLinkIndex,
      readingItems,
      readingItemTags,
      templates,
      templateItems,
    ]) {
      await m.createTable(table);
    }
    for (final statement in [
      for (final t in _v7NewTables) ..._indexStatementsFor(t),
      ..._v7IndexStatements,
    ]) {
      await customStatement(statement);
    }
    await createNoteSearchIndex();
  }

  /// v8. Append-only: never edit once released.
  ///
  /// 1. The four finance tables that have existed since v1 are REBUILT to
  ///    their final shape: SQLite cannot add a CHECK or drop a foreign key in
  ///    place, so each is renamed aside, created again from today's
  ///    definition, filled from the old rows (every shared column, byte for
  ///    byte; new columns take their defaults) and dropped. Order matters:
  ///    `transactions` and `transfers` first (their foreign keys to
  ///    `accounts` and `finance_categories` go away), then those two. A row
  ///    that violates a new CHECK (a non-positive amount, an unknown kind)
  ///    aborts the whole step, and the surrounding transaction rolls
  ///    everything back; nothing is dropped or invented.
  /// 2. The seven new tables, all empty, so `createTable` is correct here; a
  ///    later change to one needs its own step with frozen DDL.
  /// 3. Every index for the rebuilt and the new tables (the rebuild dropped
  ///    the old ones with their tables).
  /// 4. Sync is enabled for the four rebuilt tables, which had no field clocks
  ///    or outbox rows: a clock (= the row's `hlc`) for every tracked column of
  ///    every row, and one outbox entry per row, which is the initial sync
  ///    payload. Written to the sync tables directly, with `NOT EXISTS` /
  ///    `OR IGNORE`, so nothing is duplicated and nothing is stamped.
  ///
  /// The capture triggers and the ledger guards are installed by `beforeOpen`
  /// after this returns, so none of the statements above is captured.
  Future<void> _migrateV7ToV8(Migrator m) async {
    for (final table in <TableInfo<Table, dynamic>>[
      transactions,
      transfers,
      accounts,
      financeCategories,
    ]) {
      await _rebuildTable(m, table);
    }
    for (final table in <TableInfo<Table, dynamic>>[
      savingsGoals,
      savingsContributions,
      debts,
      debtRepayments,
      budgets,
      files,
      transactionReceipts,
    ]) {
      await m.createTable(table);
    }
    for (final statement in [
      for (final t in _v8Tables) ..._indexStatementsFor(t),
      ..._v8IndexStatements,
    ]) {
      await customStatement(statement);
    }

    for (final t in _v8RebuiltTables) {
      for (final c in await trackedColumns(t)) {
        await customStatement(
          'INSERT OR IGNORE INTO sync_field_clock '
          '(entity_table, row_id, column_name, hlc, prev_hlc) '
          "SELECT '$t', id, '$c', hlc, NULL FROM \"$t\"",
        );
      }
      await customStatement(
        'INSERT INTO sync_outbox (entity_table, row_id) '
        "SELECT '$t', id FROM \"$t\" WHERE NOT EXISTS (SELECT 1 FROM "
        "sync_outbox o WHERE o.entity_table = '$t' AND o.row_id = \"$t\".id) "
        'ORDER BY id',
      );
    }
  }

  /// v9. Append-only: never edit once released.
  ///
  /// 1. Two nullable `tasks` columns (`assignee_id`, `story_points`): nothing
  ///    is rewritten and no row changes meaning.
  /// 2. The twenty-four P7 tables, all new and empty, so `createTable` (today's
  ///    definition) is correct here; a later change to one needs its own step
  ///    with frozen DDL. Their generic and partial-unique indexes follow.
  /// 3. A field clock (= the row's `hlc`) for each of the two new `tasks`
  ///    columns of every existing task, written to `sync_field_clock` directly
  ///    (the triggers do not see an ALTER) and not queued: as far as sync is
  ///    concerned no task changed, the new fields are null everywhere, which is
  ///    also what a v8 peer's row means.
  ///
  /// The capture triggers and the append-only guards are installed by
  /// `beforeOpen` after this returns, so none of the statements above is
  /// captured. A failing statement rolls the whole upgrade back.
  Future<void> _migrateV8ToV9(Migrator m) async {
    await m.addColumn(tasks, tasks.assigneeId);
    await m.addColumn(tasks, tasks.storyPoints);
    for (final table in <TableInfo<Table, dynamic>>[
      customFieldDefs,
      customFieldValues,
      assignees,
      taskVotes,
      taskRelations,
      sprints,
      sprintTasks,
      whiteboards,
      whiteboardElements,
      xpEvents,
      badges,
      rpgCards,
      rpgProfiles,
      rpgPrograms,
      rpgProgramDays,
      automationRules,
      automationLogs,
      scheduledTriggers,
      activityLog,
      subjects,
      assignments,
      exams,
      studyLogs,
      dashboardWidgets,
    ]) {
      await m.createTable(table);
    }
    for (final statement in [
      for (final t in _v9NewTables) ..._indexStatementsFor(t),
      ..._v9IndexStatements,
    ]) {
      await customStatement(statement);
    }
    for (final c in const ['assignee_id', 'story_points']) {
      await customStatement(
        'INSERT OR IGNORE INTO sync_field_clock '
        '(entity_table, row_id, column_name, hlc, prev_hlc) '
        "SELECT 'tasks', id, '$c', hlc, NULL FROM tasks",
      );
    }
  }

  /// Installs the append-only guard triggers of the P7 record tables (v9),
  /// idempotently, like [installLedgerGuards] (a trigger already present with
  /// the same text is left alone). See [appendOnlyGuardStatements].
  Future<void> installAppendOnlyGuards() async {
    const like = "SELECT name, sql FROM sqlite_master WHERE type = 'trigger' "
        "AND name LIKE 'tf\\_append\\_%' ESCAPE '\\'";
    final present = {
      for (final r in await customSelect(like).get())
        r.read<String>('name'): r.read<String?>('sql'),
    };
    final wanted = appendOnlyGuardStatements();
    final same = present.length == wanted.length &&
        wanted.entries.every((e) => present[e.key] == e.value);
    if (same) return;
    await transaction(() async {
      // Take the write lock before looking again (a background isolate may
      // have installed them since the read above). See [installLedgerGuards]
      // for why a read is not enough.
      await customStatement('UPDATE sync_state SET value = value WHERE 0');
      for (final r in await customSelect(like).get()) {
        await customStatement(
            'DROP TRIGGER IF EXISTS "${r.read<String>('name')}"');
      }
      for (final sql in wanted.values) {
        await customStatement(sql);
      }
    });
  }

  /// Replaces [table] with a fresh copy of today's definition, keeping every
  /// row. See [_migrateV7ToV8]. The old table's indexes go with it.
  Future<void> _rebuildTable(
    Migrator m,
    TableInfo<Table, dynamic> table,
  ) async {
    final name = table.actualTableName;
    final aside = '${name}_pre_v8';
    final oldColumns = {
      for (final r in await customSelect('PRAGMA table_info("$name")').get())
        r.read<String>('name'),
    };
    await customStatement('ALTER TABLE "$name" RENAME TO "$aside"');
    await m.createTable(table);
    final shared = [
      for (final c in table.$columns)
        if (oldColumns.contains(c.name)) '"${c.name}"',
    ].join(', ');
    await customStatement(
      'INSERT INTO "$name" ($shared) SELECT $shared FROM "$aside"',
    );
    await customStatement('DROP TABLE "$aside"');
  }

  /// Installs the ledger guard triggers (v8), idempotently: a trigger that is
  /// already present with the same text is left alone.
  ///
  /// Three per ledger table (`transactions`, `transfers`,
  /// `savings_contributions`, `debt_repayments`):
  ///
  /// * `tf_ledger_<t>_im` aborts an UPDATE that changes a column of
  ///   [ledgerImmutableColumns] or the primary key: a money fact is never
  ///   edited, a correction is a new row.
  /// * `tf_ledger_<t>_ni` aborts an INSERT whose id already exists (an
  ///   `INSERT OR REPLACE` would otherwise rewrite the fact silently).
  /// * `tf_ledger_<t>_nd` aborts an UPDATE that sets `deleted_at`: a ledger
  ///   row is corrected, reversed or voided, never deleted.
  ///
  /// Both are inert while a remote change is applied or a backup restored
  /// (`sync_apply_state.applying = 1`, the same switch the capture triggers
  /// use), which is also how a test corrupts a row on purpose
  /// (`withCaptureSuspended`).
  Future<void> installLedgerGuards() async {
    final present = {
      for (final r in await customSelect(
        "SELECT name, sql FROM sqlite_master WHERE type = 'trigger' "
        "AND name LIKE 'tf\\_ledger\\_%' ESCAPE '\\'",
      ).get())
        r.read<String>('name'): r.read<String?>('sql'),
    };
    final wanted = ledgerGuardStatements();
    final same = present.length == wanted.length &&
        wanted.entries.every((e) => present[e.key] == e.value);
    if (same) return;
    await transaction(() async {
      // Take the write lock before looking again (a background isolate may
      // have installed them since the read above). A read does not take it:
      // a deferred transaction that starts with a read and then writes fails
      // at once with "database is locked" when another connection committed
      // in between, whatever the busy timeout. An UPDATE that matches no row
      // still takes the write lock and reads the newest snapshot.
      await customStatement('UPDATE sync_state SET value = value WHERE 0');
      for (final r in await customSelect(
        "SELECT name FROM sqlite_master WHERE type = 'trigger' "
        "AND name LIKE 'tf\\_ledger\\_%' ESCAPE '\\'",
      ).get()) {
        await customStatement(
            'DROP TRIGGER IF EXISTS "${r.read<String>('name')}"');
      }
      for (final sql in wanted.values) {
        await customStatement(sql);
      }
    });
  }

  /// Creates `notes_fts`, the derived FTS5 index over note titles and body
  /// text, if this SQLite build has FTS5. Returns whether the index exists.
  ///
  /// Trigram tokenizer: a query matches any substring of three or more
  /// characters, which serves prefix search for Latin text and, unlike the
  /// word tokenizers, Chinese and Japanese text that has no spaces. Shorter
  /// queries are answered by `LIKE` on the same table (`NoteSearchRepository`).
  Future<bool> createNoteSearchIndex() async {
    try {
      await customStatement(_notesFtsDdl);
      return true;
    } on Object catch (e) {
      // "no such module: fts5" and nothing else is tolerated: every other
      // failure must abort the (atomic) migration.
      if ('$e'.contains('no such module')) return false;
      rethrow;
    }
  }

  Future<void> _rewriteMembershipIds() async {
    final rows = await customSelect(
      'SELECT id, task_id, tag_id, deleted_at, hlc FROM task_tags',
    ).get();
    final rewrites = membershipIdRewrites([
      for (final r in rows)
        MembershipRow(
          id: r.read<String>('id'),
          taskId: r.read<String>('task_id'),
          tagId: r.read<String>('tag_id'),
          isLive: r.read<int?>('deleted_at') == null,
          hlc: r.read<String>('hlc'),
        ),
    ]);
    for (final e in rewrites.entries) {
      await customStatement(
        'UPDATE task_tags SET id = ? WHERE id = ?',
        [e.value, e.key],
      );
      await customStatement(
        'UPDATE import_records SET target_id = ? '
        "WHERE target_table = 'task_tags' AND target_id = ?",
        [e.value, e.key],
      );
    }
  }

  /// Whether foreign key enforcement is actually on for this connection.
  ///
  /// Exposed so the check is a real query rather than a belief about what
  /// `beforeOpen` did.
  Future<bool> foreignKeysEnabled() async {
    final row = await customSelect('PRAGMA foreign_keys').getSingle();
    return row.data.values.first == 1;
  }

  /// Rows that violate a foreign key, if any.
  ///
  /// Empty is the only acceptable answer. Used by the database health screen
  /// and by tests after a migration, since a migration is the one operation
  /// that can leave a well-formed schema holding malformed data.
  Future<List<QueryRow>> foreignKeyViolations() =>
      customSelect('PRAGMA foreign_key_check').get();
}

/// Indexes created alongside the schema.
///
/// **SQLite does not index foreign keys automatically.** Most databases do, and
/// the assumption that this one does too is a standard and expensive mistake:
/// without these, every `ON DELETE RESTRICT` check and every "children of this
/// row" query is a full table scan. It also makes the subtree walk that
/// tombstoning depends on scale with the size of the whole table rather than
/// the size of the subtree.
///
/// Built from [dependencyGraph] rather than listed by hand, so a new edge
/// cannot be declared without getting its index.
final List<String> _indexStatements = [
  ..._importLedgerIndexStatements,
  ..._v3IndexStatements,
  ..._v5IndexStatements,
  ..._v6IndexStatements,
  ..._v7IndexStatements,
  ..._v8IndexStatements,
  ..._v9IndexStatements,
  for (final edge in dependencyGraph)
    'CREATE INDEX IF NOT EXISTS idx_${edge.child}_${edge.childColumn} '
        'ON ${edge.child} (${edge.childColumn})',

  // Tombstone filtering runs on every read of every replicating table, so the
  // column it filters on is indexed everywhere it exists.
  for (final spec in schemaTables)
    if (spec.replicates)
      'CREATE INDEX IF NOT EXISTS idx_${spec.name}_deleted_at '
          'ON ${spec.name} (deleted_at)',

  // The ordering key. COLLATE BINARY is inherited from the column, which is
  // why the column states it explicitly.
  for (final spec in schemaTables)
    if (spec.replicates)
      'CREATE INDEX IF NOT EXISTS idx_${spec.name}_hlc ON ${spec.name} (hlc)',

  // Balance and statement queries always filter by account and date together.
  'CREATE INDEX IF NOT EXISTS idx_transactions_account_date '
      'ON transactions (account_id, date)',
  'CREATE INDEX IF NOT EXISTS idx_transfers_date ON transfers (date)',

  // Streak calculation walks a single habit backwards through dates.
  'CREATE INDEX IF NOT EXISTS idx_habit_completions_habit_date '
      'ON habit_completions (habit_id, date)',

  // ── Uniqueness among live rows only ────────────────────────────────────
  //
  // A plain table-level UNIQUE constraint cannot tell a live collision from
  // a tombstoned one: the row a soft delete marks gone still physically
  // exists, so it would keep blocking a name or number that is, from the
  // user's point of view, available again. A partial index is the correct
  // tool — SQLite evaluates the WHERE clause per row, so a tombstoned row
  // simply is not indexed and cannot conflict.
  //
  // habit_completions and habit_skips carry the same problem in principle
  // (their naturalKey-derived ids would collide with a tombstoned row's id on
  // "undo then redo"), but no repository touches those tables yet. Whoever
  // builds one should either apply the same fix here or design deliberate
  // revive-on-id-collision semantics instead. recurrence_overrides took the
  // second route: `RecurrenceOverrideRepository.upsert` revives the tombstoned
  // row with the same id.
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_tasks_task_number '
      'ON tasks (task_number) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_tags_name '
      'ON tags (name) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_task_tags_pair '
      'ON task_tags (task_id, tag_id) WHERE deleted_at IS NULL',
];

/// Indexes for the v2 import ledger. Shared by `onCreate` and the v1 -> v2
/// upgrade so the two paths cannot drift apart.
const List<String> _importLedgerIndexStatements = [
  // "What did this run touch" and "which ledger rows point at this target".
  'CREATE INDEX IF NOT EXISTS idx_import_records_run_id '
      'ON import_records (run_id)',
  'CREATE INDEX IF NOT EXISTS idx_import_records_target '
      'ON import_records (target_table, target_id)',
  'CREATE INDEX IF NOT EXISTS idx_import_runs_source_sha256 '
      'ON import_runs (source_sha256)',
];

/// The generic indexes (foreign keys, `deleted_at`, `hlc`) for one table.
///
/// The same rules as the loops in [_indexStatements], for a table added by a
/// migration. A test compares a fresh install with an upgraded one so the two
/// cannot drift apart.
List<String> _indexStatementsFor(String table) => [
      for (final edge in dependencyGraph)
        if (edge.child == table)
          'CREATE INDEX IF NOT EXISTS idx_${edge.child}_${edge.childColumn} '
              'ON ${edge.child} (${edge.childColumn})',
      if (specFor(table).replicates) ...[
        'CREATE INDEX IF NOT EXISTS idx_${table}_deleted_at '
            'ON $table (deleted_at)',
        'CREATE INDEX IF NOT EXISTS idx_${table}_hlc ON $table (hlc)',
      ],
    ];

/// Schema v3 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v2 -> v3 upgrade.
///
/// The three list-query indexes are partial on live rows, matching how every
/// repository reads (it never sees tombstones).
const List<String> _v3IndexStatements = [
  'CREATE INDEX IF NOT EXISTS idx_tasks_due_date '
      'ON tasks (due_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_tasks_project_position '
      'ON tasks (project_id, position) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_tasks_status '
      'ON tasks (status) WHERE deleted_at IS NULL',

  // The same reminder twice on one task is meaningless (and would fire two
  // notifications). COALESCE makes the nullable parts comparable, since NULLs
  // never collide in a unique index.
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_reminders_identity ON reminders '
      "(task_id, mode, COALESCE(offset_minutes, -1), COALESCE(remind_date, ''), "
      'COALESCE(remind_minute, -1)) WHERE deleted_at IS NULL',

  // Registration lookups: "what is registered for this reminder" and "what is
  // about to fire". The OS id is unique among live registrations, since two
  // would replace each other in the OS.
  'CREATE INDEX IF NOT EXISTS idx_reminder_registrations_reminder '
      'ON reminder_registrations (reminder_id)',
  'CREATE INDEX IF NOT EXISTS idx_reminder_registrations_fire_at '
      'ON reminder_registrations (fire_at_utc_ms)',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_reminder_registrations_os_id '
      "ON reminder_registrations (os_id) WHERE status = 'registered'",
];

/// Schema v5 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v4 -> v5 upgrade. Partial on live rows, matching how
/// every repository reads.
const List<String> _v5IndexStatements = [
  // The calendar and daily plan read "tasks scheduled between two dates".
  'CREATE INDEX IF NOT EXISTS idx_tasks_scheduled_date '
      'ON tasks (scheduled_date) WHERE deleted_at IS NULL',
  // History and per-day totals; time logged per task.
  'CREATE INDEX IF NOT EXISTS idx_focus_sessions_local_date '
      'ON focus_sessions (local_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_focus_sessions_task_id '
      'ON focus_sessions (task_id) WHERE deleted_at IS NULL',
];

/// The tables that took part in sync in schema v4 (what `_migrateV3ToV4`
/// backfills). Never edit.
const Set<String> _v4SyncTables = {
  'areas',
  'projects',
  'tasks',
  'subtasks',
  'tags',
  'task_tags',
  'recurrence_rules',
  'recurrence_overrides',
  'reminders',
};

/// The tables v6 creates (their generic indexes come from the registry).
const List<String> _v6NewTables = [
  'habit_challenges',
  'routine_items',
  'routine_logs',
  'mood_logs',
  'sleep_logs',
  'gratitude_entries',
  'wellness_days',
  'goals',
  'key_results',
  'goal_links',
  'milestones',
  'ritual_logs',
  'weekly_reviews',
];

/// Schema v6 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v5 -> v6 upgrade.
///
/// The unique ones are the natural keys among LIVE rows (partial, so a
/// tombstone never blocks a key that is free again). The ids are derived from
/// the same keys, so two devices that write the same fact write the same row
/// and these never collide across devices.
const List<String> _v6IndexStatements = [
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_routine_logs_item_date '
      'ON routine_logs (item_id, date) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_mood_logs_date '
      'ON mood_logs (date) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_sleep_logs_date '
      'ON sleep_logs (date) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_wellness_days_date '
      'ON wellness_days (date) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_gratitude_entries_slot '
      'ON gratitude_entries (date, position) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_ritual_logs_kind_date '
      'ON ritual_logs (kind, date) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_weekly_reviews_week '
      'ON weekly_reviews (week_start) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_goal_links_target '
      'ON goal_links (goal_id, target_type, target_id) WHERE deleted_at IS NULL',
  // List queries: a day's routine, a quarter's goals, "what serves this
  // target", a project's milestones by date.
  'CREATE INDEX IF NOT EXISTS idx_routine_logs_date '
      'ON routine_logs (date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_goals_quarter '
      'ON goals (quarter) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_goal_links_target '
      'ON goal_links (target_type, target_id) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_milestones_due_date '
      'ON milestones (due_date) WHERE deleted_at IS NULL',
  // The tasks of a milestone (a soft reference, so not derived from an edge).
  'CREATE INDEX IF NOT EXISTS idx_tasks_milestone_id '
      'ON tasks (milestone_id) WHERE deleted_at IS NULL '
      'AND milestone_id IS NOT NULL',
];

/// The tables v7 creates and that replicate or carry foreign keys (their
/// generic indexes come from the registry). `note_link_index` is local-only and
/// has no registry-derived index.
const List<String> _v7NewTables = [
  'note_folders',
  'notes',
  'note_versions',
  'note_tags',
  'note_task_links',
  'reading_items',
  'reading_item_tags',
  'templates',
  'template_items',
];

/// The derived search index over notes: one row per live note with its title
/// and plain body text. `note_id` and `hlc` are stored but not searchable; the
/// `hlc` is the note's clock when it was indexed, which lets a repair job tell
/// a stale entry from a current one.
const String _notesFtsDdl = 'CREATE VIRTUAL TABLE IF NOT EXISTS notes_fts '
    "USING fts5(title, body, note_id UNINDEXED, hlc UNINDEXED, "
    "tokenize = 'trigram')";

/// Schema v7 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v6 -> v7 upgrade. Unique ones are among LIVE rows only
/// (partial), and the ids of the membership tables are derived from the same
/// pairs, so two devices that write the same fact write the same row and
/// these never collide across devices.
const List<String> _v7IndexStatements = [
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_note_tags_pair '
      'ON note_tags (note_id, tag_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_note_task_links_pair '
      'ON note_task_links (note_id, task_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_reading_item_tags_pair '
      'ON reading_item_tags (reading_item_id, tag_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_templates_builtin_key '
      'ON templates (builtin_key) '
      'WHERE deleted_at IS NULL AND builtin_key IS NOT NULL',
  // Soft references are not foreign keys, so the generic edge indexes do not
  // cover them: the folder tree and the folder's note list read them.
  'CREATE INDEX IF NOT EXISTS idx_note_folders_parent_id '
      'ON note_folders (parent_id) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_notes_folder_id '
      'ON notes (folder_id) WHERE deleted_at IS NULL',
  // The history of one note, newest first.
  'CREATE INDEX IF NOT EXISTS idx_note_versions_note_saved '
      'ON note_versions (note_id, saved_at) WHERE deleted_at IS NULL',
  // Backlinks: who points at this note or task.
  'CREATE INDEX IF NOT EXISTS idx_note_link_index_target '
      'ON note_link_index (target_kind, target_id)',
  'CREATE INDEX IF NOT EXISTS idx_reading_items_status '
      'ON reading_items (status) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_templates_kind '
      'ON templates (kind) WHERE deleted_at IS NULL',
];

/// The tables v8 rebuilds (they existed since v1) and the ones it creates.
const List<String> _v8RebuiltTables = [
  'accounts',
  'finance_categories',
  'transactions',
  'transfers',
];
const List<String> _v8Tables = [
  ..._v8RebuiltTables,
  'savings_goals',
  'savings_contributions',
  'debts',
  'debt_repayments',
  'budgets',
  'files',
  'transaction_receipts',
];

/// Schema v8 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v7 -> v8 upgrade.
///
/// Uniqueness among LIVE rows only (partial), and only where the ids are
/// derived from the same key, so two devices that write the same fact write
/// the same row and these never collide across devices. Deliberately NOT unique:
/// `supersedes_id` and `reverses_id`. Two devices that correct (or reverse) the
/// same record offline each write a row with the same link; that fork is a
/// state the ledger must be able to hold (04-SR 6.1), so the repository
/// refuses the second one locally and the database does not.
final List<String> _v8IndexStatements = [
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_budgets_category_month '
      'ON budgets (category_id, period_month) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_transaction_receipts_pair '
      'ON transaction_receipts (transaction_id, file_id) '
      'WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_files_sha256 '
      'ON files (sha256) WHERE deleted_at IS NULL',
  // Balance and statement queries filter by account and date together.
  'CREATE INDEX IF NOT EXISTS idx_transactions_account_date '
      'ON transactions (account_id, date)',
  'CREATE INDEX IF NOT EXISTS idx_transfers_date ON transfers (date)',
  'CREATE INDEX IF NOT EXISTS idx_savings_contributions_account_date '
      'ON savings_contributions (account_id, date)',
  'CREATE INDEX IF NOT EXISTS idx_debt_repayments_account_date '
      'ON debt_repayments (account_id, date)',
  // "Is this record reversed", "what corrected this": the chain links.
  for (final t in [
    'transactions',
    'transfers',
    'savings_contributions',
    'debt_repayments',
  ]) ...[
    'CREATE INDEX IF NOT EXISTS idx_${t}_reverses_id '
        'ON $t (reverses_id) WHERE reverses_id IS NOT NULL',
    'CREATE INDEX IF NOT EXISTS idx_${t}_supersedes_id '
        'ON $t (supersedes_id) WHERE supersedes_id IS NOT NULL',
  ],
  'CREATE INDEX IF NOT EXISTS idx_finance_categories_kind_position '
      'ON finance_categories (kind, position) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_savings_goals_position '
      'ON savings_goals (position) WHERE deleted_at IS NULL',
];

/// The tables v9 creates (their generic indexes come from the registry).
const List<String> _v9NewTables = [
  'custom_field_defs',
  'custom_field_values',
  'assignees',
  'task_votes',
  'task_relations',
  'sprints',
  'sprint_tasks',
  'whiteboards',
  'whiteboard_elements',
  'xp_events',
  'badges',
  'rpg_cards',
  'rpg_profiles',
  'rpg_programs',
  'rpg_program_days',
  'automation_rules',
  'automation_logs',
  'scheduled_triggers',
  'activity_log',
  'subjects',
  'assignments',
  'exams',
  'study_logs',
  'dashboard_widgets',
];

/// Schema v9 indexes that are not derived from the registry. Shared by
/// `onCreate` and the v8 -> v9 upgrade.
///
/// The unique ones are the natural keys among LIVE rows (partial, so a
/// tombstone never blocks a key that is free again); the ids of those rows are
/// derived from the same keys, so two devices that write the same fact write
/// the same row and these never collide across devices. Deliberately NOT
/// unique: names (custom fields, assignees, sprints, subjects: two devices
/// that each add "Math" offline must both be storable) and a task's sprint
/// (a person moves a task between sprints; a concurrent pair of moves can leave
/// two memberships, which the reader resolves).
const List<String> _v9IndexStatements = [
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_custom_field_values_pair '
      'ON custom_field_values (task_id, field_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_task_votes_pair '
      'ON task_votes (task_id, voter_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_task_relations_triple '
      'ON task_relations (from_task_id, to_task_id, kind) '
      'WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_sprint_tasks_pair '
      'ON sprint_tasks (sprint_id, task_id) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_badges_key '
      'ON badges (badge_key) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_rpg_cards_key '
      'ON rpg_cards (card_key) WHERE deleted_at IS NULL',
  'CREATE UNIQUE INDEX IF NOT EXISTS uq_rpg_program_days_day '
      'ON rpg_program_days (program_id, day) WHERE deleted_at IS NULL',
  // Soft references are not foreign keys, so the generic edge indexes do not
  // cover them.
  'CREATE INDEX IF NOT EXISTS idx_tasks_assignee_id '
      'ON tasks (assignee_id) WHERE deleted_at IS NULL '
      'AND assignee_id IS NOT NULL',
  'CREATE INDEX IF NOT EXISTS idx_task_votes_voter '
      'ON task_votes (voter_id) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_custom_field_defs_position '
      'ON custom_field_defs (position) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_sprints_status '
      'ON sprints (status, start_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_whiteboards_project '
      'ON whiteboards (project_id) WHERE deleted_at IS NULL',
  // A board's elements back to front.
  'CREATE INDEX IF NOT EXISTS idx_whiteboard_elements_z '
      'ON whiteboard_elements (whiteboard_id, z_index) '
      'WHERE deleted_at IS NULL',
  // The fold reads every award; lookups by source and by day.
  'CREATE INDEX IF NOT EXISTS idx_xp_events_source '
      'ON xp_events (source_kind, source_id, kind)',
  'CREATE INDEX IF NOT EXISTS idx_xp_events_occurred_on '
      'ON xp_events (occurred_on)',
  'CREATE INDEX IF NOT EXISTS idx_automation_logs_rule '
      'ON automation_logs (rule_id, at_ms)',
  'CREATE INDEX IF NOT EXISTS idx_automation_logs_at ON automation_logs (at_ms)',
  'CREATE INDEX IF NOT EXISTS idx_activity_log_day '
      'ON activity_log (occurred_on, at_ms) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_activity_log_entity '
      'ON activity_log (entity_type, entity_id) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_assignments_due '
      'ON assignments (due_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_exams_date '
      'ON exams (exam_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_study_logs_subject_date '
      'ON study_logs (subject_id, on_date) WHERE deleted_at IS NULL',
  'CREATE INDEX IF NOT EXISTS idx_dashboard_widgets_position '
      'ON dashboard_widgets (position) WHERE deleted_at IS NULL',
];

/// The guard triggers of the append-only tables of [appendOnlyGuards], by name
/// (see [TaskFlowDatabase.installAppendOnlyGuards]). Up to three per table,
/// named `tf_append_<table>_<kind>`:
///
/// * `im` aborts an UPDATE that changes a guarded column or the primary key.
/// * `ni` aborts an INSERT whose id already exists (an `INSERT OR REPLACE` or
///   an `ON CONFLICT DO UPDATE` would otherwise rewrite the fact: SQLite does
///   not fire DELETE or UPDATE triggers for those). Append-only tables are
///   written with a plain INSERT.
/// * `nd` (only where the row may never be deleted) aborts an UPDATE that sets
///   `deleted_at`.
///
/// Inert while a remote change is applied or a backup restored
/// (`sync_apply_state.applying = 1`), the switch the capture triggers use.
Map<String, String> appendOnlyGuardStatements() {
  const idle = 'COALESCE((SELECT applying FROM sync_apply_state LIMIT 1), 0) '
      '= 0';
  final out = <String, String>{};
  for (final e in appendOnlyGuards.entries) {
    final t = e.key;
    final guarded = ['id', ...e.value.columns];
    final changed =
        [for (final c in guarded) 'OLD.$c IS NOT NEW.$c'].join(' OR ');
    out['tf_append_${t}_im'] =
        'CREATE TRIGGER tf_append_${t}_im BEFORE UPDATE OF ${guarded.join(', ')} '
        'ON $t\nWHEN $idle AND ($changed)\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_append: a $t row is an immutable fact');"
        '\nEND';
    out['tf_append_${t}_ni'] =
        'CREATE TRIGGER tf_append_${t}_ni BEFORE INSERT ON $t\n'
        'WHEN $idle AND EXISTS (SELECT 1 FROM $t WHERE id = NEW.id)\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_append: a $t row is an immutable fact; "
        "it cannot be replaced');\nEND";
    if (!e.value.allowTombstone) {
      out['tf_append_${t}_nd'] =
          'CREATE TRIGGER tf_append_${t}_nd BEFORE UPDATE OF deleted_at ON $t\n'
          'WHEN $idle AND NEW.deleted_at IS NOT NULL\nBEGIN\n'
          "SELECT RAISE(ABORT, 'tf_append: a $t row is taken back by a new "
          "record, never deleted');\nEND";
    }
  }
  return out;
}

/// The guard triggers of the four ledger tables, by name (see
/// [TaskFlowDatabase.installLedgerGuards]).
Map<String, String> ledgerGuardStatements() {
  const idle = 'COALESCE((SELECT applying FROM sync_apply_state LIMIT 1), 0) '
      '= 0';
  final out = <String, String>{};
  for (final e in ledgerImmutableColumns.entries) {
    final t = e.key;
    final cols = e.value;
    // The primary key is part of the fact: the chain links (`supersedes_id`,
    // `reverses_id`, `superseded_by_id`) name it, so renaming a row would
    // orphan every row that points at it.
    final guarded = ['id', ...cols];
    final changed =
        [for (final c in guarded) 'OLD.$c IS NOT NEW.$c'].join(' OR ');
    out['tf_ledger_${t}_im'] =
        'CREATE TRIGGER tf_ledger_${t}_im BEFORE UPDATE OF ${guarded.join(', ')} '
        'ON $t\nWHEN $idle AND ($changed)\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_ledger: a $t row is an immutable fact; "
        "write a correction, a reversal or a void');\nEND";
    // `INSERT OR REPLACE` deletes the old row without firing a DELETE trigger
    // (SQLite fires those for REPLACE only with recursive_triggers on), so it
    // would rewrite a fact, or erase its void, past the two guards above. A
    // BEFORE INSERT trigger runs before the conflict is resolved.
    out['tf_ledger_${t}_ni'] =
        'CREATE TRIGGER tf_ledger_${t}_ni BEFORE INSERT ON $t\n'
        'WHEN $idle AND EXISTS (SELECT 1 FROM $t WHERE id = NEW.id)\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_ledger: a $t row is an immutable fact; "
        "it cannot be replaced');\nEND";
    out['tf_ledger_${t}_nd'] =
        'CREATE TRIGGER tf_ledger_${t}_nd BEFORE UPDATE OF deleted_at ON $t\n'
        'WHEN $idle AND NEW.deleted_at IS NOT NULL\nBEGIN\n'
        "SELECT RAISE(ABORT, 'tf_ledger: a $t row is voided, never deleted');"
        '\nEND';
  }
  return out;
}

/// `import_records` exactly as schema v2 defined it. Never edit.
const String _importRecordsV2Ddl = 'CREATE TABLE "import_records" ('
    '"legacy_collection" TEXT NOT NULL COLLATE BINARY, '
    '"legacy_id" TEXT NOT NULL COLLATE BINARY, '
    '"target_table" TEXT NOT NULL, '
    '"target_id" TEXT NOT NULL COLLATE BINARY, '
    '"content_hash" TEXT NOT NULL, '
    '"target_hlc" TEXT NOT NULL COLLATE BINARY, '
    '"run_id" TEXT NOT NULL, '
    'PRIMARY KEY ("legacy_collection", "legacy_id"))';
