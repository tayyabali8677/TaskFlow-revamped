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
