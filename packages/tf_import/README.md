# tf_import

TaskFlow's legacy importer. Reads the old web app's export, maps it onto the `tf_data` schema, and reports what it did. Pure Dart.

```bash
dart pub get
dart analyze --fatal-infos
dart test
```

## What is here

| Piece | Where | Task |
|---|---|---|
| Reader: gzip sniff by magic bytes, BOM strip, strict validation, sha256 of the original bytes | `lib/src/source/legacy_source.dart` | P0-T19 |
| The 49 collection keys, mapped vs deferred, owning phase | `lib/src/legacy/collections.dart` | P0-T19 |
| Typed tolerant readers for the 13 mapped collections (schema v2 of the export) | `lib/src/legacy/v2/` | P0-T19 |
| Synthetic fixtures with deliberate quirks | `test/fixtures/synthetic/` | P0-T19 |
| Export-shape probe (`dart tool/inspect_export.dart <file>` from the repo root, or `dart run tf_import:inspect_export <file>` here) | `lib/src/probe/`, `bin/inspect_export.dart`, `/tool/inspect_export.dart` | P0-T23 |
| Mapping layer, pipeline, report | not yet | P0-T20..T22 |

## Inspecting a real export without sharing it

```bash
dart tool/inspect_export.dart ~/Downloads/taskflow-backup-2026-10-31.taskflow.gz
```

Writes `export-shape.json` and prints a summary: collection counts, per-field presence and JS type histograms, id shapes (uuid / other / empty / duplicate), date ranges and formats, orphan counts, money precision classes, tag-normalisation collisions, inactive recurring templates, attachment blob shapes and receipt sizes. It contains no titles, notes, tags, amounts or ids; enum fields name only the old app's own values and count anything else as `<other>`. A test greps the output for every free-text value of the fixtures. The golden for the rich fixture is `test/golden/export_shape_rich.json` (regenerate with `UPDATE_GOLDENS=1 dart test`). Exit codes: 0 ok, 2 unreadable file (with the reason), 64 usage, 66 no such file.

## The export format

`exportAppData()` returns `{ version: 2, exportedAt, settings, <49 collections> }`. The file is either pretty JSON (`.taskflow`) or gzip of compact JSON (`.taskflow.gz`). The reader decides by the first two bytes (`1f 8b`), never the extension. A truncated gzip is rejected by checking the gzip trailer, because `dart:io` otherwise returns whatever it could inflate.

`LegacyFormatException.kind` is one of: `notJson`, `notGzip`, `notAnObject`, `missingVersion`, `unsupportedVersion` (anything other than 2), `missingTasks`, `wrongCollectionType`.

## Fixtures

`test/fixtures/synthetic/minimal.json` and `rich.json` are hand-shaped to match `/home/user/taskflow/src/types/index.ts` exactly. `collections_test.dart` parses that file (when the old source is checked out) and fails if a fixture row uses a field the type does not declare, or lacks a field it requires. The rich fixture covers all 49 collections and these quirks: orphan subtask, orphan habit completion, orphan transaction account, unknown category, duplicate habit completion, duplicate recurrence override, float money (`19.99`, `0.1 + 0.2`, `10.005`, a negative amount), weekly habit with empty `targetDays`, tags differing only by case and whitespace, an empty-string tag, a non-UUID task id, a blank `dueDate`, an unknown task status, `last_day_of_month` and inactive recurring templates, a transfer from an account to itself, and an attachment whose `blob` is `{}` (what `JSON.stringify` does to a `Blob`). Gzip variants are produced at test time.

All names and titles are obviously fake. Nothing here came from the owner's data.

## Mapping table (all 49 `AppData` collections + `settings`)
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

