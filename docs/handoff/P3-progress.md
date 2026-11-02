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

## P3-T14 Android foreground service for focus (done in code; device-unverified)

Files: `notifications/focus_presence.dart` (interface `FocusPresence`, `FocusPresenceView`, button ids, `NoFocusPresence`), `android_focus_presence.dart` (Android), `fake_focus_presence.dart` (tests), `features/focus/focus_presence_sync.dart` (builds the view from a `FocusTimer`, dedupes, retries), `focusPresenceProvider` in `notification_providers.dart`, wiring in `FocusController` (`_syncOutside` runs next to the phase-end alert at every transition and launch), button routing in `NotificationActivationListener`. ARB prefix `fgs` (7 keys, appended at the end).

- **Approach (D6, the P0 spike):** the notification plugin the project already uses, `flutter_local_notifications` 22.3.3 (pinned in `pubspec.yaml`, no new dependency, no Kotlin written), through `AndroidFlutterLocalNotificationsPlugin.startForegroundService` / `stopForegroundService`. The plan's default `flutter_foreground_task` was not taken: the spike already chose the notification plugin, a second plugin that owns its own service and notification channel is more native code for the same result, and this one has the chronometer and action buttons the notification needs.
- **Manifest:** `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_SPECIAL_USE`, `POST_NOTIFICATIONS` (already there for reminders), and `<service com.dexterous.flutterlocalnotifications.ForegroundService foregroundServiceType="specialUse" stopWithTask="false">` with the `PROPERTY_SPECIAL_USE_FGS_SUBTYPE` property (`focus_timer`). targetSdk is Flutter's (36), so a type is mandatory; no standard type fits a timer (`shortService` ends after about three minutes, `health` and `mediaPlayback` would be untrue). The Dart call passes the same type. `android_manifest_focus_test.dart` reads the manifest and the Dart file and fails if they drift apart.
- **Behaviour:** start (idle to running) starts the service; pause and resume update the same notification (running: a countdown the system draws by itself, `when` = phase end, `usesChronometer` + `chronometerCountDown`, so Dart sends no per-second updates; paused: no clock, "{time} left" in the body, button Resume); skip, a phase change, a settings change and the end of a phase with auto-advance off ("waiting", End only) update it; stop, end of session and the long-absence review stop it. Launch re-shows or stops it (`force`), so a service orphaned by a crash is removed and a running session's service comes back. Low-importance channel `focus_session`, no sound, ongoing, `START_NOT_STICKY` (the plugin's service dereferences its start intent, a sticky restart would crash it).
- **Buttons:** Pause, Resume and End session carry `showsUserInterface: true`, so a tap reaches the main isolate (`onDidReceiveNotificationResponse`, also `launchActivation` on a cold start) and then `FocusController.pause/resume/stop`, which are idempotent. A background-isolate handler would have no controller and no open database. Cost: a button tap brings the app to the front.
- **Best effort:** a refused start (Android 12+ forbids starting a foreground service from the background) returns false and the next transition retries; it never touches the timer or the phase-end alert.
- **Windows:** `NoFocusPresence`; nothing changes.
- **Tests (20):** `focus_presence_test.dart` (17: view per state, sync dedupe/force/retry, controller start/pause/resume/stop/phase change/restart/stray service/refused start, the three buttons through the activation listener, no-op off Android) and `android_manifest_focus_test.dart` (3). `focus_harness.dart` gained `presence:` and `seed:`.
- **Not verified:** everything native (service start, the notification, button taps, background survival). Steps: `OWNER-CHECKLIST.md` section J. The first thing to check is that the debug APK builds and a session starts without a crash.
- **Deviation:** the plan says Pause and End "routed back to FocusController" and "restart-safe (state lives in the DB)": both hold. The plan's chronometer-style display is a countdown to the phase end; after the end with a dead app it counts up until the app is opened (no hook to stop it without Dart).

## P3-T18 P3 hardening (done)

New files under `apps/taskflow/test/hardening/`: `hardening_support.dart` (opens a screen in the real route tree on the focus harness's Monday 2 Nov 2026 with time-shaped data: overlapping blocks with long titles, a block at 23:00, a repeating task, finished focus sessions; the semantics scan; `tabWalk`), `p3_narrow_scale_test.dart` (56), `p3_semantics_labels_test.dart` (26), `p3_focus_order_test.dart` (11), `p3_states_test.dart` (36). Total 129.

- **Narrow and scale (56):** calendar week, calendar month, daily plan, energy zones, tasks board, tasks table, quick capture with all parse chip kinds, focus hub idle and running, focus history, mini bar over Tasks, each at 360 px wide and 2x text, both platform kinds, light and dark (44); the empty-data case of five screens on both platforms (10); the table at 1024 px, 2x text (2).
- **Semantics (26):** the P1 scan (no tappable, toggleable or typeable node without a name) on the same screens at 412x915 and 1280x800, plus the focus settings sheet and the empty screens, plus a test that the scan can fail. Nothing nameless was found.
- **Focus order (11):** Tab walks every P3 screen on desktop in reading order (no stop off screen, at most the one wrap backwards, a second column may start higher), no stop on the empty toast region, quick capture keeps Tab inside the dialog and Escape asks before it discards.
- **States (36):** for calendar week and month, plan (grid and list), energy zones, board, table, history: a failed load shows "Try again" and a titled error, never the exception text; a pending load is neither an error nor the screen's empty text (no false zero); the focus hub shows "The timer could not be loaded" and the mini bar shows nothing; a retry that now succeeds clears the error.

### Bugs found and fixed

1. **Calendar week overflowed on a phone** (RenderFlex 91 px at 360 px wide, 2x text; at 1x the grid had only 175 px). The header can take 45% of the page and the grid's own header and all-day row did not fit in what was left. `CalendarScreen` now scrolls the page when the screen is shorter than `minPageHeight(textScale)`, and `TfTimeGrid` caps its header at 60% of its height and scrolls it (so no size can overflow). Tests: `time_grid_test` (a 40 px grid at 2x; fails without the cap), narrow matrix.
2. **Tasks table: the tags cell overflowed** (145 px right at 2x text, the cell is fixed width). The badges now scale down to fit (`FittedBox`).
3. **Keyboard trap on every desktop page.** The empty toast region (`TfToasts` focus scope) was a Tab stop that Tab could not leave, so the last control of a page was followed by an invisible stop and Tab never wrapped. It is skipped until a toast exists (`toast.dart`). Found by the capture dialog test; the P1 focus-order test (which stopped at the trap) now cuts the walk at the top bar's New button, the new end of the cycle.
4. **Board Tab order:** every column's "Add task" footer was visited before any card (the cards are built lazily after layout, and the shell's tree-order policy follows build timing). `TfKanbanBoard` now orders columns explicitly (column by column, cards then footer).
5. **Week grid Tab order:** the blocks were visited before the day header and the all-day items (the scrolled body's group sorted geometrically above the header). `TfTimeGrid` names the order: header, then hours.
6. **Energy zones Tab order:** Add and Use the default profile were visited before the zone rows (each row builds in a `LayoutBuilder`). Order is named.

### Not fixed / known (big ones)

- **Desktop shell: the top bar's New button is the last Tab stop of every page** (it should follow the sidebar). The shell uses a tree-order policy and the button attaches after the page. Ctrl+N is the quick route. Fixing it needs an explicit order in `desktop_shell.dart` (P1 file); not done in this lane.
- **Tab wrap does not scroll a page back to the top** (Flutter's traversal reveals only forwards): with a scrolled page the first control can be off screen after the wrap. Framework behaviour; needs a custom `requestFocusCallback` for the shell's group.
- **The calendar on a phone shows a small grid** even at 1x text (175 px before the page-scroll fix; now the page scrolls and the grid gets at least about 380 px). A compact header (filters behind a menu on Android) is the real fix and is a design decision.
- **Performance** (500 blocks in a week, 3,000 tasks in a month, `EXPLAIN QUERY PLAN` on `watchScheduledBetween`) and the width matrix at 600/1024/1440 beyond the cases above were not added in this pass.
- Keyboard path for plan moves and drag fallbacks are covered by the feature tests (`plan_screen_test`, `week_view_test`), not repeated here.
- Everything in `OWNER-CHECKLIST.md` sections J to O needs the owner's devices.
