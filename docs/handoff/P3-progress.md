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
