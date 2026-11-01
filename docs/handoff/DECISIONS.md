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
