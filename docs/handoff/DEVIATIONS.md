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
