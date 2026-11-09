# Defaults taken while the owner is away

Newest last.

## P0-T16..T23 (importer lane)

- 2.E identity: legacy UUIDs are reused lower-cased; otherwise v5 under the
  `legacy` namespace. A `|` inside a derived-id component throws
  `ArgumentError`; the importer must catch it per record and report the record
  as invalid rather than abort.
- Schema v2 ledger tables (`import_runs`, `import_records`) have no foreign
  keys. The ledger refers to rows by (table, id) across many tables and must
  outlive a tombstoned or purged target.
- `ImportWriter` never revives: an upsert (or ensure) that targets a
  tombstoned row throws `TombstonedRowException` and writes nothing, for every
  table. A deletion in TaskFlow must survive a re-import; T22 counts it as a
  conflict. (Supersedes the earlier revive-on-collision default.)
- Gzip input is inflated with a size cap (512 MiB) and rejected unless it is a
  single member whose trailer matches.
- `ensureTag` reuses an existing live tag with the same name, compared
  case-insensitively (ASCII), and returns that tag's id; callers must use the
  returned id. `ensureTaskTag` likewise reuses a live pair under any id.
- `recurrence_rules.end_kind` values written by the importer: `never`, `date`,
  `count` (no earlier writer defined them).
- Natural-key upserts (`habit_completions`, `habit_skips`,
  `recurrence_overrides`) take the id but reject any id other than the derived
  one, so the primary key and unique constraint cannot disagree.

# Decisions taken by default

Open points the frozen specs leave to the owner, resolved with the plan's default
while the owner is away. The owner may change any of them; the ones marked
"before first sideload" are cheap now and expensive later.

## P0 Group B

| Id | Decision | Default taken | Note |
|---|---|---|---|
| D1 | Android application id and Windows identity | `com.tayyabali.taskflow` (`flutter create --org com.tayyabali`), MSIX identity `TayyabAli.TaskFlow` (not configured yet) | Rename before the first sideload: changing the Android id later makes installed builds un-updatable. |
| D5 | Desktop below 600px and top-bar contents | Desktop always uses the sidebar family; shell chosen by platform, never by width | Applied in `AppShell`. The expanded/rail split belongs to the desktop shell task. |
| T00 | Flutter version | Pinned to 3.47.9 (Dart 3.13.7) in CI and `docs/TOOLCHAIN.md` | Matches the version the work was built and tested on. |
| T08 | Dependency pins | Exact versions in `apps/taskflow/pubspec.yaml`: drift 2.35.3, sqlite3 3.5.2, go_router 18.1.2, flutter_riverpod 3.4.3, riverpod_annotation 4.0.7, riverpod_generator 4.0.9, build_runner 2.16.2, path_provider 2.1.6, intl 0.20.3, msix 3.18.0 | Chosen by letting pub resolve against Flutter 3.47.9, then pinning the result. |
| T08 | App `sdk:` constraint | `^3.6.0`, the same as `tf_ui` | |
| T10 | Device label | Host name on desktop, "Android device" on Android | Stored in `device.label`; only a future sync screen shows it. |
| T10 | Custom lint | Not used; `test/architecture_test.dart` enforces the repository boundary | Risk 6 in the P0 plan. |
| T11 | Generated localisation files | Committed under `apps/taskflow/lib/l10n/gen`, as `tf_data` commits Drift output | A CI "generated code is current" check is part of the CI task. |

## P0-T21 (habits and finance mapping)

Defaults taken while the owner is away. All are reported as warnings with record ids; none is silent.

| Id | Decision | Default taken | Note |
|---|---|---|---|
| T21-1 | Negative transaction, transfer or fee amount | Record skipped (`negativeAmount`) | Direction lives in `type`. The old UI forbids it, so it can only come from CSV or damage. |
| T21-2 | Zero amount | Accepted with warning `zeroAmount` | Moves nothing. |
| T21-3 | Account without `baseBalance` | Account skipped, its rows become orphans | Old app computes NaN. Not opened at an invented zero. |
| T21-4 | Unknown or missing account `type` | Imported as `cash` with warning | Classification only. `cash` is `cash`, `digital` is `wallet`. |
| T21-5 | Transfer charge with no usable `chargesAccountId` | `fee_minor = 0`, warning `droppedCharge` | Old app charged nobody (confirmed in `recalcBalance`). `fee_account_id` is always set explicitly, because null means "sender" in the new schema. |
| T21-6 | Weekly habit with empty `targetDays` | `1234567`, warning | The old app never reads `targetDays` or `frequency` (all creators pass `[]`; streak counts consecutive days), so every legacy habit behaved daily. |
| T21-7 | Daily habit with non-empty `targetDays` | Days kept, warning | The old type comment implies a subset; no UI can create it. |
| T21-8 | Habit `startDate` | Earliest valid completion, else `createdAt` date, else caller-supplied `fallbackStartDate`, else habit skipped | Deterministic: the mapper never reads the clock. |
| T21-9 | Duplicate (habit, date) completion or skip | Earliest `completedAt`/`createdAt` wins, ties by file order; others counted as collapsed | Independent of file order. |
| T21-10 | Transaction `date` with a time part | Date part as written, warning `dateTruncated` | Same rule as `scheduledFor`. |
| T21-11 | Oracle iteration order | Order the export lists records (primary-key order, which is Dexie's order for `where('accountId')`) | Matters only for double rounding. |
## P0 Group D (backup)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| D9 | Auto-backup default and interval | ON, every 7 days, keep newest 4 per location (`BackupVault(keep: 4)`) | Policy object and UI toggle are T26. |
| T25 | Backup checksum | SHA-256 over canonical JSON (sorted keys) of the `tables` object, verified before any write | A restore never trusts a file it has not fully verified. |
| T25 | HLC after restore | Resolved: `TaskFlowDatabase.maxHlc()` seeds `SyncContext(last:)` at startup, and `BackupService(syncContext:)` observes the restored max after commit | `device`/`device_preferences` stay excluded. Lexicographic `MAX(hlc)` is sound because `Hlc.compareTo` agrees with string order (tested). `maxBackupBytes` lowered to 256 MiB. |

## P0 Group E and F (notification spikes, CI)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| T27 | Notification plugin, both platforms | `flutter_local_notifications` 22.3.3 (pulls `flutter_local_notifications_windows` 3.1.1), `timezone` 0.11.2 | Local only, no Play Services or FCM (ROADMAP section 4). Records: `docs/spikes/P0-android-notification.md`, `P0-windows-notification.md`. |
| T27 | Android exact alarms | Declare `SCHEDULE_EXACT_ALARM`, request it, fall back to inexact when denied. `USE_EXACT_ALARM` rejected. | Play policy reserves `USE_EXACT_ALARM` for alarm and calendar apps. Revisit if the app is ever published to a store. |
| T27 | One-shot reminders use UTC instants | `TZDateTime.from(when, tz.UTC)`; no device-zone lookup | A local zone is only needed for recurring reminders (P1). |
| T28 | Windows approach | The same plugin; native wrapper deferred to P1 only if the owner test fails | See the decision table in the Windows record. |
| T28 | Toast activator GUID and AUMID | GUID `b3d1c7a4-6f0e-4c52-9a1b-7e5d2f8a4c10`, AUMID `TayyabAli.TaskFlow` (matches D1) | Fixed forever once toasts are scheduled in the wild. |
| T27 | Hidden entry | Long-press the version row in Settings > About; route `/settings/notification-check` | D16. |
| T29 | APK in CI | Debug-signed, artifact kept 14 days; no release job | D2. |

## P0-T20 (mapping layer v1: organisation, tasks, tags, recurrence)

Code: `packages/tf_import/lib/src/mapping/org_tasks/`; shared vocabulary in
`mapping/mapping_core.dart`. `mappingVersion = 1`.

- **Timestamps.** Legacy datetimes are ISO strings written by
  `toISOString()` (always `Z`). Offsets (`+05:00`, `+0500`) are honoured; a
  datetime with no offset is read as UTC, never as machine-local time, so two
  devices (and any `TZ`) produce identical rows. Date-only strings used as
  instants are midnight UTC.
- **HLC is never derived from a legacy time.** Imported rows are stamped with
  the importing device's clock; only the display-only `updated_at` carries the
  legacy `updatedAt` (`SyncContext.importStamp`). A skewed or future legacy
  timestamp must not poison a monotonic clock.
- **`createdAt`** has no column. It is used only to order records (position,
  task-number allocation, host tasks) and stays inside the content hash.
- **`scheduledFor` -> `scheduledDate`** is the date part as written, with no
  zone conversion (plan 2.C). The old app writes UTC (`toISOString()`) from a
  local drag and drop and filters its own day views with
  `startsWith(date)`, so this is the day an item appeared under in the old
  app. Known edge: a task dropped between 00:00 and the UTC offset (for
  example before 05:00 at UTC+5) lands on the previous day, exactly as it did
  in the old filter. The time of day has no column and is dropped; counted as
  `gap.tasks.scheduledFor.timeOfDay`.
- **`completedAt`** for `completed` tasks is the `updatedAt` millis (falls back
  to `createdAt`; none -> null with a warning). Counted as
  `quirk.tasks.completedAtFromUpdatedAt`. `cancelled` tasks get none.
- **Unknown or missing task `status`**: the task is skipped and reported
  (`unknown_status`, with the value), its subtasks become orphans. This is the
  plan's rule and covers the fixture's `someday`.
- **Unknown or missing `priority`** (tasks, recurring tasks): imported as
  `medium` with a `priority_defaulted` warning. Losing a whole task over a
  priority is worse than a visible default.
- **Invalid `dueDate`/`scheduledFor`**: the task is kept, the date is empty,
  `invalid_*` warning. Blank is "none" and silent. A datetime in `dueDate` keeps
  its date with a `due_date_had_time` warning.
- **Unknown project status**: active, `unknown_project_status` warning.
  A task or project pointing at a missing project/area is kept without the
  link (`orphan_project`, `orphan_area`).
- **Positions** (legacy has none): areas by creation order; projects within
  their area; tasks within their project; subtasks within their task, dense
  ranks by `sortOrder`, then `createdAt`, then id. Independent of file order.
- **Task-number allocation order** is the order of the `tasks` rows in the
  plan: legacy `taskNumber` (unnumbered last), `createdAt`, id. Host tasks come
  after every real task. The runner must call the writer in plan order.
- **Tags**: identity is the trimmed name lower-cased with full Unicode rules
  (the writer's `ensureTag` folds only ASCII, so the mapper merges first). The
  first spelling met in allocation order is the name. Empty tags are dropped
  with an `empty_tag` warning. Tag ids are `derivedLegacyId('tag', [key])`
  with `%` and `|` escaped, because a name containing `|` would otherwise throw.
- **`task_tags` ids are deterministic** (`derivedLegacyId('taskTag', [taskId,
  tagId])`), not v7 as the plan said, so two devices importing one file get
  identical rows (plan 2.E, acceptance 8). If `ensureTag` returns an existing
  tag with another id, T22 re-derives the link id from the id it got back.
- **Ledger keys for derived rows**: `tags/<lower name>`,
  `taskTags/<legacy task id>|<lower name>`, `recurringTasks.host/<id>`. The
  rule itself is `recurringTasks/<id>`.
- **Recurring templates**: end is always `never`. A `custom` interval below 1
  becomes 1 with `interval_defaulted` (the old engine did `Math.max(1, n)`,
  silently). Non-custom frequencies store interval 1. An unknown frequency or
  unparseable `firstDate` skips the template and its schedule entries become
  orphans. Missing `isActive` is treated as active, with a warning.
- **Schedule entries**: duplicates on (rule, date) collapse into the most
  recently updated (ties: greater id), the rest counted as
  `collapsedDuplicates`. Unknown override priority or date is dropped with a
  warning; an unknown `status` skips the entry.
- **Gaps are counted, not warned per record**: every legacy field with a value
  but no column adds to `gap.<collection>.<field>` in `MappingResult.extras`
  (thousands of identical warnings would bury the real ones).
- **Wrong-typed fields** (reader `issues`) become `field_type` warnings and the
  record still maps if its other fields allow.
- **Titles and names are trimmed**; `notes` text is not altered.

### P0-T20 audit amendments

- **`legacyZone`** (`MapperContext.legacyZone`, default `Asia/Karachi`, the
  owner's zone; `package:timezone` 0.11.2 pinned). The old UI builds a Date from
  a local wall-clock slot and stores `toISOString()`, so a `scheduledFor` with
  `Z` or an offset is converted to this zone before its date is taken (UTC+8
  06:00 would otherwise land on the previous day). Offset-less strings stay
  date-as-written. Supersedes the "date part as written" and "known edge" bullets
  above for strings that carry an offset. Other timestamps (`updatedAt` etc.)
  are instants and unaffected. An unknown zone name throws `ArgumentError`
  once, at setup.
- **Template hosts have `dueDate` null** (counted as
  `quirk.recurrence.hostDueDateOmitted`). The old app never showed a template as
  a task; occurrences were virtual.
- **P1 item:** add `tasks.is_template` (bool, default false) in the next schema
  bump; set it on hosts; every list and count query filters it. Do not infer it
  from "has a rule". Until then hosts are visible tasks (`not_started`, no due
  date, so never overdue).
- **Inactive templates -> `on_hold` host** is implemented: the old app does have
  `RecurringTask.isActive` (toggled in `lib/db/recurring.ts`; the schedule only
  reads active ones), and the rule row is still written.

## P0-T22 (import pipeline: planner, runner, ledger policy, report, archive)

Code: `packages/tf_import/lib/src/pipeline/`; public entry point `ImportPipeline`
(`preflight`, `dryRun`, `run`). Writer additions in `tf_data` (`ImportWriter`
corrections, `ImportReadback`).

- **One transaction per run; planning happens inside it.** `run` decodes, maps
  and archives outside the database, then opens one `db.transaction`, classifies
  every row against the ledger and the stored rows (so the classification and
  the writes see the same state), writes in plan order, reconciles from the
  stored rows, writes the `import_runs` row and commits. Anything else rolls
  back and the attempt is recorded afterwards in a separate small
  `import_runs` row (`failed`, `cancelled`; a blocked run is stored as
  `failed` with `failure.kind = reconciliationBlocked`). Run history is the only
  thing a rolled-back or no-op run adds to the database.
- **Per-row classification (plan 2.G).** `create`, `update`, `correct`
  (superseding row), `unchanged`, `skip` (tombstoned, purged, or parent
  deleted) and `conflict` (edited in TaskFlow after import, or a row already
  holds the planned id with no ledger entry). `skip` and `conflict` never write.
  Tombstoned rows are counted as `skippedDeleted`; they are never revived. A
  child whose parent was skipped as deleted is skipped as `parentDeleted`.
- **Money changes (spec 04 section 6.1).** When the source hash of a
  transaction or transfer changed and a money-bearing field differs, the runner
  calls `supersedeTransaction` / `supersedeTransfer`: a new row (id
  `derivedLegacyId('correction', [table, currentTargetId, sourceHash])`,
  `supersedes_id` = the current row), the original gets `superseded_by_id`
  and keeps its facts. The ledger then points at the correction, so the next
  change corrects the correction (a chain). A change only to category or
  description is an in-place update.
- **Ledger target id may differ from the planned id** (a tag the user already
  had, or a correction). The planner builds an id map from the ledger; the
  runner remaps parent references, and re-derives the `task_tags` id from the
  tag id it actually got back.
- **Reconciliation gate.** Any blocking account (`mismatch` or `floatDrift`,
  see T21) stops the commit (status `blocked`, stored in `import_runs` as
  `failed` with `failure.kind = reconciliationBlocked`) unless `ownerOverride`
  is passed (recorded as `overrideApplied`). Exception: if the blocking
  accounts' fingerprint (account id, status, TaskFlow minor balance) equals the
  previous completed run's, the run commits with a prominent note "still
  unreconciled since run X", so one old mismatch does not lock out every later
  import. A new or changed mismatch always blocks. Balances come from the
  stored rows the ledger points at plus their supersession chains; rows made
  in TaskFlow are excluded.
- **Failures store no raw exception text** (it can include SQL and bound
  values, i.e. user content): `failure.message` holds the exception type and a
  fixed sentence.
- **Report notes** call out a mapping-version change since the previous
  completed run (not applied to unchanged rows) and `idCollisions` counts
  legacy ids that map to the same new id, per collection.
- **Report.** `ImportReport` (`reportVersion: 1`) with sorted-key JSON
  (`toJsonString`), a lossless `fromJson`, and `toSummaryText`. It lists all 49
  collections (deferred ones with their phase), derived rows, per-table
  planned / live / imported-live counts, finance lines, habit streak
  comparison (informational, needs a `today`), warnings (first 1000 plus totals
  by code), `missingFromSource` (count plus up to 50 ids per collection), gaps,
  quirks and notes (for example "N attachment rows, 0 bytes recoverable").
- **Source archive.** `SourceArchive` interface; `DirectorySourceArchive`
  writes `<sha256>.taskflow.gz` (original bytes, gzip) via a temp file,
  read-back verification and rename; `InMemorySourceArchive` for tests. The
  archive is written before the transaction opens and kept even if the import
  later fails (it is keyed by checksum and harmless).
- **Progress and cancel.** `ProgressSink` receives `ImportProgress(phase, done,
  total)`; writing reports every `progressEvery` rows (default 200). `CancelToken`
  is checked per row and again right before commit.
## P0-T30 (MSIX)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| D1 | MSIX identity name | `TayyabAli.TaskFlow`, configured | Also the AUMID in the Windows scheduler. Rename before first sideload. |
| D3 | Publisher and certificate | `CN=TaskFlowDev`; CI mints a throwaway self-signed cert per run (30 days), uploads only the `.cer` | No secret, no private key in the repo. A real cert is an owner action. |
| T30 | Publisher display name, version, logo | `TaskFlow Dev`, `0.1.0.0`, generated navy tile with copper bar (`apps/taskflow/assets/msix/logo.png`, not a brand asset) | `logo_path` is read by msix only; it is not a Flutter asset. |
| T30 | Windows runner naming | Executable stays `taskflow.exe`; window title and file metadata say "TaskFlow" | |

## P0-T24 and P0-T26 (importer UI, backup UI)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| T24 | File picker package | `file_picker` 13.2.0, exact pin | `file_selector` has no save dialog on Android. One package gives Open and Save on Windows and Android (Save writes the bytes itself, so SAF needs no path). Imported only in `data_backup/file_gateway.dart` (architecture test) behind `FileGateway`; tests inject bytes. |
| T24 | No extension filter in the picker | Any file is offered | Old exports are `.taskflow`, `.taskflow.gz`, `.json`; Android pickers cannot filter unknown extensions reliably. Content is validated before any write instead (the importer detects gzip by magic bytes). |
| T24 | Flow | pick, parse, dry run (progress, Cancel), review, confirm, run (progress, Cancel), report | The dry run starts by itself after the file is read; there is no separate "check" button. |
| T24 | Reconciliation is shown after the run, not in the review | A MISMATCH can only be known after the rows are written (the importer reconciles inside its transaction), so it appears in the "blocked" state, after confirm, with nothing saved. | A clean file shows MATCH/DRIFT in the final report. |
| T24 | Override | Blocked state: primary button is Close, quiet "Import anyway" opens a second dialog (destructive button, checkbox "I understand the balances will not match the old app", disabled with a stated reason until ticked) | The report records `overrideApplied`. Never a default, never remembered. |
| T24 | Re-import | If the plan writes nothing, no run is started. "Everything is already imported" when all rows are unchanged, otherwise "Nothing new to import". | Avoids writing an `import_runs` row for a no-op. |
| T24 | Parse off the UI thread for big files | `Isolate.run` for files over 5 MiB | Mapping, the dry run and the run itself still execute on the UI isolate (async, progress every 200 rows); they use the database, which is already on a background isolate. |
| T24 | Settings layout | Appearance (placeholder), Data and backup (one row opening `/settings/data-backup`), About | The page is a route under Settings so Android back and the desktop sidebar both behave. |
| T26 | Restore confirmation | Typed word `restore` (case-insensitive, localised ARB string) in a destructive dialog that states the date and record count of the backup | Order is fixed in `BackupController.restore`: verify file (no write), confirm, back up CURRENT data into the vault, restore. If the safety backup fails, nothing is replaced. |
| T26 | Auto-backup | On by default, every 7 days, newest 4 kept, app-managed folder | Checked on start (3 s after launch, so it never competes with the first screens) and on every resume. One automatic retry per day after a failure. |
| T26 | Last-backup bookkeeping | `device_preferences` keys `backup.auto.enabled`, `backup.last_success`, `backup.last_failure` | Per install, not in backups, not synced. A manual backup counts as the last backup. |
| T26 | Failure display | Quiet: a line in Backups and import, and a second line on the Settings row. No dialog, no toast. | |
| T26 | Vault list | Reads and fully verifies each file (checksum) every time the list loads | At most a handful of files; a damaged one shows "Damaged" and its Restore button is disabled with a reason. |
## P1-T06 (tf_ui wave A)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| T06-1 | Every overlay is a route on the root navigator | Back, Escape and focus return come from one helper, `tfPushOverlay` | Toasts are the only non-route overlay. |
| T06-2 | Modal queue is per navigator | `Expando` keyed by `NavigatorState`, FIFO | No scope needed for it; `TfOverlayScope` only hosts toasts. |
| T06-3 | Toast stack cap | 3 visible, rest queued; 5s, 8s with action or error | |
| T06-4 | Panel breakpoint | 1024 (03 section 6.2), decided at build time from the window width | Resizing across it relays out the open panel. |
| T06-5 | Typed confirm compares trimmed, case-insensitive | `caseSensitive` flag available | |
## P1-T01 (schema v3)

| Id | Decision | Default taken | Note |
|---|---|---|---|
| T01-1 | `legacy_id` columns | Not added | P0 importer reuses legacy UUIDs as primary keys (2.E). `legacy_json` is added as planned. |
| T01-2 | `tasks.is_template` | Added, default false | P0 DEVIATIONS item. Consumers listed in `P1-progress.md`. |
| T01-3 | `import_records.mapping_version` | Added, backfilled from the run | P0 DEVIATIONS item (mapping bumps on unchanged rows). |
| T01-4 | Enum-like text columns (`projects.status`, `reminders.mode`, `reminder_registrations.status`) | No CHECK, repository validates | Same as `tasks.status`. Only `due_time_minute` has a CHECK (the range is a hard invariant). |
| T01-5 | `uq_reminders_identity` | Unique among live rows on (task, mode, offset, date, minute) via COALESCE | An identical reminder twice would double-notify. |
| T01-6 | Migration step guard | `from < N && to >= N` | Lets `migrateAndValidate(db, 2)` stop at v2 for earlier step tests. |
## P1-T05 (domain additions)

- Smart views: Today/Upcoming/Anytime leave out tasks flagged `is_someday` (explicit parking) but keep dated `on_hold` tasks, as the old app did; Someday and All include them. Inbox excludes flagged-someday and on-hold tasks. Template host tasks and archived tasks are in no view.
- Today also matches `scheduled_date == today` (D2). It does not match scheduled < today.
- A recurrence skip is an override with status `cancelled`; the projector reports it as `isSkipped`. The template task status is never read for occurrences.
- Overrides whose scheduled date the rule no longer produces are ignored by the projector instead of throwing (rule edits leave stale rows).
- Reminders on a task without a due time use 09:00 as the base (`ReminderPlanner.defaultTimeMinute`, overridable). Quiet hours shift absolute reminders too. A dismissed reminder is skipped entirely.
- Notification id = FNV-1a 31-bit of `reminderId|occurrenceDate` (empty date for one-off tasks, so editing a due date keeps the id and only the fire time changes). A 31-bit collision inside one plan is resolved by taking the next free id in fire order.
- Task numbers: data form `<2 alnum>-<n>` upper-cased (matches `TaskNumberAllocator.prefix`), display `TASK-<n>`; bare legacy integers parse with no prefix.
- Horizon/cap semantic: fire time must be strictly after now and at most now + horizon (after any quiet-hours shift); earliest `cap` kept.

### P1-T05 audit follow-ups

- Correction: on-hold tasks are Someday-only when undated (never Anytime). Dated on-hold tasks stay in the date views (Today/Upcoming) as in the old app, and also appear in Someday.
- Zone rule for reminders: nonexistent local time moves to the next valid minute; ambiguous time takes the first occurrence; `fireAtLocal` shows the resolved time. `ZoneResolver` is injectable.
- Planner reads a UTC `now` via `toLocal()`.
- `ReminderSpec` mirrors the T01 reminder columns (mode, offsetMinutes?, remindDate?, remindMinute?, dismissedAt?).
- Quiet hours may bring back a reminder whose own time fell inside the window; it fires when quiet hours end. Intended.
- OWNER TO CONFIRM: 09:00 default reminder time for tasks that have a due date but no due time. This is not in spec 01 S-24.

## Task number prefix collisions (found 2026-11-01, blocks P2)

A flaky test ("two offline devices never collide") was reproduced at 8 failures in 420 runs and traced to a real design gap, not a test bug.

- The task number prefix is the first two hex characters of the device id's discriminator (`TaskNumberAllocator.prefix`). That discriminator is the low 64 bits of a v7 UUID, whose first byte carries fixed variant bits (`10`), leaving 6 random bits: 64 possible prefixes, not 256. Measured: 1.57% of random device pairs collide (about 1 in 64).
- 04-SYNC-READINESS §4.3 says two offline devices never collide. They do about 1 time in 64: both issue the same number (for example `B8-1`) and the merge then violates the unique index `uq_tasks_task_number`.
- Even a perfect 8-bit prefix would collide for about 1 pair in 256 and about 1 in 85 across three devices, so a longer prefix alone does not make the guarantee true.
- Harmless today (one device, no sync). It must be resolved before sync ships.

Default for P2 (needs the owner's OK because it changes the frozen format `<2hex>-<n>`, so record it in a new spec rather than editing 04): (1) derive the prefix from a hash of the full device id, with at least 4 base32 characters, so a collision is about 1 in a million per pair; (2) still resolve a collision deterministically at merge or first sync: the device with the lowest id keeps its number, the other is renumbered; (3) the UI keeps showing `TASK-<n>`.

The test `two devices whose prefixes collide still get different numbers` in `packages/tf_data/test/task_repository_test.dart` is skipped with this reason. It fails when forced to run, and P2 must make it pass and remove the skip.


| T02-1 | Search and archived | `search()` excludes archived by default (`includeArchived` opt-in); smart views and project lists always exclude archived and templates | Archived is retained data, still findable on request. |
| T02-2 | `reorder` semantics | `reorder(id, afterId:, beforeId:)` within the task's project list; neither given = move to end; gaps exhausted or tied positions (new tasks all start at 0) rebalance the whole list and restamp only changed rows | Uses `Position` from tf_domain. |
## P1-T04 (recurrence and reminder repositories)

- **T04-1 Override upsert replaces, not merges.** `upsert` stores exactly the four values given (absent = null). Callers doing a partial change read the current override first. Reason: a merge cannot express "remove the reschedule".
- **T04-2 Reminder identity.** A reminder is identified by mode plus its used parameters (mirrors `uq_reminders_identity`). `setForTask` leaves identical ones untouched (keeps dismissed state), updates in place when the same id comes back with new parameters, tombstones the rest, and revives a tombstoned same-id row on re-add (undo).
- **T04-3 Dismissal is not reset by editing the set.** Only `markDismissed` sets it; re-arming is a deliberate future action.
- **T04-4 Registration store deletes physically.** It is local-only (no tombstone exists to write); registration ids are chosen by the reconciler.
- **T04-5 Override edits.** `upsert` is the replace-all primitive; `modify(ruleId, date, edit)` is the in-transaction read-modify-write for S-19 flows (`OverrideState.copyWith` takes drift `Value`s so absent and set-to-null differ; an edit leaving nothing set clears the override; a tombstoned row starts clean).
- **T04-6 P2 note: one live rule per task** is enforced only in repository code. P2 merge needs a deterministic winner (lowest hlc) and must tombstone the loser.
- **T04-7 T20 flag: `reminders.dismissed_at` is per reminder, not per occurrence.** Dismissing one occurrence of a recurring task would suppress all later ones (the planner skips dismissed reminders). Default for T20: keep `dismissed_at` for one-off reminders only and store per-occurrence dismissal/fired state in `reminder_registrations` (status `fired`, with `occurrence_date`).
## P1-T03 (organisation repositories)

- T03-1 Tag name collisions are case-insensitive and whitespace-trimmed, compared in Dart (SQL `lower()` only folds ASCII). The DB partial unique index stays exact-match; the repository is the stricter gate. `TagNameTaken extends StateError`, so older callers that caught `StateError` still work. `create` uses the same rule.
- T03-2 `task_tags` id derivation lives in ONE place: `lib/src/repository/membership_rows.dart` (`newMembershipId`, `insertMembership`), used by `TaskTagRepository.add/setTagsForTask` and `TagRepository.merge`. Still random v7. If P2 moves to uuidv5(`taskId|tagId`), change only `newMembershipId` and add revive-on-collision (a tombstoned pair would otherwise collide on its id).
- T03-3 `merge` tombstones the source via the generic `softDelete('tags', source)`, so the membership count it reports is the same walk the delete confirm dialog uses.
- T03-4 `usageCounts` counts live memberships on live, non-template tasks (archived tasks still count: a tag is still in use). Project `taskCounts` additionally excludes archived tasks and treats cancelled tasks as neither open nor done. `taskCounts` takes `today` as a parameter (repositories do not read the clock for dates).
- T03-5 `ProjectStatus` enum lives in tf_data (`project_repository.dart`), not tf_domain, to avoid touching another lane's package. `update(archived:)` still works and maps to status; contradicting `status` + `archived` throws.
- T03-6 `moveToArea` appends the project after the last project of the target area.
- T03-7 `ProjectStatus` moved to tf_domain (`enums/project_status.dart`). The import path now writes `status` (mapper passes the legacy value through; `ImportWriter.upsertProject(status:)` mirrors `archived`). A status changed in TaskFlow after import survives re-import because the planner already skips rows whose hlc moved (conflict policy). The old `gap.projects.status.*` counters are gone (paused/completed are no longer lost); the plan golden was regenerated for that.
- T03-8 Tag name folding (`tag_name_folding.dart`): trim, collapse whitespace (incl. NBSP), drop ZWNJ/ZWJ/bidi marks/tatweel/Arabic diacritics, unify yeh/kaf/heh variants, Arabic-Indic and Persian digits to ASCII, Latin lowercase. Hamza/alef forms and distinct Urdu letters are NOT folded. Check and write share one transaction. The `uq_tags_name` index is still exact-match: a concurrent cross-device duplicate needs a stored folded-name column, which is a schema bump (P2 note).
- T03-9 `task_tags` revive-on-collision must arrive together with uuidv5 ids in P2 (P2 D5); until then ids are random v7 from `membership_rows.dart`.

## P1-T08 (app plumbing)

- **T08-1 Where the non-destination routes live.** Areas and Tags sit in the Projects branch, Recurrence in the Tasks branch (see DEVIATIONS). If the owner wants them as sidebar entries, that is a shell change (`TfDestination`), not a router change.
- **T08-2 Back.** Detail routes are children of their destination (`/tasks/:id` under `/tasks`), so a deep link has its list underneath and back reveals it. Android back from a destination root goes to Today, from Today leaves the app (unchanged). Desktop uses `goBackOr` (pop if pushed, else go to a fallback).
- **T08-3 Undo scope.** The undo stack is per provider scope and bounded to 20 closures. A toast's Undo and a later shortcut share one entry and it runs at most once. A failed undo is never retried and never shown as done.
- **T08-4 Errors.** Raw exception text exists only in `ErrorReporter` (debug console, bounded log). `ErrorBoundary` shows fixed localised copy; screens may pass a more specific title or message but never the exception. The fatal bootstrap screen still prints the technical message by design (P0).
- **T08-5 Stream lifetimes.** Repositories live for the app; stream providers are auto-disposed except `smartViewCounts`. Coalescing (50 ms) is applied to the All view and the counts only, per the T02 note.
## Restore "hang" in widget tests: harness artifact, not an app bug (2026-11-01)

**Symptom.** `BackupController.restore` called inside one `tester.runAsync` block never returns; the same call driven as `unawaited(...)` plus `settle` in the fake zone works, and `BackupService.restore` alone works in `runAsync`.

**Reproduced and bisected.** A debug trace in `_restore` showed the safety backup finishes and the controller then stalls on `await ref.read(backupServiceProvider.future)`; the continuation only ran after the test body left `runAsync`. Reading the same provider future in a *separate* `runAsync` block (or before any write in the block) never stalls. A bare write (`tasks.create`) followed by a provider await in the same block is enough to stall (`apps/taskflow/test/di/fake_zone_future_test.dart` pins this).

**Cause.** `runAsync` runs its callback in a child of the FakeAsync zone whose timers and microtasks go to the real event loop. A future that a provider hands out from a callback belonging to the fake zone (the widget tree subscribed to Drift streams there; a write wakes those listeners and the providers behind them) has its continuation in FakeAsync's microtask queue. That queue drains only when the test body yields (`runAsync` returns, or `pump`). `restore` writes (safety backup, preference bookkeeping) and then awaits providers inside one block, so it waits for a queue that cannot drain until the block ends. I did not pin down which exact Riverpod object holds the fake-zone future; the zone mechanics above fit every observation (the `service.restore` versus `controller.restore` comparison, the debug line that printed only after the timeout, the `then` that ran only after leaving `runAsync`), and none of it can exist outside the harness.

**Not the cause (each checked).**
- Drift `markTablesUpdated` and stream re-query with the transaction on the background isolate: the e2e test keeps a live `todayDataProvider` listener across a real restore and it follows.
- A second connection, a WAL lock or `busy_timeout`: the app opens exactly one connection (`openAppConnection`, `NativeDatabase.createInBackground`); neither backup nor restore opens another. A 5 s stall would show as a delay, and there is none.
- A controller awaiting a stream that emits only after invalidation, the shared busy flag, a `Timer` awaiting fake time: `_restore` has none of these; the flag is released (asserted).

**In the real app** there is one zone, no FakeAsync queue and no widget-test framework, so this cannot happen. Evidence: `apps/taskflow/test/e2e/data_lifecycle_test.dart` runs the real controller (safety backup, restore, refresh) against a FILE database on a background isolate in the real zone, with a 30 s guard; restore completes in well under a second. Mutation check: removing `syncContext?.observe(...)` from `BackupService.restore` makes the e2e clock test fail, so the test does exercise that path.

**Decision.** No production change for the hang. The widget tests keep driving restore in the fake zone (`unawaited` + `settle`); the real-zone path is covered by the e2e test. To run the real connection without `path_provider`, `openAppConnection` now takes the support-directory resolver, supplied by `appSupportDirectoryProvider` (default `getApplicationSupportDirectory`). Behaviour in the app is unchanged.

**Side note, not a bug today.** Vault file names have one-second resolution (`BackupVault.nameFor`). A safety backup taken in the same second as the backup the user is restoring would overwrite that file in the vault. The restore itself is unaffected (it holds the bytes in memory) and a person cannot confirm a dialog in under a second, but a future automated caller should not rely on distinct names.
## P1-T07

- Quick picks: "next week" is the next week-start day after today; "weekend" is the coming Saturday (today if Saturday; on Sunday the following Saturday).
- Duration parser: bare number is minutes; hours may be fractional, minutes not; comma accepted as decimal; max 30 days; zero allowed (caller decides meaning).
- Palette of 10 swatches reuses existing token colours; stored by stable `key`.
## P1-T09 / T14

- Inline add by view: Today due today, Upcoming due tomorrow, Anytime due in 31 days (first day Anytime covers), Someday parked, Inbox/All undated. With a project or tag filter active, the task joins it.
- Every field edit (single or bulk) goes through `bulkUpdate` with previous values captured; Undo is guarded by each row's HLC and refuses if a task changed.
- Failure report: all-or-nothing writes show one reason; partial results (ids that vanished) show "N of M updated" plus a per-task list.
- Delete Undo revives rows sharing the tombstone time, so earlier separate deletes stay deleted.
- Selection mode disables the completion checkbox and shows a selection checkbox column.

## P1-T20 / P1-T23 / P1-T24

- **T20-1 Registration identity.** `reminder_registrations.id` is `reminderId|occurrenceDate` (`-` for a one-off); the OS id is the planner's stable 31-bit id. A snooze is `snooze|taskId|occurrence`, never planned, kept while its task still has a reminder and cancelled otherwise.
- **T20-2 "Dismissed" is `fired` with the same fire time.** A fired registration whose fire time differs from the planned one (the user edited the time) is not a dismissal and is registered again.
- **T20-3 Error codes, not messages.** `reminder_registrations.error` holds `permission_denied`, `past_time`, `invalid_id`, `id_collision`, `platform_error` or `cancel_failed`. S-24 (T21) localises them. Raw exception text is never stored.
- **T20-4 Never blocks, never throws.** A pass catches everything; the status notifier (`reminderStatusProvider`) is what the UI reads. Passes are coalesced: calls during a pass cause exactly one more pass.
- **T20-5 Widget tests of other features** run with `reminderServiceEnabledProvider` overridden to false (`pumpApp`), so they have no background timers. Production starts the service from `NotificationActivationListener` after the scheduler initialised.
- **T23-1 What the old importer does** (read from `import.ts`): merge replaces a whole row only when the incoming `updatedAt` string is greater; replace clears ~49 tables first; `settings` overwrite; absent or empty tables are skipped; rows are never deleted. The export is designed around exactly that: original `updatedAt` text for untouched rows, edit time for edited rows (and the latest tag-link change for a task whose tags changed), no `settings`, only owned tables.
- **T23-2 Lossless carrier.** `legacy_json` of tasks/projects/areas/subtasks/rules holds every old key with no column (and `description`/`notes` as split, `tags` order, `scheduledFor`, `reminderAt`, `createdAt`, `updatedAt`, `taskNumber`, `sortOrder`, unknown keys). A Flutter column value wins for a field it owns; the original text is reused only while it still means the same thing.
- **T23-3 Scheduled time.** `scheduledFor` keeps its original text while its day is unchanged. A day changed here keeps the original time of day, else 09:00 on the owner's wall clock (Asia/Karachi by default), written as the UTC instant the old planner stores; the report counts invented times.
- **T24-1 Mapping v2** carries category, start date, estimate, pinned, `legacy_json` (with `createdAt`, so dated unfiled imports are not new in the Inbox), icon/description/status columns, `is_template` on hosts, `paused_at` from `isActive`, and `reminderAt` as an absolute reminder.
- **T24-2 Reapply rule.** Same source hash + a newer mapping for the row's collection + ledger `target_hlc` equals the row's current `hlc` -> rewrite. Different `hlc` -> `conflict` (`editedSinceMappingChange`), reported every run, never written. Tags and tag links are never reapplied.
## P1-T15..T17 (projects, areas, tags)

- **T15-1 Undo of a delete** uses `TombstoneService.restore(table, id)` (new, additive): revives the row and the cascading rows tombstoned by that same delete, matched by the delete's single HLC. A project undo re-checks that its area still exists. Tag delete undo restores its memberships the same way.
- **T15-2 `UndoToaster`** (`features/projects/undo_toaster.dart`) captures overlay, localisations and undo stack up front, because the menu that started an archive/move/delete is unmounted by the time the write returns.
- **T15-3** `tf_data` re-exports `Value` (the repositories' update parameter type) because the app may not import drift. `TagRepository.mergePreview` mirrors `merge` without writing. `ViewStateStore.readField/writeField` hold screen-specific strings (collapsed groups). `TfIcons` gained arrowUp/arrowDown/back/expandMore/pause/restore/merge/folderMove/filter.
- **T15-4** Colour is stored as the palette key; `#rrggbb` imported values are shown but not offered by the picker.
- **T16-1** Area delete confirm shows "projects moved to No area" and "open tasks kept"; with no projects it says only the area goes.
- **T17-1** A tag clash is classified as "same name" (case/space only) or "too close to <existing>" for folded variants.

## 2026-11-01 P1 organisation lane: undo of deletes (T15-T17 audit fixes)

- `TombstoneService.restore` takes `expectedHlc` (surfaced as `SubtreeCounts.deleteHlc` from `softDelete`), refuses with `RestoreRefused` when the root changed since, and with `RestoreBlocked` when any parent edge is still deleted (an optional nullable parent, a project's area, is cleared instead with `unlinkDeadParents`).
- The three screens' undo closures go through `guardedRestore` (undo_toaster.dart): `UndoGuard.ifUnchanged` plus mapping both errors to `UndoRefused`, so the user sees "That item was changed since, so the undo was skipped." and nothing is written.
- Area-delete Undo re-assigns a moved project only if its hlc still equals the one read just after the delete; a project the user touched meanwhile stays where they put it.
- Provider disposal is tested with an `onDispose` counter and by replacing the screen under the same `UncontrolledProviderScope`: `ProviderContainer.exists` is not a reliable signal in Riverpod 3, and replacing the scope itself disposes nothing.
## P1-T11/T12 decisions

- A failed save keeps the form open with all edits (revert = re-enable), toast via `runWrite`; success closes with an Undo toast (edit: restores the previous draft through the coordinator, guarded by the task's HLC; create: deletes the new task).
- Picker option providers (`formProjectsProvider`, `formTagsProvider`) are not auto-disposed, so opening and closing overlays never tears down a Drift stream.

## P1-T11/T12 audit decisions (2026-11-01)

- Inline-created projects and tags are pending: the form and capture hold them under temporary ids and `TaskSaveCoordinator` creates them inside the save transaction, only if the task still refers to them. A tag whose name was taken meanwhile is reused. This replaces the deviation "written at once".
- Lost updates: `TaskBundle.version` (task hlc, every subtask hlc, tag ids, reminders) is captured when the form opens and passed to `update(expectedVersion:)`. A mismatch throws `TaskConflict`; the form offers Keep editing, Reload (drops edits) or Save mine anyway (undo then returns to the version it overwrote). A task deleted meanwhile is reported as a failed save, never recreated.
- Someday with a due date is allowed (it is the parked-with-a-date case in the smart-view decisions); the form says the task stays out of Today and Upcoming.
- The coordinator enforces the form's rules too (title 1..200 after trimming, line breaks in a title become one space, time of day needs a date and 0..1439, estimate 1 minute..7 days, start not after due, subtask title length), so no other caller can write what the form refuses.
- Only one editor at a time: `launchCapture` does nothing while capture or the task form is open (`openEditorsProvider`). Ctrl+K still opens the palette over capture.
- Capture rapid entry clears the field at submit and puts the title back (in front of anything typed since) if the write fails.
- "More options" marks the form as carrying unsaved input, so closing it asks first.
- Android new-task save bar: "Save and add another" on its own line above a Cancel/Save row; two-button rows stay on one line whenever they fit at the current text scale.

- **T23-4 A repeating task made in TaskFlow exports only as `recurringTasks`.** The old app has no task row for a series; exporting the host also as a task would show it twice. Hosts with a live rule are excluded from `tasks`.

## The old app has no real data (owner, 2026-11-02)

The owner says nobody uses the old web app, not even them: it was written in a hurry and never used, so there is no real data in it and nothing to migrate or keep in sync. Consequences:

- **The old app is a feature checklist, not a behaviour contract.** Where an earlier decision said "match the old app" (smart-view rules, the Inbox 24-hour rule, finance balance math and its quirks, focus presets, NLP sigils, recurrence overflow), the specs, the reference images and good UX now decide. No work is needed to undo past choices; they stay unless they get in the way.
- **Stop building anything whose only purpose is the old app or old data:** importer or exporter mappers for new tables (P3 time, P4 to P6), reconciliation to the paisa against the old app's math (P6), the old-app retirement phase (P8) beyond a plain full-backup verification, the localStorage dump script (P7-T44), "area unopened for N days" exit criteria.
- **Keep what already exists and works:** the importer, the export for the old app, backup and restore. They are tested; leave them in place and unextended. Backup and restore stay as the user's own data safety.
- **Owner-only checks that are gone:** running the importer on a real export (there is none), importing the exported file into the old app. **Still needed:** the GitHub Actions billing fix, device checks (installs, notifications, file pickers), the decisions listed in STATUS.md.
- **Phase exit criteria change** from "the old web app's area unopened for 14 days" to "the owner uses the new app for that area daily and finds nothing missing".

## P1-T18 / T19 (recurrence UI)

- T18-1 A task given a rule becomes the template host (`is_template`, same transaction) and leaves the task lists; its occurrences replace it. Deleting the series deletes the host subtree (rule, overrides, reminders, subtasks) with exact counts and a hardened Undo. Occurrences are not tasks, so no completed history survives a series delete.
- T19-1 Windows by effective date: Today = 30 days back to today, Upcoming = tomorrow to +30 days, All = Today window plus 14 days, Inbox/Anytime/Someday none. Open occurrences older than 30 days (counted back 400 days) collapse into one "N older overdue" row with "Skip them all" (D18). Tab counts add every open occurrence including collapsed ones; counts and lists share `occurrencesFor`.
- T19-2 Occurrences show in a "Repeating" block after the task sections (not interleaved), in Tasks and Today. Search, project, tag and priority filters apply; the collapsed row is hidden while a filter is active.
- T19-3 "Complete and advance": completing writes status completed on that occurrence only; the next one simply appears. Auto-advance (smart skip) is not exposed (no column).
- T19-4 Undo of every occurrence change is guarded by the override row's hlc; saving the sheet with the template's own priority means no override.

## P2-T01 (sync design defaults, 2026-11-02)

Full text, with the list of frozen 04-SYNC-READINESS sentences it amends: `docs/superpowers/specs/2026-11-02-p2-sync-design.md`. The frozen spec is untouched. Defaults taken from the P2 plan; the four marked **owner OK** change a frozen contract and are not final until confirmed.

| Id | Decision | Default taken | Note |
|---|---|---|---|
| D1 | Delete vs concurrent edit | Delete wins. `deleted_at` has its own clock; only a write to it changes it. Explicit revive with a higher clock undeletes. | A fast-clock edit can never resurrect a deleted task. |
| D2 | Primary transport | LAN HTTP mailbox (also the Android path) plus folder mailbox. Relay and WebDAV optional, need owner infrastructure. | Works offline in China. |
| D3 | Segment encryption | On, AEAD keyed from the pairing code, every transport. `<deviceId>/<seq>` bound as associated data. | Interface in the codec (T02), implementation in T14. |
| D4 | P2 table set (**owner OK**) | areas, projects, tasks, subtasks, tags, task_tags, recurrence_rules, recurrence_overrides | Widens the ROADMAP wording "tasks and projects". Cascade graph couples them. |
| D5 | `task_tags` id (**owner OK**) | `uuidv5(task_id|tag_id)`, amends 04 section 7 | Also resolves DECISIONS T03-2 / T03-9: change only `newMembershipId` and add revive-on-collision. |
| D6 | Duplicate tag names across devices | Lowest id wins, loser tombstoned, memberships re-pointed | Same result on every replica. |
| D7 | Retention and stale peers | 90 days; a peer unseen for 83 days is stale and leaves the ack floor; GC with a stale peer bumps `gc_epoch` | A lost phone cannot block GC or resurrect rows. |
| D8 | Future-skew guard | A remote clock more than 24 hours ahead is parked (`clock_skew`) | One wrong clock cannot drag the group's HLC forward. |
| D9 | Class 6 loser until P5 | `sync_conflict` (local, visible in diagnostics), moved to `note_versions` in P5 | |
| D10 | Older-shape segments | Hold, do not translate, unless a shim is registered | Held segments stay in the mailbox, never acked. |
| D11 | Sync cadence | Foreground only: 3 s after a local write, on resume, every 5 minutes, manual | No Android background service in P2. |
| D12 | Attachments | Not synced in P2 | |
| D13 | Restore-subtree | Not in P2 | The revive rule supports it later. |
| D14 | Task number prefix (**owner OK**) | Hash of the full device id, at least 4 base32 characters, plus deterministic renumber of a residual collision (lowest device id keeps its number) | Amends 04 section 4.3. Must land before sync ships; un-skip the test named in "Task number prefix collisions" above. |
| T01-1 | Recurrence rule duplicates across devices | One live rule per task: lowest row `hlc` (then lowest id) wins, loser tombstoned | Closes the P2 note in T04-6. |

## P2-T02 / P2-T03 (tf_sync core)

Code: `packages/tf_sync`. Added to `tool/gate.sh` and to CI as job `sync`.

- **Clocks are compared as strings** (canonical 34 character form); `Hlc.tryParse` validates at every boundary.
- **No `schemaVersion` on `RowState`** (plan listed one): it lives in the segment header and device meta.
- **Immutable (money-bearing) columns keep the earliest write.** Reconciles the plan's two statements ("keep higher-hlc row" and "never overwritten") in the only way that is both commutative and protective. Differing values raise an `immutableChanged` anomaly; the same value re-stated later does not.
- **Row metadata** (`updated_at`, `last_device_id`) comes from the copy with the newest mutable write; immutable columns are excluded because a merge can reject them.
- **Two writes on one clock with different values:** smaller canonical JSON wins on every replica, `clockCollision` anomaly. Equal clock and value with different `prev`: later `prev` kept.
- **Class 6 conflict test is `winner.prev != loser.hlc`.** False positives (a delta that skipped a version) add a recoverable entry, never lose text. A store should ignore a conflict it already holds (identity: table, row, column, lost clock).
- **Segment format:** gzip of canonical JSON lines, optional cipher, named `<seq>-<sha256 of stored bytes>.seg`. Decoded size capped at 64 MiB. The gzip ISIZE trailer is checked explicitly (the platform decoder accepts a cut-off trailer). Device ids must match `^[a-z0-9][a-z0-9-]{0,63}$` so they are safe directory names.
- **`tf_sync` re-exports `SyncClass`** from tf_domain so descriptor callers need no second import.
## P2-T10 / T11 (schema v4, capture triggers)

- **P2-T10-1 Version numbers.** The plan was written at v1 and says "v2"; the repo was at v3, so the sync tables are schema **v4**, step `_migrateV3ToV4`. Dumps `drift_schema_v4.json` and the generated `schema_v4.dart` are committed.
- **P2-T10-2 Column `entity_table`, not `table_name`.** The plan names the table column `table_name`. `drift_dev schema generate` turns a column into a getter of the same name, and a getter `tableName` collides with `Table.tableName`, so the generated migration helper does not compile. Used `entity_table` in `sync_field_clock`, `sync_outbox`, `sync_conflict` and `sync_parked`. Everything else follows the plan; `sync_apply_state` gained an `id` (`CHECK (id = 1)`) so it is a single row by construction.
- **P2-T10-3 Tracked columns.** A field clock exists for every column except the row envelope (`id`, `hlc`, `updated_at`, `last_device_id`) and the spec's `localColumns`. `deleted_at` is a field. Back-fill clock = the row `hlc`, `prev_hlc` null.
- **P2-T10-4 Sync scope.** `TableSpec.syncEnabled` marks the task domain. `reminders` is included although the plan's D4 list predates it: it is a tombstoning child of `tasks` and the plan's own cascade rationale applies. Other replicating tables (habits, finance) have no triggers and no clocks until their phase flips the flag. Also added `immutableColumns`, `longTextColumns` (`tasks.notes`, `projects.description`) and `localColumns` (empty).
- **P2-T10-5 `task_tags` ids.** The migration rewrites ids to `taskTagId(task, tag)` (new `NaturallyKeyedTable.taskTags` in tf_domain, golden-pinned). Per pair the live row, else the newest tombstone, takes the id; older tombstones keep their random ids (two rows cannot share one). `import_records.target_id` follows. Nothing is re-stamped. The same pure function (`membershipIdRewrites`) rewrites a pre-v4 backup on restore. **Not done here, belongs to T12:** `newMembershipId` still issues random v7 ids and there is no revive-on-collision yet (DECISIONS T03-9), so memberships created after the upgrade are not yet convergent across devices. D5 still needs the owner's OK.
- **P2-T11-1 Hardening found real bugs.** `TombstoneService.restore(unlinkDeadParents: true)` cleared a replicated column in a second, unstamped UPDATE; it now rides in the revive UPDATE with the same stamp. Several tests tombstoned rows with raw unstamped UPDATEs (import_writer_test, tombstone_test): they now use `withCaptureSuspended`, as applying a remote change would.
- **P2-T11-2 Deletes.** `TombstoneCollector.purge` sets and clears `gc_running` inside its transaction. `BackupService.restore` (replace-all) sets it plus `applying = 1` for its transaction, then calls `rebuildSyncCapture`, so a restored database queues its whole content and has clocks equal to the restored `hlc`. The sync tables are in `backupExcludedTables` (peers and cursors belong to this install); `backupMigrations[3]` is the v3 -> v4 backup step.
- **P2-T11-3 Test allowlist.** The "no hard delete path" scan in `tombstone_test.dart` now allows a `DELETE FROM` of a registered local-only table anywhere in `lib` (so the sync bookkeeping cleanup is allowed) and still fails on any replicating or dynamic target. `no_raw_delete_test.dart` scans only `lib/src/repository`, which gained no delete; unchanged.
- **P2-T11-4 Import report.** `ImportWriter.liveCounts` and the default `canonicalDump` skip the sync bookkeeping tables (they change with every write and are not something the importer stores).
- **P2-T11-5 Unstamped-write guard flag.** `SyncTriggerInstaller(hardenUnstampedWrites: true)` is the default and no fixture needed it off. Guard rule: not applying, `NEW.hlc <= OLD.hlc`, and any tracked column differs.

## P2-T04 / P2-T05 (simulator and engine)

Code: `packages/tf_sync` (`lib/testing.dart`, `lib/src/sim/*`, `lib/src/core/{engine,handshake,gc_policy,unique_resolver,skew_guard,in_memory_replica_store,derive,digest,replica_store}.dart`, `lib/src/transport/{mailbox,in_memory_mailbox}.dart`). Set `SIM_SEED=n` to replay one seed, `SIM_RUNS=n` to scale a suite.

- **Sync device id is the clock discriminator** (16 hex from `DeviceId.hlcDiscriminator`). Garbage collection matches a clock to the log it came from by that part, so the two must be one value. `EngineConfig.deviceId` documents it.
- **Descriptor gains `cascadeFrom`** (foreign key column to parent table). Needed by the orphan guard and by parking a row until its parent arrives. The real registry must supply it.
- **Orphan guard writes are real, published writes** (queued like a local edit). A live row under a deleted parent copies the parent's `deleted_at` when that is newer than its own (equals a subtree delete's own write, so replicas agree whichever they saw first); if the row's own `deleted_at` is newer (created or revived after the delete) it takes the clock just after its own. Which tombstone a replica holds can differ by arrival order, so the simulator's order-independence check compares "live or deleted" for tombstones and the convergence check stays exact.
- **One segment per push holds the whole outbox.** A device's acknowledgement is the newest clock *it authored* in the applied prefix of a peer's log; that is only sound if each push drains everything dirty. No row-count chunking.
- **Acknowledgement for GC is per writer of the tombstone**: a tombstone is purgeable when older than 90 days and every active peer's `acked[writer]` is at least its `deleted_at` clock. Peers unseen for 83 days are stale (their last-seen meta is remembered, so an unreachable peer still counts until then). Forgotten devices are ignored.
- **GC epoch** advances only when a purge leaves out a stale peer; the purger then publishes a snapshot. A device behind the epoch pulls normally, does not push, and catches up from a snapshot of a device at the epoch: clean rows absent from it that the snapshot writer had demonstrably seen are dropped; a row edited here since the last push that the group had seen (an edit to a purged row) is moved to the parked rows (`ParkReason.quarantine`, visible in diagnostics) instead of being pushed; rows made offline are pushed as new. Receivers park unknown rows from a peer behind the epoch. **Snapshots carry an optional `ack` header** (device to newest clock the writer holds) so a catching-up device can tell "purged" from "writer has not seen it yet". Small addition to the T02 segment format; deltas are unchanged.
- **Residual risk (epoch rule):** a device that was stale and returns can only be told apart from a fresh offline creation by clocks; an edit to a purged row is parked, never lost, never pushed. Compaction of old segments is not implemented (tests emulate it with `deleteOwnSegmentsBefore`).
- **Unique-key resolver** (`KeyedWinnerResolver`): winner by `lowestId` (tags) or `lowestHlcThenId` (recurrence rules). A loser gets a tombstone whose `deleted_at` value is `0` (`mergedAwayMarker`) and whose clock is the one after its own; its live memberships are re-created on the winner with the clock of the old membership. A merge tombstone is held (`ParkReason.awaitingSurvivor`) until a surviving row is present, otherwise its cascade would kill the memberships that need moving. Memberships that arrive later for a loser follow the survivor (`adopt`). `deleted_at = 0` is a marker, not a time: the real tf_data store must accept it, and GC treats it as old.
- **Sync oracle semantics:** a tagging is a (task, tag name) pair decided by the newest add or removal on any membership row of that pair; long text is lost only if its last version on a device is neither live nor recorded as a conflict (a version its own author replaced before it left the device is ordinary editing).
- **Skew guard** holds rows whose newest clock is more than 24 h ahead of local wall time (`ParkReason.clockSkew`), retried every sync. A device whose own clock is days wrong therefore parks everything newer than a day until its clock is fixed; the diagnostics screen must say so.
- **Not done in T04/T05:** random schema-upgrade ops in the simulator (upgrades are named tests), a GC/maintenance op in the random scenarios (GC has named tests), log compaction, gossip (a device only reads logs from the mailbox it is given; relay is a transport job, T08).

## P2-T12 (Drift store, schema adapter, SyncService)

Code: `packages/tf_data/lib/src/sync/{drift_replica_store,sync_schema_adapter,sync_resolvers,sync_service}.dart`; tests in `packages/tf_data/test/sync/`. tf_data now depends on tf_sync.

- **One contract, two stores.** The `InMemoryReplicaStore` tests became `runReplicaStoreContract` (`tf_sync/lib/src/sim/replica_store_contract.dart`, exported by `tf_sync/testing.dart`; `package:test` is therefore a regular dependency of tf_sync, used by `testing.dart` only). Both stores run all 30 cases. A store supplies a `ReplicaStoreHarness` (rows in its own schema, a way to write locally, queue length).
- **The adapter reads the registry, not a copy.** `SyncSchemaAdapter.build` takes the enabled tables from `schemaTables`, the replicated columns from `PRAGMA table_info` (via `trackedColumns`, minus `deleted_at`), `parents` from every `dependencyGraph` edge and `cascadeFrom` from the edges with `cascadesTombstone`. A new synced table needs no change here.
- **Apply = capture suspended + one transaction + deferred foreign keys.** The store writes the field clocks itself (a remote row carries a clock per field; a trigger can only stamp `NEW.hlc`). Row `hlc` = max(stored, newest field clock): it never goes down. Derived writes (orphan guard, unique-key losers, moved memberships) are queued in `sync_outbox`; remote rows are not.
- **Outbox.** `readOutbox` groups by row, orders by the newest write, skips rows that no longer exist and returns a token (the highest `seq`); `clearOutbox` deletes `seq <= token`, so a row written after the read keeps its entry. **Engine fix:** `_push` used to return early on an empty batch without clearing, so entries for rows that were garbage collected stayed forever; it now clears first.
- **Unique-key merge.** `uq_tags_name` is a partial unique index, so two live tags of one name cannot be stored, yet the engine's resolver expects to see both. When an apply trips a constraint, the store asks the table's resolver (through an overlay that shows the incoming row next to the stored ones) what to write: the loser's tombstone (`deleted_at = 0`), the moved memberships, then the survivor, in one savepoint. The engine's own post-apply `resolve` then finds nothing to do. Recurrence rules have no database index, so the engine's resolver handles them after the apply as designed. A row that still violates a constraint is parked with the new `ParkReason.constraint` (diagnostics only; the engine never retries it) instead of failing the batch.
- **Resolvers.** `taskDomainResolvers()`: tags by exact `name` (lowest id wins, memberships re-created under `taskTagId`), recurrence rules by `task_id` (lowest row clock, then id). Tags that differ only by the repository's folded name rule (case, invisible characters) are different keys here and stay two tags. A loser rule's overrides die with it.
- **Merge-loser marker `deleted_at = 0`.** It is an ordinary non-null `deleted_at`: every repository filters `deleted_at IS NULL`, so the row is hidden; `softDelete` finds nothing live and leaves it alone; the collector purges it as soon as the engine's ack rule allows (`0` is older than any retention). Tested through repositories and the collector. Anything that shows a deletion time (a future trash screen) must treat `0` as "merged away", not as 1970.
- **Physical deletes stay in `tombstones.dart`.** The store's purge and drop call the new `TombstoneCollector.removeRow`, so the 5.3.5 scan test needed no new allowlist entry.
- **Parked rows** live in `sync_parked` (one row per table and id); the park time rides inside `state_json`. Parking a row that is already parked merges the two states and takes the newer reason.
- **`SyncService`** is the facade: `create` wires store, engine and resolvers; `sync` is single-flight; `runGc`, `forgetPeer`. Its mailbox must write as `context.deviceId.hlcDiscriminator`.
- **Known gaps, left open on purpose:** `tasks.task_number` collisions (D14, not built) and `uq_reminders_identity` collisions (the same reminder added to one task on two devices) park the incoming row with `constraint` and the devices stay different until those are resolved; there is no resolver for reminders.

## Backup restore and field clocks (decided with P2-T12)

**Question.** A restore replaces the whole database with an older copy while peers keep going. What clocks does the restored data carry, and what happens when it meets the peers' newer data?

**Options.**
1. *Restore wins*: re-stamp every restored row with fresh clocks. Simple to explain ("my restored data is now the newest"), and it is wrong for a group: it silently overwrites every edit a peer made after the backup, un-deletes rows a peer deleted, and cannot be told apart from a new edit afterwards.
2. *Restore keeps its clocks* (taken). Restored rows keep their original `hlc` and their field clocks are set to it (what `rebuildSyncCapture` already does), so they can never beat an edit made after the backup. They are queued like a first sync, so peers receive rows they lack.

**What the second option needs, and now does.**
- *Re-read the logs.* A restored copy misses everything that happened after the backup, and a peer never resends what it already published. `BackupService.restore` clears the per-peer read positions (`sync_state` keys `sync.peer.*`), so the next sync reads every peer's log from the start; `SyncService.sync` also re-reads this device's own log (`SyncEngine.reingestOwnLog`) because edits it published after the backup would otherwise never come back. Merging is idempotent, so replaying history is harmless.
- *Record what is lost.* While the marker `restore.reconcile` (`{horizon: newest restored clock, at}`) is present, a remote value that replaces a value whose clock is at or below the horizon is written to `sync_conflict` (column, lost value, both clocks). A peer's delete of a restored row shows as a lost `deleted_at` of null. `SyncService` removes the marker after the first clean sync. Older history replayed from the logs loses quietly and is not recorded; values written after the restore are above the horizon and are not recorded.
- The result: after a restore and a sync every device is back on the same data (the group's newest), and every restored value that lost to a newer one is recoverable from `sync_conflict`. A restore can bring back rows that no peer has seen (they are new to the group), never overwrite a newer edit, never resurrect a row a peer deleted afterwards.

**Cost, stated plainly.** "Restore" on a synced device is not a group-wide time machine. To undo a bad edit the user restores a value from the conflict list (an ordinary new edit); there is no screen for that yet. **Residual risk:** field clocks of restored rows are the row `hlc`, which can be newer than the true clock of an older field, so a peer's edit to that field made between the true and the inflated clock can lose to the restored value; the horizon rule only records losses of restored values, not this case. Backups do not carry per-field clocks (the format is unchanged); adding them would close it.

## P2-T13 (real-SQLite multi-device simulation)

Code: `packages/tf_data/test/sync/{sim_drift_test,restore_sync_test,sync_service_test}.dart`, support in `test/sync/support/{drift_sim_device,peer,drift_store_harness}.dart`; simulator changes in `packages/tf_sync/lib/src/sim`.

- **Same simulator, other devices.** `SimWorld` now holds `SimNode`s; `SimDevice` (in-memory) is one, `DriftSimDevice` is another. `SimConfig` gained `nodeFactory`, `deviceIds` and `schema`; `SimNode` gained `open`/`close`/`pendingLocal`; `ExtOp` carries ops only a node understands. The scripts, network faults, clocks, `ReferenceModel`, invariants I1-I8, shrinker and `SIM_SEED`/`SIM_RUNS` are the tf_sync ones, unchanged. Tests that needed `SimDevice` specifics use `SimWorld.device(i)`.
- **Every op goes through the real repository API** (`AreaRepository`, `ProjectRepository`, `TaskRepository`, `SubtaskRepository`, `TagRepository`, `TaskTagRepository`, `RecurrenceRuleRepository`, `ReminderRepository`, `TombstoneService`). A script's symbolic ids map to the real ids per world; an op whose row is unknown, dead or whose parent is dead is skipped, as in the in-memory world.
- **How the oracle is fed.** After each op the device reads back the rows it touched (from the outbox entries the op created) and records, for every field whose clock is above the clock before the op, a `WriteRecord` with the field clock and `prev` the capture triggers stored. The reference model therefore replays what the device really wrote; it never reads another device. A membership is recorded under the synthetic id `task|tag`, because the oracle names a tagging by its pair and the real id is a hash. I7 additionally asserts that an op which wrote moved the device clock strictly forward.
- **Coverage.** 200 seeds x 3 devices (4 tests of 50, about 55 s together) plus 12 seeds x 5 devices with longer scripts, over the generator's tree, tag and membership script plus recurrence rules (`rule-set`) and reminders (`reminder-add`, `reminder-clear`) interleaved by `driftScenario`. Extra checks: foreign keys clean, nothing parked, one live rule per task and exactly one for every live task that got one, no duplicate live tag name, triggers installed, capture switched back on. Named scenarios: subtree delete vs concurrent subtask edit, concurrent tag create with memberships, remove vs re-add of a membership, task numbers made offline on three devices, duplicate recurrence rules, reminders on two devices and a delete of the task, concurrent notes, a fast clock. Four tests break the data on purpose and expect I1, I4 and I6 to notice.
- **Offsets of random reminders never repeat**, so two devices cannot add the same reminder (the unresolved case, see T12). Task number prefixes of the simulated devices differ (`A1`, `B2`, `93`, ...): the prefix collision fix (D14) is a separate task, and until it lands two devices whose prefixes collide would park a task.
- **Not in the random scripts:** backup restore (its clock inflation, see "Backup restore and field clocks", would make the oracle's "newest clock wins" disagree with the restored copy in rare interleavings); it has its own scenario tests (`restore_sync_test.dart`). Finance is not synced, so `LedgerAppendOp` is skipped.
- **Schema skew** is a named test on real databases: a build at schema 3 is `blocked`, publishes no segment, then pushes after the "update" (a new `SyncService` on the same database).

## P2-T15 (garbage collection wiring, maintenance job, health)

Code: `packages/tf_data/lib/src/repository/tombstones.dart` (`AckFloor`, `TombstoneInfo`, `purge(floor:)`, `purgeApproved`, `removeRow`), `lib/src/sync/sync_maintenance.dart`; `SyncEngine.gcPlan/knownPeers/gcEpoch` in tf_sync. Tests: `packages/tf_data/test/sync/gc_integration_test.dart`.

- **One physical purge loop.** The engine decides (`GcPlan.canPurge`: 90 days, then every active peer has acknowledged the writer's clock); the store's `purgeTombstones` hands that decision to `TombstoneCollector.purgeApproved`, which owns the loop (sync-enabled tables, children first, `NOT EXISTS` child guard, foreign keys deferred, hard-delete guard lifted, field clocks and queue entries removed with the row). `TombstoneCollector.purge` gained `floor: AckFloor?`: for tables that sync, a tombstone also needs the floor's yes; without a floor it is today's retention-only behaviour (existing `tombstone_test.dart` unchanged and green). `AckFloor.fromPlan(await engine.gcPlan())` is the engine's rule as a floor. The plan's `gc_running` flag is now set through `withPhysicalDeleteAllowed`, which nests.
- **`purge` cleans the queue too.** A purged row's `sync_outbox` entries go with it (they used to stay until the next push); the push also trims entries of rows that no longer exist.
- **`SyncMaintenance`** (`run`, `runIfDue`, `health`; clock injected). With a `SyncService` it goes through `engine.runGc()` (so the stale-peer exclusion, the epoch bump and the snapshot happen); without one it is the retention-only purge. It then removes field clocks and queue entries whose row is gone, stores `maintenance.last_run_ms` and a JSON `maintenance.last_report` in `sync_state`, and returns `MaintenanceReport` with `SyncHealth`: queue length, field clocks, orphan clocks, tombstones per table, merge-away tombstones, parked rows per reason, unresolved conflicts, peers (last seen, stale, schema, epoch) and the epoch. `runIfDue` runs at most once per 24 hours. **Wiring into the app** (call at start-up and hourly) is P2-T16, not done here (needs the app scaffold).
- **When GC does nothing.** If the mailbox is unreachable `runGc` skips (`skippedReason`), so a device never purges without knowing its peers' latest acknowledgements; it retries on the next run.
- **Tested end to end on real databases:** a tombstone inside the window never goes; one outside the window that an active peer has not acknowledged stays, then goes after the acknowledgement; a stale peer is excluded, the epoch advances to 1, and the stale device that edited the purged row offline is quarantined (edit kept in `sync_parked`, not pushed, row stays purged on all three) while a row it made offline is published.
- **Not done:** GC/maintenance as an op inside the random simulation (it has named tests; adding it needs the oracles to know purged rows), log compaction of old segments, and the daily digest compare of T18.

## P2-T16 / P2-T18 (app wiring, Sync screen, proof kit)

Code: `apps/taskflow/lib/src/features/sync/`, `apps/taskflow/lib/src/di/sync_providers.dart`; proof kit `packages/tf_sync/{bin/conflict_script.dart,lib/proof.dart,lib/src/proof}`, runbook `docs/runbooks/p2-sync-proof.md`.

- **P2-T16-1 Asleep until set up.** `syncRuntimeProvider` is null without a stored pairing code; then no transport is opened, no server listens, no socket is bound and `SyncScheduler` owns no timer and no stream subscription (tested). So the daily maintenance (`SyncMaintenance.runIfDue`) also runs only on a set-up install; a never-synced install still does not purge old tombstones, as before.
- **P2-T16-2 Network transport = private hub + exchange.** The engine takes one `Mailbox`. For the local network each device keeps a private `FolderMailbox` store (`<app support>/sync-hub`), serves it with `HttpMailboxServer`, and before each sync pulls every segment and meta it lacks from each reachable device (found by beacon or typed address); after the sync it pushes its own. Cached copies of other devices' segments are not pruned when their owner compacts its log (small; a later cleanup).
- **P2-T16-3 Settings storage.** Transport, folder, pairing code, device name and typed addresses live in `device_preferences` (per install, excluded from backups, never replicated). The pairing code is therefore readable by anyone who can read the app database. A secure store (Windows Credential Manager, Android Keystore) is a later hardening step.
- **P2-T16-4 Triggers.** Start (2 s delay), resume, 3 s after the last local write (rows waiting in `sync_outbox`; a change to a non-zero count restarts the wait), every 5 minutes, and the maintenance check every hour (it runs at most daily). A run requested while another runs causes exactly one more run.
- **P2-T16-5 Daily digest check.** After the daily maintenance the app compares its own state digest with the newest digest each peer published and keeps the last 30 results in `device_preferences`. A difference is expected when a peer has not published since the last change, so the screen words it as "can be a delay"; the authoritative comparison is the manual one (`verify`).
- **P2-T16-6 Plain explanations.** Each park reason, rejected/held/incomplete count and replaced note version maps to a sentence. Row names come from the row's `title` or `name`. There is no "restore this version" button (not in the task list): the replaced text is shown selectable so it can be copied back.
- **P2-T16-7 `SyncService.create(codec:)`.** Added the optional `codec` parameter so segments are sealed (design D3); before, the facade always wrote plain segments.
- **P2-T18-1 One source for the scripted scenarios.** `proofScenarios` is data; the runbook embeds `renderProofMarkdown()` verbatim (a test fails if they differ), `conflict_script steps` prints it, and the same actions run headlessly on three simulated devices with the documented expected values. `conflict_script verify` compares the JSON the app puts on the clipboard ("Copy comparison data").
- **P2-T18-2 Not done.** The daily digest comparison is in the app, not in `SyncMaintenance` (tf_data changed only by the `codec` parameter). The soak handoff template is the table in the runbook.

## Money ledger: open questions from the P6 audit (2026-11-02)

The audit fixed seven bugs (see the tf_domain `audit_*` tests). These are design questions it could not settle. Defaults stay as built until the owner says otherwise.

- Two live reversals of the same record are not prevented. A refund can be recorded twice and both count. Needs a guard in the repository layer (P6-T04).
- Voiding an original that still has a live reversal leaves the reversal counting. Default: the repository should refuse to void a record that has a live reversal.
- A reversed transfer returns the principal and not the fee (a bank keeps the fee).
- Refunds count against the month they are dated in, so a month can show negative spend, which a budget shows as "no spend yet".
- Typed amounts: `12.500` in a two-decimal currency is accepted (extra zeros), nonzero extra digits are rejected. `1,5` style grouping is rejected.
- Debt creation does not move an account. Only repayments do.
- A level-payment loan over a long term at a high rate can end with a final payment far from the level one. The schedule still ends at exactly zero.
- Web (53-bit int) behaviour of ledger folds was reasoned about, not run. Windows and Android are the targets, so this is low risk.
## P4 data layer (schema v6, 2026-11-02)

Progress and file list: `docs/handoff/P4-progress.md`. Deviations from `docs/superpowers/plans/2026-11-01-P4-P6-habits-notes-money.md`:

- **P4-D1 Two soft references, no foreign key.** The plan gives `habits.stack_after_habit_id` and `tasks.milestone_id` a `REFERENCES ... ON DELETE RESTRICT` (and `milestones -> tasks` a restrict edge). Verified against the store: it applies a batch with foreign keys deferred, so a row naming a parent that has not arrived yet (made on a third device, delivered later) fails the WHOLE batch at commit (`FOREIGN KEY constraint failed`); only cascading edges are held back as `missingParent`. A restrict key would also stop the garbage collector from purging a tombstone that a concurrent link still names. Both columns are plain nullable ids, readers treat a link to a deleted or missing row as no link, `MilestoneRepository.delete` still unlinks the tasks in the same transaction, and a habit delete writes nothing to the habits stacked after it. Tested in `drift_store_p4_test` (batch not failed, purge not blocked).
- **P4-D2 `gratitude_entries.body`, not `text`.** A column named `text` makes the generated schema helper declare a member that collides with `Table.text()` (same trap as P2-T10-2's `table_name`).
- **P4-D3 No `app_settings`.** The wellness goals (water, steps, sleep hours) have no home yet; the plan added a settings key/value table "if none exists" (D-20). Not built: it is not in the list of tables for this lane.
- **P4-D4 Class 6 loser storage.** Plan D-14 had ritual conflict losers appended to a `*_conflict_json` field. P2 delivered `sync_conflict` for every Class 6 column, so rituals, reviews, gratitude, mood notes and descriptions use that and no conflict column exists.
- **P4-D5 Completions: only the key is immutable.** The plan says "Class 2, deterministic id". Making `recorded_at` immutable would quarantine the ordinary case of two devices completing one day offline (same id, different `recorded_at`), so `immutableColumns` is `habit_id, date`; `recorded_at` is display only and merges. A skip's `reason` is editable.
- **P4-D6 Restoring a parent is local only.** `restore` undoes a delete on this device (parent and the children that delete tombstoned, one transaction, guarded by the delete's hlc). Across devices a revived child that arrives before its revived parent is applied already tombstoned (design D13: restore-subtree is not a P2 feature), so the random simulation does not generate habit or goal restores; the delete and a late completion on another device ARE simulated and converge.
- **P4-D7 Independent creation merges per field.** Two devices that first create the same natural-key row offline (water on one, steps on the other, same day) each stamp every column of their insert, so the later creator wins both fields and the other's value is lost; once the row exists, edits merge per field. Pinned by a named scenario. A log that is a full record (mood, sleep, routine value) is unaffected.
- **P4-D8 Stacking cycles are possible after a merge.** The repository refuses a cycle locally; two devices each adding one half can close it. Readers do not loop on it (`findStackCycle`), pinned by a named scenario.
- **P4-D9 Domain pieces live beside the repositories.** `sleepDurationMinutes`, `quarterOf`/`nextQuarter`, `GoalProgress`, `MilestoneState`/`MilestoneView`, `RoutineDay` are small pure functions in `tf_data` for now; the plan's `tf_domain` homes (`SleepDuration`, `Quarter`, `WeeklyReviewSummary`, `BurnoutIndicator`) are not built. Same-time sleep (bedtime = wake) is 24 hours, following the plan's "wake <= bedtime means crossing midnight".
- **P4-D10 v3 -> v4 frozen.** `_migrateV3ToV4` now backfills only the nine tables that synced in v4 (`rebuildSyncCapture(only:)`); the habit tables are backfilled by v6, so a direct v3 -> v6 upgrade and a stepwise one end in the same state.

## P5 data layer (schema v7, 2026-11-02)

Progress and file list: `docs/handoff/P5-progress.md`. Editor decision: `docs/handoff/P5-T01-editor-decision.md`. Deviations from `docs/superpowers/plans/2026-11-01-P4-P6-habits-notes-money.md`:

- **P5-D1 Soft references, no foreign key, for the three cross-device links.** `note_folders.parent_id`, `notes.folder_id` and `reading_items.converted_task_id` are plain nullable ids (the plan gave them `REFERENCES ... ON DELETE RESTRICT`, a self edge for folders). Same reason as P4-D1: a sync batch applies with foreign keys deferred and only cascading edges are held back, so a restrict key to a row from a third device that has not arrived fails the whole batch, and it would stop the garbage collector purging a tombstone a concurrent write still names. Deleting a folder is therefore not a database rule but `NoteFolderRepository.delete` (moves notes to the root and subfolders up, then tombstones the folder, one transaction, with a guarded undo). Readers treat a missing or deleted folder as the root, and a folder cycle two devices build is cut by `FolderTree` (smallest id becomes the root) identically everywhere. `schema_test` asserts the three columns have no foreign key and no edge.
- **P5-D2 `notes.body` is Class 6 text inside a Class 1 row, loser in `sync_conflict`.** The plan's `note_versions(reason: conflict_loser)` written by an engine hook is not built (same as P4-D4: P2 delivered `sync_conflict` for every long-text column). The bridge is `NoteVersionRepository.conflictsOf` / `keepConflictAsVersion`: the person (or a screen) turns the loser into a `conflict_loser` version, which is then an ordinary restorable version. Nothing is lost either way. No change to `tf_sync`.
- **P5-D3 `note_versions` are Class 2 with every content column immutable.** Ids are random v7, so two devices never write the same version with different content; a remote rewrite of one is quarantined as an anomaly. A person deleting a version is a tombstone. Retention (`VersionPolicy.planRetention`) tombstones, run by `applyRetention`, never on the save path.
- **P5-D4 The search index is FTS5 with the trigram tokenizer, derived, local-only.** Plan T02 said "FTS5, fall back to LIKE if absent". Trigram serves substring (so prefix) search and, unlike word tokenizers, Chinese and Japanese. Terms of one or two characters cannot use it and are answered by `LIKE` over the same table; with no FTS5 in the SQLite build the migration continues without the table and search scans bodies (`forceScan` is the test seam). It is created by raw SQL (Drift cannot declare a virtual table), registered `localOnly`, excluded from backup and sync, and its five SQLite shadow tables (`notes_fts_*`) are filtered out of the test helpers that list tables. `sqlite3` 3.45 with FTS5 and trigram is what the tests ran on; the Android and Windows builds use `sqlite3_flutter_libs`, which compile FTS5 in, but that is not verified on a device (owner checklist).
- **P5-D5 Index freshness is a clock, kept by one class.** Each index row stores the note's `hlc`; a note is current iff the clocks match. `NoteIndexer` rewrites rows on every repository write (`indexNote`), only moves the clock when a write provably did not touch title or body (`refreshClocks`: pin, move, folder delete and its undo), rebuilds on every sync apply (`DriftReplicaStore.applyBatch` calls `reindexIds` with every note the batch changed, in the same transaction), rebuilds after a restore (`BackupService.restore`), and `repairStale` (run by `SyncMaintenance`, reported as `indexesRepaired`) fixes whatever differs. Search also joins the live `notes` row, so a stale entry can never return a deleted note. The random simulation found the pin/move case (index clock behind) on its 23rd seed; that is why `refreshClocks` exists.
- **P5-D6 Tags merge with all three kinds of membership.** The duplicate-tag resolver moved only `task_tags` memberships; two devices that each made "ideas" would have lost every note and reading item tagged with the loser. `taskDomainResolvers()` now wraps one `KeyedWinnerResolver` per membership table (`_TagMergeResolver`), emitting the loser's tombstone once. Tested at store level and in a named simulation scenario. No change to `tf_sync`.
- **P5-D7 Built-in templates are rows with derived ids, not constants-only.** The plan (T10) kept them out of the database. The owner's brief asked for deterministic ids, so `TemplateRepository.ensureBuiltIns` writes them (id from `builtinTemplateId(key)`, items from `builtinTemplateItemId(key, n)`), every device writes the same rows, and the merge is the identity. The repository refuses to edit or delete a built-in (`BuiltinTemplateImmutable`; duplicate makes a custom copy), and a built-in deleted on another device is not seeded again. The keys and item order are frozen (they are the ids). The old app's eight task templates are ported (`defaults.ts`); two project templates (milestones plus tasks) and three note templates (Delta bodies) are new. Template `kind` is `task`, `project` or `note`; the plan's S-34 (project) and the brief's note templates are both covered.
- **P5-D8 Reading item rules.** A rating belongs to `read` and is cleared when the item leaves it; `status_changed_at` is the finish date; a broken URL is stored as typed and judged by `UrlCheck` (`none`, `valid`, `missingScheme`, `unsupportedScheme`, `invalid`). `convertToTask` is one transaction and idempotent (a live converted task is returned, nothing written; a deleted one allows a new conversion). Two devices converting one item still make two tasks; the item keeps the later link (no resolver, same class of gap as reminders).
- **P5-D9 Task links follow the task.** `note_task_links` has a cascading edge from `tasks`, so deleting a task tombstones the links and undoing the delete revives them. Links written in the text (`taskflow://...`) are not rows; they are the derived `note_link_index`, and the "linked tasks" count is explicit links plus text links to live tasks, de-duplicated.
- **P5-D10 Where the plan was not followed.** No `note_link_index` CASCADE (a cascade from `notes` would break the "no cascade from a synchronisable table" rule; the indexer removes rows instead). `SearchKind.note` is not added to `tf_domain` (an exhaustive switch in the app would break); the palette source belongs to the app lane. Importer, Markdown conversion and every screen are out of scope. The editor widget is not added (P5-T01 is a decision record).

## P2 sync audit (adversarial pass, 2026-11-08)

Tests: `packages/tf_sync/test/audit_*_test.dart`, `packages/tf_data/test/sync/audit_p2b_*_test.dart`, `apps/taskflow/test/audit_p2/`. No wire or on-disk format changed; the new `sync.snapshotOwed` key is a local `sync_state` row that older builds ignore.

Fixed:

- **A1 GC snapshot lost on a failed publish.** `runGc` saved the new epoch, then published the snapshot and meta in one try block. If that failed (folder busy, network gone), nothing ever republished the snapshot, so every device behind the epoch stayed quarantined with no snapshot to resync from. The epoch bump now sets `sync.snapshotOwed`; the next push publishes a snapshot and clears it.
- **A2 Restore marker cleared too early.** `SyncService` dropped `restore.reconcile` when `engine.sync()` was clean, ignoring errors from `reingestOwnLog()`. A half-synced own log therefore lost the edits made between the backup and the restore for good. The marker now stays until both passes are clean.
- **A3 Forgotten device blocked GC.** `runGc` ran the handshake over every meta, forgotten devices included, so an abandoned phone on a newer schema or a higher epoch returned `blocked` or `behind the gc epoch` for ever. `sync()` already left forgotten devices out; `runGc` now does too.
- **A4 LAN hub meta frozen by a wrong clock.** The hub copied a neighbour's meta of a third device only if its `publishedWallMs` was larger. A device that once published with its clock ahead was frozen at that meta (later epoch, schema and acknowledgements never arrived; GC never saw it as stale). Order is now log head, then epoch, then wall time.
- **A5 HTTP server held stalled bodies.** The body is read before the signature can be checked and nothing timed it, so one half-sent request pinned a socket and its buffer. `readTimeout` (default 30 s per chunk) now drops it.
- **A6 Whole-log rehash on every request.** The LAN server and the hub exchange build a new `FolderMailbox` per request; its per-instance verified cache never hit, so every listing read and hashed every segment (logs are never compacted). The cache is now shared across instances (same key: path, size, mtime).
- **A7 Sync request lost during maintenance.** A debounced run asked for while the hourly maintenance held the scheduler set a flag nobody read until the next five minute tick; the flag is now honoured when maintenance ends.

Found, not changed (owner decision or too wide for a safe patch):

- **N1 The pairing code is one shared symmetric key.** Any paired device can sign as any device id (write another device's log, meta, or `DELETE` its segments). Fixing it needs per-device keys or signatures, a protocol change. Stated threat model: devices of one person.
- **N2 Pairing code stored in plain text** in `device_preferences` (already P2-T16-3). Secure store is the fix.
- **N3 Discovery beacons carry no timestamp.** A captured beacon can be replayed from another host to make peers dial it. It gets only sealed, signed requests, so this is a nuisance, not a leak. Adding a timestamp changes the beacon format.
- **N4 Segments that fail to open (cipher, corrupt, malformed) advance the cursor for good.** With the folder transport a third party who can write to the folder can plant a junk file at a future `seq` and make this device skip that sequence number; a real segment published later under it is ignored. Needs the segment name to commit to the writer (format change) or a retry rule.
- **N5 Rows parked as `constraint` are never retried.** The ack has already moved past them.
- **N6 With no known peers, tombstones older than 90 days are purged** (design 3.4). A device paired later that still holds the live row brings it back.
- **N7 HTTP client has a flat 10 s timeout** for any call, so a very large snapshot over a slow link can never finish. The daily size of a task database makes this unlikely today.

## P6 data layer (schema v8, 2026-11-08)

Scope: `packages/tf_data` only (schema, repositories, file store, simulation). No importer mappers, no oracle, no reconciliation against the old app, no UI. Plan tasks P6-T03 to T06 plus the data part of T20. Tests: `finance_ledger_test`, `finance_goals_debts_budgets_test`, `finance_sources_test`, `files_receipts_test`, `backup_p6_test`, the v8 groups of `migration_test`, `schema_test`, `trigger_test`, and the finance part of `sync/sim_drift_test`.

- **P6-D1 One migration, 7 to 8, atomic.** `accounts`, `finance_categories`, `transactions` and `transfers` (they existed since v1 and did not sync) are rebuilt to their final shape (rename aside, create, copy every shared column, drop), seven tables are created, sync is enabled for the four (a field clock per tracked column and one outbox entry per existing row, written directly so nothing is stamped). A row that breaks a new CHECK aborts the step and rolls everything back. Rollback is tested on an in-process and a `NativeDatabase.createInBackground` connection (busy timeout in the two-connection tests).
- **P6-D2 Money links are soft references.** `account_id`, `category_id`, the correction chain, `goal_id`, `debt_id`, `files` links: plain ids with no foreign key (P4-D1: a sync batch applies with foreign keys deferred, so a restrict key to a row from a third device fails the whole batch). The restrict-by-policy edges are declared in the registry and drive the delete refusals and the purge guard. Real keys only on the two cascading edges (`budgets.category_id`, `transaction_receipts.transaction_id`). `files.sha256` in a column named `sha256` is fine; no column is called `text` or `table_name`.
- **P6-D3 Immutability in three layers.** (1) The repositories write a ledger row only through the domain `LedgerEntry`/`Transfer`/`SavingsContribution`/`DebtRepayment` rules and never name an immutable column in an update (a source scan test enforces it). (2) Guard triggers abort an UPDATE of an immutable column or of `deleted_at` on the four ledger tables; they are inert while sync applies or a backup restores (`sync_apply_state.applying`), which is also how a test corrupts a row on purpose. (3) The registry lists the immutable columns so a remote rewrite is quarantined. Ledger rows are never tombstoned: correct, reverse or void. Soft delete exists only for accounts (no records), categories, goals (no contributions), debts (no repayments), budgets, files and receipt links.
- **P6-D4 Ids.** Random v7 for the four ledger tables (two devices recording "coffee, 150" are two events). Deterministic: `budgetId(category, month)`, `storedFileId(sha256)`, `transactionReceiptId(transaction, file)`, `builtinFinanceCategoryId(name, kind)`. Partial unique indexes: one live budget per category and month, one live link per transaction and file, one live file per hash. `supersedes_id` and `reverses_id` are deliberately NOT unique (a concurrent fork must be storable).
- **P6-D5 One row is both the savings fact and the account effect** (the fix for the old `contributeToGoal` bug); a debt repayment is the only debt row that moves an account. `saved`, `remaining`, `paid`, `spent` and balances are never columns; a test asserts none is a tracked (synced) column.
- **P6-D6 Money rules at repository level.** A second live reversal, a reversal of a reversal, voiding or correcting a record that has a live reversal, correcting or reversing a voided or already corrected record, a repayment without its debt, and an overpayment without the explicit allowance are refused before anything is written (`LedgerRuleViolation`, typed by `LedgerRule`). Overdraw is returned as warning data, never thrown (D-15). The currency of a record must equal that of its account, goal or debt.
- **P6-D7 Files.** The bytes live behind a `FileStore` (`DirectoryFileStore` rooted at a directory the app passes in, `MemoryFileStore` for tests and the simulation). Content addressed (`<aa>/<sha256>`), written to a temp file, hashed while streaming, moved into place, deduplicated, 10 MB cap enforced while streaming (`FileTooLargeException`, nothing left behind). Rows hold the hash, size, type, optional pixel size and the storage key, never a path (a test scans every column). File first, row after; attach writes the file row and the link in one transaction and checks the transaction is current first. Garbage collection: an unlinked file row is tombstoned after the retention (30 days from its last touch or the last attach or detach of any link), a blob goes after a second retention once no live row has its hash, or when it never had a row (crash between bytes and row) and is older than the retention.
- **P6-D8 Backup policy for file bytes (owner can overturn).** The data backup carries every finance row and the file INDEX, and never the bytes (a receipt photo is up to 10 MB; a JSON backup with them would be unusable). Sync does not carry bytes either in this phase (R-6). After a restore or on another device a receipt reads `missing` and is repaired by adding the original bytes again (`FileRepository.repair` accepts only bytes with the recorded hash). The receipt vault's "export all receipts" (S-67, a zip) is the way to keep the bytes; wiring it is a UI task. A files archive inside the backup file is the alternative if the owner wants one-file restores.
- **P6-D9 Deviations from the plan.** Thumbnails are not built (the `image` package is not a dependency; plan D-3 keeps them local and regenerable, an app concern). The plan's `pendingFile` status is `missing` (a row whose bytes have not arrived and one whose bytes were lost cannot be told apart, and repair is the same). Account delete with reassignment is not built in the data layer beyond the plan's default (an account with ledger rows can only be archived). `files` is Class 2 append-only with immutable `sha256`, `size_bytes`, `mime_type`, `storage_key`.
- **P6-D10 Concurrent outcomes, pinned by named simulation scenarios** (balances equal on every device after sync, equal to the hand-computed value): two corrections of one record keep both rows and exactly one counts (the one the original names, later clock wins; the other is reported as a fork loser, never counted); a void on one device and a correction on another: the original is voided and replaced and the replacement counts; two budget limits for one month are one row, later write wins; the same receipt bytes from two devices are one file and one link per transaction; contributions and repayments from two devices are a union.
- **Owner decisions needed.** (a) Two devices that each reverse the same record offline both write a live reversal and both count (a refund counted twice). The repository refuses the second on one device; across devices it cannot know. Today they converge identically and the audit view shows both; a deterministic rule (only the reversal with the smallest id counts) would remove the double count but changes what a fact means. (b) Void against concurrent correction: today the correction wins. (c) Whether file bytes belong in the backup file (P6-D8). (d) A repayment or contribution recorded on one device while another device voids the account's records is not special-cased.

## P6 data layer audit (2026-11-08)

Tests: `audit_p6_guard_test`, `audit_p6_ledger_test`, `audit_p6_files_test`, `audit_p6_property_test` (read model against an independent SQL fold over seeded random histories), `audit_p6_budget_test` (also run under `TZ=Asia/Karachi` and `TZ=America/Los_Angeles`), `audit_p6_perf_test` (20 000 rows, `EXPLAIN QUERY PLAN`).

- **Fixed: `INSERT OR REPLACE` rewrote a ledger fact.** SQLite does not fire DELETE triggers for the implicit delete of a REPLACE (only with `recursive_triggers`), so the update guard and the delete guard were both skipped: the amount, the date or the void of a stored row could be replaced. A third guard per ledger table, `tf_ledger_<t>_ni` (BEFORE INSERT when the id exists), now aborts it. The primary key is also guarded by `tf_ledger_<t>_im`: renaming a row orphaned every reversal and correction that names it. Twelve guard triggers, not eight.
- **Fixed: a receipt could lose its bytes to a garbage collection that ran between "bytes stored" and "row written".** A file whose row was tombstoned long ago and whose blob had not yet been collected could be attached again; the collection pass deleted the blob after `stage` and before `register` revived the row, so the attach reported success for a receipt with `missing` bytes. Now the collector decides and deletes inside a database transaction (the attach registers inside one too), a put of bytes already held refreshes the blob's time, and `add`/`attach` put the bytes back if the blob is gone after the row is live (`FileRepository.ensureStored`).
- **Fixed: amounts beyond 2^53-1.** `Money` does not check its arithmetic, `Money.parse` caps typed input at `maxMinorUnits` but the repositories accepted any `int`: two amounts near 2^62 wrapped a balance negative (and on the web every integer above 2^53 is rounded). `requireSafeAmount` now guards every amount, fee, opening balance, goal target, debt original and budget limit; a negative fee in a transfer correction is a typed refusal instead of a raw CHECK failure.
- **Fixed: a ledger row tombstoned by another device vanished from the totals silently.** The sync merge treats `deleted_at` like any field (it is not immutable), and the ledger guards are inert while sync applies. The read model now reports such a row as a `LedgerAnomaly` (it still does not count). Open: refuse the tombstone at merge time (see below).
- **Owner decisions added.** (e) A reversal and a correction (or a void) of the same original made on two devices converge with the reversal still counting against an original that no longer does (a phantom refund). Same family as (a) and (b); a read-model rule "a reversal counts only while its original counts, and only the smallest-id live reversal counts" would remove both double counts. (f) `accounts.opening_balance_minor` and `currency` (and `debts.direction`, `original_minor`) are ordinary last-writer-wins fields: the "locked once there are records" rule is a local repository rule, so an edit made on a device that has no records yet changes every balance on the others. (g) New records are accepted against an archived account or goal and a settled debt (archived is a visibility flag). (h) A withdrawal larger than a goal holds is accepted (flagged `isOverWithdrawn`) and credits the account in full, unlike an overpayment of a debt, which is refused. (i) Sync does not refuse a tombstone of a ledger row from a peer; the local guard is the only guard, and the tombstone purge would remove it for good after the retention.
## P5 screens (apps/taskflow, 2026-11-08)

Progress: `docs/handoff/P5-progress.md`, section App lane. Deviations from `docs/superpowers/plans/2026-11-01-P4-P6-habits-notes-money.md` and from `docs/handoff/P5-T01-editor-decision.md`:

- **P5-A1 `flutter_quill` is pinned at 11.5.1, not 11.5.0.** 11.5.0 resolves with the app but does not compile on Flutter 3.47.9 (the box's version and the one the owner's tests pass on): `QuillRawEditorState` misses `TextInputClient.onFocusReceived`, a member newer Flutter added. `flutter analyze` does not show it (errors inside a dependency are not reported); `flutter test` does. 11.5.1 (2026-05-20) implements it, compiles, and its round trip, typing and toolbar commands are tested. 11.6.0 was not needed. 11.5.1 declares `flutter: >=3.44.0`, so the app's own `flutter` constraint is raised from `>=3.35.0` to `>=3.44.0`. The app's `sdk:` constraint is deliberately **not** raised to ^3.12: the Dart language version selects the formatter style, and ^3.12 would reformat 250+ files and fail the repository's format check.
- **P5-A2 The decision note's fallback was not needed.** `flutter pub get` resolves cleanly with `flutter_quill` and with `url_launcher` 6.3.3 (pinned exactly, as the pubspec requires). The plain-text fallback editor exists only as a test double (`PlainTestEditorController` in the tests), which is also what keeps most editor tests independent of the package.
- **P5-A3 Save logic lives in the widget, over `NoteSaveMachine`.** The machine (from the domain lane) is pure; the debounce timer, the lifecycle and focus triggers and the dispose-time flush are in `note_editor_view.dart`. Title and body are saved together as one payload so "unsaved" means either. The id a save writes to is bound when the machine is made, because `State.widget` cannot be read after dispose and the last save runs then.
- **P5-A4 The editor reads the note once.** Later stored changes are followed only when nothing is unsaved, no save is running and neither field has focus. Otherwise typed text wins and the repository's Class 6 handling keeps the other text as a conflict loser, which the history panel lists ("From another device, not kept yet") and can keep as a version.
- **P5-A5 The toolbar is ours.** `QuillSimpleToolbar` brings its own English-only strings; the product is five languages (DEC 2.1), so the toolbar is tf_ui buttons with `context.l10n` names. The package's localisation delegate is still added around the editor for its context menu.
- **P5-A6 The note title is one line.** Enter moves to the text. A long title scrolls in its field; the list and the history show it in full.
- **P5-A7 `SearchKind.note` is added to `tf_domain`.** P5-D10 left it out so an exhaustive switch would not break; the three switches in the app are updated and tested. Palette commands are a separate builder (`phase5PaletteCommands`), so the existing palette tests that count the phase 1 list are untouched.
- **P5-A8 The text diff is in the app.** `versions/text_diff.dart` (line diff by common prefix and suffix, then LCS; a middle larger than 4,000,000 cells is reported as one removed and one added block) is app code, not `tf_domain/notes/text_diff.dart` as the plan said, because this lane stays in `apps/taskflow`. It is pure and tested.
- **P5-A9 Not built, listed so nobody assumes them.** Markdown export of a note (export work is out of scope); buttons for "template from tasks" and "template from a project" (the repository methods exist); the `[[` typing shortcut for the link picker (the picker opens from the toolbar); embedded images (D-1b: link cards only in P5).
- **P5-A10 Built-in templates are written when the screen opens.** `ensureBuiltIns` is idempotent and runs through a provider the first time Templates is shown, not at start-up, so a device that never opens Templates never writes them. If it fails the custom templates still show and the built-in part offers a retry.
- **P5-A11 T06 and T07 share a commit.** The editor opens the history panel and the history panel reads the editor's providers, so they were committed together; every other task has its own commit.

## P6 screens, part 1 deviations (apps/taskflow, recorded 2026-11-08)

Accounts, the transaction form with its keypad, transactions and transfers (P6-T08 to T12) were built before this record was kept. Where they differ from `docs/superpowers/plans/2026-11-01-P4-P6-habits-notes-money.md`:

- **P6-S0a Tags are dropped from the transaction form and list.** The data layer has no transaction-tag storage (no `transaction_tags` table in schema v8), so there is nothing to write them to. Category and description are the annotations. A later schema step can add them.
- **P6-S0b The transaction form is a side panel, not a modal.** It opens with `showTfPanel` (full route on a phone, a resizable panel on desktop), like every other form in the app, so the list stays visible and the keypad has room. The plan's "dialog" wording in T09 and T10 is satisfied by the same panel.
- **P6-S0c Reconcile writes an adjustment transaction.** The difference between the ledger and the stated balance is reported, never absorbed; if the person agrees it becomes an ordinary dated transaction with their reason (visible, correctable, voidable). The account's opening balance is never rewritten, which also means decision D-12's "edit the opening balance with a reason" is not the path for fixing a mismatch.
- **P6-S0d An account with records is not deleted and its records are not reassigned.** D-16 allowed deletion by reassignment (a batch of corrections). The screens offer archive instead; an account with no records can be deleted (with Undo). Reassignment would be a bulk correction of many facts and is not built.
- **P6-S0e Undo is guarded and is itself a ledger write.** Every write offers an Undo that runs only while the affected row still has the clock reading (hlc) the action left; otherwise it declines with the "it changed" message and writes nothing. The Undo of a correction is another correction, of a void is an un-void, of a reversal is a void of the reversal, of a delete is a restore pinned to the delete's reading. History only grows; nothing is erased.

## P6 screens, part 2 (apps/taskflow, 2026-11-08)

Progress and file list: `docs/handoff/P6-progress.md`. Scope: the dashboard (S-58, P6-T13), budgets (S-63, T14), savings goals (S-64, T15), debts and debt detail (S-65, S-66, T16) and the receipt vault (S-67, T17). No importer, oracle or reconciliation work. The defaults of "Money ledger: open questions from the P6 audit" and "P6 data layer audit" stand; this section says where a screen surfaces one.

- **P6-S1 Routes and sections.** `/finance/budgets`, `/finance/goals`, `/finance/debts`, `/finance/debts/:id`, `/finance/receipts` (paths of the screen inventory), each a typed route and a section of the finance chrome (the tab strip scrolls when it overflows; a phone drills in from the overview, which lists the sections). The overview at `/finance` is now the dashboard.
- **P6-S2 One currency per planning screen.** No conversion (D-17). Net worth lists every currency a person has accounts in. Everything else (month figures, budgets, debt totals) shows one currency, chosen with a control that appears only when there is more than one; `financeCurrencyProvider` is the selected one when the person has an account in it, else the first they have.
- **P6-S3 Dashboard.** Cards: net worth with accounts, month summary (income, spending, net, change against the month before, savings rate), spending by category (donut), budget health, goals, debts, recent transactions. Each card reads and fails on its own; a ledger that fails reads "unavailable" on every card and no figure is drawn. The donut and the income and spending bars are drawn locally (`common/finance_charts.dart`; tf_ui has none), carry one spoken summary each, and sit next to the same numbers as text. The donut names five categories and groups the rest as "Other". Not built from S-58: "export finance data" (export work is out of scope) and the alert detail overlay (a dismissed alert is hidden for the visit only, nothing is stored; a tap goes to Budgets).
- **P6-S4 Budgets.** The limit editor is a panel (O-20), not an editable table cell: desktop and phone share it. A month with no limit of its own inherits the latest earlier one and says "carried over from <month>" (D-13); editing an inherited limit writes a limit for the shown month only; an inherited limit cannot be removed from a later month (there is no stored "no limit"), so the menu offers "Go to <month>" and says so. Copy last month's limits copies the limits that month has of its own (the repository's rule), lists them in the confirmation, and leaves categories that already have one; a month that only inherits has nothing to copy and the dialog says that. Suggestions in the empty state are the average spending of the last three months, counting only months that had spending (one month of history is not divided by three), rounded half away from zero. Every limit write offers a guarded Undo.
- **P6-S5 Savings goals.** A contribution or withdrawal is one record; the form previews both sides ("Cash: -5,000, balance after ...", "Laptop: +5,000, saved after ...") and the confirmation after saving says the same, built from the record that was written. An account is optional (money kept elsewhere: only the goal changes). Defaults surfaced in plain words: spending an account below zero is warned about and allowed (D-15); taking out more than a goal holds is allowed, flagged and said (audit decision (h)); an archived goal still takes records and says so (decision (g)). Withdraw is disabled while nothing is saved. Reaching the target does not mark a goal achieved; the person does (a card offers it), and a marked goal leaves the Open list for Achieved. A goal with any record cannot be deleted (archive it). The recurring-contribution reminder of S-64 is not built (reminders for money are a later feature).
- **P6-S6 Debts.** A payment larger than what is left is blocked with a message and an explicit checkbox, "Record it anyway as an overpayment", which stores it with the repository's overpayment note; remaining is derived and never negative. A payment with an account moves it the way the debt goes (lent: in, borrowed: out), previewed before and named after saving. Direction and currency are fixed once a debt exists (the data layer has no way to change them); the original amount cannot be edited below what was paid. A debt with payments cannot be deleted (settle it); settling while money is left asks first, because the rest stops counting as owed. The "reminder note" of S-65 is text copied to the clipboard: nothing is sent. Not built: "export the history" of S-66 (export work is out of scope).
- **P6-S7 Receipt vault.** Files come in from the file picker only (the same gateway as backups; no camera dependency); the picked file is checked for type (JPEG, PNG, WebP, HEIC, PDF) and for the 10 MB cap before anything is stored, and refused with plain messages. The transaction is chosen in a panel after the file. A receipt whose bytes are missing or damaged (read from the file store, hash-checked) shows a broken-receipt tile with Repair and Remove; repair accepts only bytes with the recorded hash. Remove detaches the receipt from its transaction (Undo attaches it again); the file stays until the garbage collector decides (P6-D7). Pictures are decoded from the stored original with a 480 px cache width (no thumbnail cache; the `image` package is not a dependency); HEIC and PDF show a stand-in and can be saved. The viewer zooms with pinch or scroll, steps with arrow keys or buttons, saves a copy, and closes with Escape. Export writes one zip of every receipt file, named `<date> <description>.<ext>` (path characters removed, repeats numbered), through the file gateway's save dialog. The zip is written by a small stored-entries writer in the app (`receipt_zip.dart`, no dependency, verified against Python's `zipfile`) and built in memory; the export refuses above 256 MiB of files. A receipt whose file is missing or damaged is left out and counted in the message. The S-90 export flow does not exist yet, so this is the vault's own export.
- **P6-S8 Shared test and layout rules.** Every new screen has widget tests at 360 px and 2x text for both platform kinds, loading, empty and error states, and keyboard checks (Enter in the last field saves, Escape leaves). `finance_foundation_test` ignores month names (label, not a figure) when it checks that nothing reads as a number while the ledger is loading or failed. The no-float scan covers every new file that handles amounts (`planning_providers`, the dashboard, savings, debts and budgets models, `receipts_model`, `receipt_zip`).
- **P6-S9 ARB.** New prefixes: `fcom` (shared month bar), `fbud`, `fsav`, `fdebt`, `frcpt`, `fdash`, appended in that order, each contiguous.

## P7 settings, help and health (apps/taskflow, 2026-11-08)

Scope per the owner's change: no old-app import, export or reconciliation work (P7-T44 skipped). Built: Settings hub and Appearance (T35), Help and Keyboard shortcuts (T42), Database health, About and the start-up system states (T43). Notification settings and Energy zones (T37) already existed; the hub links to them and the hub tests prove it.

- **P7-S1 Appearance is stored per device.** Theme, density, text size and accent are four keys in `device_preferences` (`appearance.*`), read through the existing `PreferenceStore`, never synced and not in backups. The plan's synced `settings` Class 4 would have changed the schema, which another agent is changing; a phone and a PC wanting different text sizes is also the better default. `themeModeProvider` is now a view of the same controller, so the command palette's "Switch theme" and the Appearance screen set one value.
- **P7-S2 Accent is adjusted, not refused.** The curated set (copper, navy, blue, green, purple, slate; red and amber left out because they are the danger and warning colours) and a typed hex are both run through the TOKENS floors: fill 3:1 on the surface, text 4.5:1 on the page and the surface, by moving the colour along its lightness. The screen says "Adjusted to #xxxxxx" when it moved. Copper is the token set itself, untouched. Only the copper family changes; semantic colours, text and borders never do.
- **P7-S3 Density and text size.** Density is the default for desktop controls (a `TfDensityScope` at the app root) and for a task list that has no density of its own; a list the person set keeps it. Text size is a multiplier (90 to 150 percent) on top of the system text scale. Android touch targets never shrink (TOKENS 13).
- **P7-S4 Not built from the plan's T35.** Two-pane settings (the hub is a drill-down on both platforms), font family, high contrast, reduce-motion override, focus-ring visibility, keyboard hints, language selector, celebrations, task defaults, categories and custom fields (T36 and T06 are other tasks). Settings search covers the rows that exist.
- **P7-S5 One shortcut registry (T42).** The plan said the reference must come from "the single shortcut registry the app already uses"; there was none (the keys were compared by hand in a dozen files). `core/shortcuts/shortcut_registry.dart` (`AppShortcutRegistry`) now holds every shortcut as a named entry with its context, chords and the files that act on it, and every handler asks it (`matches`, `usesKey`, `activators`) instead of comparing keys. The reference (S-94) and Help are built from `AppShortcutRegistry.all`. Two tests hold the line: every registered shortcut is shown in the reference with a description, and every `lib` file that reads keys must be named by an entry (the exceptions are listed in the test with a reason: the sidebar's Tab hop is focus traversal, not a command). Modifier rules inside a handler (a held Shift extending a selection) stay in the handler; the registry says which keys. Small behaviour changes from sharing the matcher: Ctrl+Shift+A no longer selects all rows, and Ctrl+Enter in the note and transaction forms also accepts Cmd.
- **P7-S6 Keyboard reference (S-94).** Opened by Ctrl/Cmd+/ (new) and from Settings and Help. A dialog on a computer, a sheet on a phone (reachable from Help only, with a note that a keyboard is needed). One at a time, searchable by action or key, grouped by context; a context with no shortcuts (Timer) is not shown, so one added to the registry appears by itself. Customising a binding is the documented expansion point (swap the entry's chords): not built.
- **P7-S7 Help (S-93).** About twenty topics in the ARB (so P9 can translate them), grouped, with a link to the screen each one is about. Search ranks title hits over body hits and needs every word to match somewhere. Two panes from 720 px wide, list then topic as its own route (`/settings/help?topic=id`) below that. Topics only describe screens that exist. Not built: the replayable guided tour (S-93, C-53), which depends on the onboarding work (T41).
- **P7-S8 Database health (T43, S-95).** Read helpers live in `tf_data` (`DatabaseHealth`: row counts split live from deleted, the integrity check, `VACUUM`), with no schema change. The screen shows counts by group (Tasks, Projects and areas, Focus and planning, Habits, Wellness, Notes, Money, Settings and sync records, Other), never table names; a table the mapping does not know lands in "Other" instead of failing, so a schema change by someone else cannot break the page (`table_groups.dart`). The check has real progress: one step for SQLite's own check, then one per table for broken links, all known up front. Findings are counts, groups and advice, never SQLite text. Compacting is offered only after a check that found nothing, with no other whole-database job running (`DataOperation.maintenance` joins the existing busy flag), and asks first because it needs free space about the size of the file. Orphan repair and diagnostics export of the plan are not built: nothing there deletes data, and the About page copies a four-line diagnostics text instead.
- **P7-S9 About (S-96).** Version, build, platform, database version, a licence viewer (Flutter's own, so every package licence is in it), a diagnostics copy (version, build, platform, database version and size: no tasks, notes or amounts). Updates: Windows ships as MSIX and Android as an APK or a store listing, and the in-app check is P9 work; the page says how updates arrive and the check button is disabled with the reason, it never pretends to have checked. The two bundled fonts (Inter, Tinos, SIL OFL 1.1) are credited in one line; their licence texts are not yet in the licence viewer (they are not declared as assets by tf_ui).
- **P7-S10 System states.** ST-04: the launch screen ("Preparing your data" with a moving bar) replaces the bare spinner; it has no step count because opening a database reports none (a count would need a hook in `database.dart`, which another agent is changing). ST-05: the recovery screen replaces the raw-message error screen and never shows exception text. For a damaged file it counts the backups in the backup folder and offers Restore from a backup, Start with an empty database (both ask first and move the damaged file and its `-wal` and `-shm` to `taskflow.sqlite.damaged-<time>`; nothing is ever deleted) and Try again; the restore choice makes the app open on Data and backup. Out of space gets its own message and only Try again; any other failure gets the plain start-up message. ST-07: `ErrorReporter`, which every reported failure passes through, raises a flag for "no space left" errors; an app-wide notice at the top of every screen says changes cannot be saved, cannot be dismissed, and offers Check again (a real small write; the notice goes only when it works) and Database health. It is a banner, not a modal: backing up and freeing space must stay possible. ST-06 (notification permission denied) was already built with Notification settings.
## P7 data layer (schema v9, 2026-11-08)

Scope: `packages/tf_data` (schema, repositories, runtime wiring, simulation) plus two small tf_domain additions (`FractionalIndex`, `student/grading.dart`). Plan tasks P7-T05 (schema A), T14 (B, data layer only), T18 (C), T27 and T25 (D), T30 (E). No importer mappers, no reconciliation, no P7-T44, nothing from P8, no UI. Progress and file list: `docs/handoff/P7-data-progress.md`.

- **P7-D1 One migration, 8 to 9, atomic.** Two nullable `tasks` columns (`assignee_id`, `story_points`) and 24 new, sync-enabled tables. Existing tasks get a field clock (= the row hlc) for each new column, written directly and not queued. Rollback is tested on an in-process and a `NativeDatabase.createInBackground` connection, with a sabotage after the column adds and one on the last table. Trigger counts are now 284 capture triggers, 12 ledger guards and 15 append-only guards (311 in all).
- **P7-D2 Schema step F is NOT built.** The plan says "if needed". `tasks.status` and `tasks.priority` keep their enum converters, so nothing in A to E needs statuses as data. S-86 (custom statuses per project) will need its own bump to v10 with a `task_statuses` table and a seeding migration; none of the P7 data work blocks on it.
- **P7-D3 Soft references, no foreign key** (P4-D1): `tasks.assignee_id`, `whiteboards.project_id`, `whiteboard_elements.ref_id`, `from_element_id`, `to_element_id` and `group_id`, `automation_logs.rule_id` and `task_id`, `assignments.subject_id` and `task_id`, `exams.subject_id`, `study_logs.subject_id` and `focus_session_id`. Real keys only on the cascading edges (a value to its task and field, a vote, a relation and a sprint membership to their tasks and sprint, an element to its board, a program day to its program). The three `subjects` edges are restrict-by-policy soft edges: deleting a subject with work is refused (`DeleteRestrictedException`), and a remote tombstone of a subject never takes its work (tested in the simulation).
- **P7-D4 Votes (Class 5 with a derived count).** One row per (task, voter) with the deterministic id `taskVoteId`; adding revives, removing tombstones, so a stale add cannot revive a vote it never saw removed. No count column. The plan's SQL view `task_vote_counts` is a repository query (`VoteRepository.counts`) instead: the schema dump and the verifier do not carry views, and a query is the same derived read. The voter is the device id for a new vote, so one person on two devices can vote twice (the old per-browser rule, kept on purpose). Owner decision if that is not wanted.
- **P7-D5 Relations and sprints.** `related` and `duplicate` are stored once with the smaller task id first (a CHECK enforces it); `parent_of` and `blocked_by` refuse a cycle on the device, and two devices that each add half of a cycle both keep it (readers do not loop). A task is in at most one open sprint by repository rule (adding moves it, with an undo that remembers what it removed); two devices moving one task can leave two memberships and `sprintOfTask` resolves to the newest. `story_points` accepts 0..1000, not only the Fibonacci set of the old app.
- **P7-D6 Custom field values** are Class 1 with the natural key (task, field) as the id; clearing is a tombstone, setting again revives the same row; a field's type never changes after creation. Names of fields, assignees, sprints and subjects are deliberately not unique (two devices that each add "Math" must both be storable).
- **P7-D7 Whiteboard (data layer).** One row per element; every edit writes only the columns that changed, and an edit that changes nothing writes nothing. `z_index` is a fractional string key (new `FractionalIndex` in tf_domain): reordering writes one column of one row, 1,000 insertions at one spot never collide (tested). Stroke points are JSON text, not the plan's blob, because the sync wire is JSON. `content` is Class 6. The viewport is not a column. Delete vs edit: the tombstone wins, the edit still merges into the row. The `image` kind exists in the CHECK for the legacy bitmap; nothing creates one.
- **P7-D8 RPG record (Class 2, derived totals).** `xp_events` uses the tf_domain `AwardRecord.id` (a uuidv5 of source, kind, direction and ordinal) and is written with a PLAIN INSERT that first looks for the id. On the wire only the identity columns (kind, source, direction, ordinal) are immutable, so the same event written on two devices at different instants merges (later write wins every field, the fold is the same everywhere) instead of being quarantined; the database guards `tf_append_*` are stricter: a local UPDATE of any column, a tombstone, an `INSERT OR REPLACE` and an `ON CONFLICT DO UPDATE` on an award, badge or card are all refused (they are inert while sync applies or a backup restores). Level, XP, stats, shields, combo, hard mode (lives, clean-day streak) and season figures are folded by `AwardLedger` and never stored (a test scans the columns). **Deviations from plan T18, owner OK needed:** (a) no `seasons` table: the calendar and rank are pure functions of the ledger (`season.dart`), a stored rank could only disagree with the fold; (b) `rpg_program` (Class 4) is `rpg_programs`, Class 1, with `archived_at` as the only stored decision (a reset starts a new row, so it is not a singleton); (c) `rpg_program_days` is Class 1, as the plan says, and `04` section 6 still lists it as Class 2 (frozen file untouched, recorded here); (d) `badges` and `rpg_cards` are kept as natural-key rows although the XP they paid is also an `xp_events` row, so the Achievements screen reads one small table. `rpg_profiles` is the Class 4 singleton: one fixed id with a CHECK that makes a second row impossible.
- **P7-D9 Award pipeline.** `RpgAwarder` is a `TaskWriteListener` (give it to `TaskRepository(listener:)`), called inside the writing transaction after the write, for create, any change that moves the status to or from `completed` (so `bulkUpdate` and undos too), and nothing else. It runs `AwardEngine`, then `settle` for badges and cards, and emits an `AwardOutcome` only for the awards it wrote. A change applied by sync never goes through a repository, so it never celebrates (tested). Habit completions, focus sessions, the daily login, weekly challenges and hard mode have explicit methods (`habitCompleted`, `focusSessionLogged`, `dailyLogin`, `setHardMode`, `sweepHardMode`...): `HabitRepository` and `FocusSessionRepository` do not call them yet (app wiring); `SprintRepository(onCompleted:)` and `RpgProgramRepository(awarder:)` do. `BadgeFacts` is measured only where the database or the ledger answers exactly (tasks completed and per day, active days, notes, habits, goals, projects, sprints, focus sessions and minutes, tags, reading items, mood and sleep days, automations, very-high completions, shields used, weekly challenges); the other counts read zero until the app passes them in `extraFacts`, so a badge that needs one does not unlock yet.
- **P7-D10 Automation.** Rules are the tf_domain model stored as JSON columns (trigger, conditions, actions) and validated by `RuleValidator` before anything is written (`RuleRejected`). Run count, last run and health are folded from the run log, never stored. `AutomationRunner` hears local task writes only, applies each planned action through the repositories, feeds the engine the follow-up events (depth 3, once per chain, rate caps), creates tasks with `createdTaskId` (deterministic: two devices that both run a time trigger make one task after the merge, tested on two real databases), and logs a failing action as FAILED. **Moving to a section cannot run** (this version has no sections) and is logged as failed with that reason, so rule health shows it. Time-based triggers (time of day, due date reached, days before due) run only on the automation primary device: the preference `automation.primary_device`, else the device whose platform is `windows`. Scheduled triggers (S-81) only notify, so any device fires them, once per day each; the day they last fired is a device preference, not a column.
- **P7-D11 Activity log.** `ActivityRecorder` writes one entry per local task write (create, update, complete, delete, restore), from the repository layer, never for a synced-in change. **Not met:** the plan's "every repository write path produces exactly one entry" (a parameterised test over all repositories). Only tasks are wired; other repositories need the same listener and are a follow-up.
- **P7-D12 Student mode.** Integers only: credits in tenths, grades and weights in hundredths of a percent, grade points in 0.0001 (3.7 is 37000). The default scale is the old letter map; a person can configure another (`StudentReader(scale:)`, D-10). A course with no letter is not a zero; the semesters of the trend are ordered as text. `study_logs` are append-only (a correction is a tombstone and a new row). Dashboard widgets are ordered by a fractional key and seeded with deterministic ids, so every device writes the same default layout and a removed built-in is not seeded again.
- **P7-D13 Column names.** `activity_log.entity_label` (not `entity_name`: it collides with `TableInfo.entityName` and the generated code does not compile) and `activity_log.action_kind` (not `action`: the schema verifier's SQL parser rejects a CHECK on a column named `action`). `assignments.assignment_type` for the same caution about `type`.
- **P7-D14 Simulation.** `DriftSimDevice` gained about 60 `p7-*` ops over every new table (through the real repositories); `driftScenario` draws them from an independent stream (`seed * 190007 + 97`), so every older op of every seed is unchanged. 200 seeds x 3 devices and 12 seeds x 5 devices pass with the new tables enabled, with new per-device checks (no live child under a deleted parent along any new cascading edge, no fact table in conflict, derived readers do not fail, vote counts against a raw count) and across devices (the award fold, badges, cards, vote counts, hard mode, program progress and the student summary agree after a settle), plus the zero-loss reference check for every new table. Fifteen named scenarios, a test that the random scripts reach every table and path, and a determinism test.
- **Owner decisions needed:** P7-D2 (statuses as data later), P7-D4 (two votes from one person on two devices), P7-D8 (no `seasons` table, program Class 1, the `04` note), P7-D10 (primary device default, sections unavailable), P7-D11 (activity log coverage).
## P7-T38 Export framework: JSON, ICS, CSV (2026-11-08)

Scope per the 2026-11-02 scope change: an export of YOUR data from the new app only. Old-app-format export (P1-T23) is left as it is; no import, conflict resolution, competitor importer or restore change. Files: `tf_domain/lib/src/export/*` (pure serializers and the framework), `tf_data/lib/src/export/data_exporters.dart` (the exporters over the live database), `apps/taskflow/lib/src/features/settings/export/*` (screen and controller), route `/settings/export`.

- **P7-X1 Build in memory, save once.** An exporter returns an `ExportArtifact` (bytes). Only a finished, non-empty artifact reaches `FileGateway.saveFile`, one call. A cancel (a flag the exporter polls between tables or reads) or a failure while building has therefore written nothing, because nothing was open yet. A cancel cannot take effect once the save dialog is open (the controller hides Cancel then). Risk: `file_picker` writes the bytes itself, so a disk error inside that call is the platform's to clean up; the app cannot delete a file whose path it is never given. Memory: the largest export is the full JSON; the app's data is tens of MB at most.
- **P7-X2 Full JSON is not a backup.** The backup (`.tfbackup`, gzip, checksum, restore) is unchanged and still the way to restore. The JSON export is a readable copy: the replicating tables only (the user's data; this install's device row, sync bookkeeping, registrations and import ledger are not data), live rows only unless "Include deleted items" is on, in canonical JSON (sorted keys, blobs as `{"$blob": base64}`), so two exports of the same data are byte-identical. Envelope: `format: taskflow-export`, `formatVersion: 1`, `schemaVersion`, `exportedAt`, `includeDeleted`, `counts`, `tables`. There is no importer for it (scope change); the test compares its content to the database's own canonical dump by hash. Not built from the plan: attachments as a content-addressed zip (file bytes are not in the export, as in the backup, P6-D8), and the old-app-format output (own section already).
- **P7-X3 ICS rules.** One VEVENT per dated, non-template, non-archived, live task. Scheduled with a start: floating `DTSTART:20261109T090000` for the estimate (30 minutes when none), cut at midnight like the day plan. Scheduled without a start: all-day (`VALUE=DATE`, `DTEND` the day after). Only a due date: all-day on the due day, category "Due" (the word comes from l10n), due time in the description. A scheduled task with a due date is one event. Times are never UTC and never carry `TZID`: they are wall-clock ("09:00 wherever I am", P1 R13). Only `DTSTAMP` and `LAST-MODIFIED` are UTC with `Z`. TEXT escaping (backslash, semicolon, comma and `\n`), control characters dropped, folding at 75 octets without cutting a UTF-8 sequence, CRLF throughout. UIDs are `task-<id>@taskflow.app` and `due-<id>@taskflow.app`, stable across exports. Not built: RRULE or expanded recurrences (a recurring series is not exported as occurrences), VTODO, reminders as VALARM, "completed" as anything but `CONFIRMED` (cancelled maps to `CANCELLED`).
- **P7-X4 CSV rules.** Five files: tasks, projects, habits, notes (body as plain words), money records (`amount` is exact decimal text from integer minor units, never a double). RFC 4180 quoting, CRLF, optional UTF-8 BOM (off by default, a toggle on the screen, because Excel needs it and other tools treat it as part of the first header). A text cell starting with `= + - @ tab CR` is written with a leading apostrophe; only strings are guarded, numbers and booleans are not (a test sends the standard payloads through). Headers are fixed English keys (`due_date`), not UI text, so a file does not change with the app language.
- **P7-X5 Screen.** One flow: choose, real progress (step n of N from the tables or reads, determinate bar) with Cancel, then the save dialog, then a plain result (saved with the count, cancelled, nothing to export, failed) and the date of the last export. It shares the `DataBusy` flag with backup, restore and import. Counts come from one overview query; an empty database shows the empty state, an error shows Try again. Reached from Settings and from Data and backup (the palette's "Export data" still opens Data and backup, which links here; its tests pin that path). Not on this screen, deliberately: database size, restore, wipe, auto-backup schedule (they live on Data and backup since P0) and the merged print outputs (T39).
- **P7-X6 ARB.** New prefix `export`, one block at the end.

## P7-T41 Onboarding S-92 and module enablement (2026-11-08)

Files: `apps/taskflow/lib/src/features/onboarding/*` (modules, state and actions, the three-step flow, the shared module list, the Settings page, the Today banner), `router/route_guard.dart`, small edits to the two shells, the palette and search registry, Today, the bootstrap gate and `main.dart`. Routes `/onboarding` (outside the shell) and `/settings/modules`. No schema change.

- **P7-O1 Nine modules, three fixed destinations.** The twelve destinations are Today, Tasks and Settings (always shown) and nine modules: Inbox, Calendar, Projects, Habits, Focus, Notes, Finance, Analytics, Automations. The plan says "about 20 modules"; the shell has twelve destinations and the module is the destination, so the hideable unit is the destination. Routes that belong to a module without living under its path (`/plan`, `/routine`, `/goals`, `/wellness`, `/reading`, `/areas`, `/tags`, `/milestones`) are mapped by first segment (`moduleForPath`, tested).
- **P7-O2 Stored per device, as the hidden set.** `device_preferences` (the existing `PreferenceStore`): `modules.hidden` (`habits,finance`), `onboarding.completed_at`, `onboarding.sample` (the demo marker set, JSON of the ids made). The hidden set, not the shown set, so a module a later version adds is shown by default; unknown names are ignored on read. Device preferences are excluded from backups and sync by design, so a phone and a desktop can show different modules and a restore never imposes another machine's menu. A store that cannot be read counts as "everything shown, setup done": it never traps a person in setup or hides a module.
- **P7-O3 What "hidden" means.** Out of the desktop sidebar (the roving focus skips the row), the Android bottom bar and More sheet, the command palette (go-to commands) and search (note, project and area results); a deep link, bookmark or notification into it opens Today (router redirect, quiet). Its data is never touched: hiding writes one preference and nothing else (a test hides Projects, checks the rows are where they were, shows it again and the screen lists them). Not hidden, by design: tasks that live in a hidden module's project still appear in Tasks and Today (Tasks is always on), because the task is the person's whatever the module.
- **P7-O4 Setup is all or nothing.** Order: sample rows, then the sample marker, then the module choice, then `completed_at` LAST. Any failure removes the rows made (tombstoned through the repositories), restores the earlier values of the two preferences and rethrows; the screen shows "Setup did not finish and nothing was changed" and the same step offers another try. Tested by failing the final write: no live sample row, no choice, not marked done, and a second attempt succeeds. Running it again from Settings has the same guarantee and keeps the earlier choice if it fails.
- **P7-O5 Sample data is one small project.** Opt-in, off by default: "Sample: getting started" with five tasks (three dated today, tomorrow and in two days, one high priority, one undated), all through the repositories with progress. Removal (the banner on Today, or Settings > Modules and setup) tombstones only the tracked tasks, and the project only when nothing else lives in it; a task the person added to the sample project, and every other task, stays. The banner is dismissible for the visit (not stored: the data is still there). Not built from the plan: a general "demo marker" for other row kinds (no habits, notes or money samples), and a determinate progress for anything but the sample creation.
- **P7-O6 Flow.** Step 1 Work, Personal or Study (any number, each a suggestion; none means everything), step 2 the nine boxes with one line each, step 3 summary and the sample toggle. Skip is on every step and asks first (Cancel is the first action); it marks setup done and changes nothing else. "Restore from a backup instead" marks setup done and opens Data and backup. A first run redirects every location to `/onboarding` until it is done or skipped (`onboardingEnabledProvider`, off in tests, on in `main`; the bootstrap gate reads the two settings before the app shows, so there is no flash of Today). Not built: the optional tour (C-53 spotlight, which belongs to P7-T42), the notifications and appearance choices of the reference image, and "Study enables Student mode" (Student mode, P7-T30/T31, does not exist yet); the plan's "initial categories" step (the app has no category entity beyond the free-text field).
- **P7-O7 Fix found on the way (committed with P7-T38, whose Export row made the page longer).** `SettingsScreen` created `PackageInfo.fromPlatform()` inside `build`, so a rebuild whose version row was not on screen (the page is a lazy list) made a future nobody listens to, and its failure reached no one (it failed `app_shell_test` once the page got longer). The version row is now its own widget that makes the call when it is built.
- **P7-O8 ARB.** New prefixes `onboard` and `modules`, two blocks at the end after `export`.

## P7 progression: wiring and screens (apps/taskflow, 2026-11-09)

Scope: the game engines wired into the app, then S-70 to S-76 as one Progression page (tabs Character, Cards, 66-Day Reset, Achievements, Seasons, Records) plus the global celebration overlay. Code: `apps/taskflow/lib/src/features/progression`, `lib/src/di/rpg_providers.dart`, `packages/tf_data` (`listener_guard`, `badge_facts_reader`, `progress_history_reader`).

- **P7-G1 A listener never costs the write (supersedes the "a listener that throws rolls the write back" risk of P7-D9).** Every call to a task listener runs in a savepoint of its own (`ListenerGuard`), is caught, undone and recorded in `ListenerFailureLog`; the write and any outer transaction stand. `CompositeTaskListener(guard:)` isolates its members from each other. The habit, focus and key result paths take a `ProgressListener` and call it the same way; `RpgAwarder` guards itself, so the sprint and program paths are covered too. A failing `extraFacts` falls back to the cheap counts and the award still goes through. Proof that it fails first: `listener_rollback_test.dart` fails on the old `TaskRepository` and passes now. `TaskRepository.delete` now runs in one transaction (the listener call after a bare delete deadlocked an open task screen).
- **P7-G2 Local writes only.** The composite listener (`taskWriteListenerProvider`: awarder, automation runner, activity recorder) is given to `TaskRepository`; sync applies rows with raw SQL, so a synced-in row never celebrates or runs a rule. The runner writes through a second `TaskRepository` whose listener is the awarder and the recorder only (no re-entry).
- **P7-G3 Badge facts.** `BadgeFactsReader.measure` is the awarder's `extraFacts`: goals achieved, habit challenges completed, longest active-day run (`longestStreak`), longest break come back from, best focus day, completions after 22:00 and before 07:00, weekends with a completion, perfect weeks (a past Monday to Sunday week with tasks due and all completed), projects fully done, best combo. **Left at zero on purpose:** inbox-zero days, best daily-goal percent, time-blocking days, templates used, sections created, monthly champion months and the two perfect-habit counts. A badge that needs one does not unlock. A latent bug fixed on the way: the focus facts filtered `kind = 'focus'` while phases are stored as `work`.
- **P7-G4 Time ticker on the primary device only.** `AutomationTicker.step` asks the runner whether this device is the automation primary device and does nothing at all otherwise (no sweep, no tick, no log); on the primary device it sweeps once per local day and ticks the minutes since the last step. Scheduled triggers (S-81, notify only) are not run by it.
- **P7-G5 Module.** The progression routes are siblings in the Habits branch (like Goals, no sidebar item; entry is a button in the Habits header) and `moduleForPath` maps `/rpg` to the Habits module: hide Habits and the screens, the entry and the celebration overlay disappear; XP still accrues. Owner decision if progression should be its own module.
- **P7-G6 Hard mode.** Switching it on or off is an award-ledger event after a confirm that states the penalty (`XpTable.hardModePenalty` XP when the third life goes). Lives and the clean-day streak are read from the ledger. The toggle reports a failure (the awarder swallows its own errors, so an empty outcome means nothing was written).
- **P7-G7 66-day rules followed (code comments in `program_66.dart`).** A check-in is idempotent per day. A reset is always a confirmed user action: `ProgramProgress.shouldReset(allowedMisses: 1)` only decides whether the screen suggests it (more than one missed day in a row), the reset needs the word typed, archives the program and keeps the XP. The 66th check-in raises a celebration. No milestones list: the domain has no milestone rules and the reference image's boilerplate is not backed by any.
- **P7-G8 Seasons are a calendar function (P7-D8).** 30-day windows from the first non-marker award; nothing is stored. First-season rank rule (open question left in `season.dart`): with no rival, any XP earns ratio 1.2 when the season closes (`rankForSeason`). While the first season is active the screen shows no projected rank and says the first season has nothing to beat, so it reads as encouraging and never promises Diamond early.
- **P7-G9 Celebrations.** One visible at a time from tf_domain's `CelebrationQueue` (priority, coalescing, 4 s), top of the window (centred, at most 440 wide on desktop; full width on a phone), clear of the bottom bar and the floating focus widget. Only the card takes pointer events. Reduced motion: fade only. A live region plus a platform announcement. The switch is a device preference (`celebrations.enabled`) on the Character screen. The daily login reward and the hard-mode sweep run at start and at midnight; their XP is a local event and may show a "+5 XP" card.
- **P7-G10 Strings.** Prefixes `rpg`, `rcard`, `rprog`, `rbadge`, `rcel`, `rseason`, `rrec`. Badge, card and challenge names, descriptions and hints come from the tf_domain catalogues and are English until the translation pass (P9).
- **P7-G11 Wrapped.** Records and the wrapped fold the stored rows (`ProgressHistoryReader`) and the ledger with `personalRecords` and `yearlyWrapped`; too little history (fewer than `minRecordDays` = 7 active days, all-time for records, in the year for the wrapped) says what is needed and shows no zeros. A year chip per year with data plus the current year. Desktop: six story cards in one column; phone: one card at a time with Previous, Next and a page label (a card in the page, not a literal full-screen story). **Save as image** captures the cards to a PNG and hands it to the existing file gateway save dialog on both platforms: `share_plus` was not added (no new dependency); an Android share sheet is a follow-up.
- **P7-G12 Lifecycle.** `ProgressionLifecycle` (off in tests, on in `main`) runs `ProgressionDaily` at start, on resume and when the date changes: the login reward, the hard-mode sweep, and one season-ended celebration for a season that closed since the last check (the first check on a device only records the count in `celebrations.season_seen`). It also steps the automation ticker each minute (primary device only).
- **P7-G13 Deviations to review.** Achievements is at `/rpg/achievements`, not `/streaks`; no Undo on hard mode or reset (both are confirmed instead); the XP-history sheet shows the newest 100 awards; the first two screens (character, cards, 66-day) share one commit; the Habits header gained a fifth link (Progress), so the habits empty-state test opens at 900 px tall.

## P7 task extensions UI: custom fields, people, gallery and files, Eisenhower, sprints (P7-T06, T07, T08, T12, T13; 2026-11-09)

Files: `apps/taskflow/lib/src/features/{custom_fields,people,eisenhower,sprints}/`, `features/tasks/{gallery,files}/`, `di/p7_providers.dart` (repositories and change streams), `core/live/live_query.dart` (a future-returning repository read re-run on table changes), pure rules in `packages/tf_domain/lib/src/tasks/{custom_field,eisenhower,sprint_math}.dart`.

- **P7-U1 Sections of the task detail write the task row through the panel.** The assignee and story points are columns of `tasks`, so a write moves the task's hlc and the detail panel would show a false "changed elsewhere" banner and use a stale guard on its next write. `TaskExtrasSection` receives `OwnTaskWrite`, the panel's serial queue: it counts the write as in flight, registers the hlc the write returns as its own and adopts it as the new known hlc. An Undo of an assignment goes through the same queue. Votes and custom field values live in their own tables and do not need it. Tested against the real panel.
- **P7-U2 Where the new screens live in the module model.** `/sprints` is a sibling route of Projects (`moduleForPath('/sprints')` is Projects): hiding Projects removes it from deep links and the palette command (`go-sprints`), and the entry link sits on the Projects screen. `/eisenhower` is under Tasks, which cannot be hidden. Custom fields and People are Settings pages. Gallery and Files are modes of the Tasks screen (`galleryViewName`, `tfilesViewName`).
- **P7-U3 Files mode has no data yet (deviation from P7-T08).** The plan says "reuses the attachment storage from P1", but P1 built none and the schema has no task-to-file link (only the file index used by receipts). The mode is built over `taskFilesProvider`, an injectable list that answers empty today, and says so: "Files on tasks are not available yet". Type filter chips, the preview, the pending placeholder and the filtered-empty state are built and tested with injected files. Open or save-a-copy is not built (no store to copy from). When attachments land, only the provider changes.
- **P7-U4 Gallery has no cover emoji.** `tasks` has no cover column; a card shows title, project, due, priority (word and glyph), estimate, subtask progress, tags, assignee and the custom fields that opted in. The plan's "time logged ring" is not shown (no per-task logged time query for a card).
- **P7-U5 Custom field details.** Value JSON: text, link, choice as strings, number as a number, checkbox as `true` (false clears), rating 1 to 5, date as `YYYY-MM-DD`, world clock `{zone,label}`, location `{address[,lat,lng]}`, button `{clicks,lastAt}` with its action in the field's options. Zones come from the bundled `timezone` data; `UTC` is handled by hand. Location opens a `geo:` uri, then OpenStreetMap, never Google Maps. The button's "notify" action shows a toast and "log" counts the press; "run automation rule" is not offered (the plan holds it back until the automation UI). A default value is not editable: nothing would apply it to new tasks. "Visible views" is one switch, "Show on gallery cards" (`[]` everywhere, `["detail"]` detail only); table and list do not render custom values yet. Field rename on desktop is inline, everything else goes through the editor dialog on both platforms (a sheet was not built).
- **P7-U6 People.** Group-by-assignee is not built; the person filter is a chip row on the Tasks screen (session only) and a "Most votes first" chip sorts every mode, both applied to the rows all modes share. A vote is the device's own (P7-D4): the control is a toggle with the derived count, not a stepper.
- **P7-U7 Eisenhower rule.** Important: priority at or above a threshold (default High). Urgent: a due date within N days, overdue included (default 2); no date is never urgent. A move changes only what it must: to important sets the threshold priority, to not important drops one level below it, to urgent sets the due date to today, to not urgent postpones it to the first day outside the window. The thresholds are kept per device (`eisenhower.important_at`, `eisenhower.urgent_days`). Moves are guarded by the hlc of the card dragged and Undo by the hlcs the write returned.
- **P7-U8 Sprints.** One active sprint is enforced in the UI and in `SprintRules.canStart` (the repository itself does not refuse a second one). Completing with unfinished tasks asks: move to a planned sprint, take out of the sprint, or leave them. The moves run first, then the completion; a failure puts the moves back; Undo reopens the sprint only while its hlc is as the completion left it, then reverses the moves. The burndown counts story points, or tasks when none has points; the ideal line is even across all calendar days, and scope is the current membership (no history of tasks added mid-sprint). `sprintBurndown` in `tf_domain` is separate from the older analytics `burndown`. The detail on narrow screens is in-screen (the back button returns to the list), not a route. The sprint completion award hook (`onCompleted`) is not wired here.
- **P7-U9 ARB.** New prefixes `cfield`, `people`, `gallery`, `tfiles`, `eisen`, `sprint`, six blocks at the end after `modules`.
