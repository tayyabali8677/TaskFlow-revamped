# Deviations from frozen specs and plans

Newest last. Each entry: what, why, where.

## P0-T16..T23 (importer lane)

1. **Formatter version drift (pre-existing).** `dart format --set-exit-if-changed`
   on the current stable SDK (3.13) reports 20 pre-existing files in
   `packages/tf_domain` as changed (they were formatted with the older
   "short" style). Reformatting them would create merge conflicts with other
   lanes, so this lane formats only the files it creates or edits. A
   repo-wide `dart format .` pass is a separate chore for the coordinator.
2. **`TaskNumberAllocator` extracted (P0-T18), after merge.** `TaskRepository` now delegates to it; one implementation.
3. **`SyncContext.importStamp` added (P0-T18)** as planned. It is the only edit
   to an existing repository file (`sync_context.dart`, additive).
4. **Ledger-row immutability applied to the importer (P0-T18).** The plan's
   rule 3 ("hash changed, row untouched: update") would, taken literally,
   edit a transaction's amount in place, which spec 04 section 6.1 forbids.
   `ImportWriter.upsertTransaction/Transfer` therefore update only category
   and description in place and throw `MoneyFactChangedException` for a
   changed money-bearing field. P0-T22 must turn that into a correction
   (a superseding row) or a reported conflict; it must not catch-and-overwrite.

# Deviations from plans and specs

Where a phase plan or spec was not followed to the letter, and why. Frozen specs
(`docs/specs/00-04`, `docs/design/TOKENS.md`) are not edited; deviations from
them would be recorded here instead.

## P0 Group B (T00, T08 to T12)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T08 | Add `sqlite3_flutter_libs` | Not added. `sqlite3` 3.5.2 is a direct dependency and ships its native library through build hooks. | `sqlite3_flutter_libs` resolves only to `0.6.0+eol`, an end-of-life no-op. Risk 5 in the P0 plan anticipated this. `flutter test` loads SQLite correctly through the hook. Android and Windows packaging is unverified here (no SDK); check that the APK contains `libsqlite3.so` in CI. |
| T08 | `flutter build apk --debug` if SDK present | Skipped | No Android SDK in the build container (`docs/TOOLCHAIN.md`). |
| T09 | `listDueOrOverdue` orders by "priority rank" | Done with a SQL `CASE` over the stored `priority` text | Stored values sort alphabetically, not by urgency. |
| T09 | `setStatus` sets `completedAt` to now | Also keeps an existing `completedAt` when re-selecting `completed` | Completing an already-completed task must not rewrite when it was finished. Added `SyncContext.nowMillis` so the value comes from the same clock as stamps. |
| T10 | `deviceProvider` and the repositories as plain providers | `database`, `device` and `syncContext` are `Future` providers; the seven repository providers are synchronous and read the resolved values with `requireValue`, valid beneath `BootstrapGate` | Opening the database is asynchronous. The gate guarantees resolution before any widget runs. Tests await `syncContextProvider.future` first. |
| T10 | `BootstrapErrorScreen` fed by `main.dart` catching bootstrap failures | The gate watches `deviceProvider` and shows the error screen on any failure along that path | One mechanism for production and tests. |
| T11 | `synthetic-package: false` in `l10n.yaml` | Omitted | The option no longer has any effect on Flutter 3.47 (it warns); output is already a real package under `lib/l10n/gen`. |
| T11 | `Text('...')`, `tooltip:` and `label:` scan | Scan also covers `semanticLabel`, `hintText`, `labelText`, `title`, `helperText`, `errorText`, `message`, `disabledReason`; a `// l10n-ignore` marker replaces the allowlist file | Wider coverage, no second file to keep in sync. |
| T12 | Placeholders for 11 destinations | 12 screen files; Today is a placeholder until P0-T15 replaces it | The route tree needs a Today screen now. |
| T12 | `DesktopShell` and `AndroidShell` stubs | Stubs host `navigationShell` in a `Scaffold`; no navigation UI | Real shells are T13 and T14. Until then the app can only navigate by route. |
| T25 | Lower `schemaVersion` files refused in P0 | Older files are migrated: a `backupMigrations` map (one step per version) exists and v1 -> v2 is implemented (v1 had no import ledger, so it adds empty ledger tables) | Schema v1 did exist, and refusing it would strand early backups for no reason. A test fails when `schemaVersion` outruns the map. |
| T25 | `canonical_dump.dart` exposes `dumpAll()` | `dumpAll()` is an extension on `TaskFlowDatabase`; also `backupTablesInInsertOrder()` | Table list derived from `purgeOrder()`, so a new registry table is backed up automatically. |
| T25 | Backup file name `taskflow-backup-YYYY-MM-DD.tfbackup` | `taskflow-backup-YYYYMMDDTHHMMSSZ.tfbackup` (UTC) | Two backups on one day (auto then "Back up now") must not overwrite each other; the name sorts chronologically so rotation does not depend on file mtimes. |
| T25 | Only `createBackup`/`inspect`/`restore` | Added `BackupStorage` (interface), `DirectoryBackupStorage` (temp + flush + rename) and `BackupVault` (write, read-back verify, then prune newest-4) | The requirement for atomic write and rotation lives in tf_data so T26 only wires UI. Pruning only touches files matching the vault's own name pattern and only after the new file verified. |
| T25 | `PRAGMA defer_foreign_keys` alone | Self-referencing columns (`supersedes_id`, `superseded_by_id`, `reverses_id`) are set NULL before each table is emptied | `ON DELETE RESTRICT` fires per row even when deferred; without this, replacing a database holding correction chains fails. |
| T25 | `tf_data` has no new dependency | Added `crypto` (already used by tf_domain) | SHA-256. `dart:io` gzip is used; tf_data is not a web target. |
| T25 | Includes ledger tables | Ledger rows restored verbatim, no ledger-immutability trigger exists in the schema so none is bypassed | Immutability is a writer rule (`import_writer.dart`); a restore replaces the ledger wholesale with a checksummed copy. |
| T25 | Restore mid-failure rolls back | Non-`Exception` errors (e.g. `StateError` from the progress hook) roll back and propagate as-is; database refusals become `BackupException(rejectedByDatabase)` | Programming errors should not be disguised as user-facing messages. |

Workflow note: the plan names `docs/handoff/P0-DEVIATIONS.md`; the master plan and
this task name `docs/handoff/DEVIATIONS.md`, which is what exists.

## P0-T21 (mapping layer v1: habits and finance)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T21 | Convert with `toStringAsFixed(decimals+4)`, parse digits, round if residual < 1e-6 | Exact conversion from the IEEE-754 bits with `BigInt` (`money_convert.dart`); same 1e-6 residual rule, same default of rejecting sub-minor amounts | No dependence on how a platform prints a double. Equivalent to JS `toFixed` on the exact value (`1.005` is 1.00, `2.675` is 2.67 under the optional lenient policy). Range limit is 2^53 minor units; NaN, Infinity and out-of-range return a reported rejection. |
| T21 / P4-P6 7.1 item 8 | Addendum says round half away; T21 says reject `10.005` | Default `SubMinorPolicy.reject` (T21 acceptance); `roundHalfAwayFromZero` is one option away in `FinanceMappingOptions` | Silently inventing or dropping a fraction of a paisa is the owner's call. Skipped records are named per account in the reconciliation, so the gap is visible. |
| T21 / P4-P6 7.1 item 9 | Oracle as a Node/TS script in `tool/finance_oracle/` | Pure Dart `LegacyBalanceOracle` (loop copied from `recalcBalance`, commit 9c4a4803) | `double` arithmetic in Dart is bit-identical to JS, and the oracle must run inside `dart test` and the importer. It has NOT been cross-checked against a real Node run; an owner/CI check with the real export is advisable (open item). |
| T21 / plan 2.F | `MATCH` when tf == stored; `DRIFT` when stored != recomputed | Gate compares tf with RECOMPUTED (addendum 7.1 item 7). `match`, `drift` (stored stale, non-blocking), `floatDrift` (double sum vs integer sum differ, blocking), `mismatch` (a money record was skipped or oracle NaN, blocking) | Stored `balance` is a cache known to be corrupt after `contributeToGoal`. |
| T21 | `MappingOptions` | `FinanceMappingOptions` and `HabitsMappingOptions` | Avoids a name clash with T20's mapper context. |
| T21 | Shared mapper types in `mapping/v1/` | Minimal shared file `lib/src/mapping/planned_row.dart` (`PlannedRow`, `MappingWarning`, `CollectionCounters`, `sourceContentHash`) | T20 is built concurrently; the coordinator should merge this with T20's `PlannedRow`/context. |
| T21 | Habits `streak` ignored | Surfaced in `HabitsMappingResult.legacyStreaks` | For the informational comparison in the report. |
## P0 Group E and F

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T27 | `flutter_timezone`-style local zone resolution | Not added | One-shot alarms are absolute instants (UTC `TZDateTime`); the device zone cannot change them. `Asia/Shanghai` and `Asia/Karachi` resolution is tested through the `timezone` package. Add `flutter_timezone` with recurring reminders in P1. |
| T27 | Owner result recorded in `docs/handoff/P0-OWNER-CHECKLIST.md` | `docs/handoff/OWNER-CHECKLIST.md` | The task brief names this file; the plan's `P0-` prefix is not used elsewhere in `docs/handoff`. |
| T27 | Reached via the About version row | Added a minimal About section to the Settings placeholder to host it | The Settings screen was a bare placeholder; D16 asks for About with the hidden entry. |
| T27 | `./gradlew :app:dependencies` run locally | Not run (no Android SDK). `tool/check_no_gms.sh` has a Dart-lock layer (verified here) and a Gradle layer (CI only, after `flutter build apk --debug` creates `gradlew`). | `docs/TOOLCHAIN.md`. |
| T27 | `tool/check_no_gms.sh` before the APK build | Runs after it in CI | `android/gradlew` is generated by the first Flutter Android build. |
| T28 | Spike proves scheduled toast, buttons, deep link | Not proven; code and Dart-side tests only | No Windows host. Needs P0-T30 (MSIX) for the identity-dependent parts. Honest status in the record. |
| T28 | Reuse the T27 spike screen (desktop branch) | Same screen, platform chosen by the provider | One screen and one abstraction. |
| T29 | `needs` ui, data, domain | Same | Additive job; existing jobs untouched. |
| Tests | n/a | `test/shell/app_shell_test.dart` now overrides `notificationSchedulerProvider` with the fake | The app root initialises the scheduler at launch; the real plugin has no platform channel under `flutter test`. |

## tf_ui components (P0-T01..T07)

## tf_ui component lane (P0-T01 to P0-T07)

1. **Segmented control is 48px tall on Android, 36px on desktop.**
   TOKENS section 16 says 36px; section 14 says an Android touch target is
   48px. Both are honoured by platform, so the 36px figure applies on
   desktop only.

2. **Touch targets.** On touch platforms every interactive control's hit area
   is at least 48x48 (TOKENS section 14) while the visual stays as specified:
   `TfInteractive` grows the tappable box (button 40 visual, chip 28, nav,
   clear button); tabs are 48 tall on touch; each segment is the full 48; the
   removable chip's x is a 48x48 zone. Layout on Android therefore takes the
   48px, even where the drawing is smaller.

3. **Toggle `pending` has no spinner.** While an async write is in flight the
   toggle shows the requested value at 60% opacity, ignores taps and exposes
   `TfToggleState.isPending`. A spinner would never settle under
   `pumpAndSettle` and adds motion TOKENS 17 does not call for.

4. **Roving focus.** Radio group, tabs and segmented control are one Tab stop
   (the selected item, else the first enabled). Radio: arrows (all four) move
   focus and select, wrapping, skipping disabled. Tabs and segments: Left/Right,
   Home, End move focus only; Enter or Space activates (manual activation, so
   focus and selection stay separate). Radio order is registration (tree)
   order.

5. **Checkbox, radio and toggle activate on Space only; Enter is ignored.** Flutter's
   app-level default maps Enter to activate; `TfInteractive` overrides it for
   these three, matching native desktop behaviour. Buttons, chips, tabs,
   segments and nav items still activate on Enter and Space.

6. **Dark priority colours added.** TOKENS 16.2 defines light values only and
   four fall below 3:1 on the dark surface (very high 2.6, medium 2.7, low 2.5,
   high 3.2 is borderline). `TfPriorityLevel.darkColor` uses lighter steps of
   the same hues, each at least 3:1 on both dark surfaces (very low unchanged).
   Status tones all pass in dark and are unchanged. Rows added to
   `tool/verify_tokens.py`.

6a. **`onDanger` token added to `TfColorSet`.** Light white (4.83:1 on danger);
   dark `#0B1220`, because white on the dark danger `#EF4444` is 3.76:1. The
   destructive button's hover and pressed fills are opaque steps toward the
   text colour (not translucent), so label contrast stays at least 4.5:1 in
   every state; all verified in `tool/verify_tokens.py` and a widget test.

6b. **Disabled uses token colours only** (surfaceSubtle fill, borderDivider,
   textDisabled), never opacity on top of a disabled colour. A transient
   toggle `pending` still dims, as it is not a disabled state.

7. **Select "selected row is tinted" uses `surfaceSubtle`**, with a check
   mark, rather than the board's blue tint, to keep one accent (copper) and
   neutral surfaces. Keyboard highlight is the same fill at 60%.

8. **Tabs focus ring is inset** (a 2px border), not a spread ring, because the
   tab row scrolls and a spread ring would be clipped by the scroll view.

9. **Error slot reserves one line.** `reserveErrorSpace` keeps one line of
   caption height (scaled with text size). An error message long enough to
   wrap to two lines grows the field by the extra line.

10. **Plan file name.** The plan names `docs/handoff/P0-DEVIATIONS.md`; the
    task brief for this lane asked for `docs/handoff/DEVIATIONS.md`. This file
    follows the brief. Merge the two names when P0-T32 lands.

## P0-T13 / P0-T14 shells

11. **Sidebar is navy, as the plan and TOKENS section 1 say (resolved).** A
    fixed `#0F2747` in both themes (the dark theme's `primary` is near white),
    via `TfNavItem` `tone: TfNavTone.onNavy` and `TfSidebarColors`; contrasts
    are in the new TOKENS section 19 and `tool/verify_tokens.py`. Copper only on
    the active item, rows 32px (40px for enlarged text) with a 2px gap, no
    tagline, avatar, bell or count badges. The collapse toggle is an on-navy
    nav row. `TfTooltip` gained a hairline border so it shows over the navy.
    `TfColorSet.onAccent` added for the Android add button icon.
12. **Sidebar is one roving Tab stop** (Up/Down/Home/End move focus, Enter or
    Space activates), not 12 Tab stops. `TfNavItem` gained `skipTraversal`;
    `tf_ui` now exports `TfRovingFocus`. The shell body uses
    `WidgetOrderTraversalPolicy`, because the default reading-order policy
    ranks the page's route scope ahead of the sidebar.
13. **"New" (desktop) and the add button (Android) open a placeholder** panel
    ("Quick capture arrives in a later phase") until capture exists. The Today
    lane can supply the real flow by overriding `captureLauncherProvider`
    (`src/shell/capture.dart`). Search is disabled with a reason (desktop field,
    Android icon button); no bell on Android (D5).
14. **Android back**: from any destination but Today, back goes to Today; on
    Today the system leaves the app. Sub-routes, the More sheet and the capture
    sheet pop first. The FAB sits in the Scaffold button slot above the bottom bar.
15. **TOKENS 18.5**: added rows for collapse/expand sidebar
    (`keyboard_double_arrow_left/right`); `TfIcons` gained `add`, `search`,
    `more`, `collapseSidebar`, `expandSidebar`.
16. **Unverified here**: hover tooltips on a real Windows pointer and the Android back gesture.
17. `app_shell_test.dart`'s scroll-retention test now looks for the scrollable
    inside the page, since the sidebar scrolls too. Shell tests use their own
    twelve trivial screens, so they do not depend on Today or its database.
## P0-T20 (mapping layer v1: organisation, tasks, tags, recurrence)

| Plan said | Done instead | Why |
|---|---|---|
| Files under `lib/src/mapping/v1/` with `mapper_context.dart` etc. | `lib/src/mapping/org_tasks/` plus one shared `mapping/mapping_core.dart` (`PlannedRow`, `MapperContext`, `MappingResult`, `contentHashOf`, `mappingVersion`) | T21 (habits, finance) runs in parallel in the same package; separate directories avoid conflicts. The coordinator may move files into `v1/`. |
| `task_tags` id is a v7 the first time, ledger-keyed | Deterministic v5 `derivedLegacyId('taskTag', [taskId, tagId])` | A random id differs per device, which breaks 2.E and T22 acceptance 8 (identical ids on two devices). |
| One `PlannedRow` per source record | Source records that collapse (duplicate schedule entries) produce one row for the winner and a `collapsedDuplicates` count for the rest | The destination key is the natural key; the losers have no row to carry a ledger entry. |
| Orphan policy left open | Task with unknown project and project with unknown area are imported unlinked, with a warning; subtasks and schedule entries with a missing parent are skipped as `skippedOrphans` | Plan 2.C row 5 and the T20 acceptance list; counters follow 2.F. |
| Unknown task `status` skipped | Same. Unknown `priority` is NOT skipped but defaulted to `medium` with a warning | See DECISIONS T20. Plan names only status. |
| `scheduledFor`: date part as written | Same; the time of day is dropped and counted (`gap.tasks.scheduledFor.timeOfDay`) | No column for it. |

- **Monthly recurrence differs from the old engine (T20 audit).** The old
  engine uses JS `setMonth(+1)`, which overflows (Jan 31 -> Mar 3, and the
  drift compounds). `tf_domain` `RecurrenceRule` clamps to the month end
  (Jan 31 -> Feb 28). Imported monthly rules from the 29th to 31st will
  therefore produce different future dates than the old app showed. Domain
  behaviour is kept.

## P0-T22 (import pipeline)

| Plan said | Done instead | Why |
|---|---|---|
| `run(LegacySource, {writer, sync, ...})` | `ImportPipeline(db:, sync:).run(source, {originalBytes, progress, cancel, ownerOverride, today})` | `ImportWriter` caches the task-number counter and must be built fresh per transaction; the pipeline also needs the database for the transaction and read-back. |
| Source archive implementation lives in the app | `DirectorySourceArchive` (pure `dart:io`) lives in `tf_import`, next to the interface | Tested headless; the app only supplies a directory. |
| Status `MATCH` / `DRIFT` / `MISMATCH` | The T21 four-value enum is reported as is (`match`, `drift`, `floatDrift`, `mismatch`); text shows `MISMATCH (rounding)` for `floatDrift`. Both blocking statuses gate the commit | Already settled by the T21 deviation (compare with RECOMPUTED, not stored). |
| MISMATCH blocks commit | Blocks always, except an unchanged fingerprint vs the previous completed run commits with a warning (see DECISIONS T22) | An old, understood mismatch must not lock out every later import. |
| Acceptance 2: dumps byte-identical for "17+2" tables | Identical for every table except `import_runs`, which gains one row per attempt by design | A run must be recorded (task requirement); `import_records` (the ledger) is byte-identical. |
| Acceptance 6: "exception injected in the writer on row N" | The test injects the failure with a SQLite trigger that aborts the first subtask insert | `ImportWriter` is a `final class`; the trigger exercises the same rollback path through the real writer. |
| Correction rows only described in T18 notes | Added `ImportWriter.transactionMoneyChanged/transferMoneyChanged/supersedeTransaction/supersedeTransfer` and `ImportReadback` to `tf_data` | The runner needs them; `MoneyFactChangedException` stays the writer's guard for any caller that skips the planner. |
| New test dependencies | `tf_import` dev-depends on `drift 2.31.0` and `sqlite3 2.9.4` (the versions `tf_data` resolves), for in-memory databases in tests | `lib/` imports neither. |

Open items found while building T22:
- **Mapping version bumps are not applied to unchanged rows.** The ledger stores
  the hash of the SOURCE record only, so a new mapping version that changes the
  output for an unchanged source record is not re-applied. P1 backfills (D4)
  need a `mapping_version` column on `import_records` (or hash the mapped values
  too). Not done here: it needs a schema v3.
- Legacy `taskNumber` is not stored in the ledger (no column); it stays in the
  plan `meta` and the archived source.
- A row that exists under a planned id with no ledger entry is a `conflict`
  (`existsWithoutLedger`), including a habit completion ticked in TaskFlow
  before the first import. It is reported, not merged.
## P0-T30 / P0-T31 (MSIX job, timezone matrix)

| Plan said | Done instead | Why |
|---|---|---|
| Scaffold spec section 7 / 10: `dart run msix:build` | `dart run msix:create` | Verified against the msix 3.18.0 README and `bin/`: `create` builds and packs; `build` only writes the unpacked manifest files, `pack` packs them. The spec wording is a typo. |
| Plan T30: `dart run msix:create --store false --build-windows true` | `--build-windows false` after an explicit `flutter build windows --release`; no `--store` at all | `store` is declared with `addFlag`, so `--store false` leaves a stray `false` and the code only checks `wasParsed('store')`: it would turn Store mode ON (requires a Store publisher, skips signing). Building separately also gives a clearer failure step. |
| Plan T30: `capabilities` minimal | No `capabilities:` key | msix always adds `runFullTrust`; nothing else is needed (no `internetClient`). |
| Plan T30: `msix_config` listing | Added `toast_activator` (CLSID equal to `WindowsNotificationScheduler.activatorGuid`) and `architecture: x64` | Needed for a toast click to start a closed packaged app (COM ExeServer + ToastNotificationActivation); see `docs/spikes/P0-windows-notification.md`. |
| Plan T31: add tf_import to the matrix | Done (`needs` now includes `import`). The matrix already had UTC, Asia/Karachi, Pacific/Chatham, America/Los_Angeles and Pacific/Kiritimati, so no zone was added | `tf_import` tests pass locally under Kiritimati, Los_Angeles and Karachi. The `tf_data` migration/backup tests are covered because the job runs the whole `tf_data` suite. |
## P0-T15 Today on real data

1. **Streams, not invalidate.** The plan allowed a refresh-on-write approach; the repository now has `watchDueOrOverdue`, `watchCompletedSince` and `watchHasAnyTask` (tests in `task_repository_test.dart`), and the screen is fully live.
2. **Tombstone writes were invisible to live queries (bug fix in tf_data).** `TombstoneService._markOrCount` used `customUpdate(updates: {})`, so Drift never notified `watch()` queries after a soft delete. It now names the table. Without this a deleted task would stay on Today until restart.
3. **Quick add creates a task due today**, not a bare inbox task: an undated task would never appear on Today, which reads as the add having failed. It has no project, so it still lands in the inbox.
4. **"All done" definition.** All-done means at least one task due on or before today was completed since local midnight and nothing open remains. Otherwise tasks-exist-but-none-due is "nothing due", and no live task at all is "first use". Local midnight is built with `DateTime(y, m, d)` from the `todayProvider` date, so it is timezone-safe.
5. **Loading** is a spinner in the body with the header and quick add already on screen (scaffold spec section 9); the canonical skeleton pattern (OVR 4.2) arrives with the Today visual pass. **Error** is plain text, a retry, and never the raw exception.
6. **No priority label text** in rows, glyph only (shape carries the level) with a localised semantic label. Project is plain caption text, not a chip.
7. **Shell tests** (`test/shell/app_shell_test.dart`) start on `/today` without a database override, so the real Today screen now shows its error state there. They pass; the shells lane should override `databaseProvider` with an in-memory database in `pumpApp` when convenient.
8. **Date formats** come from ARB `DateTime` placeholders (`MMMMEEEEd`, `MMMd`), so they localise with the locale rather than a hand-rolled formatter.

## P0-T24 / P0-T26 (importer UI, backup UI)

| Plan said | Done instead | Why |
|---|---|---|
| T26: write also to a user-chosen backup folder on desktop (`backup.folder`) | Not built. **Export to file** covers a user-chosen location; auto-backups go only to the app-managed folder. | The task brief listed export to a chosen location, not a second automatic destination. A remembered desktop folder is a small addition (`FilePicker.getDirectoryPath`, one preference, a second `BackupVault`) for a later pass. |
| T26: `share_plus` fallback when `saveFile` is unavailable | Not added | `file_picker.saveFile` takes bytes and works on Windows and Android SAF; no fallback path is needed until a device test says otherwise. |
| T24: "Save report writes JSON" | Two buttons: JSON and text | Both exist on `ImportReport` (`toJsonString`, `toSummaryText`). |
| T24: summary shows "file counts by collection" | Review shows per-table counts from the dry run (what will happen to each table) plus file facts (name, size, export date, version, total records, records deferred to later phases) | The per-table outcome is what the owner decides on; per-collection file counts are in the saved report. |
| T24: show warnings | Count plus the first 5 messages; the rest are in the saved report | The messages come from `tf_import` and are English only (they name records). They are data, not interface text; everything else is in the ARB. |
| T24: error for a corrupt file "shows the specific reason" | One localised sentence per `LegacyFormatKind` | Raw exception text is never shown. |
| Settings tests | `notification_spike_screen_test` "settings fits a short landscape window" now scrolls to the version row | Settings is taller than a 300 px window now. The assertion that nothing overflows is unchanged. |
| BackupService runs gzip and JSON on the UI isolate | Unchanged | A backup of a few thousand tasks is well under a second; a 20,000-task database may drop frames while it runs. The UI shows a "Backing up" bar and stays interactive between awaits. Moving `createBackup` to an isolate is a tf_data change for a later pass. |
| Vault names are second-resolution | Unchanged | Two backups in the same second would share a name. A restore always takes a safety backup first, and a person cannot reach the restore button within a second of a backup. Noted in case a second automatic path is added. |

Known limit: the safety backup taken before a restore counts toward the newest-4
rotation, so restoring from the oldest vault backup can rotate that file out of
the list afterwards. The restore itself uses bytes already read into memory.
## P1-T06 tf_ui wave A (overlays and states)

1. **Scrim colour added** (`TfColorSet.scrim`): navy 40% light, near-black 60% dark. TOKENS has none. Decorative, no text on it, so no contrast pair; the new text/icon pairs on soft fills, error card and progress bar are in `tool/verify_tokens.py`.
2. **`TfButton` and `TfInteractive` gained `autofocus`** (additive) so a dialog can focus its safe default (Cancel on destructive, Confirm otherwise).
3. **Submenus drill in place** (a back row on top) instead of opening a second popover: works identically in a popover and a sheet. Uses `chevron_right`, now registered in TOKENS 18.5 (additive row) and as `TfIcons.chevronRight`.
4. **Empty and error glyphs reuse 18.5 icons** (`inbox`, `search`, `check_circle`, `settings`, `info`, `error`); no new concepts.
5. **Toasts cannot be reached by Tab** (they sit outside every route focus scope). F6 moves focus into the stack, Escape returns it (`TfOverlayScope`). Hover or focus pauses the timer; leaving restarts the full duration.
6. **Shimmer is an opacity pulse**, not a gradient sweep (convention: no gradients). Static under reduced motion. Looping animations never settle, so tests pump fixed durations or pass `animate: false`.
7. **Desktop does not use sheets**: `showTfSheet` always draws a bottom sheet (capped at 640 wide); desktop callers use `showTfPanel` or a menu, as 03 section 1 says.
8. **Dialog title is Inter 16/600**, not Tinos (Tinos is for page titles). No icon in a tinted circle.
9. **Known limit, not fixed**: `TfButton` is a fixed 40px tall, so at 2.0x text on a phone the label is tight inside it (no overflow).
10. **Render helper**: headless Skia draws `BoxShadow` with a hard offset edge in the PNGs; unverified whether that is only the test renderer.
## P1-T01 (schema v3)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T01 | `test/migration/migration_v1_to_v2_test.dart`, `test/generated/` | Extended the existing `test/migration_test.dart` and `test/generated_migrations/` | P0 already created the infrastructure with these names. Version numbers are +1 (v2 -> v3). |
| T01 | `legacy_id` | Skipped | See DECISIONS T01-1. |
| T01 | n/a | The v1 -> v2 step creates `import_records` from frozen v2 DDL instead of `m.createTable(importRecords)` | `createTable` emits the current shape, so a v1 database got `mapping_version` early and the v3 step failed with a duplicate column (and the v2 dump check failed). Behaviour for released v2 databases is unchanged. |
| T01 | n/a | `test/support/random_db.dart` fills drift bool columns with 0/1 and `due_time_minute` in range | New CHECKs made the random filler skip almost every row of those tables. |

## P1-T02 task repository

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T02 | `TaskSnapshot.createdAt` from the sync `created_at` | `legacy_json.createdAt`, else the UUIDv7 id's embedded millisecond, else `updated_at` | No `created_at` column exists on any table (`SyncColumns` has hlc/updated_at/last_device_id/deleted_at). Native ids are v7 so they carry their creation time; imported ids are not. |
| T02 | `Stream<List<TaskRow>>` from pure SQL | SQL prefilter then `SmartViewRule.matches` in Dart | Inbox needs creation time (JSON / id decode) and whitespace-trimmed category; one oracle keeps SQL and tf_domain from drifting. Prefilter is bounded (open, visible, unfiled, not parked). |
| T02 | Existing `watchDueOrOverdue`/`listForProject` unchanged | Now also exclude templates and archived; Today also excludes `is_someday` | Matches the Today smart-view rule and the "every list excludes templates" requirement. |
| T02 | `complete/reopen` | `update(status:)` now also keeps `completed_at` in step | One invariant for bulk and single edits. `reopen` sets `not_started` (prior in-progress state is not remembered). |
| T02 | `bulkUpdate` returns failed ids | Missing ids are skipped and reported; a thrown write rolls back everything and returns all ids as `rolledBack` (does not rethrow) | Zero-changed guarantee is testable via the `onBeforeWrite` seam. |
## P1-T04 (recurrence and reminder repositories)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T04 | tf_data only | Added `RecurrenceRule.endDate` (tf_domain, additive + test) | `RecurrenceEnd` is sealed with private subtypes, so persistence could not read the end date of an `onDate` rule. |
| T04 | n/a | `end_kind` is written as `never`/`date`/`count`; both those and `onDate`/`afterOccurrences` are read | The P0 importer already writes `date`/`count`; the column doc comment says `onDate`/`afterOccurrences`. Writing the importer's spelling keeps imported and app-made rules identical. |
| T04 | `listPendingBetween` | Replaced by `ReminderRepository.loadPlanInput()` returning `ReminderPlanInput` (reminders, `TaskSnapshot`s, `RecurrenceBinding`s, overrides) with `.plan(...)` | An anchor-date window misses large offsets, later occurrences of recurring tasks and undated tasks; the planner does the windowing. Audit fix. |
| T04 | n/a | `export` lines appended at the end of `tf_data.dart`, not alphabetical | Concurrent lanes edit the same file; appending avoids conflicts. |
## P1-T03 (organisation repositories)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T03 | D13: repository `delete` cascades "only when the caller passes `unassignFirst: false`" | `AreaRepository.deleteCascading(id)` (destructive, not for screens) and `deleteKeepingProjects(id)` (unassign then tombstone, one transaction; what screens use). No bare `delete`. | Audit: make the safe path the obvious one. |
| T03 | Files only in the five repositories | Added non-exported `membership_rows.dart` and new test files instead of editing the barrel | Single id-derivation point; the barrel needed no new exports. |
11. **A click now takes focus** (`TfInteractive`), without drawing the ring until the first key, so an overlay opened by pointer returns focus to its trigger and Tab continues from it. `TfButton` is now `minHeight 40` with vertical padding (grows when a label wraps at large text) instead of a fixed 40; chips likewise. `tfPushOverlay` falls back to the opener's focus scope if the trigger node was disposed. Toast hover and focus are tracked separately; errors announce assertively.
| T02 | n/a (audit) | The Inbox SQL prefilter for dated tasks assumes ids are lowercase hex; a malformed id that looks v7 but is not hex could be counted differently from the list | Pathological only; real ids come from `Uuid.v7()` or legacy v4 ids. |

## P1-T07 (pickers and task components)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T07 | `select.dart` adaptive picker | Kept `TfSelect`; added `adaptive_picker.dart` (`showTfAdaptivePicker`) used by every picker | `TfSelect` already switched menu/sheet. |
| T07 | priority/status pickers in entity_picker | `TfEntityOption.priority/.status` factories on the generic panel | One list implementation. |
| T07 | dates | `TfDate` value type in tf_ui | tf_ui cannot import tf_domain; avoids DST bugs. |
| T07 | priority glyph beside title | Glyph sits at the end of the title line (with the pin) | A lone glyph on a metadata line looked wrong; hover actions cover it while hovered. |
| T07 | icon picker "TOKENS 18.5 set" | 18 icons chosen from 18.5 and listed there (additive) | 18.5 has no project-icon list. |
| T07 | n/a | Compact desktop rows >= 800px put metadata on the title line | Density closer to S-07. Reviewed in PNG at 1000px only. |
| T07 | n/a | Hover action buttons stay focusable while invisible; focus reveals them | Keyboard users never meet a hidden control. |
## P1-T08 (app plumbing)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T08 | Routes `/recurring`, `/recurring/:id`, `/schedule`, `/settings/*`, `/search?q=`, `/tasks/new` | `/recurrence`, `/areas[/:id]`, `/tags`, `/tasks/:id`, `/projects/:id` only; capture and palette are overlays | Brief for this wave. `/search` and `/tasks/new` would contradict "overlays, not routes"; the rest belong to the tasks that build those screens. |
| T08 | n/a | Areas, Tags and Recurrence are extra top-level routes inside the Projects and Tasks shell branches, not new branches | The shell indexes branches by `TfDestination`; a 13th branch would break `TfDestination.values[currentIndex]`. The sidebar highlights the destination they organise. |
| T08 | go_router_builder typed routes | Hand-written `AppRoute` classes (`app_routes.dart`) | No new dependency (versions are pinned exactly); same one-place parse/encode guarantee, tested. |
| T08 | `core/selection_controller`, `view_state_store`, `unsaved_guard`, shortcut layer | Not built; shortcuts are Ctrl+K and Ctrl+N only | Out of this wave's brief; see P1-progress. |
| T08 | n/a | Removed `shell/capture.dart`; the launcher moved to `features/capture/` and its type changed from a nullable function to an interface with a placeholder default | The seam needed a request object (platform shape, project context). Nothing else referenced the old provider. |
| T08 | n/a | `shellSearchDisabledReason` ARB key removed; the search controls now open the palette placeholder | Search is a live launcher, not a disabled control. |
| T08 | `/recurring`, no `/tasks/new`, `/schedule`, `/search`, `/settings/*` as routes | The recurrence screen is `/recurrence`. There is no `/tasks/new` (capture is an overlay), no `/schedule` (P3 or T19), no `/search` (palette is an overlay; a results route is T22's call), and `/settings/*` stays under the existing `/settings/...` children. | Restated for the audit: these are the only route differences from the plan. |
| T08 | n/a | `UndoService` entries expire (10 min default) and `UndoGuard` can refuse a stale undo | Audit: an old action must not be resurrected by a stray shortcut or overwrite a newer edit. |
| T08 | n/a | App-wide shortcuts moved from `DesktopShell` to `core/shortcuts/app_shortcuts.dart` | Audit: they must work from a cold start, not only when focus is inside the shell. |
| T08 | n/a | The hard-coded-text scan now flags 30 text parameters and multi-line `Text(` literals; its one new hit (Android channel description) is marked `l10n-ignore` | The old scan missed `description:` and a literal on the next line. |
| T09 | ARB keys prefixed `tasks...` | Prefix `tasklist` (added to `l10n_conventions_test.dart`) | `tasksDetailTitle` already sits mid-file, so a second `tasks` block at the end would fail the one-block rule. |
| T09 | Sort by "created" | "Recently edited" (`updatedAt`) | `TaskSortField` has no created sort; created is derived, not stored. |
| T09 | Filters remembered | Remembered for the session only | `ViewStateStore` has no filter field; view, sort, grouping, density and scroll persist. |
| T09 | App router `/tasks` builder swap | No router change: `TasksScreen` keeps its name and is read from `app_router.dart` as before | Smaller edit to the shared file. It reads `?view/project/tag` itself. |
| T09 | Drag reorder within a group | Manual sort only; neighbours must share the project | `TaskRepository.reorder` refuses neighbours from another project. Move up/down (menu, Alt+Up/Down) skip other projects. |
| T09 | Recurrence/reminder icons on rows | Not shown | No cheap per-row source yet (T19/T21). |
| T14 | Set status, shift due by N days, archive; progress dialog above 200 | Not built; the write is one transaction | Brief listed complete, due, priority, project, tags, someday, delete. |
| T14 | Android contextual app bar replaces the top bar | Contextual bar replaces the page header inside the screen | The shell owns the real top bar. Back exits the mode (`PopScope`). |
| T09/T14 | Features never touch Drift | `tf_data` additive: `PatchValue` typedef, `bulkDelete`, `bulkDeleteCounts`, `restoreDeleted`, `bulkRestore`, `TombstoneService.restore`, `TaskTagRepository.watchTagsByTask/bulkChangeTag/restoreTags`; `tf_ui` `TfIcons` gained 8 icons | Needed for undoable bulk edits and delete Undo (no restore existed). Tested in `bulk_task_ops_test.dart`. |

## P1-T20, P1-T23, P1-T24 (reminder service, export back, importer v2)

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T20 | `platform/notifications/` with `reminder_scheduler.dart`, `local_notifications_scheduler.dart` | Reused the P0 `lib/src/notifications/` abstraction (`NotificationScheduler`, Android, Windows, fake). Added `permissionStatus()`, `canScheduleExact()`, `supportsActions` to the interface; the reconciler lives in `features/reminders/` | The abstraction and both platform implementations already existed from the P0 spike; a second one would duplicate it. |
| T20 | Reconciler registers "at most 100" | Planner cap stays 100; a second cap `osCap` (400) bounds planned + snoozed registrations (Android keeps ~500 alarms). The excess is counted in the status and registered later | Spike doc: Android limit; snoozes sit outside the planner cap. |
| T20 | Per-occurrence dismissal | Implemented per DECISIONS T04-7 with NO new column: a `fired` registration with the planned fire time means "dismissed". Additive tf_data methods: `ReminderRepository.changes()` (change stream) and `RecurrenceOverrideRepository.setStatus` | The plan's own decision; both methods are tested in tf_data. |
| T20 | Boot re-registration in Android manifest/receiver | Nothing added: the P0 manifest already declares `RECEIVE_BOOT_COMPLETED` and the plugin's boot receiver. The reconciler also compares with `pendingIds()` at every launch, so a lost alarm heals on the next start | Spike doc. Unverified on a device. |
| T20 | Timezone/clock change | Detected by a one-minute tick comparing zone name/offset and the wall clock against the expected time (jump over 2 min), plus on resume and at local midnight. There is no OS broadcast for it in Flutter | No platform channel needed; worst case a change is noticed within a minute while the app runs, or at the next launch. |
| T20 | Notification tap payload `taskflow://tasks/<id>?occ=` | `taskflow://task/<id>?occ=<date>` (the existing link host); `NotificationLink` gained `taskId` and `occurrence` | The existing, tested format; routing unchanged. |
| T20 | Quiet hours, default offsets from settings | The reconciler takes a `quietHours` callback; nothing supplies one until T21 builds the settings | T21 owns those preferences. |
| T23 | Exporter in `packages/tf_data/lib/src/export/` | `packages/tf_import/lib/src/export/` | It shares the mapper helpers (`combineNotes`, legacy time) and its round-trip tests need the import pipeline; tf_data cannot depend on tf_import. |
| T23 | Ids of rows created in TaskFlow: fresh UUIDv4 | The row's own id (UUIDv7) | A fresh id on every export would make every later merge insert duplicates in the old app. Ids are opaque strings to it. |
| T23 | `settings` from `legacy_json` if retained | `settings` is never exported | `writeSettings(data.settings)` overwrites the old app's settings wholesale; the importer does not keep them anyway. |
| T23 | "Merge-safe" and "Full" outputs | Merge-safe only | No retained raw rows for the other tables. Replace mode cannot be made safe by file content (it clears every table first), so the file says so (`notice`, `mergeOnly`, `omittedTables`) and the UI warns. |
| T23 | `.gz` only if the old app can open it | Offered: `ImportExportPanel.tsx` decompresses by the `.gz` file name | Checked in the old source. |
| T23 | Progress with cancel in the export UI | Quiet working indicator, no cancel | The file is built in memory in well under a second; nothing is written until the save dialog returns, so cancelling leaves no partial file. |
| T24 | Reminder only "if in the future" | Every `reminderAt` of an open task becomes a reminder, past ones included | The mapper must be deterministic (no clock); the planner ignores past reminders. |
| T24 | Re-run "updates untouched rows only" | Also re-applies a mapping version bump to untouched rows (`reapply`), scoped per collection by `mappingChanges`; edited rows are reported as conflicts and never overwritten | Task brief; `mappingVersion` is now 2. |
## P1-T15..T17

| Task | Plan said | Done instead | Why |
|---|---|---|---|
| T15 | Detail tabs (Tasks/About), embeds T09 list | One page: header, quick add, own small task list | T09 is a concurrent lane; milestones/notes/stats have no data |
| T15 | Drag projects between areas, duplicate, start/due dates in the form | "Move to area" menu only; no duplicate; no dates | Tap alternative first; scope |
| T15 | Progress percentage | Quiet text counts only | docs/design/README.md "Do not copy from the images" |
| T16 | `features/projects/areas_screen.dart` | `features/areas/` | Matches the existing folder layout |
| T17 | "last used" column | Omitted | No data model |
| all | ARB keys appended at the end | `projectsDetailTitle`, `areasTitle`, `tagsTitle` were moved from the middle of the file into the new blocks | The block-per-prefix convention test fails otherwise |

## 2026-11-01 P1-T15..T17 audit fixes

- TOKENS.md 18.5 gained an additive "Organisation screens" table for the nine new `TfIcons` entries (arrowUp, arrowDown, back, expandMore, pause, restore, merge, folderMove, filter). No name collisions; `pause` shares `pause_circle` with the On hold status deliberately.
- Reorder has no drag gesture; the keyboard and tap alternative is the Move up/down buttons (menu items on phones), covered by a Tab+Enter test.
## P1-T11/T12 deviations

- Inline-created projects and tags (picker "Create") are written at once, outside the form's save transaction, so they remain if the form is cancelled. The picker API needs the entity immediately.
- Advanced fields are expanded by default from 600px up (the plan said collapsed below 600), and auto-expand when they hold values or errors.
- Subtask reorder is up/down buttons (the tap alternative), no drag handle yet.
- An unparseable estimate text shows the field's own message but does not block Save (the duration field reports no value for it).
- Duplicate acts on the saved task (disabled while the form is dirty). Delete has the destructive confirm with counts but no Undo (no restore API exists in tf_data).
- Quick capture opens via `tfPushOverlay` (non-modal queue) so its unsaved-changes guard can open on top of it. Sticky project/priority is in memory for the session, not persisted.
- Added `material_symbols_icons` to the app's pubspec (same version as tf_ui) for icon buttons.

## P1-T11/T12 audit changes (2026-11-01)

- Resolved: inline-created projects and tags are no longer written outside the save (see DECISIONS). The earlier deviation above no longer holds.
- `material_symbols_icons` removed from the app (it was pinned exactly, same as tf_ui, but TfIcons now covers the form's needs: `TfIcons.close`, `moveUp`, `moveDown` added to tf_ui).
- tf_ui text fields gained optional `inputFormatters`, `contentDirection` (layout follows the first strong character, for Urdu and Arabic) and `foldPastedLineBreaks`.
- Known limit: a paste from the soft keyboard or the context menu goes through Flutter's single-line filter, which drops line breaks before any formatter sees them ("milk" + "eggs" becomes "milkeggs"). Ctrl/Cmd+V is handled (breaks become one space), and the coordinator folds breaks in saved titles. A full fix needs a custom editable in tf_ui.
- Reminder edits elsewhere count towards the conflict check; the reminder rows carry no hlc, so the check compares their content.

## P1-T10 / P1-T13 deviations

- Inbox keeps a task that was given a due date while it is less than 24 hours old (rule D1, the old app's rule); only a project, category, Someday or completion removes it at once. The triage panel shows the due date so the action is visible.
- Detail inline edits do not offer Undo (every edit is one tap to change back; Undo for several rapid edits would be noisy). Delete and duplicate keep theirs.
- Drawer is a transparent route page plus a resizable panel, not `showTfPanel`, so the route stays deep-linkable.
- Inbox "convert to project" and process-one mode not built.

## P2-T16 / P2-T18 deviations

- **Screen inventory.** `01-SCREEN-INVENTORY.md` has no Sync screen (04-SYNC-READINESS listed it as out of scope until now) and there is no design image for it. The screen follows the Settings rows and Data and backup page (S-84, S-90) and uses existing tf_ui components only. It needs an S-number and a design pass from the owner.
- **Pairing code.** The plan says a 6-word code. `PairingSecret` (tf_sync) is a 26-character code (128 bits), so the screen shows, copies and accepts that. There is no QR code (no camera plugin).
- **Folder transport on Android.** Disabled with an explanation, as the P2 design says (scoped storage).
- **tf_sync pubspec.** `test` was a regular dependency, which made `flutter pub get` fail in apps/taskflow; fixed upstream on the integration branch (test_api and matcher instead), merged here.

## P3-T14 / P3-T18 deviations

- **Foreground service plugin.** The plan's default (D6) is `flutter_foreground_task`. The P0 spike chose `flutter_local_notifications` for reminders, and that plugin (pinned at 22.3.3) already ships a foreground service with a chronometer and action buttons, so it is used: no second plugin, no Kotlin. Service type is `specialUse` (nothing standard fits a timer); Google Play needs a declaration for it before a store release.
- **Notification buttons open the app.** Pause, Resume and End carry `showsUserInterface`, so the tap runs in the main isolate with the controller and database. A silent background action would need its own isolate and database access.
- **Hardening scope.** The width matrix is 360 px at 2x text on both platforms, light and dark (not also 600, 1024 and 1440 for every screen), and the performance checks of P3-T18 (500 blocks, 3,000 tasks, `EXPLAIN QUERY PLAN`) were not added.
- **Shared components changed for P3-T18 (tf_ui):** `TfTimeGrid` (header capped at 60% and scrollable, named Tab order), `TfKanbanBoard` (named column order), `TfToastHost` (the empty region is not a Tab stop). The P1 `focus_order_test.dart` was adapted: its walk now ends at the top bar's New button because Tab no longer gets trapped before it.

## P7-T35 / T42 / T43 deviations (settings, help, health)

- **S-84 two-pane settings.** The spec says desktop shows the section list and the section side by side. The hub is a drill-down on both platforms (each section is a route); Help is two-pane from 720 px. A two-pane settings shell would have to host every existing section screen (backup, sync, notifications, energy) inside a pane, which is a larger rework of those screens than this task.
- **S-85 appearance.** Built: theme, density, text size, accent (curated set and a contrast-checked hex), preview, reset. Not built: palette variants (design decision pending, S-85 note), font family, colour and font pickers as overlays (inline swatches and a text field instead). Stored per device, not synced (P7-S1 in DECISIONS).
- **S-93 guided tour.** Not built; it depends on the onboarding work (P7-T41, C-53). Help shows searchable topics, links to screens, the shortcut reference and the version.
- **S-95 repair orphans, diagnostics export.** Not built (see P7-S8). The check reports; it does not change data.
- **ST-04 progress.** The launch screen has an indeterminate bar, not a step count: opening a database reports no steps, and a count would need a hook in `database.dart`, which another agent is changing.
- **ST-07 blocking notice.** A persistent banner at the top of every screen, not a modal, so backing up and freeing space stay possible.

## P7-T29 / T31 / T32 / T36 deviations (apps/taskflow, 2026-11-09)

- **T29 dashboard.** No free drag reorder or resize (buttons instead, P7-V2); no Chart or Timeline widget kinds; "Focus score" is minutes against the goal; the configure UI is a dialog on both platforms (the plan asks for a sheet on Android); the layout is shared as order, size and settings, the column count comes from the width.
- **T31 student mode.** Entry is a link on Projects and a palette command, hidden with Projects (no module slot of its own). Study time is not fed from focus sessions. The percent grade scale is not configurable on screen (the domain supports it).
- **T32 focus sound.** Not the inline selector of S-49's desktop note and not an Android sheet: one route under Focus. No foreground-service type, ducking or silent-mode handling, and no sound that starts with a focus session. The plan's "Table: presets in settings JSON" is device preferences. The synthesis lives in `tf_domain` as WAV builders; the plan's `ToneSynth` name and FFT tests are replaced by exact zero-crossing counts, because the tones are whole-Hz sines.
- **T36 categories, priorities, statuses.** Schema step F is not built (P7-D2): statuses and priorities keep their enums, so there is no status editor, no per-project statuses, no reset to defaults and no priority rename or recolour; categories are managed over the existing `tasks.category` column (rename, merge, remove) with no category table, order or colour. The plan's acceptance "migration preserves every task's status" does not apply (no migration).
