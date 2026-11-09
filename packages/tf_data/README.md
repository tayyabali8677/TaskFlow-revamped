# tf_data

TaskFlow's data layer. Drift over SQLite.

Everything that touches the database lives here. Feature code never sees a Drift type, never stamps a clock, and never filters a tombstone by hand.

```bash
dart pub get
dart run build_runner build   # generated code is committed
dart analyze --fatal-infos
dart test
```

---

## What this package is for

The old app had no data-access layer at all. 101 components queried IndexedDB directly, so there was nowhere to put a rule and no way to enforce one. A missing index was a crash, a balance was written in two places that disagreed, and no operation spanned a transaction.

This package exists so that the rules have exactly one home:

| Rule | Enforced by |
|---|---|
| Foreign keys are actually enforced | `PRAGMA foreign_keys = ON` in `beforeOpen`, asserted by a test |
| No replicating row is ever hard-deleted | `TombstoneService`, plus a test that scans the package for `DELETE FROM` |
| Every write stamps a clock, a time and a device | `SyncContext.stamp`, the only way to construct a `Stamp` |
| Every table has a conflict class | `schemaTables`, asserted against the tables SQLite actually built |
| Every parent-child edge is declared | `dependencyGraph`, asserted against `PRAGMA foreign_key_list` |

---

## The thing this schema gets right that most do not

**`ON DELETE CASCADE` is wrong for anything that syncs**, and it is the default choice everywhere.

Device A deletes a project. SQLite dutifully erases its forty tasks. Nothing records that those tasks were deleted, because a cascade leaves no evidence. Device B never learns, and on the next merge all forty come back as orphans pointing at a project that no longer exists.

So:

- **User-facing deletion is always soft.** It sets `deleted_at`, advances `hlc`, and leaves the row in place.
- **Physical deletion happens only in garbage collection**, after a 90-day retention window, by which time the deletion has replicated.
- Synchronisable foreign keys are `RESTRICT`, so an accidental hard delete fails loudly instead of erasing history quietly.
- The one `CASCADE` in the schema is `device_preferences → device`, both local-only. Nothing replicates, so nothing can be lost. A test asserts it is the only one.

Deleting a parent tombstones the whole declared subtree **in one transaction, sharing one clock reading**. One reading, not one per row: if the parent and its children carried different causal positions, a merge could slot a remote edit of a child between them and revive that child under a dead parent.

A partial subtree tombstone is worse than none at all, so the atomicity test injects a failure mid-walk and asserts that zero rows were touched.

---

## Declared, not discovered

`table_registry.dart` names every table's conflict class and every parent-child edge by hand.

The foreign keys are already in the schema, so the subtree walk could in principle be derived from them. It deliberately is not, because **a foreign key cannot say whether an edge should cascade a tombstone**:

- Deleting a project should tombstone its tasks.
- Deleting an account must be *refused* while transactions still point at it.

Both are foreign keys pointing the same direction. Only a person can tell them apart, so a person writes it down and a test checks that nothing was left out. A table with a foreign key and no declared edge fails the build; so does a table with no conflict class.

That last test is the one that keeps this honest. Without it, table forty-one gets added in Phase 6 with no class, nobody notices, and the whole strategy has lapsed years before anyone tries to sync anything.

---

## Things that are deliberately absent

There is no `accounts.balance` column and no `habits.streak` column. Both are Class 3: derived on demand, never stored.

The old app stored both and both drifted from the history behind them. `contributeToGoal` wrote `account.balance` directly while `recalcBalance` recomputed it from transactions, so the next recompute silently erased the contribution.

Sync makes stored totals strictly worse: two devices each applying a delta to one number lose one of them, every time, with no error. A test asserts these columns do not exist.

---

## Money

Integer minor units, always. A test asserts no money column is `REAL`.

`transactions` and `transfers` carry `supersedes_id`, `superseded_by_id`, `reverses_id`, `voided_at` and `void_reason`. Edit is a correction that supersedes the original and keeps it. Delete is a void: excluded from every total, retained in the audit view. Neither mutates a money-bearing field, because an append-only ledger merges by union and a mutated fact does not merge at all.

`voided_at` is **not** the sync tombstone. `deleted_at` means gone and will be purged; `voided_at` means this fact does not count but the record of it does. Reconciling against a real bank statement months later needs to see what was voided and when.

---

## Identity

Primary keys are client-generated UUIDs stored as TEXT, never autoincrementing integers — two offline devices both allocate 42 and neither knows.

- **v7** for ordinary rows. Time-ordered, so inserts keep B-tree locality.
- **v5** for the ten naturally-keyed tables, derived from the natural key. Two devices logging the same habit on the same day offline produce the *same id*, so the merge is an ordinary last-writer-wins on one row rather than a duplicate nobody can reliably detect. The `UNIQUE` constraint and the primary key agree by construction.

`hlc` orders. `updated_at` displays. They are never swapped, because device clocks disagree and ordering by wall time lets an older edit win.

`COLLATE BINARY` is stated explicitly on every `id` and `hlc` column. SQLite's default for TEXT is already BINARY, so it changes nothing today — it is there so that an inherited or accidental `NOCASE` cannot silently make ordering case-insensitive and break the tie-break. `hlc_ordering_test.dart` demonstrates the two collations actually disagreeing, so the constraint is visibly load-bearing rather than cargo-culted.

---

## Testing

Run `dart test` for the current count (about 580).  The schema assertions run against **real SQLite**, reading what the database actually built rather than the Dart that describes it. A comment claiming a column collates BINARY and a column that does are different things, and only one of them survives someone editing the table.

`hlc_ordering_test.dart` exists because section 5.1.4 of the sync spec insists the ordering test run against SQLite rather than Dart comparison. `Hlc.compareTo` and `ORDER BY hlc` are two different comparison implementations over the same values, and only the second decides what a merge sees.

`migration_test.dart` upgrades a database built from a committed schema dump (`drift_schemas/`, one per version) and asserts no row was lost or changed, new columns are defaulted, the foreign key check is clean, and the new tables work. One such test per schema step (v1 -> v2, v2 -> v3, v3 -> v4, v4 -> v5, v5 -> v6, v6 -> v7), forever, plus an atomic-rollback test per step on both the in-process and the `createInBackground` connection; add the next dump with `dart run drift_dev schema dump lib/src/database.dart drift_schemas/` and regenerate the helpers with `dart run drift_dev schema generate drift_schemas/ test/generated_migrations/`.

The suite runs under the same five-timezone matrix as `tf_domain`: a calendar date that shifts with the timezone is just as wrong after it has been through SQLite as before.

---

## Import support

`lib/src/import/` serves the legacy importer (`packages/tf_import`) and nothing else: `ImportWriter` (stamped upserts by caller-supplied id for the thirteen mapped tables, inside the caller's transaction, returning the written `hlc`), `ImportLedger` (the local-only `import_runs` / `import_records` tables) and `TaskNumberAllocator`. Money-bearing fields of transactions and transfers are immutable there: a changed amount throws `MoneyFactChangedException` instead of editing a fact in place (spec 04 section 6.1).

---

## Sync capture (schema v4, P2-T10/T11)

`lib/src/sync/` holds the local half of sync. The registry marks the task domain `syncEnabled` (`areas`, `projects`, `tasks`, `subtasks`, `tags`, `task_tags`, `recurrence_rules`, `recurrence_overrides`, `reminders`, from v5 `focus_sessions`, `energy_zones`, and from v6 `habits`, `habit_completions`, `habit_skips`, `habit_challenges`, `routine_items`, `routine_logs`, `mood_logs`, `sleep_logs`, `wellness_days`, `gratitude_entries`, `goals`, `key_results`, `goal_links`, `milestones`, `ritual_logs`, `weekly_reviews`). For each of those, `SyncTriggerInstaller` generates four SQLite triggers in `beforeOpen` (hash-gated, idempotent):

- after insert / after update: a per-field clock in `sync_field_clock` (the stamp the repository already put on the row, so no repository changed) and a row in `sync_outbox`;
- before update: a write that changes a replicated column without raising `hlc` aborts ("unstamped write");
- before delete: a physical delete aborts unless `sync_state.gc_running` is set (garbage collection and replace-all restore set it for their own transaction).

`withCaptureSuspended` (applying remote changes, bulk loads) and `withPhysicalDeleteAllowed` are the two switches. A later migration that adds a column to a sync-enabled table, or edits its rows, runs with the triggers installed and must back-fill that column's clocks and wrap row edits in `withCaptureSuspended`. `rebuildSyncCapture` re-derives all clocks and the outbox from the rows (the v3 -> v4 back-fill and after a restore).

---

## Not here yet

- **Most per-entity repositories.** `TaskRepository` is the first (`lib/src/repository/task_repository.dart`) and the pattern the rest follow: every write stamps `hlc`/`updated_at`/`last_device_id` from `SyncContext`, every read filters `deleted_at`, deletion goes through `TombstoneService`, never a raw `DELETE`. Areas, Projects, Habits, Accounts and the rest are not built yet. Until they exist, "no feature code stamps a clock" is enforced by there being no feature code for those tables, not by a boundary a `custom_lint` rule can police.
- **The remaining tables.** Twenty-eight of roughly forty (v4 added the seven local-only sync bookkeeping tables; v2 added the two local-only import ledger tables, `import_runs` and `import_records`; v3 added `reminders` (Class 1) and the local-only `reminder_registrations`, plus the P1 task/project/rule columns and `legacy_json`). The registry's coverage test means each new one must declare its class and its edges to compile, which is the point of building the mechanism first.

## Tables (schema v7)

Local-only: `device`, `device_preferences`, `import_runs`, `import_records`, `reminder_registrations`, and the seven sync bookkeeping tables `sync_field_clock`, `sync_outbox`, `sync_apply_state`, `sync_state`, `sync_peer`, `sync_conflict`, `sync_parked` (v4; never backed up, rebuilt from the rows after a restore), `focus_timer_state` (v5; the running timer, a singleton, never backed up), and `note_link_index` / `notes_fts` (v7; derived indexes, rebuilt from the notes).
Schema v6 (P4, `tables_p4.dart`): Class 1 `habit_challenges`, `routine_items`, `routine_logs` (D-7: editable, so not append-only), `mood_logs`, `sleep_logs`, `wellness_days`, `goals`, `key_results`, `milestones`; Class 5 `goal_links`; Class 6 `gratitude_entries`, `ritual_logs`, `weekly_reviews`. `habits` gained `description`, `reminder_time`, `position`, `stack_after_habit_id`; `tasks` gained `milestone_id`. `habit_completions` and `habit_skips` are now sync-enabled (immutable key columns only). Both new references (`stack_after_habit_id`, `milestone_id`) are soft references with no foreign key. Repositories: `HabitRepository`, `RoutineRepository`, `MoodRepository`, `SleepRepository`, `GratitudeRepository`, `WellnessDayRepository`, `GoalRepository`, `MilestoneRepository`, `RitualRepository`, `WeeklyReviewRepository`; ids in `life_ids.dart`.
Schema v7 (P5, `tables_p5.dart`): Class 1 `note_folders`, `notes` (the `body` is Class 6 long text: a concurrent edit keeps the loser in `sync_conflict`), `reading_items`, `templates`, `template_items`; Class 2 `note_versions` (immutable content); Class 5 `note_tags`, `note_task_links`, `reading_item_tags`. Local-only and DERIVED from the note bodies, never synced or backed up: `note_link_index` (backlinks) and the FTS5 virtual table `notes_fts` (trigram tokenizer; created by raw SQL, its `notes_fts_*` shadow tables are SQLite's). `note_folders.parent_id`, `notes.folder_id` and `reading_items.converted_task_id` are soft references with no foreign key. Repositories: `NoteFolderRepository`, `NoteRepository` (with note tags), `NoteVersionRepository`, `NoteLinkRepository`, `NoteSearchRepository`, `ReadingRepository`, `TemplateRepository` and `TemplateApplier`; ids in `notes_ids.dart`; the indexes are kept by `NoteIndexer` (on every repository write, on every sync apply, after a restore, and by `SyncMaintenance`).
Class 1 (field-level LWW): `areas`, `projects`, `tasks` (v5 adds `scheduled_start_minute`: a time block is `scheduled_date` + start + `estimate_minutes`), `subtasks`, `tags`, `habits`, `recurrence_rules`, `recurrence_overrides`, `reminders`, `accounts`, `finance_categories`, `energy_zones` (v5).
Class 5: `task_tags`. Class 2 (append-only): `habit_completions`, `habit_skips`, `transactions`, `transfers`, `focus_sessions` (v5; no foreign key, history outlives its task).

Migration steps are guarded `from < N && to >= N` and must never call `m.createTable` for a table whose definition later changed (it emits today's shape); use frozen DDL instead, as the v1 -> v2 step does for `import_records`.

## Large-data gate (P9-T09)

`package:tf_data/large_data.dart` builds a seeded database of the ST-11 size (10,000 tasks, 20,000 ledger rows over five years, habits, 2,000 notes); `dart tool/make_large_db.dart <path>` at the repository root writes one to a file. `test/perf/` holds the query budgets (in the gate, about 5 s) and the large v1 migration (tagged `large`, about a minute, skipped by `tool/gate.sh`; run `dart test -t large` here or `tool/gate.sh --large`). Numbers: `docs/handoff/P9-perf-budgets.md`.

## Search normalisation (schema v10, P9-T05)

`notes_fts` holds `foldText` of the title and body (`tf_domain`, `search_fold.dart`), and queries are folded the same way, so Arabic tashkeel, Arabic/Urdu kaf, yeh and heh variants and Latin accents never decide a match. The tokenizer is still `trigram`. Task search folds too. v10's only job is to rewrite existing index entries.

