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
