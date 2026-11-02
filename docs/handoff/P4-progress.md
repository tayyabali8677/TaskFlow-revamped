# P4 progress (data layer)

Current lane: P4 data layer only (`packages/tf_data`); no `apps/` and no `tf_ui` work. Importer mappers, reconciliation, old-app work and every screen are out of scope (master plan, scope change 2026-11-02). Newest entries last.

## Lane (2026-11-02)

Tasks built: P4-T01, T06, T08, T11, T14 (data layer parts) and T17 (sync), in ONE schema step so there is one migration. Branch base: P2 sync and P3 time merged; `habit_stats.dart` present in `tf_domain`.

Commits, in order: schema v6 (all tables, registry, migration, dumps, backup step); `HabitRepository`; `RoutineRepository`; wellness repositories; `GoalRepository` + `MilestoneRepository`; `RitualRepository` + `WeeklyReviewRepository`; sync (store tests, simulation ops, backup tests, docs).

## Schema v6

- `_migrateV5ToV6`, inside the one upgrade transaction. Dump `drift_schemas/drift_schema_v6.json`, generated `test/generated_migrations/schema_v6.dart`, regenerated `database.g.dart`. Tables in `lib/src/tables/tables_p4.dart` (a separate library, as the plan suggested).
- New columns: `habits.{description, reminder_time, position, stack_after_habit_id}`, `tasks.milestone_id`. New tables: `habit_challenges`, `routine_items`, `routine_logs`, `mood_logs`, `sleep_logs`, `gratitude_entries`, `wellness_days`, `goals`, `key_results`, `goal_links`, `milestones`, `ritual_logs`, `weekly_reviews`.
- Sync is enabled for the three tables that already existed (`habits`, `habit_completions`, `habit_skips`): the step writes a field clock (= row hlc) for every tracked column and one outbox entry per row, with `OR IGNORE` / `NOT EXISTS`, so a walk from v3 neither duplicates nor overwrites. `rebuildSyncCapture` gained `only:`; the v3 -> v4 step is now frozen at the nine tables that synced in v4 (before, it used the live registry, which would have started including the habit tables).
- Atomic: rollback tests on the in-process and the `createInBackground` connection (`migration_test.dart`, "v6 upgrade is atomic"), plus a v3 database with habit rows and a v1 walk.
- Backup: registry-derived, so every table travels; `backupMigrations[5]` upgrades v5 backups. `random_db` gained value generators for the CHECK-constrained columns.
- Handshake: the sync schema version is `db.schemaVersion` (6). A v5 build in a v6 group is blocked until it updates.

## Classes and identity

| Table | Class | Id | Notes |
|---|---|---|---|
| `habits` | 1 | v7 | `description` is Class 6 text |
| `habit_completions`, `habit_skips` | 2 | `habitCompletionId` / `habitSkipId` | immutable: `habit_id`, `date` only. `recorded_at` merges (two devices completing one day offline write different values for one row) and a skip's `reason` is editable. Un-complete = tombstone; complete again = revive the same row |
| `habit_challenges`, `routine_items`, `goals`, `key_results`, `milestones` | 1 | v7 | |
| `routine_logs` | 1 (D-7) | `routineLogId(item, date)` | counter must be editable |
| `mood_logs`, `sleep_logs`, `wellness_days` | 1 | `moodLogId`, `sleepLogId`, `wellnessDayId` | one per date; logging again edits |
| `gratitude_entries` | 6 | `gratitudeEntryId(date, position)` | column is `body` (see deviations) |
| `goal_links` | 5 | `goalLinkId(goal, type, target)` | target is polymorphic, no FK |
| `ritual_logs`, `weekly_reviews` | 6 | `ritualLogId(kind, date)`, `weeklyReviewId(monday)` | JSON snapshots on purpose |

Namespaces for the ids the domain's `NaturallyKeyedTable` does not list are in `life_ids.dart` (frozen). Edges: habits to challenges, completions and skips; routine items to logs; goals to key results and links; projects to milestones (all cascading). Uniqueness among live rows is a partial unique index per natural key.

## Repositories

All stamp inside the repository, filter tombstones on read, never hard delete (`no_raw_delete_test` holds), and write nothing when nothing changes. Deletes go through `TombstoneService`; each delete returns `SubtreeCounts.deleteHlc` for an undo-safe `restore`.

- `HabitRepository`: create/update/archive/reorder/setStack (cycle guard with `wouldCreateStackCycle`), `complete`/`uncomplete`/`skip`/`unskip`, `listWithToday`, `completionsBetween`/`skipsBetween`, challenges, `delete`/`restore`. Completing a skipped day clears the skip; skipping a done day is refused.
- `RoutineRepository`: items, `setValue`/`increment`/`decrement` (clamped at 0; a check stores 0 or 1), `clear`, `logsBetween`, `day` (`RoutineDay`: completion maths, an empty day is 0).
- `MoodRepository`, `SleepRepository` (+ `sleepDurationMinutes`: wake at or before bedtime crosses midnight; equal times are 24 h), `GratitudeRepository` (blank text removes the line; `search`), `WellnessDayRepository` (water and steps are separate fields; a removed day revives from zero).
- `GoalRepository`: goals, key results, links, `GoalProgress` (mean of clamped key result fractions; no key results is 0 with a flag, a target of 0 counts as 0), `quarterOf`/`nextQuarter`, `duplicateToNextQuarter` (one transaction, key results copied with progress reset, links not copied).
- `MilestoneRepository`: CRUD, `linkTask`/`unlinkTask` (same project only), `MilestoneState.derive` (completed wins, a passed date is missed), `MilestoneView` (completeness from linked non-cancelled tasks), `delete` keeps and unlinks the tasks in one transaction, `restore(from:)` relinks only tasks still as the delete left them.
- `RitualRepository`, `WeeklyReviewRepository`: `start` (resume a draft, revive a discarded one empty), `saveDraft` (only given fields), `setStep`, `complete`, `discard` (drafts only), `doneOn`, `pastReviews`, `carryForward` (all tasks or none; closed and missing tasks are skipped and reported).

## Sync (recipe section 7)

1. Classes and flags: above, asserted in `schema_test` (v6 group) and `drift_store_p4_test`.
2. Schema: SyncColumns, CHECKs on every enumerated or ranged column, partial unique indexes, indexes on `deleted_at`/`hlc`, FK children `RESTRICT`.
3. Identity: deterministic ids; two simulated devices write the same id for the same key (store test and named scenarios).
4. Edges: declared and asserted both ways (`schema_test`).
5. Repositories: stamping, tombstone filters, no hard delete: per-repository tests.
6. Descriptor: `longTextColumns`, `immutableColumns`, `naturalKey` in the registry; `SyncSchemaAdapter` needed no change.
7. Migration: above.
8. Simulation: `DriftSimDevice` gained the life ops (`habit-*`, `routine-*`, `mood`, `sleep`, `grat`, `water`, `steps`, `goal-*`, `kr-*`, `ms-*`, `ritual*`, `review*`); `driftScenario` draws them from two more independent streams (`seed * 130003 + 57` and `seed * 130043 + 59`), so every older op of every seed is unchanged. 200 seeds x 3 devices and 12 seeds x 5 devices pass with all P4 tables enabled, with extra per-device checks (no live child under a deleted parent, no fact table in conflict, every reader copes with whatever the merge produced). Named scenarios (12), two oracle-can-fail tests (a completion and a mood changed on one device are seen as divergence), and a test that the random scripts reach all sixteen tables. Replay with `SIM_SEED=n`.
9. Class-specific: Class 1 (title edit vs quarter move, key result values, water vs steps), Class 2 (same day completed on three devices is one row; delete vs a late completion), Class 5 (two devices linking one target), Class 6 (mood note and ritual intention losers land in `sync_conflict`).
10. GC: `drift_store_p4_test` purges a habit and its completion child first, and a milestone tombstone that a task still names.
11. Files: none. 12. UI: none. 13. Phase exit needs the owner's devices: not run here.
14. Docs: this file and `packages/tf_data/README.md`.

## Deviations from the plan

See `docs/handoff/DECISIONS.md`, section "P4 data layer".

## Not done (out of scope or deferred)

The simulator's exact reference comparison (`checkZeroLoss`, `_exactTables` in `tf_sync`) covers only the base task tables; the P3 and P4 tables are covered by convergence (I1), the orphan check (I6), the per-device checks in `driftChecks` and the named scenarios. Extending the reference model to them means a change in `tf_sync`, not done here.

Importer mappers, reconciliation, old-app work; all screens and providers; tf_domain additions of the plan (`WeeklyReviewSummary`, `BurnoutIndicator`, `RoutineDay` as a domain type, `Quarter`, `MilestoneState`: the small pure parts live next to their repositories); `app_settings` (the wellness goals for water, steps and sleep are not stored anywhere yet); habit packs; challenge progress persistence beyond the user's own status.

## UI lane: habits and routine screens (2026-11-02)

Built in `apps/taskflow` (features `habits` and `routine`, repositories through `di/life_providers.dart`): P4-T04 Habits S-36 with habit form, skip, backfill; P4-T05 Habit detail S-37 and challenges S-38 (`/habits/:id`); P4-T07 Routine S-39 (`/routine`, in the Habits branch) and the Today mini widget. ARB prefixes `habits`, `habitd`, `chal`, `routine`.

Deviations from the plan, all deliberate:

- `tf_ui` has no habit tile, streak indicator, progress ring or year heatmap (C-29, C-31, C-56, C-57, C-61 are not in the package). The app draws its own small versions in `features/habits/habit_widgets.dart`, `year_heatmap.dart`, `rate_bars.dart`. Moving them into `tf_ui` is a later task.
- Habit packs (O-16) are five starter buttons on the empty state, named in the ARB, instead of a pack picker and a `tf_domain` const table.
- Shield confirm (O-14) is not built: shields apply automatically inside the streak calculation (`shieldsAvailable` on the habit, `shieldsUsed` shown on the detail screen). There is no "use a shield now" action because the repository has no shield-spending record.
- Habit export (S-90 hook) is not built; there is no unified export flow yet.
- The reminder time is stored on the habit only; nothing schedules a notification for it.
- Challenge status is derived (`ChallengeProgress`) and only "abandoned" is written, so completed and failed are never stored.
- Challenges have no live stream in `HabitRepository`; code that writes one invalidates the board and detail providers (`refreshHabitViews`). A challenge changed by sync does not refresh an open Habits screen until a habit, completion or skip changes.
- The heatmap grid is one labelled region for assistive technology; the "Choose a day" field beside it is the keyboard and screen-reader route to any day.
- On the Habits list only today's strip cell is a keyboard tab stop; other days are reached with the row menu "Log or skip a day".
- In widget tests, two repository writes in one `tester.runAsync` while a habit stream is mounted can hang; the tests do one write per `h.write`. Not seen outside tests.

## UI lane: wellness, goals, milestones (2026-11-02)

Built in `apps/taskflow` on top of the habits and routine lane: P4-T09 Wellness hub S-40, Mood S-41, Sleep S-42 (`/wellness`, `/wellness/mood`, `/wellness/sleep`); P4-T10 Gratitude S-43, Water and steps S-44, Weekly wellbeing report S-45 with the burnout card (`/wellness/{gratitude,water,report}`); P4-T12 Goals S-29 (`/goals`); P4-T13 Milestones S-28 (a `MilestonesSection` in the project detail and `/milestones`). All in the Habits and Projects shell branches, no new sidebar item (D-6). ARB prefixes `well`, `mood`, `sleep`, `grat`, `hydr`, `wbr`, `goals`, `miles`. Repositories reach widgets through `di/life_providers.dart`, which also holds `goalChangesProvider` and `milestoneChangesProvider` (drift `tableUpdates`, so a key result or a task changed by sync refreshes an open screen).

Deviations and decisions:

- Charts and rings: `tf_ui` has no chart (C-30). `features/wellness/wellness_widgets.dart` draws a line chart and a bar chart; the rings reuse `ProgressRing` from the habits feature; the milestone timeline strip is drawn in `milestone_widgets.dart`. Moving them into `tf_ui` is a later task. Every chart has one spoken summary and the same numbers as text.
- Wellness goals (water glasses, steps, sleep hours) have no home in the database (`app_settings` was not built, P4-D3). They are kept on the device in `device_preferences` and are not synced. The goals sheet says so.
- The weekly check-in banner of Goals keeps its last-done week in `device_preferences` too (a local reminder, as the plan said).
- Burnout indicator (`wellbeing_model.dart`): same four inputs and thresholds as the old `BurnoutIndicator.tsx` (golden numbers in the test). Differences: an input with no data is left out of the total instead of defaulted (the old app scored a missing mood as 3 and missing sleep as 7 hours), focus is "not tracked" when no session was logged in 14 days, and with fewer than two inputs it says it cannot tell. It is "as of today" whichever week the report shows, because overdue tasks have no history.
- Weekly report: nothing stored; a part with no logs says what is missing, and a previous week with no logs says "nothing logged last week" instead of comparing with zero. A day row with 0 water or 0 steps is not a day of water or steps.
- Mood and sleep correlation with task completion (S-41 "feeds S-58") is not built; S-58 does not exist yet. Export hooks of S-41 and S-45 are not built (no unified export flow).
- Goals: the row has no target date, so cards show no date line. A stepper (and a typed value sheet) replaces the slider. Goals have no link to a milestone.
- Milestones: "in progress" is user-set only through reopen (the repository's rule); the cross-project view groups missed, coming up and completed. Reorder is by menu (Move up and Move down), not drag.
- Sheets: tf_ui's bottom-sheet form gives its child unbounded height, so forms with a footer use the full-route form on a phone and the small sheets use a shrink-wrapped list.
- The command palette and Today have no entry for wellness, goals or milestones yet.
