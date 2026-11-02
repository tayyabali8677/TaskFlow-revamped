# P3 progress

Current phase P3 (time). Newest entries last. Lane: data layer only (`packages/tf_data`); no `apps/` and no `tf_ui` work here.

## P3-T00 preflight (2026-11-02)

Branch base: P2 sync work merged from `ccr-29c55dca-bt1mvo`; P3-T02 (time logic) and P3-T11 (parser) already in `tf_domain`.

1. `schemaVersion` before this lane: **4** (`_migrateV3ToV4`). P3 takes **v5** (`_migrateV4ToV5`). Dumps v1..v4 exist in `packages/tf_data/drift_schemas/`.
2. P2 mechanism exists: `DriftReplicaStore`, `SyncService`, `SyncSchemaAdapter` (reads the registry), capture triggers (`SyncTriggerInstaller`, generated from `syncEnabledTables`), `TableSpec.syncEnabled`. A new synced table needs a registry entry, not engine code. Recipe: P2 plan section 7.
3. Test harness: `packages/tf_data/test/sync/` (`sim_drift_test.dart`, `support/drift_sim_device.dart` = real repositories on real SQLite, `support/drift_store_harness.dart`, `drift_replica_store_test.dart`, `trigger_test.dart`). Simulator core in `packages/tf_sync/lib/src/sim`.
4. Domain time logic present (P3-T02): `block_layout`, `week_math`, `plan_capacity`, `energy_profile` (`EnergyZone`, `EnergyProfile.normalise`), `focus_timer` (`FocusTimer.toJson/fromJson/restore`, `FocusRecord` with deterministic id), `schedule_entry`. Parser (P3-T11) present.
5. Present: `OccurrenceProjector`, `ReminderPlanner` (tf_domain), `Reminders` table and repository. **Absent in this checkout:** `ReminderScheduler` (P1-T20) and the app-side overlay/picker wiring. Not needed by this lane (data layer); needed by P3-T13 (focus notifications).
6. P3-T17 is **not blocked**: P2 produced a sync engine and a merge harness, so the extension is built in this lane.
7. Skipped by the master plan (scope change 2026-11-02): P3-T19 (import/export mappers for time tables).
8. Images listed in the plan exist under `docs/design/` (S-06, S-21, S-22, S-46, S-47, CV-03, BD-04, F-03). Not used by this lane.
9. Lane order: T00 (this file), T01 (schema v5), T03 (repositories), T17 (sync extension). Each its own commit.
10. Gate used in this lane (CPU limited): `dart analyze --fatal-infos`, format check, and only the tests added or touched plus `migration_test`, `trigger_test`, `schema_test`, `drift_replica_store_test`, one process at a time.

## P3-T01 schema v5 (done)

- `schemaVersion` 5, step `_migrateV4ToV5` (inside the one upgrade transaction). Dump `drift_schemas/drift_schema_v5.json`, generated `test/generated_migrations/schema_v5.dart`, regenerated `database.g.dart`.
- `tasks.scheduled_start_minute` (nullable, CHECK 0..1439). **There is no separate blocks table**: a time block is `scheduled_date` + `scheduled_start_minute` + `estimate_minutes` (plan T01). Moving a block is one Class 1 field edit.
- `focus_sessions` (Class 2 appendOnly, sync-enabled, every measured column in `immutableColumns`, NO foreign key and NO dependency edge: history outlives its task). `energy_zones` (Class 1, sync-enabled, standalone). `focus_timer_state` (LOCAL-ONLY singleton `id = 'singleton'`, not backed up).
- Migration back-fills a field clock (= row hlc) for the new `tasks` column on every existing task and queues nothing. The trigger installer and `rebuildSyncCapture` now skip enabled tables that do not exist yet, so an upgrade passing through v4 on its way to v5 works.
- Backup: both synced tables travel automatically (registry-derived); `focus_timer_state` is in `backupExcludedTables`; `backupMigrations[4]` upgrades v4 backups.
- Handshake: the sync schema version is `db.schemaVersion`, so the bump to 5 is the handshake bump (there is no separate `syncSchemaEpoch` constant in the code). A v4 build in a v5 group is `blocked` until it updates.
- Existing tests updated: schema (version), trigger (enabled set), migration (fresh vs upgraded now compare at v5; trigger count 44), audit_migration, sync_service (skew test), backup_v2_restore, `random_db` (constraint-aware values for the new columns).

## P3-T03 repositories (done)

Files in `packages/tf_data/lib/src/repository/`, all exported from `tf_data.dart`:

- `scheduling_repository.dart` `SchedulingRepository`: `scheduleBlock`, `moveBlock`, `resizeBlock`, `unschedule({keepDate})`, `undo(ScheduleChange)`, `watchScheduledBetween`, `watchUnscheduledFor`, `dayDensity` / `watchDayDensity` (tasks by scheduled date, else due date, plus open recurring occurrences via `OccurrenceProjector`; weights 5..1). **Deviation:** a separate repository instead of additions to `task_repository.dart` (hot file, parallel lanes). Overlapping blocks are allowed. A write that changes nothing is not stamped. Undo is guarded by the hlc the change left on the task (`ScheduleUndoRefused` when the task changed or was deleted since).
- `focus_session_repository.dart` `FocusSessionRepository`: `append` / `appendAll` (idempotent by deterministic id `uuidv5(device|FocusRecord.id)`, never revives a deleted session), `watchRange`, `totalsByDay`, `timeLoggedSeconds`, `streak(today:)`, `delete` / `restore(expectedHlc)` through `TombstoneService`.
- `focus_timer_state_store.dart` `FocusTimerStateStore`: `read`, `commit(step)`, `transition(op)`, `recover(now)` (state and finished-phase rows in one transaction; replays are no-ops), `clear`. `FocusSettingsStore` over `device_preferences` (`focus.settings`, `focus.daily_goal_minutes`, default 120). The store is on the `no_raw_delete_test` local-only allowlist.
- `energy_zone_repository.dart` `EnergyZoneRepository`: `profile` / `watchProfile` (normalised, so a merged overlap is repaired on read), `seedDefaultIfEmpty` (deterministic ids so two installs merge as one; an emptied profile stays empty), `replaceProfile` (validates, refuses overlap with `EnergyZoneOverlap`, updates in place, one transaction), `removeZone` / `restoreZone` (overlap-checked inside the restore transaction).
- `time_ids.dart`: the frozen namespace and the two id functions.

For the app lane (P3-T13): call `FocusTimerStateStore.recover(nowMs)` at launch; `FocusRestore.recovered` drives the "recovered" banner; route every timer action through `transition`; schedule the phase-end notification from `FocusPhaseStarted` events.

## P3-T17 sync extension (done)

The P2 recipe (plan section 7) for the three tables:

1. Classify: `focus_sessions` Class 2 appendOnly, `energy_zones` Class 1, `focus_timer_state` local-only (registry; `schema_test`).
2. Schema: SyncColumns, indexes on `deleted_at` and `hlc`, partial list indexes; no foreign keys (sessions keep history, zones are standalone).
3. Identity: sessions `uuidv5(device|startedAt|task|kind)` (device-scoped on purpose, so no registry `naturalKey`); default zones `uuidv5(start)` so two installs that seed merge as one; everything else `Uuid.v7()`.
4. Edges: none for the new tables (asserted both ways in `schema_test`); `tasks.scheduled_start_minute` rides the existing task row.
5. Repositories stamp and tombstone like the rest (`scheduling_repository_test`, `focus_session_repository_test`, `energy_zone_repository_test`; `no_raw_delete_test` holds).
6. Descriptor: `SyncSchemaAdapter` needed no change (it reads the registry); `focus_sessions` lists every measured column in `immutableColumns`. Store tests in `test/sync/drift_store_time_test.dart`: title edit vs reschedule from two devices, immutability anomaly, impossible rows parked, no echo into the outbox, GC purge.
7. Migration: the v5 step back-fills the new task column's clocks; triggers regenerate; the handshake uses `db.schemaVersion` (5).
8. Simulation: `DriftSimDevice` gained `sched`, `move`, `resize`, `unsched`, `focus`, `focus-del`, `zones-seed`, `zones-cut`. `driftScenario` appends time ops from an independent random stream (`seed * 104729 + 31`), so every older op of every seed is unchanged. 200 seeds x 3 devices and 12 seeds x 5 devices pass with the time tables enabled, with extra per-device checks (no overlap in the visible profile, no session in conflict, no block outside the day, no duplicate session). Eight named scenarios, two oracle-can-fail tests and a test that the random scripts reach all three tables. Replay with `SIM_SEED=n`.
9. Class-specific: Class 1 (different fields of a block or a zone survive), Class 2 (union per device, a changed measured value is refused, delete reaches everyone).
10. GC: the registry-driven tests cover the new tables; a session tombstone is purged in `drift_store_time_test`.
11. Files: none. 12. UI: none. 13. Phase exit needs the owner's devices (runbook conflict script for the task time fields, `focus_sessions`, `energy_zones`): not run here.
14. Docs: this file and `packages/tf_data/README.md`.

Open risks: a v4 build in a v5 group is blocked until it updates; two devices that cut the energy profile differently converge on rows that overlap and are only repaired on read (the next save writes the repaired shape); a profile cleared on one device while a never-synced device seeds the defaults can bring the default zones back.

## P3-T05 calendar week (done; app lane, `apps/taskflow`)

Files in `features/calendar/`: `calendar_model.dart` (pure: items, day packing through `layoutDay`, totals, density), `calendar_providers.dart` (view state kept in a provider so the week survives a tab switch; live task, focus and series streams folded into one `AsyncValue`), `schedule_actions.dart` (every write of a task's place in time), `week_view.dart`, `block_dialogs.dart` (create dialog, block editor sheet), `calendar_grid.dart`, `calendar_labels.dart`, `calendar_screen.dart` (replaces the placeholder). DI for the time repositories is `di/time_providers.dart` (a new file so the lane does not edit `providers.dart`). ARB prefix `cal`.

- Writes: `SchedulingRepository` only, under `runWrite`; the grid never moves a block itself, so a failed write leaves it where it was and the standard "put back" toast shows. A write that changed something shows an Undo toast; the Undo is `repo.undo(change)`, guarded by the task's clock, and declines with the standard "changed since" message otherwise. Drag-to-create makes the task and its block, and removes the task again if the block write fails.
- Shows: tasks (timed block, or all-day when only dated), open occurrences of repeating tasks (timed when the series has a due time; never draggable), work phases of focus sessions as neutral read-only blocks. Filters: tasks, repeating, focus (habits arrive with P4).
- Columns by the width the screen has: 7 from 900, 3 from 560, else 1 under a week strip. Android: tap an empty slot to add, long-press a block to move it, tap a block for the editor sheet (time, length, done, take off calendar).
- **Deviation:** added `SchedulingRepository.watchOnCalendarBetween` in `tf_data` (tasks by scheduled day, else due day). The existing queries cover only scheduled dates; the all-day row and the month grid need due dates too. Tested in `scheduling_repository_test.dart`.
- **Deviation:** first day of week is a provider that returns Monday; the setting ("switch first day of week") is not built (D20 storage decision).
- **Deviation:** desktop tap on a block opens the task detail (as the spec says); the block editor sheet is Android only. Desktop resizes by dragging the bottom edge or Shift+Arrow.
- **Test note:** under `flutter_test`, two database operations in one `tester.runAsync` can deadlock when live streams are mounted (the second waits for the connection while a stream refresh waits for a pumped frame). Fixtures do one operation per `h.write` (see `test/features/calendar/calendar_harness.dart`).

## P3-T06 calendar month (done)

`month_view.dart`, `day_detail_panel.dart`, the week/month switch in `calendar_screen.dart`, and the typed route `CalendarRoute` (`/calendar?view=month&date=2027-01-15`; both parts optional, a bare `/calendar` keeps what was last shown). ARB prefix `cal` (same block).

- Cells degrade titles (from 112 px) to a count (from 56 px) to dots. Density tints a cell and is spoken in its label ("light load" to "very heavy load"); the overdue marker is a past day with open work. While loading the grid still draws and the summary says nothing (no false zero).
- Selecting a day moves the anchor only. The day panel lists the day's tasks with their times, offers Add task (the full task form, due that day) and, per task, "Move to another day" (date picker). Dragging a task from the panel onto a cell is the pointer version. D19 holds: a timed block keeps its time and changes its scheduled date, a scheduled all-day task changes its scheduled date, a due-only task changes its due date. Undo is guarded by the task's clock.
- Desktop at 900 px and up: the day panel beside the grid; narrower: under it, in one scroll.
- **Deviation:** the month's "completion indicator" and "habit dots" of the spec are not built (no completion data in the month query; habits are P4). Density, count and overdue are.
- **Deviation:** dragging a task straight out of a month cell is not built (cells show titles, not draggable chips); the source of a drag is the day panel. Every move also has the "Move to another day" button.

## P3-T08 energy zones, minimal S-88 (done)

`features/plan/energy_zones_screen.dart`, `energy_providers.dart` (seeds the default profile on first read, then streams), `energy_labels.dart` (level names, the grid's zone bands). Route `EnergyZonesRoute` (`/plan/energy`, inside the Calendar branch) and a Settings row under a "Planning" heading. ARB prefix `energy`.

- A 24-hour bar (read-only) and a list of ranges: level (segmented), start and end (time fields), remove. Add zone puts a one-hour zone in the first free stretch (disabled with a reason when the day is full); "Use the default profile" writes the defaults. The current zone is named from the clock.
- Overlap is prevented: an edit that would overlap, or end before it starts, writes nothing and shows a banner naming both zones. Remove has a guarded Undo (`restoreZone` with the delete's clock; declines when the hours were taken meanwhile); reset has a guarded Undo (declines when the profile changed since).
- **Deviation:** no drag editing of the bar (the plan asks for it on desktop); the list is the editor on both platforms. The bar is a display. An end at 24:00 is shown as 12:00 AM and kept until another time is picked.
- The back button goes to the Calendar until the daily plan lands (T07 switches it to the plan).

## P3-T07 daily plan, time blocking (done)

`features/plan/`: `plan_screen.dart`, `unscheduled_list.dart`, `capacity_summary.dart`, `plan_model.dart` (pure: capacity, visible range, priority tabs, drop geometry), `plan_providers.dart`. Route `PlanRoute` (`/plan?date=`, Calendar branch); the Calendar header has "Plan this day" and the energy editor's back button returns here. ARB prefix `plan`.

- One day on the time grid with the energy zones behind it (the zone the clock is in is marked current) and the now line. Shows only what has a time: a task that only has a day is in the list, not in an all-day row. Visible hours 06:00 to 22:00, widened to whole hours around any block outside them.
- Candidates (open tasks due on or flagged for the day, no start time) under All / High / Medium / Low tabs. Placing: drag a row onto the grid (the drop minute comes from the pointer, the scroll offset and the grid's pixels per minute, snapped to 15), or select the row and then press a half-hour slot (place mode; keyboard and touch). The task's estimate sizes the block. Drag or arrow-key a block to move it, drag its lower edge or Shift+Arrow to resize it (this edits the estimate), open it for a typed time and length or "Back to the list" (clears the time, keeps the day). All through `ScheduleActions` (guarded, Undo).
- Capacity is a label, a figure, what it is compared with and a bar (no ring, no stat-card row): planned time against the 09:00 to 17:00 window, free or over, a warning banner when over-committed, a line for double-booked minutes and one when more peak-energy time is planned than exists. Android: the list is behind an "Unscheduled (n)" button in the header and opens as a sheet; picking a row switches the grid to place mode.
- **Deviation:** the working window (09:00 to 17:00) is a constant; a setting is a later task. "Auto-fill" is omitted, as the plan's default says.
- **Deviation:** the plan's motivational quote and the "Items scheduled" and "Free time" tiles of the image are omitted (README: do not copy the images); the same figures are in the capacity block.

## P3-T09, T10, T12 app lane: board, table, quick capture parse chips (done)

Commits: board (T09), table (T10), capture chips (T12), each with its tests.

- **View modes**: `TasksViewMode` list | board | table, remembered per device (`view.tasks.mode` in `device_preferences`). Smart view, filters, selection, bulk bar and inline add are shared by all three (`tasks_screen.dart`).
- **Board** (`features/tasks/board/`): six status columns (not started, pending, in progress, on hold, completed, cancelled). A drop, Alt+arrows or the card menu "Move to column" calls the new `TaskRepository.moveTo` (status + place in one transaction, guarded by the hlc of the card as drawn; `TaskChangedElsewhere` is refused with a toast) and shows an Undo toast backed by `undoMove` (guarded by the hlc the move left). Done and Cancelled come from `watchRecentlyClosed` (last 14 days, the list's filters, not the smart view). Order inside an open column is the manual order (position, per project list).
- **Table** (`features/tasks/table/`): task, project, tags, priority, due, estimate, status, subtasks. Header sort (asc, desc, none) and column widths stored per device (`view.tasks.table.sort`, `view.tasks.table.widths`). Enter or double click edits status, priority, due and estimate through `TaskActions.applyPatch`. Below 1024 px the list is shown with a note.
- **Capture** (`features/capture/capture_interpret.dart` is the pure rule set): detected tokens apply unless rejected; ambiguous ones (a time like "at 5", a project that fits two names or none) apply only after a choice; rejected words stay in the title; a time alone means today; the title is never empty (Add refuses and says why). `TaskDraft.category` was added to the coordinator for `#category`. A repeat phrase offers `openRecurrenceForm(prefill:)` after the save.
- **tf_data additions**: `moveTo`, `undoMove`, `watchRecentlyClosed`, `TaskMoveResult`, `TaskDraft.category`; tests in `task_board_moves_test.dart`.
- **Not built / deviations**: no Repeat column in the table (repeating tasks are series, shown as occurrences in the list only, not in the table or board); no hide or reorder of table columns; the board page scrolls vertically (header, then the board) instead of pinning the header; the inline add leaves a repeat phrase in the title (no chip to offer it).
## P3-T13 focus controller (done; app lane, `apps/taskflow`)

`features/focus/focus_controller.dart`, `focus_notifications.dart`, `focus_model.dart`. DI: `focusTimerStateStoreProvider`, `focusSettingsStoreProvider` in `di/time_providers.dart`. ARB prefix `fnotify`.

- `FocusController` (AsyncNotifier, not auto-disposed) drives the pure `FocusTimer` with the injected `clockProvider`. Every command (`start`, `pause`, `resume`, `skip`, `stop`, `settle`, `applySettings`) runs through `FocusTimerStateStore.transition`, so the stored row and the recorded phases move in one transaction; commands are serialised so a phase-end settle and a tap never interleave. Remaining time is `phaseEndsAt - now`, never counted.
- Launch (`build`) and `resync()` (app resumed) fast-forward the stored timer. Phases are recorded once (deterministic ids). The "restored" notice is kept only when `phasesCompleted > 0`. More than `focusAutoCreditLimit` (4) focus sessions in one absence is not credited silently: state carries a `FocusReplayPrompt` (nothing runs, nothing is recorded, no timer or notification) until `resolveReplay(credit: true|false)`.
- One one-shot timer for the end of the running phase (cancelled on pause, stop and dispose). The UI digits are driven by `focusNowProvider` (auto-disposed): it wakes on whole-second boundaries of the absolute end (`msUntilDigitsChange`), so it does not drift, and does not run while paused, idle or unwatched.
- Notification: one OS id (`focusNotificationId`), scheduled for the end of the running phase through the `NotificationScheduler`, replaced on every change, cancelled on pause, stop and review; payload `taskflow://focus` opens the hub (`NotificationLink` has a `focus` host). Best effort: a refused permission never stops the timer. **Only the current phase end is scheduled**: with auto-advance and the app closed, the person gets one alert, not a chain.
- Tests: `test/features/focus/` (`focus_model_test`, `focus_controller_test`) on a real in-memory database, a clock derived from the test's fake time, and the fake scheduler; restart is a second container over the same database. `pump_app.dart` gained a `scheduler:` parameter (the default overrides could not be overridden again).

## P3-T15 focus hub and history (done)

`focus_screen.dart` (hub), `timer_panel.dart`, `task_picker.dart`, `focus_settings_sheet.dart`, `today_panel.dart`, `focus_session_tile.dart`, `focus_history_screen.dart`, `focus_history_model.dart` (pure), `focus_stats_providers.dart`, `focus_actions.dart`, `focus_labels.dart`, `focus_loading.dart`. Routes `FocusRoute` (`/focus?task=<id>`) and `FocusHistoryRoute` (`/focus/history`, a child of the Focus branch). ARB prefixes `focus`, `fhist`.

- Hub: large `TfTimerDisplay`, task picker (idle only; a link's task is preselected, or offered as a "Switch" with a replace confirmation while a session runs), cycle line, recovered banner (dismissible), long-absence review card (Count N sessions / End without counting), today's focus time against the daily goal, session count, streak, today's session list. Desktop at 960 px and up puts today beside the timer.
- Settings sheet: presets, three lengths, long break every N, auto-advance, daily goal; Save disabled with a reason when a length is outside 1 minute to 4 hours.
- Sessions: work phases only are listed (breaks stay in the table for the calendar and recovery). Delete goes through `FocusSessionRepository.delete` and shows an Undo that calls `restore(expectedHlc)`; it declines with the standard message when the row changed since.
- History: 7, 30 and 90 days; sessions grouped by the day they started with a total per day; total, best day, streak, focus time by task.
- **Deviation:** no ambient sound, breathing, binaural, blocker or scheduled blocks (P7, omitted not disabled). No weekly totals, no filter by project, no estimate accuracy, no charts, no export in history. No "keep the screen on" option (needs a plugin). The task detail "time logged" slot, the task row context menu and the palette command are not wired; `FocusRoute(taskId:)` is the link they should use.
- **Deviation:** loading is a still line of text, not a skeleton: a skeleton animates for ever, and tests that settle without giving the database time (the shell and router suites visit every destination) then never settle.
- Streak is one aggregated stream over 400 days (`streakOf`), so a session synced in for an earlier day moves it.

## P3-T16 floating focus widget (done)

`shell/focus_overlay.dart` (`FocusMiniBar`), mounted by both shells. ARB prefix `fmini`.

- Android: inside the Scaffold's `bottomNavigationBar` column, above the navigation row. The add button floats above the whole bottom bar, so bar, navigation and add button cannot overlap (rect assertions at 360x640 and 412x915, 1x and 2x text). Desktop: along the bottom of the content column, in flow, so it covers nothing.
- Shows phase, task (or "Session restored"), digits, pause or resume (or "start next phase" at zero), stop; the name area opens the hub. Hidden when idle and on the hub itself. A pending long-absence question shows "Review your focus time" and no time, never a wrong one. Re-reads the stored timer when the app resumes.
- **Deviation:** desktop is a full-width bar, not a draggable, collapsible panel with a remembered position (an in-flow bar cannot cover a primary action, which was the requirement). Toasts on Android are still lifted by the fixed `androidToastBottomInset` and can cover the bar for a few seconds.
- Not built here: T14 (Android foreground service), scheduled separately. Owner-only: real notification delivery with the app minimised or closed, the Android background and lock-screen behaviour.
