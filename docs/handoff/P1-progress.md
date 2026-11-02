# P1 progress

Current phase P1 (daily driver). Newest entries last.

## P1-T06 tf_ui wave A: overlays and states (done)

Done: dialog (confirm, destructive with counts, typed, unsaved, blocking progress), adaptive panel, sheet, menu and context menu, toast host, banner, five empty kinds, three error levels, skeleton and progress bar, overlay scope with modal queue and focus return, `test/support/render_png.dart` and `test/render`. tf_ui: 422 tests, analyze and format clean, `verify_tokens.py` 91 pass.
Next: P1-T07 (pickers and task components) can build on `showTfMenu`, `showTfSheet`, `showTfPanel`. The app must mount `TfOverlayScope` in `MaterialApp.builder` (P1-T08) and pass a bottom inset if a FAB or bar sits at the bottom.
Half-finished: none. Deviations in DEVIATIONS.md (P1-T06).
Current phase: P1 (daily-driver time). P1-T01 (schema step) is done; T02 onward are not started.

## Done

- **P1-T01 schema step (v2 -> v3), `packages/tf_data` only.** `schemaVersion` is now 3.
  - `tasks`: `start_date`, `due_time_minute` (CHECK 0..1439), `estimate_minutes`, `is_someday`, `is_pinned`, `is_archived`, `is_template`, `category`, `legacy_json`.
  - `projects`: `status` (default `active`, backfilled to `archived` where `archived = 1`), `icon`, `legacy_json`. `areas`: `description`, `legacy_json`. `subtasks`, `recurrence_rules`: `legacy_json`. `recurrence_rules.paused_at` (D8).
  - `import_records.mapping_version` (backfilled from the writing run).
  - New `reminders` (Class 1, FK tasks RESTRICT, edge `tasks -> reminders` cascadesTombstone, partial unique `uq_reminders_identity`) and `reminder_registrations` (LOCAL-ONLY, no FK on purpose, partial unique on `os_id` while `registered`).
  - Indexes: `idx_tasks_due_date`, `idx_tasks_project_position`, `idx_tasks_status` (partial, live rows), FK/deleted_at/hlc indexes for `reminders`.
  - Dumps `drift_schemas/drift_schema_v3.json`, generated `test/generated_migrations/schema_v3.dart`, regenerated `database.g.dart`. CI "generated code is current" already covers `lib`, `drift_schemas` and `test/generated_migrations`, so no CI change was needed.
  - Backup: `backupMigrations[2]` upgrades v2 backups (new columns defaulted, new tables empty).
  - Tests: v2 -> v3 migration test (seeded v2 rows incl. import ledger, archived project, tombstone), fresh == upgraded index comparison, v1 walks both steps, schema_test v3 group.
- Skipped on purpose: `legacy_id` columns (the P0 importer reuses legacy UUIDs as primary keys).

## Next (what later tasks must consume)

| Column / table | Consumer |
|---|---|
| `tasks.is_template` | T02 (repositories): EVERY task list, count, smart view and search query filters `is_template = 0`. The importer (T24, importer v2) must SET it on recurring-template host tasks; the v2 -> v3 migration (and `backupMigrations[2]`) already backfills `is_template = 1` for hosts the P0 ledger recorded under `recurringTasks.host`, so T24 only has to set it for newly imported hosts. Never infer it from "has a rule". |
| `import_records.mapping_version` | T24: write it in `ImportLedger` and re-apply records whose version is below the current mapping version (P0 DEVIATIONS item). Rows from before v3 carry their run's version. |
| `projects.status` / `archived` | T02 project repository: keep `archived` mirrored (true iff status = archived), D12. |
| `recurrence_rules.paused_at` | Recurrence repository and planner: a paused rule plans nothing. |
| `reminders`, `reminder_registrations` | Reminder planner and notification service; registration status feeds S-24. Modes: `at_due`, `before_due`, `absolute`. Registration status: `registered`, `failed`, `cancelled`, `fired`. Validated in repositories (no CHECK, like other enum text columns). |
| `legacy_json` columns | T23 export and T24 importer v2: round-trip opaque. |
| `tasks.category` | T24 importer mapping of the old `category`. |

## Audit follow-ups (done)

- `onUpgrade` runs every step inside one `transaction(...)`: Drift does not wrap it and only writes `user_version` afterwards, so a mid-upgrade failure used to leave a half-migrated database that failed forever with "duplicate column". Test: a sabotaged v2 file database fails, keeps its exact schema and `user_version`, and succeeds on retry.
- `reminder_registrations` is in `backupExcludedTables` (a restored "registered" row would lie about this OS). The reminder reconciler must re-register from `reminders` on launch.
- A v2-format backup restores into v3 (status follows archived, hosts flagged, foreign_key_check empty): `test/backup_v2_restore_test.dart`.

## Half-finished

Nothing. `ImportWriter` needed no change (it upserts by named companion columns; new columns take their defaults).
## P1-T05 Domain additions (tf_domain): done

New pure-Dart files under `packages/tf_domain/lib/src/`, all exported from `tf_domain.dart`:
`tasks/{smart_view,due_label,position,task_number,task_snapshot}.dart`,
`recurrence/occurrence_projector.dart`, `reminders/reminder_planner.dart`,
`search/search_source.dart`, `value_objects/local_moment.dart`.
Tests: 377 total in tf_domain (new: smart_view, task_misc, occurrence_projector,
reminder_planner, search_source), green under TZ=UTC, Asia/Karachi and
Pacific/Kiritimati. Line coverage of the new files is 100%.

How the other tasks consume it:
- T02: map a task row to `TaskSnapshot`; `SmartView.x.rule` is data
  (`dueAfterDays`, `dueOnOrBeforeDays`, `orScheduledToday`, `orUndatedNotInbox`,
  `orSomedayFlag`, `orOnHold`, `excludeSomedayFlag`, `isInbox`) so the SQL
  translation can be generated from it, and `rule.matches` is the oracle for
  the fixture-matrix tests. `Position` is the gap allocator for `reorder`.
- T19: `OccurrenceProjector.project(binding, template, from, to, overrides)`.
- T20: `ReminderPlanner.plan(...)` returns `PlannedNotification` with a stable
  31-bit `id`; `ReminderSpec`, `RecurrenceBinding` and `QuietHours` are the
  input value types (tf_data maps rows to them).

Not done / for the schema lane: `ReminderSpec` and `TaskSnapshot` are my
guesses at the T01 row shapes; adjust the mapper, not the planner, if T01 differs.

## P1-T02 Task repository: done

`packages/tf_data/lib/src/repository/task_repository.dart` + new `task_queries.dart` (value types `TaskFilter`, `TaskSort`, `TaskGroupBy`, `TaskPatch`, `BulkResult`/`BulkFailure`, and `snapshotOf`/`taskCreatedAt`). Tests: `test/task_repository_queries_test.dart` (35 tests; tf_data total 274, green under TZ=Asia/Karachi too; apps/taskflow 169).

API: `create`/`update` take all v3 fields; `watchSmartView`, `watchById`, `countsBySmartView` + `watchCountsBySmartView`, `watchForProject`, `search`, `complete`/`reopen`/`setSomeday`, `bulkUpdate`, `reorder(id, afterId, beforeId)`, `duplicate`, `deleteCounts`. Existing Today methods unchanged in signature.

For T08/T09: a smart view is SQL prefilter + `SmartViewRule.matches` in Dart as the oracle, so lists and counts cannot drift from tf_domain. The Inbox 24h window is evaluated at emission time; a list does not re-emit when a task ages out of it (re-query on a day tick / app resume).
`TaskFilter.includeClosed` only affects `watchForProject`. Search excludes archived unless `includeArchived: true`.
## P1-T04 Recurrence and reminder repositories (tf_data): done

New in `packages/tf_data/lib/src/repository/`, exported (appended) from `tf_data.dart`:
`recurrence_rule_repository.dart` (`RecurrenceRuleEntry{id, taskId, rule, pausedAt}`; `create/update/pause/resume/delete/find/forTask/watchForTask/listAll/watchAll`; one live rule per task, `StateError` otherwise),
`recurrence_override_repository.dart` (`upsert(ruleId, date, {status, rescheduledTo, priority, notes})` with id `recurrenceOverrideId(ruleId, date)`, revive-on-collision; `clear` = soft delete; `forRule/watchForRule` return domain `OccurrenceOverride`),
`reminder_repository.dart` (`setForTask` diff-based, `listForTask/watchForTask`, `loadPlanInput()` (-> `ReminderPlanInput(...).plan(now:)`, for `ReminderPlanner`), `markDismissed`; `ReminderRepository.specFromRow` -> `ReminderSpec`),
`reminder_registration_store.dart` (`ReminderRegistration`, `RegistrationStatus`; local-only: `upsert/find/markStatus/listAll/watchAll/forReminder/byStatus/firingBetween/applyBatch/replaceAll/deleteForReminder`, no stamping).
Also `RecurrenceRule.endDate` getter added in tf_domain (additive).
Tests: `test/recurrence_repositories_test.dart`, `test/reminder_repositories_test.dart`; tf_data 278 tests, tf_domain 382, apps/taskflow 169, green (tf_data also under TZ=Asia/Karachi).

How later tasks consume it:
- T18/T19: `RecurrenceRuleRepository.forTask/watchAll` for S-18/S-19; `RecurrenceOverrideRepository.forRule` feeds `RecurrenceSchedule`/`OccurrenceProjector`; complete/skip/reschedule/note are all `upsert` (it REPLACES the four fields; use `modify(ruleId, date, (cur) => cur.copyWith(...))` to keep e.g. status/notes); "clear override" is `clear`. A paused rule: `entry.isPaused`.
- T20: `ReminderRepository.loadPlanInput()` gives the planner its inputs; the reconciler persists to `ReminderRegistrationStore` (`applyBatch` for a diff, `replaceAll` for a rebuild). Re-register from `reminders` on launch (the table is excluded from backups).
- New reminders: the caller supplies the id (`Uuid.v7().toString()`); keep an id stable across an edit to keep the row (and its registrations).
## P1-T03 Organisation repositories: done

All in `packages/tf_data/lib/src/repository/`:
- `project_repository.dart`: `ProjectStatus` (D12, `archived` mirrored), `create(status, icon)`, `update(status, icon)`, `setStatus`, `moveToArea`, `taskCounts(projectId, today)` / `watchTaskCounts` (derived open/done/overdue, excludes templates, archived, tombstoned), `watchGroupedByArea` / `groupedByArea` (empty areas kept, unassigned group last), `watchAll`, `deleteCounts`.
- `area_repository.dart`: `reorder`, `watchWithCounts` / `listWithCounts` (project count + open task count), `unassignProjects`, `deleteKeepingProjects` / `deleteCascading`, `deleteCounts`, `watchAll`, `description`.
- `tag_repository.dart`: `rename`, `TagNameTaken`, `merge` (one transaction, returns `TagMergeResult`), `usageCounts` / `watchUsageCounts` (`TagUsage.tasks`), `deleteCounts`, `watchAll`.
- `task_tag_repository.dart`: `setTagsForTask` (diff, one transaction, `SetTagsResult`), `watchTagsForTask`.
- `subtask_repository.dart`: `toggle`, `reorder(taskId, ids)`, `progress` / `watchProgress` / `progressForTasks`, `watchForTask`.
- Tests: `tag_merge_test.dart`, `project_org_test.dart`, `task_tag_subtask_org_test.dart`, helpers in `test/support/org_helpers.dart`. tf_data: 278 tests (+1 skipped), also green under TZ=Asia/Karachi; apps/taskflow: 169.
- Screens (T11, T13, T14) should call `areas.deleteKeepingProjects(id)` after the consequence text from `deleteCounts` / project count; see DEVIATIONS.

Audit follow-up (T03): D12 import desync fixed (status end-to-end, golden regenerated), tag folding + transactional uniqueness, project create/update refuse non-live areas, usageCounts excludes archived/template, ProjectStatus in tf_domain, source scan test for physical DELETE.
Note (T06 audit): F6 moves keyboard focus into the toast region, Escape returns it; toasts are not in Tab order. Error toasts announce assertively, others politely.

### P1-T02 follow-ups (audit fixes)

- Counts are all SQL; only dated, unfiled, recently-edited Inbox candidates are finished in Dart, reading just id/legacy_json/updated_at. Typical at 10,000 rows: counts ~50 ms, Today list ~30 ms (about 500 overdue). The perf test bounds are 100 ms.
- `Stream.coalesce(window)` (`tf_data/src/util/coalesce.dart`): first event immediately, then at most one per window, always ending on the latest value; injectable `timer` for tests. Applied in the repository to `watchCountsBySmartView` (default 50 ms) and, opt-in via `coalesce:`, to `watchSmartView` and `watchForProject` (default off). **T08:** pass `coalesce: Duration(milliseconds: 50)` for the All view and counts providers; with a window the query itself is re-run once per window, not per write.
- Search, text filters and title sort use `foldText` when the query has non-ASCII characters (Unicode lowercase, Latin accents, Arabic/Urdu variants). ASCII queries stay on SQL LIKE (diacritics-sensitive). `foldText` is not shared with the tag repository (it has no folding yet); move it to tf_domain if tags need it.
- `taskCreatedAt` ignores future timestamps, never exceeds `updated_at`, and only reads well-formed v7 ids (version 7, variant 8-b, hex).

## P1-T07 tf_ui wave B: done

Pickers (date, time, duration, entity single/multi with inline create, colour, icon), adaptive popover/sheet primitive, task row (+skeleton), due label, recurrence summary. tf_ui tests: 455 -> see final run (all green); gate: format, analyze --fatal-infos, verify_tokens (no new colours).
For screens: pass `TfDate` (tf_ui's own y/m/d type; map from `LocalDate`), formatted display text and the `*Labels` objects from l10n. `TfTaskRow` is controlled; swipe callbacks never remove the row (the stream does). Entity picker `onCreate` returns the created `TfEntityOption` (or null on failure). Not built: typed date entry, custom colour, emoji grid, date range selection UI beyond `rangeEnd` highlight, crossing-midnight time, task-row error state (use `TfErrorState.component`).

### P1-T07 audit follow-up

Arabic/Persian digits and am/pm letters parse (`tfNormaliseDigits`); entity picker rows are lazy (5,000 items tested), folds Arabic/Urdu/Latin variants (`tfFoldText`) and refuses near-duplicate creates (`createExists`); compact task row is one line with fixed drop order, hover actions reserve their own width, priority colour only for high/very high; date picker `disabledReason(TfDate)`, dots under the numeral; row spoken label is composed (`completedLabel`). Ctrl+Home/End move the entity list highlight. Tests: tf_ui 816, apps/taskflow 235.
## P1-T08 App plumbing: done (apps/taskflow only)

What exists now (screens T09-T22 build on it; none of them is started):
- **Providers** (`di/providers.dart`, all `keepAlive`): added `recurrenceRuleRepository`, `recurrenceOverrideRepository`, `reminderRepository`, `reminderRegistrationStore`. Per-feature stream providers (auto-disposed): `features/tasks/tasks_providers.dart` (`smartViewTasks(view, filter:, sort:)` [All view coalesced 50 ms], `smartViewCounts` [keepAlive, coalesced], `projectTasks`, `taskById`, `subtasksOf`, `subtaskProgress`, `tagsOfTask`), `inbox_providers` (`inboxCountProvider`, null until counts arrive), `projects_providers`, `areas_providers`, `tags_providers`, `recurrence_providers`, `reminders_providers` (`remindersOfTask`, `reminderPlanInput`, `plannedNotifications`, `reminderRegistrations`). `reminderPlanInput` is a one-shot snapshot: T20's reconciler invalidates it.
- **Routes** (`router/app_routes.dart`, typed): `/tasks?view&project&tag`, `/tasks/:id`, `/inbox`, `/projects`, `/projects/:id`, `/areas`, `/areas/:id`, `/tags`, `/recurrence`; `/` redirects to Today. `TaskDetailRoute(id).go(context)`, `.push`, `goBackOr`. Capture and palette are overlays, not routes. Each new route renders a placeholder (`RoutePlaceholderScreen`, keyed by id) that the owning task replaces. The notification link for a task now resolves through `TaskDetailRoute`.
- **Overlays**: `TfOverlayScope` is mounted in `app.dart` (toasts lifted 72 px on Android). `CaptureLauncher` (`features/capture/capture_launcher.dart`, `captureLauncherProvider`, `launchCapture(context, ref, asSheet:, projectId:...)`) and `CommandPaletteLauncher` (`features/search/command_palette_launcher.dart`) are provider seams with placeholder implementations; T12 and T22 replace the provider. Desktop: Ctrl+K and Ctrl+N (in `DesktopShell._onKey`, no-op while a modal is open) and the search field now open them; the Android search button too.
- **Core** (`lib/src/core/`): `UndoService` + `showUndoToast(context, ref, message:, undo:)` (bounded stack of 20; a closure runs at most once; a throwing closure is reported and shows "could not be undone"); `ErrorBoundary<T>` over an `AsyncValue` (skeleton, localised error with retry, never raw text), `ErrorReporter` (bounded log, debug console) and `ErrorReportingObserver` (wired in `main.dart`).
- **Tests**: `test/support/{pump_app,seed,overlay_helpers,shell_support,source_scan}.dart`; `Seeder.world()` gives one task per smart view. Shell and Today tests run on `pumpApp`. New: provider lifecycle, routes + router (deep links, branch state, Android back), undo, error boundary, launchers, l10n conventions, a stronger hard-coded text scan (multi-line, 30 text parameters). apps/taskflow: 274 tests green (also under TZ=Asia/Karachi).
- **Docs**: `lib/src/features/README.md`, `lib/l10n/README.md`.

Next / for later tasks:
- Not built from the plan's T08 list because the brief excluded them: `selection_controller` (T14 can add it under `core/`), `view_state_store` over `device_preferences` (T09), `unsaved_guard` (use `TfUnsavedGuard` from tf_ui), a global Ctrl+Z (needs care with text fields; `UndoService.undoLast` is ready).
- The desktop search field is a launcher and not a Tab stop; Ctrl+K is the keyboard route. T22 may make it a real focus stop (the `shiftTabIntoSidebar` test helper then needs one more Shift+Tab).
- Remaining hard-coded user text: the Android notification channel name and description (`android_notification_scheduler.dart`, marked `l10n-ignore`); T20 localises them.
- Half-finished: nothing.

### T08 audit follow-up (done)

- `ErrorReporter` keeps only `errorType` + (debug only) a truncated message, never the exception or stack; release console shows area + type. `recent` must never be exported as-is.
- Android notification channel text is localised: `NotificationScheduler.initialize({required NotificationStrings strings})`, built from `AppLocalizations` in `NotificationActivationListener`. The `l10n-ignore` is gone.
- Detail routes: `core/routes/route_ids.dart` (`isUuid`, `validRouteId`) and `UnavailableRouteState`; task and project detail show it for malformed, unknown or tombstoned ids (tests for each).
- `UndoService`: `validity` (default 10 min, `validFor` per entry), results `refused` / `expired`, `UndoGuard.ifUnchanged` / `sameHlc` / `all`, `showUndoResult`. Toast Undo is keyboard-reachable (F6 then Enter, tested).
- Shared pieces in `lib/src/core/`: `selection/selection_controller.dart` (Shift range, select-all-visible, invert, prune, clears on path change, `SelectionRegistry` for Escape), `view_state/view_state_store.dart` (over `PreferenceStore`, debounced), `forms/unsaved_guard.dart` (`UnsavedGuard`, wraps `TfUnsavedGuard`), `shortcuts/app_shortcuts.dart` (Ctrl/Cmd+K, Ctrl/Cmd+N, Ctrl/Cmd+Z, Escape; a `Focus` above the navigator that autofocuses, so it works from cold start; moved out of `DesktopShell`), `feedback/write_failed.dart` (`runWrite`: revert callback, localised toast, report).
- Desktop sidebar: quiet Inbox count from `inboxCountProvider` (keeps the counts stream alive). It uses `TfCount` (muted text) on the navy rail: check contrast on a real screen; tf_ui documents that a count is "not supported on navy".
- `pumpApp(useApp: true)` mounts the real `TaskFlowApp` (used by `test/app_test.dart`).

## P1-T24 Importer v2: done

`mappingVersion` 2 (`mapping_core.dart` has the history and `mappingChanges`). `ImportWriter` gained the v3 columns and `upsertReminder`; `ImportLedger.put` records `mapping_version`. New `PlanAction.reapply`, `PlanReason.editedSinceMappingChange`, `ActionCounts.reapplied`. Golden `org_tasks_plan_rich.json` regenerated deliberately. Tests: `test/pipeline/importer_v2_test.dart` (counts, `legacy_json.createdAt`/category, Inbox age, template hosts, paused rule, reminder, idempotence, reapply, edited row held back, deleted row not revived), plus the updated P0 tests. Reconciliation on the fixtures still MATCH.

## P1-T23 Export back to the old app's format: done (code and tests); owner check pending

`packages/tf_import/lib/src/export/`: `legacy_export.dart` (`LegacyExporter.build()` -> `LegacyExport` with `fileName` `taskflow-from-flutter-<date>.taskflow`, `toJsonBytes`, `toGzipBytes`, report), `legacy_schema.dart` (field lists from `types/index.ts`), `legacy_validator.dart` (TS-free structural validator). UI: Settings > Data and backup > Export for the old app (`legacy_export_section.dart`, controller, ARB block `legacy*`, widget tests).
Evidence: `test/export/legacy_export_test.dart` (import -> export -> import into a fresh database: row-level equality of areas, projects, tasks, subtasks, tags, task tags, rules, overrides, reminders; unchanged rows keep their original `updatedAt` text; edited row has a greater one; deletion not exported; second export identical). Out-of-band: `tool/legacy_export_check/check.sh` compiles the export against the old `types/index.ts` with `tsc` (only the deliberately absent `settings` is reported) and runs a copy of `importAppData`'s control flow in Node: merge adds the Flutter row, applies the Flutter edit, keeps a newer old-app edit and unrelated habits/finance rows, is idempotent; replace wipes the other tables (the documented hazard).
Not exported (no owner here): habits, finance, notes, focus and every other old table. Rows deleted here stay in the old app after a merge.

## P1-T20 Reminder scheduling service: done (headless); device checks pending

`features/reminders/`: `reminder_reconciler.dart` (diff, statuses, caps, permission and exact-alarm paths, dismiss, snooze), `reminder_triggers.dart` (start, resume, debounced writes, midnight, clock/zone tick), `reminder_actions.dart` (Mark done, Snooze), `reminder_service_providers.dart` (`reminderStatusProvider` is what S-24 reads: permission, exactAlarms, registered, failed, overflow, lastRun, lastFailureCode). tf_data additions: `ReminderRepository.changes()`, `RecurrenceOverrideRepository.setStatus`. `NotificationScheduler` gained `permissionStatus`, `canScheduleExact`, `supportsActions`. Tests: 28 reconciler, 5 trigger, 1 wiring (apps/taskflow).
For T21: show `reminderStatusProvider`; localise `ReminderErrorCode`; pass quiet hours into `ReminderReconciler.quietHours`; call `reminderReconcilerProvider.reconcile()` after changing settings; the "Allow exact alarms" button is `AndroidNotificationScheduler.requestExactAlarmPermission`.
## P1-T09 Tasks workspace (list) and P1-T14 selection and bulk: done

`apps/taskflow/lib/src/features/tasks/`: `tasks_screen.dart` (one scrolling page: title, smart view tabs with live counts, filter bar, inline add, list), `task_list_view.dart` (sliver list, groups, keyboard, drag + menu reorder, row menu, Android swipe/long-press), `task_list_state.dart` (prefs via `ViewStateStore`, session filters), `task_list_model.dart` (pure grouping/reorder/restore patch), `task_actions.dart` (all writes, Undo, failure dialog), `task_filters_bar.dart`, `task_pickers.dart`, `inline_add.dart`, `smart_view_tabs.dart`, `bulk/bulk_bar.dart`, `bulk/bulk_actions.dart`.
Keys: arrows/j/k, Home/End, Space, Enter, x, Delete, Ctrl+A, Shift+arrows (range), Alt+Up/Down (move). Escape and route change clear selection (existing registry).
Tests: `test/features/tasks/*` (tasks_screen, bulk, task_list_model) and `tf_data/test/bulk_task_ops_test.dart`. Screenshots in `docs/screenshots/p1/` (desktop light/dark/grouped/selection/empty, Android light/dark/selection).
Not done: Table/Board/Calendar (P3), saved views, row recurrence/reminder icons, status/shift-due/archive bulk actions, progress dialog. The first-use "Capture a task" button uses the capture launcher placeholder until T12.
Visual notes: the disabled completion checkbox stays faintly visible beside the selection checkbox; Sort/Group are tertiary buttons (text-like).
## P1-T15 / T16 / T17 Projects, Areas, Tags: done

Screens under `apps/taskflow/lib/src/features/{projects,areas,tags}/`; router untouched (it already builds `ProjectsScreen`, `ProjectDetailScreen`, `AreasScreen`, `TagsScreen`).
- Projects (`/projects`): groups by area (collapsible, remembered), cards (3/2/1 columns by content width) or list, status chips, area filter, search, quiet counts (open/done/overdue, derived and live), overflow menu (edit, pause/resume, complete/reopen, archive/restore, move to area, delete). Delete = destructive confirm with the exact `deleteCounts`, then Undo (restores the project and exactly the rows that delete removed). Status and move changes have Undo too. Form (name, area, colour, icon, description, status) opens in the adaptive panel with unsaved guard.
- Project detail (`/projects/:id`): header, quick add, its own small task list (`TfTaskRow`, `watchForProject`, complete/reopen via `runWrite`, show completed). Invalid, unknown and deleted ids show `UnavailableRouteState`. No tabs (milestones, notes, activity, stats have no data model).
- Areas (`/areas`, `/areas/:id`): list with project and open-task counts, drag handle plus Move up/down buttons (wide) or menu entries (phone), inline edit on desktop and sheet on Android, "Show in Projects" sets the area filter. Delete always moves projects out first (`deleteKeepingProjects`) and says so with counts; Undo restores the area and re-assigns those projects. The cascading delete is not reachable.
- Tags (`/tags`): usage counts, create, inline rename, recolour, search, sort (name/most used), show tasks (`/tasks?tag=`), delete with count + Undo, merge dialog (pick survivor, preview from `TagRepository.mergePreview` equals the merge result, says it cannot be undone). Clash messages are localised, distinguish "already exists" from "too close to X" (Arabic/Urdu variants) and offer "merge instead".
- Not built: "last used" date on tags (no data), project drag between areas (menu "Move to area" is the way), project duplicate, start/due dates in the form.
- Test note: a membership write (`TaskTagRepository.add/setTagsForTask`) made inside `app.write` while a usage stream is watched stalls in the widget harness (same family as the restore artifact in DEVIATIONS); tag tests write memberships only through the UI paths or the seed.
- Screens render check: `SHOT_DIR=<dir> flutter test --tags screenshot --update-goldens test/screenshots/org_screenshot_test.dart` (the Arabic tag shows tofu there: the test font has no Arabic glyphs).
## P1-T11 task form and P1-T12 quick capture (done)

- `tf_data`: `TaskSaveCoordinator` (+ `TaskDraft`, `TaskBundle`) writes task, subtasks, tags and reminders in one transaction; test `task_save_coordinator_test.dart` proves a failure leaves nothing half-saved.
- App: `features/tasks/form/` (`showTaskForm(context, {taskId, initial})`, controller, values/validation, subtasks and reminders editors, `form_labels.dart` shared with capture) and `features/capture/quick_capture.dart`. `captureLauncherProvider` now defaults to `QuickCaptureLauncher`; "More options" opens the form with title, project, priority, date and tags carried over.
- Seam for T18: override `recurrenceEditLauncherProvider` (in `form_providers.dart`) and the form's "Edit repeat" button enables itself. Until then it is disabled with a reason; the summary of the rule is read-only (uses `RecurrenceRule.describeFull`, English text from tf_domain).
- Seam for T10 (detail): call `showTaskForm(context, taskId: id)`. Wire it to list rows / "Edit" where needed; nothing opens it by route yet.
- ARB: `taskForm*` (prefix `task` added to `l10n_conventions_test.dart`) and `capture*` blocks appended at the end. Old `shellCapture*` keys are still used by `PlaceholderCaptureLauncher`.
- Screenshots (not committed as checks): `apps/taskflow/test/screenshots/form_screenshot_test.dart` writes `docs/screenshots/p1-form/`.
- Omitted from the image (no data model): assignee, comments, attachments, links/dependencies, custom fields, preview card, sparkles/quotes, NLP chips, capture types, reminder in capture.

## P1-T11/T12 audit (2026-11-01)

Audited and fixed on the lane branch. Tests: `packages/tf_data/test/task_save_coordinator_test.dart` (atomicity at each step with injected failures, pending entities, lost updates, rules), `apps/taskflow/test/features/tasks/task_form_audit_test.dart`, `apps/taskflow/test/features/capture/quick_capture_audit_test.dart`, `packages/tf_ui/test/foundation/text_direction_test.dart`. Seam for the coordinator (lane 1): Undo of delete is still not wired; it needs the hardened `TombstoneService.restore`.

## Audit of P1-T20/T23/T24 (second pass, after merging main 2b0478c)

- Fixed: the reminder service started before the database provider had opened (`NotificationActivationListener` now awaits the database and sync context before starting triggers or running a button), which crashed `app_shell_test` on the merged tree.
- Fixed: a task made in TaskFlow with a repeat rule exported both as a task and as a `recurringTasks` row (it would show twice in the old app). A rule host now goes out only as a `recurringTasks` row. New test in `legacy_export_test.dart`.
- `tool/legacy_export_check/check.sh` now also compiles and runs a scratch copy of the old app's REAL `src/lib/sync/import.ts` (Dexie stubbed with Map tables, nothing in the old repo edited): merge leaves every table TaskFlow does not own untouched, keeps a newer old-app edit, applies a TaskFlow edit, adds a TaskFlow task, is idempotent; Replace wipes habits (hence the merge-only warning).
- Known limit: `taskSchedule.overrideAssignee` of an imported occurrence override is not kept (no column, no `legacy_json` on overrides); it is only lost if that occurrence is edited in TaskFlow and the edited row is merged into the old app.

### P1-T09 / T14 finish (after merging main)

- Delete Undo now uses the hardened `TombstoneService.restore` with `expectedHlc`: `BulkResult.deleteHlcs` (new) carries each delete's stamp, `TaskRepository.restoreDeleted(Map<id, hlc>)` revives all in one transaction, the app wraps it in `UndoGuard.ifUnchanged` + `mapRestoreErrors`. A task changed or deleted again since makes the undo decline ("changed since"); tested in `bulk_test.dart` and `bulk_task_ops_test.dart`.
- `TombstoneService.restore` from this branch was dropped in favour of main's.
- Router and shell tests expect the real `TasksScreen`. The Tasks list shows an endlessly animating skeleton until Drift delivers, so tests that pump the real app use a settle helper (real-async delay then pump) instead of a bare `pumpAndSettle`.
- Still deviations: "created" sort is "recently edited"; filters are session-only.

## P1-T18 recurrence rule form and rule list, P1-T19 occurrences in lists: done

Code: `apps/taskflow/lib/src/features/recurrence/` (rule_draft, recurrence_form, recurrence_preview, recurrence_screen at `/recurrence`, recurrence_actions, occurrence_model, occurrence_providers, occurrence_actions, occurrence_row, occurrence_sheet, occurrence_section). `recurrenceEditLauncherProvider` now defaults to the rule form. tf_data: `RuleAlreadyExists`, `create(hostTask:)`, `createWithTemplate`, `update(paused:)`, `RecurrenceSeries`/`listSeries`/`watchSeries`, override `apply/applyAll/undo/undoAll` (`OverrideChange`, `OverrideChangedSince`, `RecurrenceRuleGone`). tf_domain: projector scans only as far as an override can move an occurrence (100 daily rules x 14 days: 78 ms to 19 ms). TfIcons `skip`, `resume` (TOKENS 18.5).
Tests: `apps/taskflow/test/features/recurrence/*`, `packages/tf_data/test/recurrence_series_ops_test.dart`, projector additions. Renders: `docs/screenshots/p1-recurrence/`.
Omitted (no data model): auto-advance toggle, category, assignee, repeat-on weekdays, skip weekends, time zone, "when completed" (D3). No separate S-20 schedule screen (rule list shows next date and change counts; occurrences are managed in the lists). Occurrences are not selectable, not in keyboard row navigation, not in bulk actions. No per-occurrence reminder dismissal UI (planner already ignores closed occurrences; dismissal state stays per DECISIONS T04-7). Task detail (T10) is still a placeholder; "Edit repeat" is reachable from the task form, occurrence rows and the rule list.
## P1-T10 Task detail and P1-T13 Inbox: done (headless); owner feel checks pending

- Detail (`features/tasks/detail/`, `task_detail_screen.dart`): `/tasks/:id`. At 1024 and wider the route page is transparent and a resizable drawer (drag the left edge, or focus it and use arrows) sits over the still-usable list; below that it is a full route with a back button (Android back flushes then pops). Inline edits (status, priority, due, start, project, tags, estimate, pinned, Someday) save through `bulkUpdate` with no toast on success; a failed write reverts and toasts. Title and notes save after a pause (notes 800 ms) with a visible Saved / Unsaved / Saving / Could not save (Retry) state, and are flushed on Escape, back and dispose. Live watch: an outside change refreshes the fields and shows a banner; with unsaved text it asks (Keep my edits / Load latest) and writes nothing until answered. Reminders and the repeat rule are read-only here (Edit opens the form; the repeat Edit button appears only when `recurrenceEditLauncherProvider` is set). Delete uses the Tasks list destructive confirm with real counts and Undo. Keys: Esc (leaves a field first, then closes), e edits, Space completes, never while typing.
- Inbox (`features/inbox/`): `watchSmartView(inbox)`; two-pane at 860+ content width (list + triage panel), sheet below; swipe right = due today, left = Someday on touch; keys with a row focused: t today, m tomorrow, d pick date, p project, 1-5 priority, s Someday, c complete, o open, Delete, x select (acts on the selection when the row is selected); focus moves to the next row when one leaves. Bulk triage reuses the Tasks `BulkBar`/`BulkOps`. Inbox zero (earned) vs first-use are different states. Search and newest/oldest order are client side.
- Shared changes: `TaskListView` gained optional hooks (`onOpenRow`, `onRowKey`, `activeId`, swipe and menu overrides) and now moves keyboard focus to the neighbouring row when the focused row leaves the list. `TaskActions` reads its repositories once, so an Undo toast outlives the widget that made it.
- Omitted, no data model: assignee, comments, attachments, links, time zone, votes, custom fields, activity feed beyond created / edited / completed times, time logged (P3), prev/next arrows, tabs.
- Not done: Inbox process-one-at-a-time mode and "convert to project" (cut order R12); due time editing in detail (shown, edited in the form); drawer width is session-only; detail edits have no per-field Undo.
- Tests: `test/features/tasks/task_detail_test.dart` (20), `test/features/inbox/inbox_screen_test.dart` (18), router test updated. Renders: `test/screenshots/detail_inbox_screenshot_test.dart` (SHOT_DIR).

## P1-T25 hardening, accessibility, owner checklist: done for what exists (2026-11-02)

Skipped by the 2026-11-02 scope change: anything about the old app, import or export (the "export and load into a throwaway browser profile" and importer reconciliation items of the original T25 text).

New tests, all in `apps/taskflow/test/hardening/` (run one file at a time):
- `narrow_scale_test.dart` (35): Today, Tasks, Inbox, Projects, Areas, Tags, Recurrence, Settings, Data and backup, task detail and project detail routes, pumped through the real router and shell at 360 x 740 and 2x text scale on desktop and Android; dark theme on Tasks, Inbox and Settings; empty database on five list screens; the task form, quick capture, rule form and search placeholder opened as overlays at 360 px and 2x. Any overflow or build error fails.
- `semantics_labels_test.dart` (19): walks the semantics tree of every P1 screen on both platform kinds and fails on any tappable, toggleable or text-entry node with no label, value or hint on itself, an ancestor or a descendant.
- `focus_order_test.dart` (7): Tab through Tasks, Inbox, Projects, Areas, Tags, Recurrence and Settings on desktop; stops are on screen and run top to bottom (at most one wrap).
- `states_test.dart` (10): failed and pending loads on Inbox, Projects, Areas, Tags and Recurrence at 360 px and 2x: retry offered, exception text never shown, no "No ..." empty text while loading. (Tasks list and Today already had these in `bulk_test.dart` and `today_screen_test.dart`.)
- `reachability_test.dart` (2): Tasks links to Recurring tasks; Projects links to Areas and Tags, on both platform kinds.

Bugs found and fixed:
- Inbox header (title and count) and the task detail Subtasks heading were `Row`s that overflowed at 2x text on a 360 px screen; now `Wrap`s.
- The list of repeating tasks (`/recurrence`) had no link anywhere in the app. Added a "Recurring tasks" button beside the Tasks title.
- The Today loading spinner had no accessible name; it now announces "Loading".

No colours changed, so `tool/verify_tokens.py` was not needed. No new strings (the new link reuses `recurrenceTitle`), so no ARB or allowlist change.

Checked and fine: every icon-only button is a `TfIconButton` (the label is a required argument), so no unlabelled icon buttons; each list screen has loading, empty and error states; Settings has a single focusable row, so its Tab order is trivially fine.

Not done (big):
- P1-T21 Settings reminders screen: permission request and status, quiet hours, exact-alarm button. Consequence: the real app never requests the Android 13+ notification permission; only the hidden Notification check page does.
- P1-T22 real search palette (placeholder only).
- ST-11 scale run (10,000 tasks, 50 projects, `EXPLAIN QUERY PLAN` index assertions) and a coverage report were not run: the box is limited to single targeted test runs.
- The long-press on Version (hidden entry to the Notification check) has no keyboard route.
- Today's quick add reports failure through a SnackBar rather than the app toast host.
- Windows and Android behaviour (reminders with the app closed, TalkBack, largest system font, real keyboard feel) is unverified; steps are in `OWNER-CHECKLIST.md`, section "P1 daily-driver checks on devices".
