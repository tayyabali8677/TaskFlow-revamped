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
