# Phase P0 (Scaffold and import) implementation plan

Repo `/home/user/TaskFlow-revamped`. Old app (READ-ONLY, never edit) `/home/user/taskflow`. Written 2026-11-01.
Each task is written for an agent with no other context. Read the cited sections before coding. A "spec ref"
is `doc section`. Paths are relative to the repo root unless they start with `/home/user/taskflow`.

Abbreviations: ROADMAP = `docs/ROADMAP.md`; SCAFFOLD = `docs/superpowers/specs/2026-09-17-app-scaffold-design.md`;
A = `docs/specs/00-STAGE-A-DECISIONS.md`; CI-INV = `docs/specs/02-COMPONENT-INVENTORY.md`; SCR = `docs/specs/01-SCREEN-INVENTORY.md`;
OVR = `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md`; SYNC = `docs/specs/04-SYNC-READINESS.md`; TOK = `docs/design/TOKENS.md`;
DREADME = `docs/design/README.md`; OLD = `/home/user/taskflow/src`.

---

## 1. Goal, exit criterion, and what a headless agent can verify

### Goal (ROADMAP P0, SCAFFOLD)
`apps/taskflow` (Windows + Android) with all 22 `tf_ui` components, i18n set up (English only), the 12-destination shell, Today on
real data, a re-runnable importer for the old app's `AppData` JSON, reconciliation report, Flutter export + weekly auto-backup,
two notification spikes (Windows toast with MSIX identity, Android local notification, no FCM), and MSIX + APK builds in CI.

### Exit criterion (ROADMAP P0 table, verbatim)
"Real export imports with matching counts; re-import creates zero duplicates; backup restore is identical."
Per ROADMAP section 7, a phase ends only when this holds in real use. An agent can only prove the synthetic-fixture equivalents.
The final gate task (P0-T33) is owner-blocked.

### What an agent CAN verify in the headless Linux container
- `dart test` / `dart analyze` / `dart format` for `tf_domain`, `tf_data`, `tf_import` (pure Dart; libsqlite3 is present).
- `flutter analyze`, `flutter test` (widget tests run on the headless `flutter_tester`; no display needed) for `tf_ui` and `apps/taskflow`.
- Database tests with in-memory `NativeDatabase` (same `Fixture` pattern as `packages/tf_data/test/support/fixture.dart`).
- Round-trip tests: synthetic export -> import -> re-import -> counts/dumps; backup -> restore -> identical dump.
- `flutter build apk --debug` ONLY if an Android SDK is present (none was found on this box: `ANDROID_HOME` empty). Try; if the SDK
  cannot be installed through the proxy, record "not verified here" and rely on the CI job (P0-T29).
- `flutter build linux` / `flutter build web` are NOT P0 targets (A section 1.1). Use `flutter build web --no-pub` or `linux`
  only as a compile smoke if the toolchain is present; do not commit those platform folders.
- Run `python3 tool/verify_tokens.py` (token contrast) when any colour changes.

### What an agent CANNOT verify (must be written up as "unverified, owner checklist")
- Anything on Windows: `flutter build windows`, MSIX install/identity, a toast firing while the app is closed, window chrome, hover tooltips on a real pointer.
- Anything on a device: Android notification delivery, exact-alarm permission prompt, back gesture, FAB/bottom-nav collisions, SAF file pickers, keyboard avoidance.
- Visual fidelity against the reference images (no goldens exist; DREADME "chain of authority": goldens come only from an approved Flutter build).
- Importer behaviour on the owner's real data (legacy quirks; see section 2.D and P0-T33).
- Every task that touches those gets an "Owner verification" line in `docs/handoff/P0-OWNER-CHECKLIST.md` (created in P0-T32).

### Working rules for every agent
1. Branch `p0/<task-id>-<slug>` off the latest P0 integration branch; one task = one PR-sized change; commit often.
2. Never edit `/home/user/taskflow`. Never change frozen docs (`docs/specs/00-04`, `docs/design/TOKENS.md` values) except where a task says so; when a doc looks wrong, write the deviation into the task's PR description and `docs/handoff/P0-DEVIATIONS.md`.
3. After each task: `dart format`, analyzer clean with `--fatal-infos`, all tests green, generated code regenerated and committed (`pubspec.lock` is git-ignored, so pin exact versions in `pubspec.yaml`, ROADMAP section 5).
4. Never use `double` for money (A section 1.2). Dates are `LocalDate`, never `DateTime` (A section 1.2).
5. Widgets never import `package:drift` or `tf_data/src/*` (A section 1.2 repository boundary; enforced by P0-T10's architecture test).
6. Every user-facing string goes through `context.l10n` from P0-T11 onward; before T11, tf_ui components take all text as constructor parameters (no hard-coded English).

---

## 2. Facts established from the old app (replaces the earlier "unknown format" caveat)

Source of truth: `OLD/types/index.ts` (`AppData`, lines ~822-886), `OLD/lib/sync/export.ts`, `import.ts`, `autoBackup.ts`,
`OLD/components/settings/ImportExportPanel.tsx`, `OLD/lib/db/finance.ts` (`recalcBalance`), `OLD/lib/utils/ids.ts`.

### 2.A Container format (confirmed)
- `exportAppData()` returns `AppData = { version: 2, exportedAt: <ISO datetime>, settings: UserSettings, <49 collections> }`.
- Files: `taskflow-backup-YYYY-MM-DD.taskflow` (pretty JSON; fallback when `CompressionStream` is missing) and
  `taskflow-backup-YYYY-MM-DD.taskflow.gz` (gzip of compact JSON). Detect gzip by magic bytes `1f 8b`, never by extension.
- Old import validity check: `version` truthy and `tasks` present, else "Invalid .taskflow file". Our reader must be at least that strict and must reject `version != 2` with a specific message (SCR S-91 Error).
- All ids are strings from `crypto.randomUUID()` (`OLD/lib/utils/ids.ts`), except singleton rows `rpgProfile.id == 'profile'`, `rpgProgram.id == 'program'`. Ids are therefore valid UUID text for ordinary rows.
- All dates are `YYYY-MM-DD` strings (no timezone problem); all timestamps are ISO datetime strings. `Task.scheduledFor` and `reminderAt` are ISO datetimes.
- Money is JS `number` in MAJOR units (floats). Account `balance` is a STORED value; `recalcBalance` = `baseBalance + sum(income) - sum(expense) +/- transfers - charges(on chargesAccountId)`.
- Old auto-backup (`autoBackup.ts`): if `settings.autoBackup` and `lastAutoBackup` (YYYY-MM-DD) is 7+ days old, on app start, download a `.taskflow.gz` via the browser, set `lastAutoBackup`. There is no folder, no retention. Old import modes: `replace` (clear all tables first) and `merge` (upsert by id, newer `updatedAt` wins; tables without `updatedAt` are put only if absent).
- `settings` is NOT a Dexie table; it is localStorage JSON (`UserSettings`: categories, assignees, statuses, priorities, theme, palette, density, font, accent, xp, level, streakShields, login/combo fields, weeklyChallenge, autoBackup, lastAutoBackup).

### 2.B Data-loss facts in the OLD export (owner must know; cannot be fixed on our side)
1. `attachments[].blob` is a `Blob`; `JSON.stringify` turns a Blob into `{}`. **Attachment file bytes are not in the export, only metadata** (`name,type,size,taskId`). Real attachments need a different path (not P0). Report this in the reconciliation report as "N attachment rows, 0 bytes recoverable".
2. `financeTransactions[].receiptImage` is a base64 data URL and IS exported (large). Keep it in the archived source; the receipt vault is P6.
3. Hard deletes in the old app leave no trace; there are no tombstones. A re-import cannot know a record was deleted in the old app (default: report "present in ledger, absent from this export", never auto-delete).
4. No `createdAt` column exists in any `tf_data` table, so legacy `createdAt` has no home (see 2.D).

### 2.C Collection -> tf_data mapping (all 49 `AppData` collections + `settings`)
Status: **P0** = imported now into an existing schema v1 table; **GAP** = field has no column yet; **Phase Pn** = whole collection waits
for that phase's table (ROADMAP section 2: "each arrives in the phase that uses it"). In P0 every deferred collection is still
COUNTED in the report and its raw rows stay in the archived source file (P0-T22).

| # | Legacy collection (type) | Destination | Notes / field gaps |
|---|---|---|---|
| 1 | `tasks` (Task) | `tasks` (P0) | `id`->id (see 2.E); `name`->title; `description`+`notes`->notes (default: `notes`, with `description` prepended when both non-empty, separated by blank line; record rule in mapping doc); `status`/`priority` enums are identical strings to `TaskStatus.dbValue` / `Priority.dbValue` (very_high..very_low); `dueDate`->dueDate (`''` or missing -> null; old `importCSV` writes today's date when blank, so cannot distinguish; keep as-is); `scheduledFor` (datetime)->`scheduledDate` = date part as written (no tz conversion); `linkedProjectId`->projectId (null if absent); `taskNumber` (int)->NOT reused (new numbers are device-prefixed strings, SYNC 4.3): allocate `<prefix>-<n>` in ascending legacy `taskNumber`, then `createdAt`, only on first insert; legacy number kept in ledger; `completedAt`: legacy has none -> for `completed` tasks use `updatedAt` millis (quirk, flag in report); `position`: derive by legacy order (`sortOrder` n/a) = index within project sorted by `createdAt`. **GAP (no column):** `category`, `assignee`, `timeLogged`, `timeEstimate`, `blockedBy[]`, `sectionId`, `isPinned`, `color`, `startDate`, `coverEmoji`, `rating`, `storyPoints`, `linkedGoalId`, `worldClockTz`, `voteCount`, `reminderAt`, `createdAt`. P1 (reminders, estimates, pin) needs `reminderAt`, `timeEstimate`, `isPinned`, `category` and `sectionId` before real use; see decision D4. |
| 2 | `tasks[].tags` (string[], names only; no Tag table in old app) | `tags` + `task_tags` (P0) | Derived. Tag identity = trimmed name, case-insensitive match to existing live tags (partial unique index `uq_tags_name` is case-sensitive, so normalise in the mapper). Tag id = v5(`legacy`, `tag|<lowercased name>`). `task_tags` id = v7 first time, ledger-keyed `task_tags|<taskId>|<tagId>`. Colour null. |
| 3 | `recurringTasks` (RecurringTask) | `recurrence_rules` (P0) **+ a host task** | New `recurrence_rules.task_id` is NOT NULL FK to tasks, but a legacy RecurringTask is a template with no task. Mapper creates one host `tasks` row per template (id = v5 `legacy`, `recurringTask|<id>`; title=`name`, priority, status `not_started`, dueDate=`firstDate`, projectId null). `frequency` map: `daily,weekdays,weekly,biweekly,monthly,custom` same; `last_day_of_month`->`lastDayOfMonth`; `interval`->interval (only meaningful for custom); `firstDate`->startDate; end = `never` (old app had no end). **GAP:** `isActive` (paused rule), `autoAdvance`, `category`, `assignee`, `createdAt`. Default: inactive templates are imported but their host task gets status `on_hold` and the rule row is still written (report count `inactive_rules`). Verify the exact `Frequency` string set against `tf_domain` `Frequency.fromDb`. |
| 4 | `taskSchedule` (TaskScheduleEntry) | `recurrence_overrides` (P0) | `recurringId`->ruleId (via rule created in row 3); `occurrenceDate`->occurrenceDate; `overrideDate`->rescheduledTo; `status`->status; `overridePriority`->priority; `notes`->notes. Id is natural-key v5 `recurrenceOverrideId(ruleId, occurrenceDate)` (tf_domain). **GAP:** `overrideAssignee`. Duplicates on (ruleId,date) collapse; count them. |
| 5 | `subtasks` | `subtasks` (P0) | `name`->title, `isDone`->done, `sortOrder`->position. Orphan `taskId` -> skipped, listed. |
| 6 | `badges` (Badge: badgeType, earnedAt) | Phase P7 | Count only. |
| 7 | `areas` | `areas` (P0) | `color`->colour; **GAP:** `description`. `icon` absent in legacy (null). |
| 8 | `projects` | `projects` (P0) | `areaId`, `name`, `color`->colour, `description`. `status` active/paused/completed/archived -> `archived = status in {completed, archived}`; **GAP:** `paused` vs `completed` distinction and `icon` (emoji; `projects` has no icon column). |
| 9 | `milestones` | Phase P4 (goals and milestones) | Count only. Fields: projectId,name,description,dueDate,status,sortOrder. |
| 10 | `sections` (TaskSection) | Phase P1 (needed by tasks via `sectionId`) | Count only in P0. |
| 11 | `pages` (Page) | Phase P5 | Markdown `content`, tags, `linkedTaskIds`. Count only. |
| 12 | `noteVersions` | Phase P5 | Count only. |
| 13 | `noteFolders` | Phase P5 | Count only. |
| 14 | `habits` | `habits` (P0) | `name`; `color`->colour; `icon`; `frequency` daily/weekly + `targetDays` (0=Sun..6=Sat) -> `scheduleDays` ISO digits (Sun=0 -> 7; sorted, e.g. Mon/Wed/Fri = `135`); daily with empty `targetDays` -> `1234567`; weekly with empty `targetDays` = quirk, default `1234567` and flag (needs real data, see 2.D). `startDate` is NOT NULL and absent in legacy: default = earliest completion date, else date part of `createdAt`. `isArchived`->archived. `shieldsAvailable` = `settings.streakShields` is global, not per-habit: default 0 (flag). `streak`/`longestStreak` are STORED in legacy and deliberately have no column (tf_data README "things deliberately absent"); never imported, only used for the reconciliation comparison (2.F). **GAP:** `description`. |
| 15 | `habitCompletions` | `habit_completions` (P0) | habitId (mapped), `date`, `completedAt`->recordedAt millis. Natural-key id `habitCompletionId(habitId, date)`; duplicate (habit,date) collapse and are counted. |
| 16 | `habitChallenges` | Phase P4 | Count only. |
| 17 | `habitSkipLogs` | `habit_skips` (P0) | `reason`; natural-key id `habitSkipId`. |
| 18 | `moods` / 19 `sleepLogs` | Phase P4 | Natural keys exist already in tf_domain (`moodLogId(date)`, `sleepLogId(date)`). Count only. |
| 20 | `focusSessions` | Phase P3 | Count only. |
| 21-22 | `goals`, `keyResults` | Phase P4 | Count only. |
| 23-24 | `sprints`, `sprintTasks` | Phase P7 | Count only. |
| 25 | `readingItems` | Phase P5 | Count only. |
| 26 | `comments` | Phase P1/P7 (owner decides, D6) | Count only. |
| 27 | `activityLog` | Phase P7 | Count only. |
| 28-29 | `customFields`, `customFieldValues` | Phase P7 (locked feature, A section 2.1) | Count only. |
| 30-31 | `automationRules`, `automationLogs` | Phase P7 | Count only. |
| 32 | `savedFilterViews` | Phase P3 | Count only. |
| 33 | `attachments` | Phase P7 | **Bytes not in export (2.B-1).** Count only; report 0 recoverable bytes. |
| 34 | `taskRelations` | Phase P7 | Count only. |
| 35 | `taskVotes` | Phase P7 (kept, A section 2.1 item 1) | Count only. |
| 36-40 | `rpgProfile, rpgCards, rpgProgram, rpgProgramDays, rpgSeasons` | Phase P7 | Natural keys exist (`rpgProgramDays`, `rpgCards`, `badges` in `NaturallyKeyedTable`). Count only. |
| 41-42 | `routineItems`, `routineLogs` | Phase P4 | Natural key `routine_logs(item,date)`. Count only. |
| 43 | `financeAccounts` | `accounts` (P0) | `type` cash->`cash`, digital->`wallet` (decision D7); `baseBalance`->`openingBalanceMinor` (major*10^decimals, decimal-safe); `balance` is stored-and-possibly-stale: NOT imported, used only in reconciliation (2.F); `color`,`icon`: `accounts` has neither column (**GAP**); currency: legacy has no currency, default PKR (`Currency.pkr`, owner D8). |
| 44 | `financeCategories` | `finance_categories` (P0) | `type`->kind, `icon`, `color`->colour; **GAP:** `isDefault`. |
| 45 | `financeTransactions` | `transactions` (P0) | `amount` float major -> `amountMinor` via string/rounded decimal conversion, reject (report as error, skip record) when more fractional digits than the currency allows after rounding to 1e-6; `type`->entryType; `categoryId` (missing/unknown -> null, counted); `description`; `date`. No supersession/void rows (legacy edited in place, so no history exists). **GAP:** `tags[]`; `receiptImage` (P6 receipt vault). Orphan `accountId` -> skipped, listed, blocks "clean" status. |
| 46 | `financeTransfers` | `transfers` (P0) | `amount`,`charges`->feeMinor,`chargesAccountId`->feeAccountId, `description`, `date`. `from == to` violates the table CHECK -> skipped+listed. |
| 47 | `financeBudgets` | Phase P6 | **GAP:** legacy has no month period (SCR S-63 note); `budgets` id is `budgetId(categoryId, 'YYYY-MM')`, so P6 must decide how a period-less limit is expanded. Count only. |
| 48-50 | `financeSavingsGoals`, `financeDebts`, `financeRepayments` | Phase P6 | Count only. |
| - | `settings` (localStorage) | Phase-specific | Not imported in P0. Reported as "settings: present, N keys". `autoBackup`/`lastAutoBackup` inform the default of the new auto-backup toggle only. xp/level/combo/streakShields -> P7; theme/density/font/accent -> P1 settings; categories/priorities/statuses/assignees -> P1 (see D4). |

(The table numbers 49 collections; the numbering above skips because rows group collections. The Dart code must iterate the
canonical list in `export.ts`, see P0-T19.)

### 2.D What still needs a REAL export file (legacy data quirks only; shape is known)
Mark every item `[NEEDS-REAL-EXPORT]` in the report/handoff. The structure is NOT uncertain any more.
1. `exportedAt`, `version` actual values (expect `2`; older Dexie data could have been exported under another version).
2. Whether any collection key is missing/null in a real file (all are `?` optional except `tasks,recurringTasks,taskSchedule,subtasks,badges`).
3. Non-UUID ids in practice (e.g. rows created by `importCompetitor.ts`, Todoist CSV, demo data, or older app versions); duplicate ids across collections.
4. `Task.dueDate` blank strings vs null vs sentinel dates; `dueDate` on completed tasks; datetimes with `Z` vs local offset.
5. Habits: weekly habits with empty `targetDays`; habits whose stored `streak` disagrees with completions (expected).
6. Orphans: tasks pointing to deleted projects, subtasks to deleted tasks, transactions to deleted accounts/categories, `blockedBy` ids.
7. Float artefacts in money (`0.1+0.2` style) and amounts with more than 2 decimals; negative amounts; `balance` vs recomputed drift per account.
8. Recurring templates: how many are inactive; whether `taskSchedule` rows exist for dates before `firstDate`; whether real recurring tasks were ALSO materialised into `tasks` rows (would double count: check name+date collisions).
9. Duplicate tag names differing only by case/whitespace; empty-string tags.
10. Presence/size of `receiptImage` and of `attachments` rows (bytes confirmed absent from the format, verify on a real file).
11. Sizes: total file size and largest collection (decides isolate parsing and progress granularity, SCR ST-11).
12. Export taken from which browser profile/device (the old app has no sync; each device holds its own data. The owner has "main PC", a second PC and a phone per ROADMAP P2: which export is canonical?).
To avoid sending private data, P0-T23 builds `tool/inspect_export.dart`: it prints structure only (collection names, counts, per-field presence and JS type, id shape histogram, min/max dates, orphan counts, money precision histogram) and NO values. Owner runs it on their file and pastes the output.

### 2.E Identity decisions (defaults)
- **Reuse the legacy UUID as the new primary key** when the legacy id matches `^[0-9a-f]{8}-...$` (case-insensitive, lower-cased). Otherwise derive `Uuid.v5(legacyNamespace, '<collection>|<legacyId>')`. Consequences: (1) re-import is idempotent by construction; (2) the same export imported on two devices yields identical ids, so P2 sync merges as the same rows; (3) P1's "export back to the old format" keeps ids stable. Natural-key tables always use the tf_domain deterministic ids over the MAPPED parent id (habit_completions, habit_skips, recurrence_overrides).
- Host tasks and tags (rows 2 and 3) use v5 under a new `legacy` namespace in `tf_domain` (P0-T16).
- A local-only ledger records source -> target for change detection and reporting (P0-T17).

### 2.F Reconciliation report (what "matching counts" means)
Machine-readable `ImportReport` (JSON, versioned `reportVersion: 1`) + a plain-language summary screen:
- Header: source sha256, source `version`, `exportedAt`, mapping version, run id, started/finished.
- Per legacy collection: `read, mapped, inserted, updated, unchanged, collapsedDuplicates, skippedOrphans, skippedInvalid, conflictSkipped, deferredToPhase`. Invariant: `read == inserted+updated+unchanged+collapsedDuplicates+skippedOrphans+skippedInvalid+conflictSkipped` for P0 collections; deferred collections report `read` + phase only.
- Derived rows: tags created, task_tags created, host tasks created.
- Per destination table: live row count after run, equality to expected.
- Finance, per account: `legacyStoredBalance`, `legacyRecomputedBalance` (baseBalance + txns + transfers per `recalcBalance`), `tfBalance` (tf_domain `Ledger` over imported rows), `deltaStoredVsTf`, `deltaRecomputedVsTf`. Status `MATCH` only when `tfBalance == legacyStoredBalance` to the minor unit; `DRIFT` when stored != recomputed (legacy bug; the owner chooses which number is real); `MISMATCH` otherwise (blocks the P6 area move; ROADMAP section 3 rule 3).
- Habits: derived streak (tf_domain `StreakCalculator`) vs legacy stored `streak`/`longestStreak`, informational only.
- Warnings list with record ids for every quirk above.

### 2.G Re-run policy (ROADMAP section 3 rules 1-3)
Per record, compare source content hash and target state:
1. Not in ledger -> insert (new row, new stamp), write ledger row `(collection, legacyId, newTable, newId, contentHash, targetHlcAfterWrite)`.
2. In ledger, hash unchanged -> `unchanged`, zero writes.
3. In ledger, hash changed, target row's `hlc == ledger.targetHlc` (not touched in Flutter) -> update, re-stamp, refresh ledger.
4. In ledger, hash changed, target hlc differs (edited in Flutter) -> do NOT overwrite; `conflictSkipped` + warning (one owner per area).
5. In ledger, absent from this export -> report `missingFromSource`; no tombstone.
Whole import = ONE transaction (SCR S-90 Error: "a failed import must leave the database untouched"); validation of the file happens before any write.

---

## 3. Task list

Size: S under ~2h, M half a session, L one full session. Order is by id; dependencies are explicit. Parallel lanes:
Lane UI (T01-T07), Lane APP (T08-T15 depends on T01 only partly), Lane DATA (T09, T16-T18), Lane IMPORT (T19-T24), Lane BACKUP (T25-T26),
Lane SPIKE (T27-T28), Lane CI (T29-T31). Anything marked OWNER cannot finish headless.

### P0-T00 (S) Toolchain pin and baseline
- Do: run `flutter --version`, `dart --version`; record exact versions in `docs/TOOLCHAIN.md` (create) and pin `subosito/flutter-action` `flutter-version:` in `.github/workflows/ci.yml` (currently `channel: stable`, unpinned, contrary to ROADMAP section 5). Run baseline `flutter test`/`flutter analyze` in `packages/tf_ui`, `dart test` in `tf_domain`/`tf_data`. Check `ANDROID_HOME`; if no SDK, note it.
- Files: `docs/TOOLCHAIN.md`, `.github/workflows/ci.yml`.
- Accept: baseline green (record test counts); versions written; CI file still valid YAML (`python3 -c "import yaml,sys;yaml.safe_load(open('.github/workflows/ci.yml'))"`).
- Deps: none.

### Group A: tf_ui (reference: F-02-core-components.png, 22 numbered items; CI-INV C-01..C-24, C-37, C-39, C-41, C-63, C-64; TOK section 16)
Existing: items 1-5 (TfButton 4 variants + TfIconButton). Remaining 17 items: 6-22. Pattern to copy: `packages/tf_ui/lib/src/components/button.dart`
(StatefulWidget, `TfColorSet.of(context)`, `TfMotion.of(context)`, exposed `FocusNode`, `Semantics`, Enter/Space activation) and
`packages/tf_ui/test/components/button_test.dart`. Notes: the F-02 board's status labels ("On track/At risk/Blocked") are WRONG; use the six
statuses of TOK 16.1. Do not copy board text such as "Consistent components..." (DREADME "Do not copy from the images").
Rules for every component in this group: no hard-coded English strings (all text and semantic labels are parameters); reads colours from
`TfColorSet`; durations/curves only through `TfMotion.of(context)`; focus ring = 2px `focusRing` colour, never removed (TOK 11); disabled shows a
reason via a `disabledReason` string surfaced as tooltip (desktop) and `Semantics.hint` (CI-INV C-01 notes); Android hit area 48 (TOK 14) using
`Theme.of(context).platform`; both themes; barrel export in `lib/tf_ui.dart`; every state in a widget test; each test file also pumps light+dark.

### P0-T01 (M) tf_ui shared infrastructure + Tooltip (F-02 item 19) + retrofit
- Create: `lib/src/foundation/interactive.dart` (`TfInteractive`: hover/pressed/focus/disabled tracking, Enter/Space, cursor, focus ring decoration helper `tfFocusRing(...)` replacing the duplicated code in button.dart), `lib/src/foundation/density_scope.dart` (`TfDensityScope` InheritedWidget, default comfortable; `controlHeight(context)` returns 40/32 desktop, 48 on Android per TOK 13), `lib/src/components/tooltip.dart` (`TfTooltip`: dark `#0F2747` fill in both themes, white text, radius.sm, 8px h-padding, desktop hover only; on Android long-press shows it; text param; optional `shortcutHint`, CI-INV C-10). Modify `button.dart`: use `TfInteractive`; `TfIconButton` gains required `semanticLabel` and optional `tooltip` (CI-INV C-01: icon-only needs accessible label on both platforms, tooltip on desktop). Update `test/components/button_test.dart` accordingly.
- Spec: TOK 11, 13, 14, 16 (Tooltip row), 17.3 (tooltip: fast in, instant out); CI-INV C-10.
- Accept (tests): existing 5 button tests still pass; TfIconButton without label does not compile (required); hovering shows tooltip text after pump, leaving removes it (`TestGesture` mouse); long-press shows it under `debugDefaultTargetPlatformOverride = android`; with `MediaQueryData(disableAnimations: true)` no animation frames needed; focus ring present for keyboard focus; `TfDensityScope(compact)` makes a 32px control on desktop and still 48 on Android.
- Deps: T00. Size M.

### P0-T02 (M) Text inputs: Text field (6), Search field (7), Text area (8), Validation message (21)
- Create: `lib/src/components/text_field.dart` (`TfTextField`), `search_field.dart` (`TfSearchField`), `text_area.dart` (`TfTextArea`), `validation_message.dart` (`TfValidationMessage` + `TfValidationKind {success,error,warning,info}` using filled icons check_circle/error/warning/info, text colours from TOK 4 so contrast holds), `form_field.dart` (`TfFormField` wrapper: label, required/optional marker, help, error slot that RESERVES its height so errors never shift layout, CI-INV C-11, C-24). Tests in `test/components/`.
- Spec: TOK 16 (text field/search: 40px, h-padding 12, radius.md; text area min 96; focus = 2px border; error = 1px danger border + inline message); F-02 items 6,7,8,21; CI-INV C-11, C-12, C-24; SCR Android note: keyboard avoidance is the screen's job, not the component's.
- Accept: states default/hover/focus/filled/error/disabled/readonly render; error message appearing does not change widget height (`tester.getSize` equal before/after when `reserveErrorSpace: true`, the default); search field clear button appears only with a value and clears + calls `onCleared`; disabled search field exposes `disabledReason`; text area min height 96; controller and `onChanged` work; `Semantics` label/hint/error exposed; `TextField` height 40 comfortable, 32 compact desktop; error announces via `SemanticsService`/liveRegion (OVR section 8).
- Deps: T01. Size M.

### P0-T03 (M) Selection controls: Checkbox (9), Radio (10), Toggle (11)
- Create: `checkbox.dart` (`TfCheckbox` tri-state incl. indeterminate, 20px, radius.sm, `error` state; completion check animation `motion.fast` skipped when reduced), `radio.dart` (`TfRadio<T>` + `TfRadioGroup<T>` incl. whole-group disabled), `toggle.dart` (`TfToggle`: 24px track, states off/on/hover/disabled plus `pending` = mid-write per CI-INV C-03; async `onChanged` returning `Future<void>` shows pending then reverts visibly on exception).
- Spec: TOK 16; F-02 items 9-11; CI-INV C-03, C-04, C-05.
- Accept: each state widget-tested; Space toggles checkbox/radio/toggle when focused; tapping toggle with a `Future` callback shows pending (ignored taps while pending), settles on success, reverts + calls `onError` on failure; checkbox `onChanged(null)` => disabled and not focusable; semantics `checked`/`toggled`/`inMutuallyExclusiveGroup`; label param required (accessibility).
- Deps: T01. Size M.

### P0-T04 (L) Choice controls: Select/dropdown (12), Segmented control (14), Tabs (13)
- Create: `select.dart` (`TfSelect<T>`: closed/open/focus/disabled/error; options list uses `elevation.medium`, `radius.md`, selected row tinted; keyboard arrows/Enter/Escape; on Android (`TargetPlatform.android`) opens a bottom sheet instead of a floating menu per CI-INV C-17; supports disabled options, empty options message param), `segmented_control.dart` (`TfSegmentedControl<T>`: 36px, selected segment `color.primary` fill with `onPrimary` label, 2-7 segments, overflow: below available width becomes horizontally scrollable, CI-INV C-05), `tabs.dart` (`TfTabs`: 40px, underline indicator slides `motion.base`, optional count text, disabled tab, scrollable overflow, CI-INV C-41).
- Spec: TOK 16; F-02 items 12, 13, 14; CI-INV C-05, C-17, C-41; OVR section 7.4 (select becomes sheet on Android).
- Accept: open/close/select via mouse and keyboard; Escape closes and returns focus; select on android override shows `showModalBottomSheet` content; 7 segments in 320px width does not overflow (no `RenderFlex` error); tabs indicator animates (0 duration when reduced); each disabled item exposes reason; semantics roles (`isButton`/`isSelected`/tab).
- Deps: T01, T02 (validation message for select error), T03 not required. Size L.

### P0-T05 (M) Indicators: Chip/tag (15), Badge (20), Status indicator (22), Priority indicator, Avatar-free
- Create: `chip.dart` (`TfChip`: static, selectable, removable (x), dashed "Add" variant, with-colour, truncates with ellipsis and full value in tooltip, 28px, full-round), `badge.dart` (`TfBadge`: numeric with `99+` overflow, dot, label; variants neutral/accent(info)/success; zero hidden by default; per DREADME a count is quiet muted text, so provide `TfCount` muted-text variant and use it in nav), `status_indicator.dart` (`TfStatusIndicator`: 8px dot + label, six statuses from `TfStatusTone` using `TfIcons.status` glyph option; plus `custom` status with caller colour since statuses are user-editable, TOK 16.1; label supplied by caller), `priority_indicator.dart` (`TfPriorityIndicator`: glyph from `TfIcons.priority` + optional label, colours TOK 16.2; shape carries level, CI-INV C-63).
- Spec: TOK 16, 16.1, 16.2; F-02 items 15, 20, 22; CI-INV C-06, C-07, C-63, C-64; DREADME "Do not copy" (no red count badges on every icon).
- Accept: each variant/state rendered; chip remove callback + Delete key when focused; long label ellipsises and tooltip text equals full value; badge 100 renders `99+`; zero hidden; priority glyph differs for all five levels (assert the five `IconData` are distinct) and each has semantics label param; status colours equal TOK 16.1 hex (assert against `TfColorSet`).
- Deps: T01. Size M.

### P0-T06 (M) Navigation items (16, 17, 18)
- Create: `nav_item.dart` with `TfNavItem.top`, `TfNavItem.sidebar` (expanded: icon+label+optional muted count; collapsed: icon only wrapped in `TfTooltip`; active = filled pill with copper icon+label per TOK 16, outline icon idle / filled icon active per TOK 18.3 using `TfIcons.activeFill`), `TfNavItem.bottom` (56px high item, icon+label, active indicator, with-badge dot), `TfBottomNavFab` slot helper not required. Add `TfNavDestinationIcon` helper mapping `TfDestination` -> `TfIcons.destination`.
- Spec: TOK 16 (nav item row 40, bottom item 56, h-padding 12, radius.md), 18.3; F-02 items 16-18; SH-01/SH-02/SH-03 images; CI-INV C-37, C-39. Icon-only collapsed items need tooltip text and accessible label (parameters).
- Accept: states default/hover/focus/active/disabled/collapsed; bottom item >= 48 wide and 56 high; active fill axis = 1; count shown as muted text not a red badge; Enter activates; semantics `selected`.
- Deps: T01, T05 (TfCount). Size M.

### P0-T07 (S) Component catalogue test and README
- Create: `test/components/catalogue_test.dart`: for every public component pump in {light, dark} x {comfortable, compact} x {desktop, android} at text scale 1.0 and 2.0 inside a 360x640 and a 1280x800 view; fail on any Flutter exception (overflow). Assert `lib/tf_ui.dart` exports exactly the 22 F-02 items (list of expected symbols). Update `packages/tf_ui/README.md` "Not here yet" section; run `python3 tool/verify_tokens.py`.
- Accept: test passes; `flutter analyze --fatal-infos` clean in `packages/tf_ui`; README states 22/22.
- Deps: T02-T06. Size S.

### Group B: app scaffold, DI, i18n (SCAFFOLD sections 2-6, 8-9; A section 1.2)

### P0-T08 (M) Create `apps/taskflow`
- Do: `flutter create --platforms=windows,android --org <ORG> --project-name taskflow apps/taskflow` (ORG decision D1; default `com.tayyabali`). Remove sample counter code. `pubspec.yaml`: path deps `tf_domain`, `tf_data`, `tf_ui`; `go_router`, `flutter_riverpod`, `riverpod_annotation`, `path_provider`, `sqlite3_flutter_libs` (or `drift_flutter` fallback, see Risks), `flutter_localizations` (sdk), `intl`; dev: `riverpod_generator`, `build_runner`, `flutter_lints`, `msix`. Pin exact versions. `analysis_options.yaml` copy from `packages/tf_ui` (strict-casts etc.). Add `.gitignore` entries already present (`windows/flutter/ephemeral`, `android/local.properties`). Android: `minSdk` per plugin needs, enable core library desugaring if a notification plugin needs it (see T27), set label "TaskFlow".
- Files: `apps/taskflow/**` (generated), `apps/taskflow/lib/main.dart` (minimal `runApp` placeholder).
- Accept: `flutter pub get` resolves; `flutter analyze` clean; `flutter test` (1 smoke test pumping `MaterialApp` with `TfTheme.light()`) passes; `flutter build apk --debug` succeeds IF SDK present (else record).
- Deps: T00. Size M.

### P0-T09 (M) tf_data: `DeviceProvisioning` + `TaskRepository.listDueOrOverdue`
- Create: `packages/tf_data/lib/src/repository/device_provisioning.dart` (SCAFFOLD section 5): `Future<DeviceId> ensureDevice({required String platform, required String label})` reads the single `device` row or generates `DeviceId.generate()` and inserts (`label`, `platform` `windows|android`, `createdAt`); never rewrites an existing id. Export from `tf_data.dart`. Modify `task_repository.dart`: `Future<List<TaskRow>> listDueOrOverdue(LocalDate today)`: live rows, `due_date IS NOT NULL AND due_date <= today`, status not in (`completed`,`cancelled`), ordered by due date asc, priority rank, `position`. (ISO text compares lexicographically, see `LocalDateConverter` doc.) Also `Future<TaskRow> setStatus(id, TaskStatus)` helper that sets `completedAt` = now millis when moving to completed and null when reopening (via existing `update`).
- Tests (`dart test`): `device_provisioning_test.dart`: first call creates, second returns same id (identical string), concurrent double call yields one row; `task_repository_test.dart` additions: overdue (yesterday), due today, tomorrow excluded, no-due-date excluded, completed/cancelled excluded, tombstoned excluded, ordering; behaves identically in the 5-timezone CI matrix (no `DateTime` use).
- Deps: none. Size M.

### P0-T10 (M) App DI, bootstrap, error screen, architecture test
- Create in `apps/taskflow/lib/`: `main.dart` (bootstrap: `WidgetsFlutterBinding`, open DB, `ensureDevice`, `runApp(ProviderScope(...))`; any failure shows `BootstrapErrorScreen` with the raw message, SCAFFOLD section 9), `src/di/providers.dart` (+ generated `providers.g.dart`, committed) with the ten providers of SCAFFOLD section 5 as `@Riverpod(keepAlive: true)`; `src/di/database_connection.dart` (`LazyDatabase` -> app-support dir via `path_provider`, file `taskflow.sqlite`, `NativeDatabase.createInBackground`, `PRAGMA` handled by `TaskFlowDatabase.beforeOpen`); `src/di/platform.dart` (`TfPlatformKind {desktop, android}` provider derived from `defaultTargetPlatform`, overridable in tests); `todayProvider` (`LocalDate.today()`, invalidates at local midnight via a `Timer`). `test/architecture_test.dart`: scans `apps/taskflow/lib/**` and fails on `package:drift` imports or `package:tf_data/src/` imports outside `src/di/`, and on `TaskFlowDatabase` references outside `src/di/`. (Custom_lint deferred, see Risks.)
- Spec: SCAFFOLD section 5, 9; A section 1.2.1 (app-managed storage), 1.2 (Riverpod 3 codegen, AsyncNotifier).
- Accept: provider tests with `ProviderContainer(overrides: [databaseProvider.overrideWithValue(inMemory)])`: `deviceProvider` yields stable id across two container lifetimes on the same in-memory db; `syncContextProvider` single instance; repositories constructed; error path: overriding `databaseProvider` with a throwing future renders `BootstrapErrorScreen` containing the message; architecture test passes and a deliberately bad fixture string is caught (unit-test the scanner on in-memory strings).
- Deps: T08, T09. Size M.

### P0-T11 (S) i18n setup (ROADMAP P0; SCAFFOLD amendment)
- Create: `apps/taskflow/l10n.yaml` (`arb-dir: lib/l10n`, `template-arb-file: app_en.arb`, `output-localization-file: app_localizations.dart`, `output-dir: lib/l10n/gen`, `synthetic-package: false` since the synthetic package is deprecated; check `flutter gen-l10n` output on the pinned Flutter), `lib/l10n/app_en.arb` (first entries: 12 destination labels `destToday`..`destSettings`, `navMore`, `appName`, Today strings: title, `todayOverdue`, `todayDueToday`, `todayEmptyNew`, `todayEmptyNothingDue`, `todayAllDone`, `todayLoadError`, `placeholderComingSoon`), `lib/src/l10n/l10n.dart` (`extension L10nX on BuildContext { AppLocalizations get l10n => AppLocalizations.of(context); }`), `generate: true` in pubspec. Commit generated files (consistent with tf_data committing generated code) and add a CI "gen is current" diff check in T29.
- Test `test/l10n_test.dart`: every `TfDestination` has a non-empty label getter (map function `String destinationLabel(BuildContext, TfDestination)` exhaustive switch); `test/no_hardcoded_text_test.dart`: regex-scans `lib/**/*.dart` (excluding `lib/l10n/gen`) for `Text('...')`, `Text("...")`, `tooltip: '...'`, `label: '...'` containing letters; allowlist file for deliberate exceptions. Fails on violation.
- Deps: T08. Size S.

### P0-T12 (M) Router with all 12 destinations + placeholders + shell dispatcher
- Create: `src/router/app_router.dart` (`GoRouter`, one `StatefulShellRoute.indexedStack`, 12 branches in `TfDestination.values` order, paths `/today /inbox /tasks /calendar /projects /habits /focus /notes /finance /analytics /automations /settings`, initial `/today`), `src/shell/app_shell.dart` (chooses `DesktopShell` or `AndroidShell` from `TfPlatformKind`, NOT window width, SCAFFOLD section 3), `src/features/<dest>/<dest>_screen.dart` placeholders for 11 destinations (title via l10n + `placeholderComingSoon` text; Tinos page heading `headlineLarge`; no tagline, no sparkle, DREADME), `src/app.dart` (`MaterialApp.router`, `TfTheme.light()/dark()`, `ThemeMode.system`, `localizationsDelegates`, `supportedLocales` en only). Stub `DesktopShell`/`AndroidShell` that just render `navigationShell`.
- Accept: `app_shell_test.dart`: `goRouter.go('/finance')` shows finance placeholder; all 12 locations resolve; unknown location shows an error page; switching branch preserves the other branch's state (scroll controller position retained via `indexedStack`); platform override picks the right shell widget type.
- Deps: T10, T11. Size M.

### P0-T13 (M) Desktop shell (SH-01, SH-02)
- Create `src/shell/desktop_shell.dart`: dark navy (`color.primary`) sidebar with 12 `TfNavItem.sidebar`, expanded (labels) and collapsed rail (icon-only + `TfTooltip`), toggle button (`chevron` icons `keyboard_double_arrow_left/right` allowed additions to TOK 18.5 only by adding a row there first), collapse state local (not persisted, SCAFFOLD section 3). Wordmark "TaskFlow" in Tinos at the sidebar head; NO footer tagline, NO "PLAN FOCUS ACCOMPLISH" (DREADME). Top bar: `TfSearchField` DISABLED with `disabledReason` l10n "Search arrives in a later phase" (do not invent a working palette; P1 command palette), "New" button opening the minimal capture dialog from T15 (optional hook) or hidden until T15. Narrow windows (OVR 6.1, ST-10): below 1024px width force rail; below 600px keep rail (no bottom bar on desktop, D5). Active destination marked by the short copper rule only on Today header (DREADME signature detail) is a Today-screen concern, not the sidebar.
- Spec: SH-01, SH-02 images; SCAFFOLD section 3; OVR 6.1-6.3; TOK 16 nav rows.
- Accept: widget tests at 1440, 1100, 700, 500 px wide: 12 items present in each; expanded shows labels, collapsed shows none (find.byType Text count) and shows tooltip on hover; toggle flips; tapping an item changes `navigationShell.currentIndex`; no overflow; keyboard Tab traverses items with focus ring.
- Deps: T06, T12. Size M.

### P0-T14 (M) Android shell (SH-03)
- Create `src/shell/android_shell.dart`: top app bar (wordmark "TaskFlow", search icon button, notification bell icon button as disabled-with-reason or omitted; D5), body = `navigationShell`, bottom `NavigationBar` of 5 `TfNavItem.bottom`: Today, Tasks, Calendar, Focus, More (OVR/A section 2.2), FAB bottom-right (copper, `add`) opening the capture sheet (T15 hook; before T15 a `SnackBar`-free no-op that shows the placeholder sheet). "More" opens a modal bottom sheet listing the other 8 destinations (Inbox, Projects, Habits, Notes, Finance, Analytics, Automations, Settings) as 48px rows with icon+label; tapping navigates via `goBranch` and closes the sheet; "More" item shows active when the current destination is one of those 8. FAB must not overlap the bottom bar and reserves a slot so a future focus widget does not collide (CI-INV C-39).
- Spec: SH-03 image; A section 2.2; SCAFFOLD section 3; OVR 7.2; TOK 14 (48px).
- Accept: widget tests (platform override android, size 411x891): 5 bottom items; tapping More shows exactly 8 destinations in the stated order; choosing Finance routes to `/finance` and bottom bar highlights More; selecting Today highlights Today; FAB present, hit area >= 48; FAB rect does not intersect nav bar rect; `MediaQuery.padding` insets respected (test with `viewPadding`).
- Deps: T06, T12. Size M.

### P0-T15 (M) Today on real data (S-01 reduced), SCAFFOLD section 6
- Create `src/features/today/today_screen.dart`, `today_providers.dart` (AsyncNotifier `todayTasks` watching a Drift stream is NOT available through the repository; use a refresh-on-write `invalidate` approach: after any repository write call `ref.invalidate(todayTasksProvider)`, or add `watchDueOrOverdue` stream to `TaskRepository` if trivial with `select().watch()`; prefer the stream, tombstone filter inside the repository). Layout: page heading "Today" (Tinos 32/400) + date in body, short copper rule beside the date (DREADME signature detail), two sections "Overdue" (count as muted text, DREADME) and "Due today", rows with `TfCheckbox`, title, `TfPriorityIndicator`, project name chip text (via `ProjectRepository.find`), due date. Checkbox toggles via `TaskRepository.setStatus`. Optional minimal quick add field (`TfTextField` + `TfButton.primary`) creating an inbox task so the app is usable on a device: include (S, reuses `TaskRepository.create`). Three distinct empty states from SCR S-01: brand-new (no tasks at all), nothing due, all done; loading = plain spinner and error = plain error text with a retry (SCAFFOLD section 9, per-widget isolation not needed yet). NO stat-card row, NO quotes, NO sparkle (DREADME).
- Accept (`test/features/today/today_screen_test.dart` with in-memory DB seeded through `Fixture`-like helper): seeded overdue + today + tomorrow + completed tasks: screen lists exactly overdue and due-today, overdue first; completing a row removes it and shows "all done" when last; empty brand-new vs nothing-due vs all-done render different l10n strings; "today" overridden by `todayProvider` override; project name shown; no hard-coded strings (T11 scanner green).
- Deps: T09, T10, T12, T02, T03, T05. Size M.

### Group C: Importer (all P0-T16..T24; against the real types in section 2)

### P0-T16 (S) tf_domain: legacy id derivation
- Create `packages/tf_domain/lib/src/sync/legacy_id.dart`: `Uuid legacyNamespace` (v5 of the root namespace in `deterministic_id.dart` with literal `legacy`; the root is file-private, so expose it via a small internal accessor or move the root to a shared private-to-package file), `Uuid? tryReuseLegacyUuid(String id)` (strict UUID regex, lower-cased), `Uuid legacyId(String collection, String legacyId)` = reuse if valid UUID else `Uuid.v5(legacyNamespace, '$collection|$id')`, `Uuid derivedLegacyId(String kind, List<String> parts)` for host tasks and tags (same separator rule as `deterministicId`). Export in `tf_domain.dart`.
- Tests: valid UUID in any case reused lower-cased; `profile` derives stable v5 (assert literal expected value, computed once and frozen in the test, because changing the namespace invalidates every imported id); separator `|` in parts rejected; empty id rejected; coverage stays >= 90% (A section 1.2).
- Deps: none. Size S.

### P0-T17 (M) tf_data schema v2: import ledger (local-only) + migration test
- Modify `tables.dart`: add `ImportRuns` (`id`, `started_at`, `finished_at`, `source_sha256`, `source_exported_at`, `source_version`, `mapping_version`, `status`, `report_json`) and `ImportRecords` (`legacy_collection`, `legacy_id`, `target_table`, `target_id`, `content_hash`, `target_hlc`, `run_id`, `PRIMARY KEY (legacy_collection, legacy_id)`). Both local-only (no `SyncColumns`; register as `SyncClass.localOnly` in `table_registry.dart`; a local-only parent may use cascade, but use none). `database.dart`: `schemaVersion => 2`, `onUpgrade` from 1 adds the two tables and their indexes; keep `onCreate`. Use drift's schema tooling: `dart run drift_dev schema dump` -> `packages/tf_data/drift_schemas/drift_schema_v1.json`, `_v2.json`; generate `test/generated_migrations/` with `drift_dev schema generate` and add `test/migration_test.dart` (v1 -> v2 keeps all v1 rows intact, FK check clean via `foreignKeyViolations()`, new tables exist) per A section 1.2 "migration test per step, forever". Update `README.md` test counts and the "Not here yet" note. Update `build.yaml`/pubspec dev deps only as drift_dev requires.
- Accept: `dart run build_runner build` produces no diff in CI; existing 54 tests green; `schema_test.dart` registry-coverage test passes with the two new tables classed; migration test passes.
- Deps: none (can run parallel to T09). Size M. **Must land before T18.** If an agent decides to avoid a migration, it must instead justify and record deviation (ledger is required for rule 4 in 2.G).

### P0-T18 (L) tf_data: `ImportWriter` (stamped writes for the 13 mapped tables) + `Stamp` for imports
- Create `packages/tf_data/lib/src/import/import_writer.dart`. Needs because no repositories exist for habits, habit_completions, habit_skips, recurrence_rules, recurrence_overrides, accounts, finance_categories, transactions, transfers. API (all take caller-supplied ids, never generate): `upsertArea`, `upsertProject`, `upsertTask` (id, optional `taskNumber` allocation helper reusing `TaskRepository` private `_nextTaskNumber` logic: extract to a shared `TaskNumberAllocator`), `upsertSubtask`, `ensureTag`, `ensureTaskTag`, `upsertHabit`, `upsertHabitCompletion`, `upsertHabitSkip`, `upsertRecurrenceRule`, `upsertRecurrenceOverride`, `upsertAccount`, `upsertFinanceCategory`, `upsertTransaction`, `upsertTransfer`; each returns the written `hlc` for the ledger; each runs inside the caller's transaction and stamps from `SyncContext` only. Add to `SyncContext` an `importStamp({required int updatedAtMillis})` factory (hlc from the clock, `updatedAt` overridden with the legacy `updatedAt`, display-only per SYNC 5; document this exception in the doc comment). Also: ledger DAO (`ImportLedger`: `find`, `put`, `list`), and `LedgerDump`-style helper `Future<Map<String,int>> liveCounts()` for the report.
- Respect: partial unique indexes (`uq_tasks_task_number`, `uq_tags_name`, `uq_task_tags_pair`); natural-key collisions on habit_completions/skips/overrides (the code comment in `database.dart` flags tombstoned-id collision as a known gap: importer must either revive or skip when the same id exists tombstoned: default `revive` by clearing `deleted_at` and re-stamping, with a test); FK RESTRICT order (areas -> projects -> tasks -> subtasks/tags/task_tags -> habits -> completions/skips -> rules -> overrides -> accounts, categories -> transactions, transfers).
- Accept (`dart test`): each upsert inserts then second call with same id updates not duplicates; stamps are strictly increasing; tombstoned natural-key id revived; FK violation (orphan) throws and the surrounding transaction rolls back leaving zero rows; `foreignKeyViolations()` empty after a full fixture import; money stored as integers.
- Deps: T16, T17. Size L.

### P0-T19 (M) `packages/tf_import`: reader, versioned legacy schema, synthetic fixtures
- Create pure-Dart package `packages/tf_import` (`pubspec.yaml`: depends on `tf_domain`, `tf_data`, `crypto`; dev `test`; `sdk: ^3.6.0`; analysis_options copy from tf_data). Layout: `lib/src/source/legacy_source.dart` (`LegacySource.fromBytes(Uint8List)`: gzip magic sniff, `utf8.decode` with explicit BOM strip, `jsonDecode`, structural validation mirroring `importAppData` (`version`, `tasks`) plus `version == 2` check and a specific `LegacyFormatException(kind, message)` for: not JSON, not gzip-valid, missing `version`/`tasks`, unsupported version, wrong collection type (non-list); sha256 of the ORIGINAL bytes), `lib/src/legacy/v2/legacy_models.dart` (typed tolerant readers, e.g. `LegacyTask.fromJson`, for the 13 mapped collections: optional/missing fields tolerated exactly as the TS `?` markers; unknown extra keys ignored but listed in the report), `lib/src/legacy/collections.dart` (const list of ALL 49 collection keys in `exportAppData` order + `deferredPhase` map from section 2.C; a unit test asserts it equals the key list parsed out of `/home/user/taskflow/src/lib/sync/export.ts` when that path exists, skipped otherwise), `test/fixtures/synthetic/` (hand-written minimal + rich `.json`, plus gzip variant produced at test time) mirroring `AppData` v2 with deliberate quirks from 2.D (orphan subtask, duplicate habit completion, float money `19.99`, `0.1+0.2` artefacts, weekly habit with empty `targetDays`, case-differing tags, non-UUID id, completed task with no `completedAt`, `last_day_of_month` rule, inactive rule, transfer from==to, attachment with `blob: {}`). `README.md` containing the mapping table of 2.C.
- Accept: reader decodes plain and gzip; rejects each malformed input kind with the right exception kind; sha256 stable; collection list has 49 entries; fixtures parse into models; models round-trip unknown keys report.
- Deps: T16. Size M.

### P0-T20 (L) Mapping layer v1: organisation, tasks, tags, recurrence
- Create `lib/src/mapping/v1/` : `mapping_version.dart` (`const mappingVersion = 1;` bump rule documented: any change that alters output for existing input bumps it), `mapper_context.dart` (id resolver, warnings sink, report counters), `areas_projects_mapper.dart`, `tasks_mapper.dart` (rules in 2.C rows 1, 2), `subtasks_mapper.dart`, `tags_mapper.dart`, `recurrence_mapper.dart` (rows 3, 4). Output type: immutable plan objects (`PlannedRow` with `table`, `id`, `legacyCollection`, `legacyId`, typed column values, `contentHash` = sha256 of canonical JSON of the SOURCE record (sorted keys), `dependsOn`), no DB access. Date parsing via `LocalDate.tryParse`; failures -> `skippedInvalid` + warning, never throws on data.
- Accept (fixture-based, golden JSON plans under `test/golden/`): every mapped field of rows 1-5, 7, 8 asserted; `description`+`notes` rule; `scheduledFor` date part; `status`/`priority` identity; unknown status -> record skipped with warning; tags de-dup case-insensitively and reused across tasks; host task created per recurring template, rule references it; `last_day_of_month` mapped; inactive rule -> host `on_hold`; orphans (subtask without task, task with unknown project -> projectId null + warning) per policy; ids reused for UUIDs, derived for non-UUID; deterministic: mapping twice yields byte-identical plans; golden files regenerate only via an explicit `UPDATE_GOLDENS=1`.
- Deps: T19. Size L.

### P0-T21 (L) Mapping layer v1: habits and finance
- Create `habits_mapper.dart` (rows 14, 15, 17: weekday conversion Sun 0 -> ISO 7, `scheduleDays` sorted unique; `startDate` fallback; duplicate (habit,date) collapse), `finance_mapper.dart` (rows 43-46), `money_convert.dart` (decimal-safe `double`->minor units: format with `toStringAsFixed(decimals+4)`, parse digits, round half away from zero at the currency's decimals ONLY if the residual is below 1e-6 of a minor unit (float artefact), else record `skippedInvalid` "amount has sub-minor precision"; never multiply a double by 100 and `round()` blindly). Currency default PKR (D8) via a `MappingOptions` object so P6 can change it.
- Accept: `0.1+0.2` => 30 minor; `19.99` => 1999; `1e-7` residual accepted; `10.005` rejected with warning (policy documented); negative amount rejected; account kind cash->cash, digital->wallet; opening = baseBalance; transfer fee mapped; self-transfer skipped; orphan txn skipped; deterministic plan and golden files; property test (random 2-decimal values in 10,000 trials) has zero conversion errors.
- Deps: T19. Size L.

### P0-T22 (L) Import pipeline: planner, runner, ledger policy, reconciliation report, source archive
- Create `lib/src/pipeline/`: `import_planner.dart` (loads ledger rows, classifies each planned row into insert/update/unchanged/conflictSkipped per section 2.G using target hlc lookups), `import_runner.dart` (`Future<ImportReport> run(LegacySource, {required ImportWriter writer, required SyncContext sync, ProgressSink? progress, CancelToken? cancel})`: (1) validate + plan fully in memory (no writes), (2) open ONE transaction, apply in dependency order with progress callbacks every N rows, (3) compute report including finance reconciliation (uses tf_domain `Ledger` / `LedgerRecord` over the rows now in the DB, not over the plan, so the report proves what was stored) and habit streak comparison, (4) write `import_runs` row, (5) commit. Cancel or any exception => rollback, report `status: failed` is returned (and NOT persisted inside the rolled-back transaction; persist a separate small failure record after rollback). `import_report.dart` (JSON schema `reportVersion: 1`, plus `toSummaryText()` plain-language). Source archive: `SourceArchive.save(bytes, sha256)` writes the ORIGINAL bytes gzip-compressed to `<appSupport>/imports/<sha256>.taskflow.gz` (interface in `tf_import`, file implementation in app) so later phases can re-map without a new export.
- Accept (the P0 exit criterion in synthetic form; `dart test`):
  1. Import rich fixture into empty DB: per-collection invariant (section 2.F) holds; expected live counts for each of 13+3 destination tables.
  2. Import the same bytes again: `inserted == 0`, `updated == 0`, every record `unchanged`, DB table dumps byte-identical (compare canonical dump of all 17+2 tables before/after), no new tags/host tasks, task numbers unchanged, no new ledger rows.
  3. Modify one source task title -> re-import updates exactly that row (hlc advances), others unchanged.
  4. Edit that task in the DB via `TaskRepository.update`, then change the source again -> `conflictSkipped == 1`, Flutter edit survives.
  5. Remove a record from the source -> `missingFromSource == 1`, row still live.
  6. Corrupt record mid-file (orphan FK) -> orphan policy applied, no exception; a thrown exception injected in the writer on row N -> database identical to pre-import (compare dumps), zero ledger rows.
  7. Finance: constructed accounts reproduce `MATCH`, `DRIFT` (stored != recomputed) and `MISMATCH` statuses exactly; balances in minor units, never doubles.
  8. Same fixture imported into two fresh DBs with different device ids -> identical ids and identical table dumps modulo `hlc`/`last_device_id`/`updated_at` (the P2 sync-merge precondition).
  9. 20,000-task generated source imports in under a documented time budget on CI and progress callbacks fire at least 20 times.
- Deps: T18, T20, T21. Size L (may split 22a planner/runner, 22b report/archive if exceeding one session).

### P0-T23 (S) Export-shape probe tool (build EARLY; lets the owner inspect their real export without sharing data)
- Create `tool/inspect_export.dart` at the repo root (pure Dart script using `tf_import`'s `LegacySource`), prints/writes `export-shape.json`: version, exportedAt, per collection count and per-field presence rate + JS type histogram, id shape histogram (uuid / other / empty / duplicate), date min/max and format histogram, orphan counts (subtask->task, task->project, subtask..., transaction->account/category, completion->habit), money precision histogram, tag normalisation collisions, inactive recurring count, completed-without-dates counts, attachment blob shapes, `receiptImage` presence/size sum, file size. NO string values except enum-typed fields (status, priority, frequency, type) which are tallied.
- Accept: runs on the synthetic fixtures and outputs the expected shape file (golden); script prints no record names/titles (test greps output for known fixture titles and asserts none).
- Deps: T19 (reader). Size S. This task can ship before the rest of the importer so the owner can run it first thing.

### P0-T24 (M) Importer UI: Settings > Data and backup > Import (S-90 import section)
- Create `src/features/settings/data_backup/import_section.dart` + `import_controller.dart`: pick file (`file_picker`, pin exact version; accept `.taskflow`, `.gz`, `.json`), show pre-flight summary (SCR S-91 "Data displayed": file counts by collection, export date, schema version; the full S-91 conflict-resolution modal is NOT in P0: P0 policy is the fixed rule set in 2.G, no strategy chooser; note it as deferred to P1), run with determinate progress + cancel (CI-INV C-51), then the report screen (counts table, finance reconciliation table with MATCH/DRIFT/MISMATCH status text + icon not colour alone, warnings list, "Save report" writes JSON to a user-chosen path). Replace the Settings placeholder with a Settings screen containing sections: Appearance (placeholder), Data and backup (this + T26), About (version). Parse in a background isolate (`Isolate.run`) for files over ~5 MB.
- Accept (widget tests with a fake picker and in-memory DB): choose synthetic fixture bytes -> summary -> confirm -> progress -> report; error path for a corrupt file shows the specific reason and writes nothing; cancel mid-import leaves DB untouched; running twice shows "0 new, N unchanged"; all strings in ARB.
- Deps: T11, T22, T04 (select/segmented not needed), T02, T03, T10. Size M.

### Group D: Backup / export (ROADMAP P0 bullet "Flutter export and auto-backup, matching what the old app already offers"; SCR S-90; A section 5.1 item 3)

Design: a Flutter-native backup file `taskflow-backup-YYYY-MM-DD.tfbackup` = gzip of one JSON document
`{ "format": "taskflow-backup", "formatVersion": 1, "schemaVersion": <drift schemaVersion>, "appVersion", "createdAt", "deviceId", "tables": { "<name>": [ {col: val,...} ] }, "counts": {...}, "sha256": "<of canonical tables JSON>" }`
generated from the table registry (`schemaTables`, so a new table is included automatically; a test fails if a registry table is missing from the file). Includes tombstoned rows and the local-only ledger tables (`import_*`) but NOT `device`/`device_preferences` (per-install). Rejected alternative: `VACUUM INTO` file snapshot (file-locking, WAL sidecar and SAF friction on Android; no schema-version-aware inspection). Old-format export (back to `AppData`) is P1 (ROADMAP P1) and is made easy by UUID reuse (2.E).

### P0-T25 (L) Backup service in tf_data (pure Dart) + restore
- Create `packages/tf_data/lib/src/backup/backup_service.dart`, `backup_format.dart`, `canonical_dump.dart` (`Future<Map<String,List<Map<String,Object?>>>> dumpAll()` sorted by primary key, used by tests and by the sha). `createBackup() -> Uint8List` (streamed in table chunks), `inspect(bytes) -> BackupManifest` (validates gzip, JSON, `format`, `formatVersion`, `schemaVersion <= current` else specific "made by a newer app" error, sha256, per-table counts; no writes), `restore(bytes, {RestoreMode.replaceAll})`: inside ONE transaction with `PRAGMA defer_foreign_keys = ON`: delete rows in reverse dependency order (this is the one place a physical delete of replicating rows is legitimate: replace-all of the whole database; extend the "no DELETE FROM" scanning test to allow exactly this file with a documented allowlist entry), insert in dependency order with raw column values, run `foreignKeyViolations()` (must be empty, else rollback), verify counts. Lower schemaVersion files: refuse in P0 (only v2 exists), documented extension point.
- Accept: (1) populated DB (full synthetic import + manual edits + tombstones) -> `createBackup` -> fresh in-memory DB -> `restore` -> `dumpAll()` of both are deep-equal (THE "backup restore is identical" test); (2) restore over a non-empty DB leaves exactly the backup contents; (3) corrupt gzip / bad sha / wrong `format` / newer schema => specific error and DB untouched (dump equal to before); (4) injected failure mid-restore rolls back; (5) registry-coverage test: every table in `schemaTables` (excluding device tables) appears; (6) file is deterministic for identical DB state except `createdAt`; (7) 20,000-task DB backup+restore time budget.
- Deps: T17. Size L.

### P0-T26 (M) Auto-backup, export UI, restore UI
- Create `packages/tf_data/lib/src/backup/auto_backup_policy.dart` (pure: `shouldRun({lastBackupDate, today, enabled, intervalDays = 7})` using `LocalDate`, mirrors old `BACKUP_INTERVAL_DAYS = 7`), app side `src/features/settings/data_backup/backup_section.dart` + `auto_backup_service.dart`: toggle (default OFF? old default: setting absent = OFF, D9 defaults ON for the new app because the data is now irreplaceable; owner can change), run check on app start and on resume (`WidgetsBindingObserver`), writes to `<appSupport>/backups/` (app-managed, always) and, on desktop, ALSO to a user-chosen folder when set (stored in `device_preferences`, key `backup.folder`; S-90 "the only place the user picks a filesystem location"), keeps the newest 4 in each location, records `lastBackupDate` in `device_preferences`; "Back up now", "Export to file..." (`file_picker.saveFile`; Android uses the SAF-backed save; if saveFile is unavailable on a platform, fall back to the share sheet via `share_plus`, pin versions), "Restore from file" with typed confirmation (CI-INV C-54, uses a `TfTextField`) showing the manifest (counts, date, device) before replacing. The screen shows the app-managed path text explicitly (A section 5.1 item 3: user cannot browse working data).
- Accept: policy unit tests (never run when disabled, runs at exactly 7 days, not at 6, handles clock going backwards by not running, month boundaries via `LocalDate`); service test with a fake clock + temp dir: first run writes file, same day no second, day+7 writes, retention keeps 4 oldest deleted; restore UI test: wrong typed word keeps button disabled with reason; corrupt file shows reason; all strings in ARB.
- Deps: T25, T24 (settings screen), T02. Size M.

### Group E: Notification spikes (ROADMAP P0; A section 5.1 item 1; SCR S-24/S-87 notifications; no FCM, ROADMAP section 4). Both are SPIKES: deliverable = a decision record + minimal working code behind an abstraction + an owner test script. Nothing here is verifiable headless beyond compile/analyze.

### P0-T27 (M) Spike: Android local notification
- Create `apps/taskflow/lib/src/notifications/notification_scheduler.dart` (abstract `NotificationScheduler`: `initialize`, `requestPermission`, `scheduleOnce(id, title, body, DateTime when)`, `cancel(id)`; `FakeNotificationScheduler` for tests), `android_notification_scheduler.dart` using `flutter_local_notifications` (pin exact version; verify its Android path needs no Google Play Services: it uses AlarmManager, not FCM), `timezone` + `flutter_timezone`-style local zone resolution (confirm package choice; `Asia/Shanghai`/`Asia/Karachi` must resolve), manifest: `POST_NOTIFICATIONS` (API 33+), `SCHEDULE_EXACT_ALARM` or `USE_EXACT_ALARM` (decide per Android 14 policy; document), boot receiver for reschedule after reboot, core library desugaring in `android/app/build.gradle`. Hidden spike screen `src/features/settings/spikes/notification_spike_screen.dart` (reached only via a long-press on the About version row; l10n strings) with buttons: request permission, "fire in 10 s", "fire in 2 min", cancel. Write `docs/spikes/P0-android-notification.md` (what was proven, API-level matrix, exact-alarm behaviour, battery-optimisation caveat on Chinese OEM ROMs, no Play Services dependency proof: list `./gradlew :app:dependencies` and assert no `com.google.android.gms`/`firebase` artifact).
- Accept (headless): scheduler interface unit tests with the fake (schedule/cancel semantics); `flutter analyze`; `flutter build apk --debug` if SDK; `./gradlew :app:dependencies` text contains no `gms`/`firebase` (script `tool/check_no_gms.sh` run in CI T29). OWNER: install the debug APK, run the three buttons with the app swiped away; record result in `docs/handoff/P0-OWNER-CHECKLIST.md`.
- Deps: T08, T14 (hidden entry). Size M.

### P0-T28 (M) Spike: Windows toast while the app is closed (MSIX package identity)
- Create `windows_notification_scheduler.dart` behind the same abstraction. Evaluate and record in `docs/spikes/P0-windows-notification.md` with a decision table: `flutter_local_notifications` Windows implementation (check whether it supports scheduled toasts, action buttons and activation/deep links in the pinned version), `local_notifier`, WinRT via `win32`/FFI, or a tiny native MSIX background-task/ScheduledToastNotification wrapper via platform channel. The deliverable must prove (A section 5.1 item 1): scheduled toast fires while the app is closed; action buttons; deep link back into the app (activation arguments -> `go_router` location). Needs package identity: `msix_config` from T30 and testing from an INSTALLED MSIX, not `flutter run` (unpackaged apps lack identity; document the AUMID/COM activator registration requirement for unpackaged debug runs). Reuse the spike screen from T27 (desktop branch).
- Accept (headless): code compiles under `flutter analyze`; a Dart-side test maps activation args `taskflow://task/<id>` to a router location (unit test); the decision record names a chosen approach with the unverified assumptions listed. OWNER: install the CI-built MSIX on the Windows PC, schedule a toast, close the app fully, confirm toast + button + deep link; record in the checklist. If the chosen plugin cannot schedule while closed, the record must say so and propose the native wrapper as a P1 task, not paper over it.
- Deps: T27 (abstraction), T30 (MSIX identity). Size M.

### Group F: CI and packaging (SCAFFOLD section 7; ROADMAP P0 "MSIX build in CI"; A section 5.1 item 2)

### P0-T29 (M) CI: app job (analyze, test, l10n/codegen currency, APK)
- Modify `.github/workflows/ci.yml`: job `app` (ubuntu-latest, needs `ui`, `data`, `domain`): setup Java 17 (`actions/setup-java`), `subosito/flutter-action` pinned version from T00, `flutter pub get` in `apps/taskflow`, verify generated code current (`dart run build_runner build --delete-conflicting-outputs` then `git diff --exit-code -- apps/taskflow/lib` and `flutter gen-l10n` + diff), `dart format --output=none --set-exit-if-changed .`, `flutter analyze --fatal-infos`, `flutter test`, `tool/check_no_gms.sh`, `flutter build apk --debug`, upload the APK as an artifact (`actions/upload-artifact@v4`, 14 days). Document in the file comment that debug-key APKs from different runners are signed with different keys and cannot update each other on a phone (D2).
- Accept: `python3 -c yaml.safe_load` parses; job graph correct (`needs`); the local equivalent commands pass (record). Real run is observed by the owner or by `mcp__github__actions_list` if available.
- Deps: T08, T11, T14. Size M.

### P0-T30 (M) MSIX config and Windows CI job
- Modify `apps/taskflow/pubspec.yaml`: dev dep `msix` (pinned) and `msix_config:` (`display_name: TaskFlow`, `publisher_display_name`, `identity_name` (D1), `publisher: CN=...` (D3, default `CN=TaskFlowDev` self-signed test cert), `msix_version: 0.1.0.0`, `logo_path` to a placeholder PNG generated into `apps/taskflow/assets/msix/logo.png` (simple solid navy tile with a copper bar, created with Python/PIL or committed binary, no brand claims), `capabilities` minimal (no `internetClient`), `languages: en-us`, `install_certificate: false`). Add CI job `windows-msix` (`runs-on: windows-latest`, needs `app`): flutter pinned, `flutter build windows --release`, then the msix command. NOTE SCAFFOLD section 7 says `dart run msix:build`; in the `msix` package `msix:build` only runs the Flutter build and `msix:pack` packs; the one-step package command is `dart run msix:create`. Use `dart run msix:create --store false --build-windows true` (verify against the pinned version's README) and treat the spec wording as a typo, recording it in `P0-DEVIATIONS.md`. Upload the `.msix` + the test `.cer` as artifacts.
- Accept: YAML valid; `msix_config` keys validated by `dart run msix:create --help` where runnable on Linux (it needs Windows to build, so not); pubspec parses (`flutter pub get`). Real verification = CI run on Windows (owner-observed). OWNER: download artifact, trust the test cert once (checklist steps written), install, launch.
- Deps: T08, T29. Size M.

### P0-T31 (S) CI: tf_import job and timezone matrix
- Add job `import` (dart; `dart pub get`, format, `dart analyze --fatal-infos`, `dart test`, and a step running `tool/inspect_export.dart` against the synthetic fixture). Extend the `timezones` job's resolve/test steps to include `packages/tf_import` (dates in mappers are strings and must not shift: the matrix proves it) and the new `tf_data` migration/backup tests. Keep `needs` consistent.
- Accept: YAML parses; locally run `TZ=Pacific/Kiritimati dart test` and `TZ=America/Los_Angeles dart test` in `tf_import` green.
- Deps: T22. Size S.

### Group G: Close-out

### P0-T32 (S) Handoff, owner checklist, docs status
- Create `docs/handoff/P0-STATUS.md` (what is done, what is next, half-finished items, versions pinned, ROADMAP section 5 pause checklist), `docs/handoff/P0-OWNER-CHECKLIST.md` (every unverified item from this plan as numbered steps with expected result: Windows build/run, shell/tooltip look, Android shell, notification spikes both platforms, MSIX install, APK sideload, run `tool/inspect_export.dart`, run the real import, read the report, restore-identical check on real data, decisions D1-D9), `docs/handoff/P0-DEVIATIONS.md`. Update `docs/ROADMAP.md` P0 status line only (add "In progress/Built, exit criterion pending owner export" under the P0 heading) and mark the SCAFFOLD spec status "Implemented".
- Accept: files exist, every task above that has an owner-only part has a checklist line referencing its task id.
- Deps: all code tasks. Size S.

### P0-T33 (M) OWNER-BLOCKED: real export import and P0 exit review
- Needs the owner's real `.taskflow` / `.taskflow.gz` file (ROADMAP section 3 rule 3). Steps: (1) owner runs `tool/inspect_export.dart`, shares `export-shape.json`; an agent compares against section 2.D and adds fixtures reproducing each real quirk (sanitised) + mapping v1.1 fixes (bump `mappingVersion`); (2) owner imports the real file in the app; (3) report read with the owner: per-collection counts equal `read`; finance statuses understood; (4) re-import -> zero changes; (5) backup -> restore on a scratch DB -> identical (`dumpAll()` compare tool `tool/compare_backup.dart`, built here, S); (6) record result in `P0-STATUS.md`. P0 exit criterion is met only when (3), (4), (5) pass on the REAL file.
- Deps: T22, T24, T26, owner. Size M.

---

## 4. Owner-decision blockers and assumptions (defaults an agent takes when the owner is away)

| # | Open point (frozen specs leave it open) | Default |
|---|---|---|
| D1 | Android application id / Windows MSIX identity name. Changing the Android id later makes installed builds un-updatable. | `com.tayyabali.taskflow` (Android) and MSIX identity `TayyabAli.TaskFlow`. Record; owner may rename BEFORE first sideload. |
| D2 | Android APK signing: debug keys differ per CI machine so sideloaded updates fail. | P0 ships debug-signed APK artifacts only. Release keystore = owner action (generate locally, add `ANDROID_KEYSTORE_B64`, `ANDROID_KEY_*` GitHub secrets); `release` job deferred to P1. Do NOT generate or commit a keystore. |
| D3 | MSIX publisher / certificate (must match the signing cert subject). | Self-signed test cert in CI (`CN=TaskFlowDev`), artifact-only; real cert is owner action. |
| D4 | Task fields with no column (`reminderAt,timeEstimate,timeLogged,isPinned,category,sectionId,assignee,startDate,color,rating,storyPoints,blockedBy,description`): add to schema now or in P1? ROADMAP says tables arrive with the phase that uses them. | Defer to P1 spec (schema v3). Importer mapping v1 documents them; re-run backfills untouched rows (2.G rule 3). The owner should NOT edit imported tasks in Flutter before the P1 columns land, or those rows go to `conflictSkipped` on backfill. Note this in the owner checklist. |
| D5 | Desktop below 600px width and top-bar contents (search, bell, profile). SCAFFOLD says platform not width; OVR 6.1/ST-10 requires narrow desktop to work. | Desktop always uses the sidebar family: expanded >= 1024, rail below. Search disabled-with-reason, no profile/avatar/notification bell (no data behind them; sample names in images are noise per DREADME). |
| D6 | When comments/attachments/relations/custom fields/sections arrive (P1 vs P7). | Sections and anything the P1 task detail needs = P1; the rest P7. Counted in the report either way. |
| D7 | Legacy account `type` (cash|digital) -> new `kind` (cash|bank|card|wallet). | cash->cash, digital->wallet. |
| D8 | Currency of imported money (legacy has none). | PKR (`Currency.pkr`) via `MappingOptions`; confirmed against the owner's real file in T33. |
| D9 | Auto-backup default and interval. Old default OFF, 7 days, browser download. | ON, every 7 days, keep 4, app-managed folder (+ optional user folder on desktop). |
| D10 | Legacy `description` vs `notes`. | `notes` gets `description` + blank line + `notes` when both present. |
| D11 | Weekly habit with empty `targetDays`; habits `startDate`; `shieldsAvailable`. | Every day; earliest completion else createdAt date; 0. All flagged as warnings. |
| D12 | Tasks that were deleted in the old app but are in the ledger. | Never auto-tombstone. Report only. |
| D13 | Import strategy chooser (S-91: merge/replace/skip/keep newest). | Not in P0. Fixed policy 2.G. S-91 is P1. |
| D14 | `file_picker` vs `file_selector` for save/open on Android+Windows. | `file_picker` (supports saveFile on both) pinned; reassess if it fails to build. |
| D15 | Git workflow while the owner is away. | Feature branches per task, PRs into an integration branch `p0/integration`; never force-push, never merge to `main` without CI green; no destructive git operations. |
| D16 | Settings screen scope in P0. | Only Data and backup (+ hidden spike entry + About). Appearance etc. are placeholders. |

---

## 5. Risks

1. **Real-data quirks (highest).** Everything in 2.D can only be learned from the owner's file. Mitigation: shape probe (T23), warnings instead of exceptions, per-record skips, one transaction, ledger-based re-runs, archived source so mapping v1.x can be re-applied.
2. **Attachment bytes are lost by the old exporter** (Blob -> `{}`). The migration of attachments cannot be completed from `exportAppData`; flag early to the owner (checklist item). Also base64 `receiptImage` can make the file very large; parse in an isolate.
3. **Stale stored values in legacy** (`account.balance`, `habit.streak`): the owner may be used to a drifted number. Report all three balances; never silently pick one.
4. **Schema gaps for P1** (D4): importing before columns exist risks losing `reminderAt`/`timeEstimate` for rows later edited in Flutter. Mitigation: 2.G rule 3/4 and the checklist warning; alternative is to pull the few cheap columns into schema v2 in T17 (agent may do it if the owner replies "yes").
5. **Native SQLite on Windows/Android packaging.** `tf_data` dev-depends on `sqlite3 ^2.4`; the latest `sqlite3` majors changed how native libs ship and `sqlite3_flutter_libs` is deprecated in favour of build hooks / `drift_flutter`. Check pub resolution in T08; fallback `drift_flutter` (`driftDatabase(name: 'taskflow')`) keeps `tf_data` connection-agnostic. Verify the Android APK contains `libsqlite3.so` for the target ABIs.
6. **Riverpod 3 codegen + drift_dev + analyzer version conflicts** (`riverpod_generator`, `drift_dev`, `build_runner` pinning the analyzer). Mitigation: resolve in T08 with exact pins; custom_lint/riverpod_lint (A section 1.2 "enforced by custom_lint") is deferred, replaced by the architecture test in T10; record in deviations.
7. **Windows notifications** may not be achievable with a pure-Dart plugin while closed (needs MSIX identity plus COM activator or a native component). The spike may legitimately end with "needs native wrapper"; this is an acceptable P0 outcome if documented (A section 5.1 item 1 requires proof, not a guess).
8. **No Android SDK / no Windows here**: APK/MSIX success is only visible in CI. A broken CI job costs a round trip; keep the jobs small and commit CI changes separately from code.
9. **Spec drift to watch**: SCAFFOLD says `google_fonts`; code bundles fonts (correct, ROADMAP section 4, keep). SCAFFOLD lists 18 components "covering 22"; this plan follows F-02's numbering 1-22. SCAFFOLD says `msix:build`; see T30. `docs/design/README.md` still says "Student mode needs no image"; EX-03 exists (A revision 3), irrelevant to P0. TOK 7 weight rules: headings Tinos 400, Inter 500 labels; only Regular and Bold Tinos files are bundled, so never request Tinos w600.
10. **Typography/visual taste** cannot be verified headless; only token-level tests. Do not copy the image tells (sparkle on "Plan my day", taglines, uppercase tracking, stat-card rows, red count badges) listed in DREADME.
11. **Time/size**: P0 is ~2 weeks in ROADMAP. This plan has 34 tasks; lanes UI/DATA/IMPORT/BACKUP can run in parallel after T00. Critical path: T16 -> T17 -> T18 -> T20/T21 -> T22 -> T24 -> T33 (owner).
12. **Idempotency edge**: natural-key ids colliding with tombstoned rows (flagged in `database.dart`); T18 specifies revive semantics and tests.
13. **Timezone**: legacy dates are strings, so safe; `completedAt`/`recordedAt` millis come from ISO datetimes with offset: parse with `DateTime.parse(...).millisecondsSinceEpoch` and test with a `Z` and `+05:00` input under the TZ matrix.
