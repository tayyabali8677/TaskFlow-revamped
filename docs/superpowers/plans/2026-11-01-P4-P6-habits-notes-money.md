# TaskFlow implementation plan: P4 Habits and reflection, P5 Notes and knowledge, P6 Money

Status: plan only, nothing built. Written 2026-11-01 against repo HEAD dae28be.
Citation style: `ROADMAP §2` = docs/ROADMAP.md section; `SI S-36` = docs/specs/01-SCREEN-INVENTORY.md screen; `SYNC §6.1` = docs/specs/04-SYNC-READINESS.md; `CI C-58` = 02-COMPONENT-INVENTORY; `OV O-13` / `OV §6.2` = 03-OVERLAYS-RESPONSIVE-PLATFORM; `DEC §1.2` = 00-STAGE-A-DECISIONS; `TOK §8` = docs/design/TOKENS.md; `IMG` = docs/design/screens|extras file.

---------------------------------------------------------------------
## 0. Ground rules that apply to every task (agents: read first)

### 0.1 Assumed delivered by P0-P3 (do not rebuild; if missing, stop and write a blocker note)
- `tf_ui`: all 73 components (CI C-01..C-73), TOK tokens, themes. Domain tiles exist: Habit tile C-56, Routine row C-57, Money amount C-58, Account tile C-59, Budget bar C-60, Streak indicator C-61, Charts C-30, Calendar grid/year heatmap C-31, Tree C-33, Markdown renderer C-35.
- `apps/taskflow`: shell, GoRouter, Riverpod DI, i18n (`context.l10n`, ARB, English only), task/project/tag/area features, command palette. Feature code lives at `apps/taskflow/lib/src/features/<area>/` (path used by the approved scaffold spec docs/superpowers/specs/2026-09-17-app-scaffold-design.md section 2; the brief's `lib/features` is shorthand for this).
- Sync engine plus an "extend sync to new tables" recipe (called "the sync recipe" below). Importer framework with per-table mappers, idempotent on old record ids, reconciliation report (ROADMAP §2 P0).
- Existing in the repo today: tf_domain `StreakCalculator`, `HabitSchedule`, `Ledger`, `LedgerEntry`, `Transfer`, `Money`, `Currency`, `LocalDate`, `Hlc`, deterministic ids; tf_data tables `Habits`, `HabitCompletions`, `HabitSkips`, `Accounts`, `FinanceCategories`, `Transactions`, `Transfers`, `Tags`, `Tasks`, `Projects`, the `TableRegistry` (name, SyncClass, dependency edges), `SyncContext.stamp()`, `TombstoneService`, repositories for areas/projects/tasks/subtasks/tags/task_tags as the pattern to copy (`packages/tf_data/lib/src/repository/area_repository.dart`).
- NOT existing: any repository for habits or finance; `Ledger` has no savings-contribution or debt-repayment record types; `Money` has no decimal-string or legacy-double constructor.

### 0.2 Non-negotiable conventions (from DEC §1.2, SYNC §5, §9, §11)
1. Widgets never touch Drift. UI -> Riverpod provider -> repository. custom_lint enforces; keep it green.
2. Every new synchronisable table: `with SyncColumns` (id uuid TEXT COLLATE BINARY, hlc, updated_at, last_device_id, deleted_at); registered in `table_registry.dart` with a SyncClass; every parent-child FK declared as a `DependencyEdge`; FK action `ON DELETE RESTRICT` (never CASCADE on a synchronisable table); indexes `deleted_at`, `hlc` auto-added by the registry loop. Repositories stamp via `SyncContext.stamp()`; no feature code sets sync columns. User-facing delete = soft delete through `TombstoneService` subtree walk. Reads filter `deleted_at IS NULL` in the repository.
3. Natural-key rows (habit completion/skip, routine log, mood, sleep, wellness day, budget, receipt file) use `uuidv5(namespace, key)` ids plus a partial UNIQUE index `WHERE deleted_at IS NULL`.
4. Derived values (streaks, balances, remaining, saved amount, spent, word count, progress %) are never columns (SYNC Class 3). Compute in tf_domain or a read-model.
5. Dates are `LocalDate`; money is `Money` minor units; no `double` anywhere in finance.
6. Migrations: each schema task bumps `schemaVersion` by exactly 1 on top of whatever is on main at merge time (never hard-code a number in a plan; P4, P5, P6 are reorderable per ROADMAP §2). Each bump ships: Drift schema dump, one step migration test (old dump -> new, data preserved), updated `schema_test.dart` assertions (sync class coverage, no CASCADE on synchronisable FKs, `COLLATE BINARY` on hlc). Schema tasks are serialised: only one open schema-bump branch at a time; rebase and re-number on merge.
7. Every screen ships the canonical states (OV §4): loading skeleton with real dimensions, empty with explanation + action, error with retry, and the screen-specific error case quoted in each task below. Strings via ARB. Layout per OV §6.2 breakpoints (compact/medium/expanded/large); no page-level horizontal scroll; touch targets per TOK §14.
8. Reference images set composition only. Apply README "Do not copy from the images": no sparkle icons, no motivational quotes/taglines, no uppercase tracked eyebrow labels (e.g. "FINANCE", "PERSONAL GROWTH" above titles), no rows of identical icon-in-circle stat cards, Tinos only for page titles (card titles Inter), no red count badges. Images also contain data the spec does not (see section 4 D-15..D-19); the SI spec wins.
9. Importer mappers: read the old app shapes from the read-only old repo (`tayyabali8677/TaskFlow`, `src/types.ts`, `lib/db/*`; DEC §1.1 forbids writes). Agents attach it with `add_repo` for reading only. Real owner export is not available to agents: tests run on synthetic fixtures generated from those types, committed under the importer's `test/fixtures/<area>/`.
10. Each task ends with: `dart analyze`/`flutter analyze --fatal-infos` clean, tests green, `git` commit on a feature branch, and an append to the handoff note (ROADMAP §5): done / next / half-finished.

### 0.3 Task template (fields used below)
`Screens/IMG` . `Files` . `Schema` . `Repos` . `Importer` . `Sync` . `States` . `Tests` . `Deps` . `Size` (S = under half a session, M = most of one, L = exactly one full session; anything bigger was split).

### 0.4 What "headless" means here
Verifiable by an agent with no device and no owner: `dart test` in tf_domain and tf_data (in-memory NativeDatabase, real SQLite), importer fixture tests, `flutter test` widget tests with fake repositories and `ProviderScope` overrides at all four breakpoints and both themes, migration tests, two-simulated-device sync tests, l10n key-coverage test, analyzer and custom_lint.
NOT headless (needs owner or hardware): Android IME/selection handles, camera capture, Windows file-picker dialog, notification delivery, real-export reconciliation, "unopened for 14 days" exit criteria, visual approval of golden baselines.

### 0.5 Two-session-safe workflow
Branch per task `p4-t07-routine-ui`. Land schema tasks first within an area, then repos, then UI lanes in parallel. Conflicts concentrate in `database.dart`, `table_registry.dart`, `tables.dart`, app router and ARB files: keep each area's tables in its own file (`tables_habits.dart`, `tables_notes.dart`, `tables_finance.dart`, parts of the same library) and each area's ARB in `app_en.arb` sections with an `area_` key prefix to make merges trivial.

---------------------------------------------------------------------
## 1. P4 Habits and reflection

### 1.1 Goal
Habits, routine, daily ritual, wellness trackers, weekly review, goals and milestones fully usable on Windows and Android, old data imported with matching counts and recomputed streaks, tables synced (ROADMAP §2 P4; SI S-05, S-28, S-29, S-31, S-36..S-45).

### 1.2 Exit criteria
Product (owner, real use): this area of the web app unopened for 14 days; tables sync (ROADMAP §2).
Engineering gate (agent-verifiable, merges P4 to "ready for owner use"):
1. All screens below reachable by route on both shells; Android More sheet and desktop sidebar entries wired (DEC §2.2).
2. Importer imports habits, completions, skips, challenges, routine items+logs, mood, sleep, gratitude, water/steps, goals, key results, milestones, rituals, weekly reviews; re-import creates 0 duplicates; reconciliation report lists per-table counts equal to fixture counts.
3. Streak parity: for every imported habit the recomputed `StreakCalculator` current/longest is reported next to the old stored values; differences are listed, never auto-hidden (old app stored them, SYNC Class 3).
4. All P4 tables registered with a SyncClass; sync-coverage, tombstone-filter, no-CASCADE and deterministic-id tests pass; two-simulated-device test converges for every P4 table.
5. Per-screen widget tests incl. the failure cases: failed check-off reverts visibly (SI S-36), sleep crossing midnight (S-42), one mood per day edits not adds (S-41).

### 1.3 Verifiable headlessly vs not
Headless: everything in 1.2 items 2-5, domain statistics, ritual draft persistence, week-boundary logic.
Needs owner: look-and-feel approval, reminder time delivery (P3 notifications), real export counts.

### 1.4 Task DAG
T01 -> T02, T03 (parallel) -> T04, T05; T06 -> T07; T08 -> T09, T10; T11 -> T12, T13; T14 -> T15, T16; T17 after all data tasks; T18 last.
Parallel lanes after their schema task lands: habits (T01-T05), routine (T06-T07), wellness (T08-T10), goals (T11-T13), reflection (T14-T16). Schema tasks T01, T06, T08, T11, T14 serialise (rule 0.2.6).

### 1.5 Tasks

**P4-T01 Habit schema extension, HabitRepository** (M)
- Screens/IMG: none (data). Feeds S-36 `IMG screens/S-36-habits.png`.
- Schema: `habits` add `description TEXT NULL`, `reminder_time TEXT NULL` (HH:mm local), `position INT DEFAULT 0`, `stack_after_habit_id TEXT NULL REFERENCES habits(id) ON DELETE RESTRICT` (habit stacking, SI S-36 secondary; cycle guard in tf_domain). New `habit_challenges` (Class 1: habit_id RESTRICT, title, target_days INT, start_date, end_date, status `active|completed|failed|abandoned`; days completed and remaining are derived). Existing `habit_completions`/`habit_skips` stay (already deterministic-id, unique). No `category` column (D-10).
- Repos: `HabitRepository` in tf_data: create/update/archive/unarchive/reorder/softDelete (subtree tombstones completions, skips, challenges, per SYNC §5.3), `complete(habitId, date)` and `uncomplete` (uncomplete = tombstone of the deterministic row; re-complete un-tombstones it with a new hlc, so a re-toggle never collides with the unique index), `skip(habitId, date, reason)`/`unskip`, `listWithToday(today)`, `completionsBetween`, `skipsBetween`. Returns plain rows; the streak is computed by callers with `StreakCalculator` (no stored streak).
- Sync: register `habit_challenges` Class 1 and edges `habits->habit_challenges`; habits/completions/skips already registered; apply sync recipe checks but enabling replication is T17.
- States: n/a. Tests (tf_data, real SQLite): complete twice same day = 1 row; complete/uncomplete/complete = 1 live row, 3 hlc advances; delete habit tombstones whole subtree atomically (failure injection leaves 0 tombstoned); archived habits excluded from today list but kept; stack cycle rejected; migration step test.
- Deps: P2 sync recipe. Blocks T02..T05.

**P4-T02 Habits importer mapper + reconciliation** (S)
- Importer: map old `Habit` (+ completion date arrays, skip records, challenges, `streakShields`) to the tables above; ids by `uuidv5(old id)` or the framework's id map; completions use `uuidv5(habit|date)`; weekly frequency + target days -> `schedule_days` digits; ignore old stored `streak`/`longestStreak` but carry them to the report. Report: counts per table, per-habit recomputed vs old streak with delta list.
- Tests: fixture with duplicate completion dates (old app had no unique constraint) collapses to 1 and is counted as "deduplicated N" in the report; idempotent re-run; orphan completion (habit missing) reported not crashed.
- Deps: T01, importer framework. Files: importer package `mappers/habit_mapper.dart`, `test/fixtures/habits/`.

**P4-T03 Habit statistics (tf_domain)** (S)
- Files: `packages/tf_domain/lib/src/habits/habit_stats.dart` (+export). Pure functions over `HabitSchedule`, completions, skips: completion rate by week and month, best weekday, total completions, year heatmap cell model (`done|skipped|missed|notScheduled|future` per `LocalDate`), week strip for N days, `ChallengeProgress` (completed/remaining/status including "failed" when a scheduled day is missed inside the window), stack cycle detection, `isAtRisk(now, reminderTime)`.
- Tests: >= 90% coverage floor (DEC §1.2); boundary tests for week start (ISO Monday), month ends, leap day, schedule with weekdays only, habit started mid-week, skip not penalised.
- Deps: none. Blocks T04, T05.

**P4-T04 Habits screen S-36, habit form, skip, backfill** (L)
- Screens/IMG: S-36 `IMG screens/S-36-habits.png` (desktop table: habit, frequency, current/best streak, weekly progress, Mon-Sun cells; insights and trend panels). Overlays O-13 habit form, O-56 skip reason, O-14 shield confirm, O-16 pack picker (`SI S-36 Overlays used`), O-66 habit menu, date picker for backfill. Components C-56, C-61, C-30, C-49.
- Files: `features/habits/{habits_screen,habit_form,habit_row,week_strip,habit_pack_picker,skip_dialog}.dart`, `habits_providers.dart` (AsyncNotifier, optimistic toggle with revert), habit packs as const data in tf_domain `habit_packs.dart` (port from old `HabitPacks.tsx`), ARB `habits_*`.
- Behaviour: toggle today, uncheck, check past date (backfill), skip with reason, archive/unarchive, reorder, stack (habit B after A), reminder time field saved (scheduling delegated to the P3 reminder service; if absent, store only and note in handoff). Screen-level stats: today completion, active streaks, archived count. Responsive: strip 30/14/7 days per OV §6.2 "Habit week strip"; Android row layout with swipe skip/shield (SI S-36 Android).
- States: empty = explanation with pack suggestions (not a bare create button); loading skeleton; error: a failed check-off must not render as checked and must show a toast + revert; pending-write state per C-56.
- Tests: widget tests at 4 breakpoints x 2 themes; failing-repository fake proves revert; golden baseline written but marked "pending owner approval" (README chain of authority).
- Deps: T01, T03. Size L.

**P4-T05 Habit detail S-37 + challenges S-38** (M)
- Screens/IMG: S-37 (no dedicated image; derive from S-36 `IMG screens/S-37-habit-detail.png` exists, use it), challenges section no image (use S-37 + C-29 progress ring). Overlays: O-15 challenge form, confirm delete, date detail.
- Files: `features/habits/{habit_detail_screen,year_heatmap,challenge_panel,challenge_form}.dart`; `ChallengeRepository` methods added to `HabitRepository` or sibling file.
- Behaviour: year heatmap (C-31) with backfill/remove on any past date, rate by week/month charts, best weekday, skip history with reasons, challenge history, shields used (from `StreakResult.shieldsUsed`), export this habit's history via the unified export hook (S-90 flow if present; otherwise a CSV share action behind a TODO marker noted in handoff).
- States: new habit = empty calendar with explanation; per-chart error isolation; Android calendar scrolls horizontally in its own region.
- Tests: heatmap model vs stats test; backfill updates streak; challenge fails when a day is missed.
- Deps: T01, T03, T04 (shared widgets).

**P4-T06 Routine schema, repo, domain, importer** (M)
- Schema: `routine_items` (Class 1: name, icon, colour, kind `check|counter`, target INT, position, archived); `routine_logs` (natural key (item_id, date), deterministic id `uuidv5(item|date)`, `value INT`, partial unique index; class decision D-7: registered `fieldLevelLww` with the deviation documented in the registry, because a counter must be editable). Edge `routine_items->routine_logs`.
- Repos: `RoutineRepository`: items CRUD/reorder/archive, `setValue(item, date, value)` upsert, `increment/decrement` (clamped at 0), `logsBetween`. Domain: `RoutineDay` (complete when value >= target; counter over-target state; day completion %).
- Importer: items, logs; type mapping; report counts and today's old completion % for spot check.
- Tests: upsert same item/day = 1 row; decrement below 0 clamps; completion maths; re-import idempotent; migration step test.
- Deps: P2 recipe. Size M.

**P4-T07 Routine screen S-39 + Today mini widget** (M)
- Screens/IMG: S-39 `IMG extras/EX-05-daily-routine.png` (list with check/counter, streak, 7-day dots, add-item modal). Overlays: item form, date picker, confirm archive. Components C-57, C-29.
- Files: `features/routine/{routine_screen,routine_item_form,routine_history_grid}.dart`, `routine_providers.dart`; widget `RoutineMiniWidget` exported for Today (S-01) via a provider only (no import of today internals).
- Behaviour: check, +/-, edit today's value, navigate to a past date and edit; history columns 14/7/1 (OV §6.2 "Routine history": compact today only, medium 7, expanded 14, large 30). Android: today-focused list with large steppers.
- States: empty explains difference from habits (SI S-39); failed increment reverts visibly.
- Tests: widget tests incl. revert, breakpoint column counts.
- Deps: T06.

**P4-T08 Wellness schema, repos, domain, importer** (M)
- Schema: `mood_logs` (date unique, deterministic id `uuidv5(mood|date)`, `level INT 1..5` CHECK, `note`), `sleep_logs` (date unique deterministic, `bedtime`/`wake_time` stored as local-time text `HH:mm`, `quality INT 1..5 NULL`, notes), `gratitude_entries` (date, `position INT`, `text`; Class 6 longText), `wellness_days` (date unique deterministic; `water_count INT`, `steps INT`). Wellness goals (water, steps, sleep hours) live in the app settings singleton (Class 4); if no settings table exists on main, add `app_settings` key/value (singleton class) in this task and register it (D-20). mood/sleep/wellness_days registered `fieldLevelLww` (editable, natural-key, as SYNC §7 lists them under deterministic ids), gratitude `longText`.
- Domain: `SleepDuration.compute(bedtime, wake)` where wake <= bedtime means crossing midnight (SI S-42 "real correctness case"); sleep consistency (stddev of bedtime); mood average; `WeeklyWellbeing` aggregate; `BurnoutIndicator` (port formula from old `BurnoutIndicator.tsx`: workload vs rest; unit-tested with golden numbers copied from old code).
- Repos: Mood/Sleep/Gratitude/WellnessDay repositories (upsert-by-date, history ranges). Logging again edits (SI S-41).
- Importer: all four; old multi-day water arrays -> one row per day.
- Tests: cross-midnight, same-time (24h or 0? decide with old behaviour, document), DST irrelevant (local text), one row per date, migration step test.
- Deps: P2 recipe. Size M.

**P4-T09 Wellness hub S-40 + Mood S-41 + Sleep S-42** (L)
- Screens/IMG: S-40 `IMG screens/S-40-wellness-hub.png`; S-41, S-42 no dedicated image (compose from S-40 cards + C-30 charts + C-20 rating + C-16 time field). Overlays: logging sheets, time pickers, date picker, note sheet.
- Files: `features/wellness/{wellness_hub_screen,mood_screen,sleep_screen,log_sheets}.dart`, providers.
- Behaviour: log each metric from the hub without drilling in; mood 5-level selector, 30-day chart, note, past dates; sleep inputs with live computed duration, quality, goal, 30-day chart.
- States: per-card isolation (error in sleep does not blank mood); empty per card shows its log prompt; Android large selectors.
- Tests: widget tests, cross-midnight display, "editing not adding" mood.
- Deps: T08. 

**P4-T10 Gratitude S-43, Water/Steps S-44, Weekly wellbeing report S-45** (M)
- Screens/IMG: no dedicated images (use S-40 + C-29 rings). Files: `features/wellness/{gratitude_screen,water_steps_screen,wellbeing_report_screen}.dart`.
- Behaviour: three gratitude inputs per day, date navigator, search, random past entry; water increment, manual steps (no health platform, SI S-44 note), goals sheet; report with week picker, comparison to previous week, burnout indicator; "insufficient data" states say what is missing rather than a zero (SI S-45).
- Tests: widget + domain aggregate.
- Deps: T08, T09 (shared sheets).

**P4-T11 Goals, key results, milestones: schema, repos, domain, importer** (M)
- Schema: `goals` (Class 1: title, description, quarter `YYYY-Qn` text CHECK, icon, colour, status `active|achieved|abandoned`, position), `key_results` (goal_id RESTRICT, title, `current_value REAL`, `target_value REAL`, unit, position; REAL is acceptable, not money), `goal_links` (Class 5 set: goal_id, target_type `task|habit|project`, target_id, own id/hlc/deleted_at; partial unique (goal_id, target_type, target_id)), `milestones` (Class 1: project_id RESTRICT, name, description, due_date, status `upcoming|in_progress|completed|missed` user-set only for completed; "missed" and days remaining derived), `tasks.milestone_id TEXT NULL REFERENCES milestones(id) ON DELETE RESTRICT` (Class 1 field on tasks; this alters P1's table, keep migration additive). Edges: goals->key_results, goals->goal_links, projects->milestones, milestones->tasks (restrict, no tombstone cascade: deleting a milestone nulls task.milestone_id in the same transaction, documented).
- Domain: `GoalProgress` (mean of KR progress clamped 0..1; KR with target 0 guarded), `MilestoneState.derive(due, completed, today)`, quarter helpers (`Quarter.of(LocalDate)`, next quarter for "duplicate into next quarter").
- Repos: `GoalRepository` (+ key results, links, duplicate-to-next-quarter as one transaction), `MilestoneRepository` (reorder, link/unlink tasks, completeness from linked task progress).
- Importer: goals, KRs, milestones, linked tasks (re-point via importer id map); report counts.
- Tests: progress maths (empty KR list -> 0 and "no key results" flag, not 100), duplicate transaction atomic, cascade tombstoning of KRs, migration step test.
- Deps: P2 recipe, P1 tasks/projects. Size M.

**P4-T12 Goals screen S-29** (M)
- Screens/IMG: S-29 `IMG screens/S-29-goals.png`. Overlays: O-09 goal form, O-10 key result form, task linker (reuse P1 task picker). Components C-26, C-29.
- Files: `features/goals/{goals_screen,goal_card,goal_detail_panel,goal_form,key_result_form}.dart`.
- Behaviour: quarter selector, card grid/list, KRs inline stepper/slider on desktop and sheet on Android, link tasks/habits/projects, mark achieved/abandoned, duplicate to next quarter, weekly check-in prompt (local banner only). Linked-count chips use plain text per README (no tinted-circle icon rows). Goals navigation placement per D-6.
- States: empty explains OKRs and says if previous quarters have goals (SI S-29).
- Deps: T11.

**P4-T13 Milestones S-28** (S)
- Screens/IMG: no dedicated image; reuse milestone timeline from `IMG screens/S-29-goals.png` (timeline strip, upcoming/completed/at risk lists). Overlay O-11. Files: `features/milestones/{milestones_section,milestones_overview_screen,milestone_form}.dart`; section embeds into P1 project detail through a public widget, plus cross-project overview route.
- States: empty "No milestones in this project"; derived "missed" display; compact vertical list.
- Deps: T11, P1 project detail.

**P4-T14 Ritual and weekly review: schema, repos, domain** (M)
- Decision D-9: S-05 Weekly ritual and S-31 Weekly review are ONE flow persisted once.
- Schema: `ritual_logs` (Class 6 longText; deterministic id `uuidv5(kind|date)`, kind `morning|evening`, date, `intention`, `reflection`, `wins`, `task_ids_json` snapshot of Top 3 / unfinished, `step INT` draft cursor, `completed_at INT NULL`); `weekly_reviews` (deterministic id `uuidv5(week_start)`, `week_start` Monday, `reflection` longText, `next_priorities_json`, `carried_over_json`, `goals_snapshot_json`, `step INT`, `completed_at`). Snapshots in JSON on purpose: a review is a historical document and must not change when tasks later change.
- Domain: `WeekRange` (ISO Monday start), `WeeklyReviewSummary.build(...)` aggregating completed/incomplete tasks, habit completion rate (via T03), focus minutes (from P3 focus sessions; absent -> null shown as "not tracked"), mood average (T08), goals progress (T11), notes written (P5 may be absent -> null), delta vs previous week.
- Repos: `RitualRepository` (start/resume draft, setStep, complete, discard), `WeeklyReviewRepository` (same, plus `carryForward(taskIds, toDate)` using TaskRepository in one transaction), `pastReviews()`.
- Tests: abandon mid-ritual preserves draft and resume lands on the saved step; discard removes; complete sets done-today indicator; week-with-no-activity still builds structure (SI S-31).
- Deps: T03, T08, T11, P1 tasks. Size M.

**P4-T15 Daily ritual wizard S-05** (L)
- Screens/IMG: S-05 `IMG extras/EX-06-daily-ritual.png`. Overlays: task picker, confirm-abandon. Components C-41 step indicator/tabs, C-29.
- Files: `features/ritual/{ritual_hub_screen,morning_flow,evening_flow,weekly_flow,step_scaffold}.dart`.
- Behaviour: selector with done-today indicators; Morning 4 steps, Evening 4, Weekly 5 (SI S-05); weekly steps embed S-31 sections (T16 widgets); back/forward/skip; keyboard nav on desktop, swipe + pinned progress on Android; first-run explainer once (stored in device preferences); a step whose data cannot load degrades to manual input (SI S-05 Error).
- Tests: widget test per flow end-to-end with fakes; abandon/resume; step data failure fallback.
- Deps: T14, T16 widgets.

**P4-T16 Weekly review S-31** (M)
- Screens/IMG: S-31 `IMG screens/S-31-weekly-review.png`. Overlays: task picker, date picker. 
- Files: `features/review/{weekly_review_screen,review_sections,past_reviews_panel}.dart` (sections are public widgets reused by T15).
- Behaviour: section-isolated summary, carryover candidates, reflection field prominent, save, change week, past reviews, export via unified export. Empty week still renders structure.
- Deps: T14.

**P4-T17 Sync registration for all P4 tables** (M)
- Per the sync recipe: registry entries and classes (habit_challenges, routine_items, routine_logs, mood_logs, sleep_logs, gratitude_entries, wellness_days, goals, key_results, goal_links, milestones, ritual_logs, weekly_reviews, app_settings if added), dependency edges, sync-surface exclusion of derived data, column allow-lists for field-level merge, schema-version refusal bump.
- Tests: sync-class coverage; two simulated devices log the same habit/day, mood/day, water/day offline then merge: 1 row each, no duplicate; concurrent edit of different goal fields both survive; concurrent ritual text edits keep loser in a recoverable place (class 6 policy; for rituals there is no `note_versions`, so conflict-loser text is appended to `ritual_logs` as a `*_conflict_json` field; D-14); tombstone resurrection test for deleted habit with completions.
- Deps: all P4 data tasks. 

**P4-T18 P4 phase gate** (S)
- Run reconciliation on fixture export, produce the handoff note, route/nav audit, l10n key audit, accessibility pass of touch targets on the new screens, list of golden baselines awaiting approval. Writes the "owner checklist" (what to eyeball, how to run importer against the real export).
- Deps: all.

---------------------------------------------------------------------
## 2. P5 Notes and knowledge

### 2.1 Goal
Notes with folders, tags, task links, search, block-level rich editor that never loses text, version history, reading list, templates. Whiteboard (S-55) and Knowledge graph (S-56) are P7 (ROADMAP §2 P7 "three canvases"); the link index built here feeds S-56 later (SI S-51..S-54, S-57, S-16, S-34).

### 2.2 Exit criteria
Product: area unopened 14 days; tables sync.
Engineering gate:
1. Editor passes the autosave failure contract (SI S-52 Error): failed save visible, content retained in memory, retry works, close-with-dirty prompts (O-04); no scenario in tests loses typed text.
2. Importer converts old note bodies (blocks/markdown) to the chosen canonical format losslessly for headings, lists, checklists, quotes, code, dividers (fixture round-trip test); folders, versions, reading items, templates imported; counts match; idempotent.
3. Version restore creates a pre-restore version (reversible, SI S-54); folder delete moves notes to root, never deletes; folder cycle impossible.
4. Search returns notes by title/body, <200 ms on a 5k-note fixture DB (in-memory benchmark test with generous CI bound).
5. Notes tables registered; class-6 conflict test: two devices edit the same note body, LWW winner kept, loser written to `note_versions` with reason `conflict_loser`.
6. Template apply is one transaction (fails whole: SI S-16).

### 2.3 Headless vs not
Headless: domain (word count, excerpt, link extraction, save state machine, folder tree), repositories, FTS, importer conversion, widget tests with the editor in a test harness, sync tests.
Needs hardware/owner: Android IME and selection handles in the editor (SI S-52 Android warns "needs the most attention"), Windows keyboard-shortcut feel, three-pane look, real-note import fidelity.

### 2.4 DAG
T01 (spike) and T02 (schema) in parallel -> T03 -> T04..; T05 needs T02+T03; T06 needs T01+T03+T05; T07 after T06; T08 -> T09; T10 -> T11; T12 after T02; T13 after all data; T14 last.

### 2.5 Tasks

**P5-T01 Rich text editor spike and decision record** (M)
- Output: `docs/superpowers/specs/2026-11-xx-notes-editor-decision.md` (the decision record, not a report) plus a throwaway-free reference widget `features/notes/editor/note_editor_view.dart` behind an interface `NoteEditorController` (get/set document, plain text, selection, toolbar commands) so a package swap touches one folder.
- Candidates and checklist in D-1. Spike deliverables: headings, ordered/unordered lists, checklist, quote, code block, divider, link, inline bold/italic; undo/redo; desktop shortcuts; widget-test driving (`tester.enterText`, programmatic commands); serialise -> deserialise round trip; bundle/licence check (record the licence text found in pubspec cache). Default pick flutter_quill unless it fails the checklist; fallback super_editor.
- Tests: round-trip fixture test for every block type; license note.
- Deps: none. Blocks T06.

**P5-T02 Notes schema, repositories, FTS** (L)
- Schema (Class noted):
  - `note_folders` (Class 1: parent_id self-FK RESTRICT nullable, name, icon, colour, position). Collapse state is per-device UI preference, not a column.
  - `notes` (Class 1 metadata + Class 6 body): folder_id RESTRICT nullable, title, icon, colour, `pinned BOOL`, `body TEXT`, `body_format TEXT` (`delta_v1` default, D-2), `created_at INT`. No `word_count`, `excerpt`, backlink count columns (Class 3).
  - `note_tags` (Class 5: note_id, tag_id -> existing `tags`, partial unique pair).
  - `note_task_links` (Class 5: note_id, task_id).
  - `note_versions` (Class 2 append-only: note_id, title, body, body_format, `saved_at`, `reason` `autosave|manual|pre_restore|conflict_loser`, `last_device_id` already present; user "delete a version" = tombstone).
  - `note_link_index` (SyncClass.localOnly, rebuilt from bodies by the repository on save; columns source_note_id, target_kind `note|task`, target_id; local-only so CASCADE is allowed per SYNC §5.3.2; never synced).
  - `notes_fts` FTS5 virtual table, localOnly, kept in sync by the repository inside the save transaction (not triggers on synced columns). Test asserts FTS5 is compiled into the sqlite3 build on Windows and Android targets (`sqlite3_flutter_libs`); if not, fall back to `LIKE` search with an index and record in handoff.
- Repos: `NoteFolderRepository` (CRUD, move, reorder, `wouldCycle`, soft delete moves child notes to root and child folders to the deleted folder's parent in one transaction, then tombstones the folder only), `NoteRepository` (create, `saveBody` with version policy, setMeta, pin, move, duplicate, softDelete with subtree = versions/links tombstoned, list with filters folder/tag/pinned and sorts updated/created/title), `NoteVersionRepository` (list, get, restore = write pre_restore version then write body, delete), `NoteLinkRepository` (task links, backlinks via index).
- Registry edges: note_folders->note_folders (restrict, self), note_folders->notes, notes->note_versions, notes->note_tags, notes->note_task_links, tags->note_tags, tasks->note_task_links.
- Tests: real SQLite; folder delete behaviour; cycle prevention; restore produces pre_restore then new body; soft-deleted note disappears from list, FTS and backlinks; no `DELETE` on synchronisable tables outside GC; migration step test.
- Deps: P2 recipe. Size L (split rule: if FTS runs long, move `notes_fts` + search to T12).

**P5-T03 Notes domain logic (tf_domain)** (M)
- Files: `packages/tf_domain/lib/src/notes/{note_document,delta_text,word_count,excerpt,link_extractor,folder_tree,version_policy,note_save_machine}.dart`.
- Content: pure-Dart reader for the canonical body format (Delta JSON ops are plain JSON; no Flutter import) producing plain text, word count, excerpt, headings, checklist state, link targets (`taskflow://note/<id>`, `taskflow://task/<id>`); `FolderTree` (build from flat rows, depth, cycle check, move validity); `VersionPolicy` (snapshot when body changed AND (last version older than 5 min OR >= 400 chars changed OR manual OR pre_restore); cap 100 per note, thinning keeps one per day beyond 30 days, thinning implemented as tombstones by a maintenance job, not on user path); `NoteSaveMachine` (idle -> dirty -> saving -> saved | failed(retryable), content kept in memory, `retry()`, `flush()` on close; pure, injected clock and save function).
- Tests: >= 90% coverage; save machine failure and retry sequences; version policy table tests; link extraction fixtures; word count with CJK and RTL text (five-language product, DEC §2.1).
- Deps: none (T01 decision affects only the format name). Blocks T04, T06.

**P5-T04 Notes importer mappers** (M)
- Importer: `NoteFolderMapper`, `NoteMapper` (old `Note` fields incl. icon, colour, pinned, tags, folder, linked tasks), `NoteVersionMapper`, converters old-format -> canonical body (`legacy_blocks_to_delta`, `markdown_to_delta`; pure Dart in tf_domain `notes/legacy_import.dart`, tested), unresolved links reported not dropped. Old `title`-only/empty notes preserved. Report: counts of notes, folders, versions, tags, links; list of notes whose conversion needed a fallback (plain paragraph) with ids.
- Tests: round-trip fixture per block type; idempotent re-run; note with deleted folder goes to root and is reported.
- Deps: T02, T03.

**P5-T05 Notes screen S-51 and folders S-53** (L)
- Screens/IMG: S-51 `IMG screens/S-51-notes.png` (folder tree + list + editor three panes on desktop; the image's "Shared with me", "Share" and "Trash" entries are NOT in the spec: omit, D-18). S-53 no dedicated image (tree from S-51 left column, C-33 Tree). Overlays: O-27 new note, O-28 folder form, O-51 folder tree (panel/drawer), move picker, tag picker, O-64 note menu, confirm delete. Components C-33, C-25, C-12.
- Files: `features/notes/{notes_screen,notes_list,folder_tree_panel,folder_form,notes_providers}.dart`.
- Behaviour: pane count follows OV §6.2 list+detail+inspector (large 3, expanded 2, compact 1 with drawer), grid/list toggle, sort, tag filter, search field (T12), pin, duplicate, move via drag on desktop and picker on Android, delete folder states what happens to notes (moved to root), drag nesting with cycle prevention.
- States: no notes vs empty folder are different (SI S-51); skeleton rows.
- Tests: widget tests at 4 breakpoints; cycle-drop rejected; empty-folder vs no-notes.
- Deps: T02, T03.

**P5-T06 Note editor S-52** (L)
- Screens/IMG: S-52 `IMG screens/S-52-note-editor.png` (toolbar, tag row, "last saved", version-history link, related panel). Overlays: formatting bubble menu, link picker, O-52 version history panel, O-04 unsaved changes, icon picker, confirm delete.
- Files: `features/notes/editor/{note_editor_screen,editor_toolbar,save_status_chip,note_link_picker,related_panel,note_editor_providers}.dart`, deep link route `/notes/:id`.
- Behaviour: title + body, autosave via `NoteSaveMachine` (debounce 800 ms, flush on blur/close/route pop), visible save state chip ("Saving", "Saved 10:24", "Not saved - retry"), tags, icon/colour, insert task link, insert note link, insert embed (D-1b: link cards only in P5), word count and timestamps from domain, backlinks and linked tasks in a related panel, export (Markdown via converter, delegating to unified export), duplicate, pin, delete.
- Desktop: toolbar + shortcuts (Ctrl+B/I/K, Ctrl+Z); Android: toolbar docked above keyboard via `MediaQuery.viewInsets`.
- States: loading skeleton without content flash (render nothing editable until body loaded); failed save (fake repo throws) keeps text, shows retry; empty note focused title + placeholder.
- Tests: widget tests for all above incl. repository throwing on N-th save and then recovering; typed text never absent from controller; golden pending.
- Deps: T01, T03, T05 (list/route), T02. Hardware verification flagged for owner.

**P5-T07 Version history S-54** (M)
- Screens/IMG: S-54 `IMG screens/S-54-note-version-history.png`. Overlay confirm restore. Files: `features/notes/versions/{version_history_panel,version_preview,version_diff}.dart`; diff computed on plain text lines in tf_domain `notes/text_diff.dart` (Myers diff, pure).
- Behaviour: list with timestamps, preview, side-by-side current vs selected (desktop) / list then full-screen preview (Android), restore with confirm (creates pre_restore version), delete a version, compare two versions, conflict-loser versions labelled.
- States: no versions yet; error standard.
- Tests: diff unit tests; restore integration test via fakes; reversible restore (restore twice returns original).
- Deps: T02, T03, T06.

**P5-T08 Reading list data layer** (M)
- Schema: `reading_items` (Class 1: title, url nullable, notes, status `to_read|reading|read|abandoned`, priority, `est_minutes INT NULL`, `rating INT NULL`, `added_at`, `converted_task_id TEXT NULL REFERENCES tasks(id) ON DELETE RESTRICT`), `reading_item_tags` (Class 5; reuses `tags`). Invalid URL accepted and flagged: store raw string; `UrlCheck.validity` derived in tf_domain (SI S-57 Error).
- Repos: `ReadingRepository` (CRUD, status change sets/clears finished date through `status_changed_at` field, convert-to-task in one transaction using `TaskRepository`, queue totals). Importer: items with tags and status mapping.
- Tests: convert-to-task atomic and idempotent (second convert returns existing task link); counts per status; migration step test; sync edges.
- Deps: P2 recipe, T02 not required. Can run parallel to T02..T07 only if schema merges serialised (rule 0.2.6).

**P5-T09 Reading list S-57** (M)
- Screens/IMG: S-57 `IMG extras/EX-07-reading-list.png`. Overlays: O-29 reading item form, status menu, confirm delete. Files: `features/reading/{reading_screen,reading_item_form,reading_providers}.dart`.
- Behaviour: counts per status, total estimated queue time, filter status/priority/tag, sort, mark read with rating, open URL (via `url_launcher`; allowed on both targets), convert to task, desktop board-or-list grouped by status with inline detail, Android swipe status.
- States per SI S-57. Tests: widget at breakpoints; invalid URL flagged not rejected.
- Deps: T08.

**P5-T10 Templates data layer and built-ins** (M)
- Decision D-4b: P5 "templates" = S-16 Task templates and S-34 Project templates (no note-template screen exists in the spec).
- Schema: `templates` (Class 1: kind `task|project`, name, emoji, description, category, default_priority, estimated_days), `template_items` (Class 1: template_id RESTRICT, item_kind `task|milestone`, title, day_offset INT, priority, estimate_minutes, position). Built-ins are Dart constants in tf_domain `templates/builtin_templates.dart` ported from old `lib/templates/defaults.ts` and are never rows (distinguished in UI by `isBuiltIn`).
- Domain: `TemplatePlan.resolve(template, startDate, projectId)` -> list of tasks/milestones with concrete dates (day offsets via `LocalDate.addDays`).
- Repos: `TemplateRepository` (CRUD, duplicate, create-from-project, create-from-tasks) and `TemplateApplier.apply(...)` which writes all tasks (+ milestones for project kind, creating the project first) through existing repositories in ONE `transaction()`, returns created ids or throws with nothing written.
- Importer: custom templates from old `custom.ts` storage.
- Tests: failure on the 3rd task rolls back all (inject failing TaskRepository), day offsets with month ends, built-in immutability.
- Deps: P1 task repo, P4-T11 for milestones (if P4 later, the milestone part is behind a feature flag and a follow-up).

**P5-T11 Templates UI S-16 and S-34** (M)
- Screens/IMG: S-16 `IMG extras/EX-02-task-templates.png` (built-in list with expandable tasks, custom list, create-template modal with per-task day offset/priority/estimate). S-34 no dedicated image (reuse S-16 composition). Overlays: apply dialog (start date, project; S-34 asks name, start date, area), template editor, confirm delete, preview sheet.
- Files: `features/templates/{templates_screen,template_card,template_editor,apply_dialog,project_templates_sheet}.dart`.
- States: built-ins always present so "empty" only for custom; apply shows whole-or-nothing result (toast "5 tasks created" or "Nothing was created: reason"); skeletons.
- Tests: widget + fake applier failure path.
- Deps: T10.

**P5-T12 Search and links** (M)
- Files: `NoteSearchRepository` (FTS query with prefix, snippet, rank; falls back per T02 note), provider `noteSearchProvider`, registration of notes as a result source in the command palette/global search (S-83, P1) via the palette's source interface; `[[` picker in editor; "linked task count" and backlinks surfaced.
- Tests: ranking order fixture, tombstoned notes absent, CJK query, perf bound.
- Deps: T02, T03.

**P5-T13 Sync registration for P5 tables** (M)
- Registry classes: note_folders, reading_items, templates, template_items Class 1; notes Class 1 meta + 6 body; note_versions Class 2; note_tags, note_task_links, reading_item_tags Class 5; `note_link_index`, `notes_fts` localOnly (excluded from change feed; test asserts absent).
- Engine hook: on merging a note where both sides changed `body` since the common ancestor, write the loser as `note_versions(reason: conflict_loser)` (SYNC Class 6). If the P2 engine lacks a per-class conflict hook, add the hook in this task (small PR to the sync package) and say so in handoff.
- Tests: the conflict test (2.2 item 5); membership tombstone test (tag removed on A, stale add on B does not resurrect); FTS rebuilt after pull (index repair job: after applying remote note changes the repository re-indexes those ids).
- Deps: T02, T08, T10, P2 engine. Risk R-4.

**P5-T14 P5 phase gate** (S)
- As P4-T18: reconcile fixtures, handoff note, owner checklist (open a long real note on Android and type; paste; undo; rotate; 10k-word note performance), list of unverified-on-hardware items.

---------------------------------------------------------------------
## 3. P6 Money

### 3.1 Goal
Accounts, transactions, transfers, budgets, savings goals, debts, receipt vault, statements, finance analytics, on the existing immutable ledger. Imported balances equal the old app's, to the paisa (ROADMAP §2 P6, §3 rule 3; SI Section G binding rule; SYNC §6.1).

### 3.2 Exit criteria
Product: area unopened 14 days; **imported balances reconcile to the paisa**; tables sync. The reconciliation step on the owner's real export is a human gate (D-11): agents cannot auto-accept a mismatch.
Engineering gate (all headless):
1. Ledger acceptance suite green (3.5 below): corrections, reversals, voids, no mutation path, balance equivalence, reconciliation-to-the-paisa on fixtures.
2. No money-bearing field updated in place on `transactions`, `transfers`, `savings_contributions`, `debt_repayments`: enforced by a test that scans repository sources for `update(` on those tables plus a runtime test invoking every public mutator and diffing money columns.
3. Contributions/repayments/transfers are single transactions: injected failure on the second write leaves zero rows (SI S-62, S-64).
4. No false zero: with a failing ledger provider every balance widget renders the unavailable state (C-34 "unavailable (explicitly not zero)"), proven by widget tests on dashboard, accounts, statements.
5. All P6 tables registered and sync tests incl. concurrent corrections converge (SYNC §6.1 "Merge of concurrent corrections").
6. Backup export/restore round trip includes receipts: DB + files restored identical hashes (P0 backup extended).

### 3.3 Headless vs not
Headless: everything above, importer reconciliation on oracle fixtures, keypad widget tests, statement and analytics maths, file store on temp dir.
Needs owner/hardware: real-export reconciliation, camera capture, Windows file picker, print layout, visual approval, receipt thumbnails on a real phone.

### 3.4 DAG
T01 -> T02 -> T03 -> (T04, T05 parallel) -> T06 ; T07 (oracle) can start with T01; T07 mapper after T03+T04+T05; T08 after T04; UI lanes after T08: {T09, T10 -> T11, T12} then {T13, T14, T15, T16, T17, T18, T19}; T20 after data; T21 last.

### 3.5 Ledger acceptance test list (used by tasks below; names are test group names)
- `balance_reconciles_to_the_paisa`: fixture of N accounts / thousands of rows incl. corrections, reversals, voids, transfers with fees, contributions, repayments; hand-computed expected balances in minor units stored as JSON; `Ledger.balanceOf` equals expected for every account; sum of account balances equals net worth; `SQL aggregate == in-memory Ledger` property test over random fixtures (seeded).
- `ledger_never_mutated`: for each of the 4 money tables: snapshot all rows, run every repository public operation (correct, reverse, void, unvoid, annotation edit, bulk recategorise), assert original rows' money-bearing columns byte-identical; correct writes exactly one new row and sets only `superseded_by_id`/`hlc`/`updated_at`/`last_device_id` on the original; annotation-only edits write zero supersession rows.
- `no_mutation_path`: reflection/source scan that no repository method issues UPDATE touching `amount_minor`, `entry_type`, `account_id`, `from_account_id`, `to_account_id`, `fee_minor`, `fee_account_id`, `date`, `currency` on those tables.
- `reversal_nets_to_zero`, `void_excluded_everywhere` (balance, budgets spent, analytics, statements, dashboard totals), `void_retained_in_audit`, `correction_chain_depth_5`, `reverse_is_not_correct`, `atomic_multi_row_writes`, `fork_resolution` (SYNC §6.1 concurrent correction: later hlc current, both retained).
- `no_false_zero` at provider level (error vs zero).

### 3.6 Tasks

**P6-T01 Ledger domain extension: contributions, repayments, money parsing** (M)
- Files: `packages/tf_domain/lib/src/finance/{savings_contribution,debt_repayment}.dart`, edits to `ledger.dart`, `ledger_record.dart` (reuse `LedgerLifecycle`), `value_objects/money.dart` additions: `Money.parse(String, Currency)` (rejects too many decimals per currency, spec S-60 error), `Money.fromLegacyDouble(double, Currency)` with documented rounding (round half away from zero on the minor unit via decimal string of the double, never `x*100` multiplication), abbreviated format (1.2M, 12.5K) with rules ported from old app formatter.
- Ledger changes: `Ledger(accounts, entries, transfers, contributions, repayments)`; `balanceOf`/`balanceAsOf`/`statement` include `contribution` (account balance decreases on contribute, increases on withdraw) and `repayment` (only when account non-null: direction lent -> money in, borrowed -> money out). Existing tests must keep passing unchanged (the 4 constructor params are additive named params).
- Derived: `SavingsProgress` (saved = sum live contributions, target %, required monthly rate, days remaining), `DebtPosition` (remaining = original - sum live repayments; never negative; `overpayment` flagged), `totals owed to/by me`.
- Tests: extend `ledger_test.dart`; property tests for correction chains; parse edge cases (`"1,234.5"`, `"١٢٣"` rejected or normalised? decide: reject non-ASCII digits, documented), JPY 0 decimals, KWD 3.
- Deps: none. Size M.

**P6-T02 Finance derived calculators (tf_domain)** (M)
- Files: `finance/{budget_resolver,budget_status,statement_builder,finance_analytics,month,account_reconciliation}.dart`; `LocalMonth` value type (`YYYY-MM`) if not already present (add to value_objects, 100% tested).
- `BudgetResolver.effective(categoryId, month, rows)`: exact row for month, else most recent earlier row marked `inheritedFrom` (D-13); `BudgetStatus` (under, near-limit at threshold default 80%, at-limit, over with overage, no-spend-yet, no-limit-set; matches C-60 states); spent = sum of live expense entries in category and month in the budget's currency (reversal netting counts; voids/superseded excluded).
- `StatementBuilder`: month + account -> opening, ordered lines with running balance, closing, totals by category and by account, and the **as-of view**: rows that were current at the end of that month vs corrections made later (flag `correctedLater`, listing the superseding row) per SI S-68 and SYNC §6.1 UI consequences. Needs `recordedAt` (= `updated_at`/created) so "current for that month" is decidable: rule = a row is shown in month M's statement if its date is in M and it was not superseded or voided **as of statement view date** by default; with `asOfRecorded` option shows history. Document the exact rule in doc comment and test.
- `FinanceAnalytics`: spend by category over time, income vs expense trend, top categories, top descriptions, daily pattern, month comparison, savings rate = (income - expense)/income guarded for income 0, projected month-end spend (linear on days elapsed, guarded for day 1), insufficient-data predicates.
- `AccountReconciliation.compare(computed, stated)` -> difference in minor units.
- Tests >= 90% coverage; seeded fixtures with hand-computed expectations; month/leap boundaries.
- Deps: T01.

**P6-T03 Finance schema extension and migration** (L)
- Schema (all `with SyncColumns`, money `INT *_minor`, `currency` via `CurrencyConverter`):
  - `accounts` add `icon TEXT NULL`, `colour TEXT NULL`. (`kind` stays cash/bank/card/wallet; UI maps to cash vs digital, SI S-61.) Opening balance stays `opening_balance_minor` (D-12).
  - `finance_categories`: add `position INT`; seed defaults idempotently via deterministic ids `uuidv5(name|kind)` in app bootstrap (data from old default categories).
  - `transaction_tags` (Class 5; transaction_id, tag_id -> `tags`).
  - `files` (Class 2: id = `uuidv5(ns_files, sha256)`, `sha256 TEXT`, `size_bytes`, `mime_type`, `width`, `height` nullable, `storage_key TEXT` = `"<aa>/<sha256>"`; never an absolute path, SYNC §8) and `transaction_receipts` (Class 5: transaction_id, file_id; partial unique pair).
  - `budgets` (Class 1: category_id RESTRICT, `period_month TEXT` `YYYY-MM`, `limit_minor`, currency, `alert_threshold_pct INT DEFAULT 80`; deterministic id `uuidv5(category|month)`; partial UNIQUE (category_id, period_month) WHERE deleted_at IS NULL).
  - `savings_goals` (Class 1: name, emoji, `target_minor`, currency, target_date NULL, `achieved_at NULL`, archived, position).
  - `savings_contributions` (Class 2 + `LedgerColumns`: goal_id RESTRICT, account_id RESTRICT, `kind contribution|withdrawal`, amount_minor > 0 CHECK, currency, date, note; self-FKs for supersedes/superseded_by/reverses as in `Transactions`).
  - `debts` (Class 1: direction `lent|borrowed`, person, `original_minor`, currency, date, description, `settled_at NULL`). Settled is a user flag; `remaining` is derived and must never be stored (SI S-66).
  - `debt_repayments` (Class 2 + `LedgerColumns`: debt_id RESTRICT, account_id NULL RESTRICT, amount_minor > 0, currency, date, note).
  - `account_reconciliations` (Class 2 append-only: account_id RESTRICT, as_of, stated_minor, computed_minor, diff_minor, note) for SI S-61 "reconcile".
  - CHECKs: currency of contribution/repayment equals account currency enforced in repository (SQLite cannot cross-table check) and asserted by test.
- Indexes: `(account_id, date)` for each ledger table, `(goal_id)`, `(debt_id)`, `(category_id, period_month)`.
- Registry: classes as above; `transaction_tags`, `transaction_receipts` setMembership; all edges incl. `accounts->savings_contributions` restrict, `accounts->debt_repayments` restrict, `savings_goals->savings_contributions`, `debts->debt_repayments`, `finance_categories->budgets`, `transactions->transaction_tags`, `transactions->transaction_receipts`, `files->transaction_receipts` (restrict).
- Tests: schema_test additions (no CASCADE, binary hlc, unique partial indexes), migration step test with a populated pre-migration DB (transactions untouched), sync class coverage.
- Deps: T01 (naming only). Size L; one session.

**P6-T04 Core finance repositories** (L)
- Files `packages/tf_data/lib/src/repository/finance/`: `account_repository.dart`, `finance_category_repository.dart`, `transaction_repository.dart`, `transfer_repository.dart`, `ledger_read_model.dart`.
- `TransactionRepository`: `create`, `correct(originalId, {amount,type,account,date, plus annotations})` (one `transaction()`: insert new row with `supersedes_id`, set `superseded_by_id` on the original, copy tags and receipt links onto the new row, stamp both), `reverse(originalId, date, reason)` (new opposite-type row with `reverses_id`; both count), `void_(id, reason)` / `unvoid` (set/clear `voided_at`; hlc advance), `updateAnnotations(id, {description, categoryId, tags, receipts})` (current rows only; in place; no supersession), `bulkRecategorise(ids, categoryId)` (one transaction, zero supersession rows), queries: `listLive(filter)` using the single shared predicate `superseded_by_id IS NULL AND voided_at IS NULL AND deleted_at IS NULL`, `history(id)` (chain), `audit({from,to})` (all superseded and voided), search by description, grouped aggregates for list headers. A transaction that was reversed is not superseded (test).
- `TransferRepository`: same operations; `create` validates from != to (also DB CHECK), fee account defaults to from; balance warning data (`wouldOverdraw`) returned, never thrown (D-15).
- `AccountRepository`: create/update (name, icon, colour, kind, position, archive); `setOpeningBalance` (D-12: requires `reason`, writes an `activity_log` row if that table exists else an `account_reconciliations`-style note); `delete` refuses when any ledger row exists (live, voided or superseded) unless `reassignTo` given, in which case moves live and historical rows in one transaction using a dedicated `reassignAccount` that **only** touches `account_id` fields: this IS a money-bearing change (account). Resolution (documented): reassign is implemented as correct() per live row plus void-free re-pointing of already voided/superseded rows being forbidden; so deletion with reassignment = batch of corrections for live rows, and voided/superseded rows keep the old account which is tombstoned-but-purge-blocked until GC; simpler default D-16: **accounts with any transactions can only be archived, or deleted via the reassignment batch of corrections**; tests prove audit rows still resolve their account name (account tombstoned, not purged).
- `LedgerReadModel` (the only builder of `Ledger`): loads openings and all rows (including voided/superseded for audit), returns `Ledger`; `BalanceResult` sealed (`Balance(Money)` | `BalanceUnavailable(error)`) used by providers so no UI can show a false zero. Perf: in-memory Ledger per currency scope; if > 20k rows, `balanceOf` via SQL aggregate path whose equivalence is property-tested (D-12b).
- Tests: whole of 3.5 list pieces that touch these tables; failure injection atomicity for correct/reverse/transfer; delete-account-with-transactions refused; Class-3 absence (no balance column) asserted in schema test.
- Deps: T01, T02, T03. Size L.

**P6-T05 Budget, Savings, Debt repositories** (M)
- `BudgetRepository` (setLimit upsert by deterministic id, remove = soft delete, `copyForward(fromMonth, toMonth)` one transaction creating rows only for categories lacking one, history per category), `SavingsRepository` (goal CRUD; `contribute(goalId, accountId, amount, date)` / `withdraw` write ONE row in `savings_contributions` that is both the goal fact and the account effect, because balance derives from the ledger: there is no second write to forget, which is the fix for the old `contributeToGoal` bug; `correct/reverse/void` mirror transactions; `markAchieved`), `DebtRepository` (CRUD, `addRepayment` rejects amount > remaining with a typed `OverpaymentException`, or accepts `allowOverpayment` producing a repayment plus a flagged `overpayment` note; remaining never negative in any read; correct/reverse/void; settle/unsettle).
- Over-balance contribution returns warning data (D-15).
- Tests: `contribution_updates_balance_and_progress_in_one_row` (account balance drops by X and goal saved rises by X, from a single INSERT); void repayment recomputes remaining from survivors; reversal of bounced repayment restores remaining; all above with failure injection.
- Deps: T03, T04 (shared helpers: stamping, predicate). Size M.

**P6-T06 FileStore and receipt repository** (M)
- Files: `packages/tf_data/lib/src/files/{file_store,file_store_io,file_repository,receipt_repository}.dart`. Interface `FileStore` (put bytes -> `StoredFile(sha256,size,mime,key)`, open, exists, delete-by-gc) with `dart:io` impl rooted at the app-support directory `files/`; path resolved only by the store, never persisted (DEC §1.2.1, SYNC §8). `put` streams to temp, hashes SHA-256 (`crypto`), moves atomically to `<aa>/<sha>`; dedupes. Images: keep the original, generate a 320px thumbnail (stored as its own `files` row linked by `thumbnail_of`? D-3: thumbnails are NOT synced; local cache dir `files_cache/thumbs/`, regenerable).
- `ReceiptRepository`: attach (put + files row + link row in one transaction; file written first, row after; orphan file cleaned by GC job), detach (link tombstone), `list(filters)` joined to the transaction's current row (follow supersession), `status(fileId)` -> `ok|missing|corrupt` (exists + size + lazy hash check) with `repair(replaceBytes)` and `removeRow`, storage totals.
- Tests (temp dir): dedupe same bytes -> 1 file, 2 links; missing file -> `missing`; corrupted bytes -> `corrupt`; GC removes unreferenced blobs only after retention; no absolute path in any column (scan test); 10 MB cap enforced with a typed error (IMG S-60 shows "max 10MB").
- Deps: T03. Packages (decision D-3): `crypto`, `path_provider`, `image` (thumbnails in an isolate), `file_picker` and `image_picker` live in apps/taskflow, not tf_data.

**P6-T07 Old-app oracle, importer mappers, reconciliation report** (L)
- Oracle: a Node script in the importer's `tool/finance_oracle/` that imports the old repo's own balance functions (`recalcBalance`, `lib/db/accounts.ts`, savings/debt contribution logic; read via add_repo, copied verbatim with a header naming the source commit) and runs them over the generated fixtures, emitting `expected_old_balances.json` (what the old app displays, as decimal strings) plus `expected_ledger_balances.json` (hand-computed from the immutable-ledger rules in minor units). Fixtures: `test/fixtures/finance/*.json` built from old `types.ts` incl. floating point nasties (0.1+0.2, 1e-7 amounts, big sums), transfers with charges, savings contributions and withdrawals, debts with repayments, deleted accounts, orphan transactions.
- Mappers: accounts (kind mapping; **opening balance rule D-11**), categories (dedupe by name+kind), transactions (type, float -> `Money.fromLegacyDouble`, date string -> `LocalDate`, tags -> `transaction_tags`, receipt images -> `files` + links via FileStore if the export embeds data URLs; otherwise report "receipt not in export"), transfers (charges, charges account), budgets (D-13), savings goals + contributions (old contributions had no rows possibly: derive from old `contributions[]` if present; else a single synthetic opening contribution flagged in report), debts + repayments.
- Reconciliation report (extends the framework's): per account columns `old_displayed`, `old_stored`, `ledger_derived`, `delta_paisa`, `explained_by` (`none|known_contribute_bug|float_drift|orphan_txn`); counts per table; list of transactions whose float->minor rounding changed value by >= 1 paisa; totals per currency. Gate rule: any `delta_paisa != 0` with `explained_by == none` => report status BLOCKED and importer exits non-zero. Owner-only override file `reconcile_overrides.json` committed by the owner (agents never create it).
- Tests: oracle vs mapper on every fixture; idempotent re-run (second run 0 new rows, balances unchanged); mutation test (perturb one fixture amount by 1 paisa, report goes BLOCKED).
- Deps: T01 (parse/legacy), T03, T04, T05, T06 (receipts), importer framework. Size L.

**P6-T08 Finance UI foundation** (M)
- Files: `features/finance/{finance_providers,currency_context,balance_view,finance_routes,finance_shell_scaffold}.dart`. Providers: `ledgerProvider` (AsyncNotifier over `LedgerReadModel`, invalidated by repository write events), `accountBalancesProvider`, `netWorthByCurrencyProvider` (never mixes currencies: `Ledger.netWorth` throws on mixed currencies, so group per currency; D-17), `selectedCurrencyProvider`/`selectedMonthProvider` (device prefs), `BalanceView` widget (wraps C-58/C-34: loading skeleton, error = explicit unavailable, value). Money display formatter service using `Money.format` + abbreviation. Routes `/finance`, `/finance/transactions`, `/finance/accounts`, `/finance/transfers`, `/finance/budgets`, `/finance/savings`, `/finance/debts`, `/finance/debts/:id`, `/finance/receipts`, `/finance/statements`, `/finance/analytics` registered in the shell (sub-navigation as tabs on desktop/medium, list on Android More, D-5).
- Tests: no-false-zero widget test (provider throws -> "unavailable", asserts no "0" text); currency switch.
- Deps: T04, T05.

**P6-T09 Accounts S-61** (M)
- Screens/IMG: S-61, no dedicated image (compose from `IMG screens/S-58-finance-dashboard.png` balance card + C-59). Overlays: O-19 account form, O-37 delete with reassignment (O-03 typed confirm per OV list), currency picker, reconcile dialog.
- Files: `features/finance/accounts/{accounts_screen,account_form,delete_account_dialog,reconcile_dialog}.dart`.
- Behaviour: cards with balance, opening, currency, txn count, last activity; total per currency; create/edit/archive/reorder; adjust opening balance via confirm with reason (D-12); view account transactions (deep link filter); reconcile (stated vs computed, writes `account_reconciliations`); delete: refuses and shows count with destination picker (SI S-61 Error), reassign path per T04.
- States: no accounts = strong setup call to action (blocks the module; SI S-61); skeletons; balance error = unavailable.
- Deps: T08, T04.

**P6-T10 Transaction form S-60 with numeric keypad** (L)
- Screens/IMG: S-60 `IMG screens/S-60-transaction-form.png` (desktop form + Android phone with custom keypad). Spec fields only (D-19): type toggle (expense/income; third tab "Transfer" hands off to transfer form), amount, account (with balances), category, date, description, tags, receipt, preview of resulting account balance, save / save and add another, recent/frequent category shortcuts, duplicate recent. NOT in v1: time, merchant, recurring toggle (not in SI S-60).
- Overlays: account picker O-75, category picker, date picker, camera/file picker, tag picker. Components C-14 Money field, C-23.
- Files: `features/finance/transaction_form/{transaction_form,amount_keypad,amount_controller,balance_preview,correction_banner}.dart`; `AmountController` in tf_domain-free app code but built on `Money.parse`.
- Behaviour: Enter saves, Tab order desktop; Android keypad (digits, decimal point disabled for 0-decimal currencies, backspace, clear) replaces system keyboard on the amount field only. Validation messages: zero, negative, non-numeric, too many decimals for currency; missing account/category blocks with stated reason.
- **Edit mode = correction**: two behaviours visually distinct (SI S-60): annotation-only changes -> `updateAnnotations` quietly; any money-bearing change (amount, type, account, date) -> banner "Saving creates a correction. The original is kept in history." and calls `correct()`. Dirty-field diff decides which; a unit test enumerates every field -> path.
- Receipt: attach from file/camera -> `ReceiptRepository.attach` after the transaction row exists (queued if offline-first irrelevant).
- Tests: widget tests for validation matrix, keypad input -> Money, correction banner only when money field touched, annotation edit creates zero supersession rows (fake repo spy), a11y of keypad targets.
- Deps: T04, T06, T08. Size L.

**P6-T11 Transactions S-59 plus history/audit views** (L)
- Screens/IMG: S-59 `IMG screens/S-59-transactions.png`. Overlays: filter sheet, date range picker, confirm delete (copy says "Void" semantics), row menu O-65 with distinct Edit / Reverse / Delete(void).
- Files: `features/finance/transactions/{transactions_screen,transactions_table,transactions_grouped_list,filter_panel,row_actions,reverse_dialog,void_dialog,history_sheet,audit_view}.dart`.
- Behaviour: filters (date range, account, category, type, tag), search by description, totals (income, expense, net), group by day/week/month/category, bulk void and bulk recategorise (no supersession rows), export filtered set via unified export. Default list excludes superseded and voided; corrected rows carry an "edited" indicator opening history; reversal pair shows as two linked rows with link affordance; audit view lists superseded and voided with reason and time, un-void action. Desktop table with sortable columns/running totals; below expanded a grouped list with daily totals and swipe (edit / reverse / void).
- States: no transactions vs no matches; row skeletons; Money amount states superseded/voided/reversed/corrected (C-58).
- Tests: widget tests asserting exclusion rules, linked reversal rows, bulk operations call correct repository methods, void copy.
- Deps: T04, T08, T10 (form reuse).

**P6-T12 Transfers S-62** (M)
- Screens/IMG: S-62 no dedicated image (table + side form on desktop from `IMG screens/S-59-transactions.png` layout). Overlays O-18 transfer form, account pickers, confirm void.
- Files: `features/finance/transfers/{transfers_screen,transfer_form}.dart`.
- Behaviour: create, correct (edit), reverse (bounced), void; filter by account/date; same-account blocked; insufficient balance warns not blocks (D-15); fee and fee-account fields; list shows fee separately.
- Tests: from==to blocked at form and repo, atomic three-account write, corrected transfer balance effect.
- Deps: T04, T08.

**P6-T13 Finance dashboard S-58** (L)
- Screens/IMG: S-58 `IMG screens/S-58-finance-dashboard.png`. Content per SI S-58: net worth (per currency), account balances, month income/expense/net, spending by category (donut), budget status with over-limit alerts, recent transactions, unsettled debts, savings progress, month-over-month. The image's "Upcoming Bills" panel is replaced by unsettled debts (D-17); "Quick add" panel is the compact form (opens T10 dialog on desktop); no identical-icon stat row (README): one lead net-worth figure, others compact.
- Files: `features/finance/dashboard/{finance_dashboard_screen,net_worth_card,month_summary,category_donut,budget_alerts,recent_transactions,debt_summary}.dart`, `finance_dashboard_providers.dart`.
- States: no accounts -> setup prompt leading to account creation; card skeletons, balances show skeleton never zero; per-card error isolation but a balance failure renders unavailable.
- Tests: no-false-zero, per-currency grouping, month change, empty setup, widget at 4 breakpoints.
- Deps: T08, T09, T11 (recent list reuse), T14/T15/T16 summaries read via providers (stub providers returning empty until those land; the dashboard degrades per card).

**P6-T14 Budgets S-63** (M)
- Screens/IMG: S-63 `IMG screens/S-63-budgets.png` (monthly summary, category table with progress bars and near-limit / over-budget chips). The image's combined "Budgets + Savings Goals" page: build budgets here, savings goals as their own screen T15 and show a compact savings section on this page via provider. Overlays: O-20 limit editor, month picker, copy-forward confirm.
- Files: `features/finance/budgets/{budgets_screen,budget_row,limit_editor,copy_forward_dialog}.dart`.
- Behaviour: each row shows the month it applies to and "inherited from March" label (D-13), inline limit edit, remove, copy last month forward, alert threshold, category history, suggestion in empty state based on past spending (domain: average of last 3 months per category).
- Tests: states under/near/at/over (C-60), inherited labelling, copy-forward creates rows only where missing.
- Deps: T05, T08, T02.

**P6-T15 Savings goals S-64** (M)
- Screens/IMG: S-64 no dedicated image (savings section of `IMG screens/S-63-budgets.png`). Overlays O-21 goal form, O-22 contribution form (account picker, date, **confirms both sides**: "Account X -5,000, Goal +5,000"), confirm delete.
- Files: `features/finance/savings/{savings_screen,savings_goal_card,contribution_form,goal_form,contribution_history}.dart`.
- Behaviour: progress ring (C-29), required monthly rate, days remaining, contribute/withdraw, history with correct/reverse/void, mark achieved, over-balance warning.
- Tests: confirmation text derived from the single ledger row; widget test failure leaves nothing.
- Deps: T05, T08.

**P6-T16 Debts S-65 and Debt detail S-66** (M)
- Screens/IMG: S-65 `IMG screens/S-65-debts.png` if present else compose from S-58 (verify the file exists; OV §9 Wave 7 lists S-65 as a required image). S-66 no image. Overlays O-23 debt form, O-24 repayment form (optional account), confirm delete.
- Files: `features/finance/debts/{debts_screen,debt_card,debt_detail_screen,repayment_form,debt_form}.dart`.
- Behaviour: two groups lent/borrowed, totals owed to you / by you / net, add debt, record repayment (blocked or flagged when > remaining), correct/reverse/void repayment, settle, filters/sort; detail: repayments with remaining-after-each (derived), progress timeline, voided/superseded entries view. "Reminder note" is a local note only.
- Tests: remaining never negative, void recompute, reversal of bounced repayment, account-linked repayment moves the account balance by exactly the amount.
- Deps: T05, T08.

**P6-T17 Receipt vault S-67** (M)
- Screens/IMG: S-67 `IMG screens/S-67-receipt-vault.png`. Overlays: image viewer, camera/file picker, confirm delete.
- Files: `features/finance/receipts/{receipt_vault_screen,receipt_tile,receipt_viewer,receipt_adder}.dart`; platform glue in `lib/src/platform/receipt_capture.dart` (file_picker on Windows+Android, image_picker camera on Android; copy into the store; no visible paths).
- Behaviour: grid with correct aspect ratio placeholders, filters date/category, search by linked transaction, total storage used, full-size viewer with pinch zoom, attach to transaction, delete (detach; blob GC later), export all receipts prominently (S-90 export flow, zip of files named by transaction date and description). Broken-receipt state (`missing`/`corrupt`) with repair (pick replacement) or remove.
- Tests: widget tests with fake store reporting missing; grid dimensions stable; export action present.
- Hardware verification of camera = owner (3.3).
- Deps: T06, T08.

**P6-T18 Statements S-68 and audit view** (M)
- Screens/IMG: S-68 no image (wide table; print-friendly). Overlays: month picker, account picker, export options.
- Files: `features/finance/statements/{statements_screen,statement_table,audit_panel,print_layout}.dart`.
- Behaviour: month + account, opening/closing, lines with running balance, totals by category and account, compare months, "corrected later" markers, audit view of superseded/voided with reasons (this is the natural home per SI S-68), export (PDF/CSV via unified export; desktop print through `printing` package decision D-8).
- States: empty month; skeleton; no-false-zero.
- Tests: statement for a past month with later correction shows the correction marker; closing balance of month M equals opening of M+1 across fixture; sums equal `Ledger.statement`.
- Deps: T02, T08.

**P6-T19 Finance analytics S-69** (M)
- Screens/IMG: S-69 no image (compose from S-58 charts). Components C-30 variants (Android simplified/scrollable per CI C-30 and OV §6.2).
- Files: `features/finance/analytics/{analytics_screen,period_picker,category_drilldown}.dart`.
- Behaviour: period and metric controls, spending by category over time, income vs expense, top categories and descriptions, daily pattern, month comparison, savings rate, projected month-end; export.
- States: insufficient data says what is missing; per-chart isolation; skeletons with chart dimensions.
- Deps: T02, T08.

**P6-T20 Sync registration for finance, concurrent-edit proofs** (L)
- Registry final pass: every P6 table classed (accounts, finance_categories, budgets, savings_goals, debts Class 1; transactions, transfers, savings_contributions, debt_repayments, files, account_reconciliations Class 2; transaction_tags, transaction_receipts Class 5); `LedgerColumns` fields sync as append-only fields (`superseded_by_id`, `voided_at` merge rule: set-once, later hlc wins, un-void allowed).
- Tests (two simulated devices, real SQLite each): both add transactions offline -> union; both correct the same transaction -> both corrections retained, later hlc current, balance identical on both devices and equal hand-computed; one voids while other corrects -> deterministic converged state documented in test; both log same budget month -> one row; both attach same receipt bytes -> one `files` row (deterministic id) two links; contributions from two devices union; derived columns absent from change feed (scan).
- Receipt file bytes do not travel in this phase: a synced `files` row without local bytes yields the pending-file state in T17 (`status: pendingFile`), covering SYNC §8; byte transfer is a separate task in the sync track (Risk R-6).
- Deps: all P6 data tasks, P2 engine.

**P6-T21 P6 phase gate (human-in-the-loop)** (S)
- Agent part: run importer on fixtures, produce the owner checklist and a one-command script `tool/reconcile_real_export.sh <export.json>` that prints the report; run backup/restore round trip with receipts; handoff note.
- Owner part (blocks "P6 done"): run on the real export; every account `delta_paisa == 0` or explicitly overridden in `reconcile_overrides.json` (ROADMAP §3 rule 3: a mismatch blocks the move).

---------------------------------------------------------------------
## 4. Open decisions with defaults (agents proceed on the default; owner can overturn later)

| ID | Question | Default | Why / cost to reverse |
|---|---|---|---|
| D-1 | Rich text editor package (P5-T01 validates) | `flutter_quill`, behind `NoteEditorController`. Fallbacks in order: `super_editor`; plain Markdown field. Check: permissive licence, Android IME/selection, Windows shortcuts, checklist+quote+code+divider, widget-testability. Rule out any copyleft package (e.g. verify `appflowy_editor` licence; selling is undecided until P8, ROADMAP §6) | One folder swap; body format tag makes data migratable |
| D-1b | Embeds in editor | Link cards for notes, tasks, URLs only. Images/attachments in notes deferred to P7 using the P6 `FileStore` | Spec says "insert an embed" (SI S-52) without types |
| D-2 | Note body storage | Delta JSON text with `body_format='delta_v1'`; plain text, excerpt, word count, links derived in tf_domain; Markdown only for export/import | Diffing runs on derived plain text; format column allows later switch |
| D-3 | Receipt storage | App-support dir `files/<aa>/<sha256>`; DB stores sha256/size/mime/storage_key only; originals kept, 10 MB cap per image/PDF (IMG S-60 text), thumbnails in a regenerable local cache, never synced | DEC §1.2.1, SYNC §8 |
| D-4 | File/camera packages | `file_picker` (both), `image_picker` (camera, Android), `crypto`, `image` for thumbnails, `url_launcher` | Plugin choices live in apps/taskflow only |
| D-4b | "Templates" in P5 | S-16 task templates and S-34 project templates; built-ins are code constants; no note templates | Spec has no note-template screen |
| D-5 | Finance sub-navigation | Desktop/medium: tab strip under the Finance title; Android: Finance opens dashboard, other finance screens in a drill-down list | Sidebar has one Finance item (DEC §2.2) |
| D-6 | Goals navigation (S-29 "primary destination candidate", IMG shows a Goals sidebar item, DEC §2.2's 12-item list has none) | `/goals` reached from the Habits page header tab "Goals", the command palette, and Today; no new sidebar item | Avoids reopening the frozen IA; an owner decision can promote it |
| D-7 | `routine_logs` sync class | `fieldLevelLww` upsert on deterministic id (counter must be editable) though SYNC §6 lists routine logs as Class 2; concurrent increments on two devices lose one (accepted) | Registry comment + test names the deviation |
| D-8 | Print/PDF for statements | `printing` + `pdf` packages, desktop print and Android share; if packages block the MSIX build, ship CSV only and note | Small |
| D-9 | S-05 weekly ritual vs S-31 weekly review (SI S-31 asks design to decide) | One flow, one table `weekly_reviews`; the weekly ritual wizard embeds the review sections | Cheapest, no duplicate reflection data |
| D-10 | Habit "category" column in IMG S-36 | Omit (not in SI S-36, no schema column); tags-on-habits is a later option | Additive later |
| D-11 | Opening balance on import | `opening_balance_minor` = old `openingBalance` if the export has one, else 0. Differences vs old displayed balance are REPORTED, never auto-absorbed. Owner may approve an explicit adjustment via `reconcile_overrides.json` | Auto-absorbing would make "reconciles to the paisa" trivially true and hide the old `contributeToGoal` corruption |
| D-12 | Editing an account's opening balance after creation | Allowed with confirm dialog and reason; recorded in the activity log; it is not one of the four immutable tables (SYNC §6.1 scope) | Alternative (adjustment entries) is stricter, cost: extra UI |
| D-12b | Balance computation path | In-memory `Ledger` from `LedgerReadModel`; SQL aggregate only if > 20k rows and only with equivalence property test | Personal-scale data; avoids two sources of truth |
| D-13 | Budget rollover | A month with no row inherits the latest earlier row (label "inherited from <month>"); explicit copy-forward creates rows; imported old budgets become one row at the earliest month with transactions in that category (else current month), so no month before data starts shows a budget | SI S-63 requires showing month and rollover |
| D-14 | Class 6 conflict loser for non-note long text (rituals, gratitude) | Keep loser in a `*_conflict_json` column; notes use `note_versions` | No versions table for rituals |
| D-15 | Insufficient balance on transfer/contribution | Warn, do not block (cash tracking is approximate); typed `OverdrawWarning` data from repo | SI S-62 asks to decide |
| D-16 | Deleting an account that has history | Allowed only via reassignment (batch of corrections for live rows) or archive; account row is tombstoned but purge-blocked while any ledger row references it | SI S-61 Error; SYNC §5.3.2 restrict-by-policy |
| D-17 | Multi-currency | No conversion or FX. Totals and net worth are per currency; dashboard has a currency selector; `Ledger.netWorth` throws on mixed currencies so the UI groups first. Default currency PKR (Currency.pkr) | FX is a new feature |
| D-18 | Notes image extras ("Shared with me", "Share", "Trash") | Omit; single-user app. Trash (restore soft-deleted notes) is a candidate P7 add-on | Not in SI S-51 |
| D-19 | Transaction form extras in IMG S-60 (time, merchant/payee, recurring toggle), dashboard "Upcoming Bills" | Omit in P6; recurring transactions and bills are a P7 candidate and need their own spec | Not in SI S-58/S-60 |
| D-20 | Wellness goals location | `app_settings` singleton (Class 4) if present on main, else created in P4-T08 | |
| D-21 | Version snapshot cadence | Section P5-T03 VersionPolicy (5 min or 400 chars or manual/pre-restore; cap 100; thin after 30 days) | Tunable constants |
| D-22 | Habit shields | Keep `habits.shields_available` as the pool; `StreakCalculator` consumes shields virtually over missed days (existing behaviour), so no decrement writes; "use a shield" UI confirms and, if old app semantics need explicit consumption, T02 report flags it and a follow-up adds `habit_shield_uses` (Class 2) | Avoids a LWW counter (SYNC Class 3 spirit) |
| D-23 | Today/S-04 Daily note, S-01 widgets | Out of P4-P6; P4/P6 expose providers only (`RoutineMiniWidget`, habit summary, net-worth-less) so Today can embed them | Scope |

---------------------------------------------------------------------
## 5. Risks

| ID | Risk | Mitigation |
|---|---|---|
| R-1 | Old stored balances already disagree with the transaction history (the `contributeToGoal` bug, float drift): "reconcile to the paisa" could be unattainable by construction | T07 oracle reports old-displayed vs ledger-derived with causes; D-11 forbids silent absorb; owner override file is the explicit, human-signed escape; the gate cannot be satisfied by agents alone |
| R-2 | Float to minor-unit conversion drift (JS doubles) | `Money.fromLegacyDouble` via decimal strings, mutation test, per-transaction rounding listing |
| R-3 | Editor package fails on Android IME or is copyleft | T01 spike first, interface boundary, fallback order D-1; Android hands-on check is an owner step |
| R-4 | P2 sync engine lacks a class-6 conflict hook or field-level merge for new tables | P5-T13/P4-T17 add the hook as a small PR; if the engine API forbids, record blocker and ship the tables registered but replication-disabled, noting the exit criterion "its tables sync" is unmet |
| R-5 | Parallel agents collide on `database.dart`, registry, router, ARB | Rule 0.2.6, per-area table files, one schema branch at a time, ARB prefixes (0.5) |
| R-6 | Receipt bytes do not sync (rows do) so a second device shows pending-file receipts | Pending-file state designed in T17; byte transfer assigned to the sync track as a separate task; state this in the handoff note so the owner is not surprised |
| R-7 | Ledger loaded fully in memory could slow with years of data | D-12b; benchmark test at 50k rows in T04 documents numbers |
| R-8 | FTS5 unavailable in the bundled SQLite on one platform | T02 asserts at test time on the CI target; LIKE fallback pre-designed |
| R-9 | Reference images contradict the spec or the frozen IA (Goals in sidebar, Share/Trash, bills, merchant) and sparkle/quote tells | README "Do not copy", 0.2.8, D-6/D-18/D-19; spec wins |
| R-10 | Missing reference images for S-28, S-38, S-41..S-45, S-53, S-61, S-62, S-64, S-66, S-68, S-69 (images exist only for the screens named in the brief; confirm S-37, S-65 exist in docs/design/screens) | Tasks name a closest sibling image and the component states from CI; golden baselines flagged "pending owner approval" |
| R-11 | Android check-off, keypad and editor behaviours cannot be exercised headlessly | Widget tests cover logic; hardware list lives in each phase gate and is explicit about being unverified |
| R-12 | Schema migration on a DB already holding owner's real P1-P3 data | Step migration tests with populated DBs; additive-only changes (new tables/columns) except `tasks.milestone_id` (nullable); automatic pre-migration backup from P0 backup service before `onUpgrade` |
| R-13 | Streak definitions differ between old app and `StreakCalculator` (shields, weekly targets) making parity reports noisy | T02 report separates "definition differences" with sample dates; owner reviews once; no auto-hiding |
| R-14 | Plan sizes: P4-T04, T15, P5-T02, T05, T06, P6-T03, T04, T07, T10, T11, T13, T20 are L | Each already fits one session by scope; if a session runs long, split at the seam named inside the task (e.g. P5-T02 FTS into T12) and record the split in the handoff note |

---------------------------------------------------------------------
## 6. Task index (for the orchestrator)

P4 (18): T01 habit schema+repo M; T02 habit importer S; T03 habit stats S; T04 habits UI L; T05 habit detail+challenges M; T06 routine data M; T07 routine UI M; T08 wellness data M; T09 hub+mood+sleep L; T10 gratitude+water+report M; T11 goals/milestones data M; T12 goals UI M; T13 milestones UI S; T14 ritual/review data M; T15 ritual wizard L; T16 weekly review M; T17 sync P4 M; T18 gate S.
P5 (14): T01 editor spike M; T02 notes schema+repos L; T03 notes domain M; T04 notes importer M; T05 notes+folders UI L; T06 editor L; T07 versions UI M; T08 reading data M; T09 reading UI M; T10 templates data M; T11 templates UI M; T12 search+links M; T13 sync P5 M; T14 gate S.
P6 (21): T01 ledger domain ext M; T02 finance calculators M; T03 schema L; T04 core repos L; T05 budget/savings/debt repos M; T06 FileStore+receipts M; T07 oracle+importer L; T08 UI foundation M; T09 accounts M; T10 transaction form L; T11 transactions L; T12 transfers M; T13 dashboard L; T14 budgets M; T15 savings M; T16 debts M; T17 receipt vault M; T18 statements M; T19 analytics M; T20 sync P6 L; T21 gate S (owner step).
Total 53 tasks. Suggested lane parallelism with 3 agents: one per area, serialising only schema merges; P6 is the longest chain (T01->T02->T03->T04->T07 critical path) and should start first if the owner has not reordered phases.

---------------------------------------------------------------------
## 7. Addendum: findings from the old app source (/home/user/taskflow, read-only). These OVERRIDE conflicting wording above.

Sources: `src/types/index.ts` (FinanceAccount etc., lines ~642-715; Habit ~317; Page ~278), `src/lib/db/finance.ts`, `src/lib/sync/export.ts` (AppData tables: pages, noteVersions, noteFolders, habits, habitCompletions, habitChallenges, habitSkipLogs, financeAccounts/Categories/Transactions/Transfers/Budgets/SavingsGoals/Debts/Repayments), `components/finance/BudgetsPage.tsx`.

### 7.1 The exact old money math (the reconcile oracle must replicate it verbatim)
All amounts are JS `number` (IEEE doubles), no rounding anywhere in storage or math. Currency is ONE global setting (`localStorage taskflow_finance_currency`, default PKR), not per account.
1. `recalcBalance(accountId)`: `balance = account.baseBalance`; for each transaction with `accountId`: `+= amount` if income else `-= amount`; over ALL transfers: `-= amount` if `fromAccountId`, `+= amount` if `toAccountId`, and `-= charges` if `chargesAccountId === accountId && charges`. Order = Dexie array order (by primary key / insertion), which matters for double rounding: the oracle must iterate in the same order the export lists them. The stored `account.balance` is overwritten with this.
2. Transfer `charges` are charged only to `chargesAccountId` (no default to from-account). A transfer with `charges` but no `chargesAccountId` charges nobody. New `Transfers.fee_account_id` null means from-account, so the mapper must set `fee_account_id` explicitly and, when old `chargesAccountId` is absent and charges > 0, set `fee_minor = 0` and report the dropped charge (D-24).
3. `contributeToGoal(goalId, amount, accountId)`: `savedAmount = min(saved + amount, target)` (clamped, so over-contribution silently drops the excess) and `account.balance -= amount` written DIRECTLY. No record of which account is persisted. The next `recalcBalance` erases the deduction. Consequence: contribution history does not exist in the export; only `savedAmount`. Importer: each goal becomes one `savings_contributions` row of kind `contribution` for `savedAmount` flagged `synthetic_opening` with `account_id NULL` (so it moves no account balance). **Schema change to P6-T03: `savings_contributions.account_id` is NULLABLE (null only for synthetic imports); `Ledger` ignores account effect when null.** Derived account balance therefore equals `recalcBalance` math, which is what the old app shows after any recompute.
4. `addRepayment`: stores `remaining = max(0, remaining - amount)`, `isSettled = remaining == 0`; then calls `recalcBalance(fromAccountId)` but recalc does NOT include repayments, so an account-linked repayment never changed any balance in the old app. Importer: repayments import with `account_id NULL` (do not move balances) and the report lists those that had `fromAccountId` (D-25). New-app behaviour for NEW repayments with an account follows SI S-65 (moves the account); the reconcile gate compares only imported data. Old `remaining` is stored (and can drift); report derived-remaining vs stored-remaining per debt. Old debt `type`: `'loaned_out' | 'borrowed'` -> new `lent|borrowed`.
5. Budgets: `{categoryId, monthlyLimit}` only, no month. Spent = sum of `type==='expense'` transactions whose `date.startsWith(currentYYYY-MM)` for that category; `pct = min(100, round(spent/limit*100))`; over when `spent > limit`; warn threshold is in the component (read it when writing T14/T02 and copy the threshold). Old math ignores transfers, includes every transaction regardless of account.
6. Transactions: `amount` positive double; `type` income|expense; `date` `YYYY-MM-DD`; `tags: string[]`; `receiptImage?` base64 data URL (so receipts ARE in the export: import them into `FileStore`, decode data URL, dedupe by hash).
7. Accounts: `type: 'cash'|'digital'` (not cash/bank/card/wallet): map `cash->cash`, `digital->wallet` (record the mapping; `kind` text stays free-form), `baseBalance` exists, so **D-11 revised: `opening_balance_minor = fromLegacyDouble(baseBalance)`** (always available). Reconcile columns: `old_stored_balance` (field `balance`), `old_recomputed` (oracle running the verbatim `recalcBalance` over the export), `ledger_derived` (new Ledger), `delta_paisa = ledger_derived - old_recomputed` MUST be 0; `old_stored_vs_recomputed` is reported separately and explains legacy drift (contribution bug) without blocking. The gate compares against `old_recomputed`, because stored `balance` is a cache known to be corrupt after `contributeToGoal`.
8. Float to minor units: the old sum is a double sum, the new one an integer sum of per-row rounded values; they can differ by a paisa on large histories. Oracle therefore also emits the per-account double sum rounded once at the end, and the test compares `ledger_derived` to `round(old_recomputed_double * 100)` AND to the integer sum of per-row `fromLegacyDouble`; if these two ever disagree the report shows the per-row rounding residue (`float_drift`) and BLOCKS unless the owner overrides. `fromLegacyDouble` rule: round half away from zero of `value.toStringAsFixed(decimals)` parsed back as decimal (JS-faithful shortest-repr; add test with 0.1+0.2, 1.005, 2.675, 1e21 guard).
9. Oracle implementation: a small Node/TS script in `tool/finance_oracle/` that copies `recalcBalance`'s loop body byte-for-byte (cite commit hash of /home/user/taskflow in the file header) over fixture JSON shaped as `AppData` (field names above); no Dexie required. Fixtures must include: income/expense, transfers with and without `chargesAccountId`, charges on a third account, a transaction whose account was deleted (orphan; old `deleteAccount` does not cascade, so orphans are real: report them, they affect no balance), contribute-then-recalc case, repayments with `fromAccountId`, double-rounding cases.

### 7.2 Habits (affects P4-T01/T02)
Old `Habit`: `frequency 'daily'|'weekly'`, `targetDays: number[]` with **0=Sunday..6=Saturday** (new `schedule_days` uses ISO 1=Mon..7=Sun: map 0->7, and empty/daily -> `1234567`; weekly with targetDays -> those days; weekly with empty targetDays: read `HabitsPage.tsx`/old streak code to see the intended meaning before choosing, record as D-26). Stored `streak`/`longestStreak` are ignored (compared in the report). `isArchived` -> `archived`. No `reminderTime`, no `shieldsAvailable` in `Habit` (check `habitSkipLogs`/other types for shields and challenges before T01 finalises columns; `reminder_time` column is therefore optional, add only if the old UI has it). `HabitCompletion.date` is a string, duplicates possible: dedupe.

### 7.3 Notes (affects P5-T02..T04, D-2)
Old `Page` (table `pages`, not `notes`): `content` is **Markdown text**, `tags: string[]` (strings, not ids: mapper creates/reuses `tags` rows by name), `icon` emoji, `color`, `isPinned`, `linkedTaskIds`, stored `wordCount` (ignored, derived), plus `noteVersions` and `noteFolders` tables. Revised D-2 default: since the source is Markdown, the safest lossless import is canonical `body_format='markdown'` first; P5-T01's editor spike must test Markdown<->editor round trip, and the final choice is: store Delta only if the spike proves Markdown->Delta->Markdown is lossless for headings, lists, checklists, quotes, code, divider on the old fixtures, otherwise keep Markdown as the stored format and convert at the editor boundary. The `body_format` column supports both. Read `components/notes/BlockEditor.tsx` and `EmbedBlock.tsx` in the old repo for the embed syntax the Markdown carries, and port its link syntax to `link_extractor`.

### 7.4 Plan edits implied (apply when building)
- P6-T03: `savings_contributions.account_id` nullable; add `synthetic_opening BOOL` default false; `debt_repayments.account_id` already nullable.
- P6-T01: `Ledger` contribution/repayment effects skip null accounts; add `fromLegacyDouble` rule above.
- P6-T07: replace its oracle paragraph and reconcile columns with 7.1 items 7-9; D-11 as revised.
- P6-T02/T14: budget semantics default stays D-13 (new month-aware); the imported-budget "spent" parity test additionally asserts that for the CURRENT month the new `BudgetStatus.spent` equals the old `spendMap` value for each category (old math ignores account, includes all expenses, same as new, except voided/superseded which do not exist in imported data).
- New decisions: D-24 (charges without chargesAccountId are dropped and reported), D-25 (imported repayments never move balances), D-26 (weekly habit with empty targetDays).
