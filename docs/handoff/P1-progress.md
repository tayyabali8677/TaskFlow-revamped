# P1 progress

Current phase: P1 (daily-driver time). P1-T01 (schema step) is done; T02 onward are not started.

## Done

- **P1-T01 schema step (v2 -> v3), `packages/tf_data` only.** `schemaVersion` is now 3.
  - `tasks`: `start_date`, `due_time_minute` (CHECK 0..1439), `estimate_minutes`, `is_someday`, `is_pinned`, `is_archived`, `is_template`, `category`, `legacy_json`.
  - `projects`: `status` (default `active`, backfilled to `archived` where `archived = 1`), `icon`, `legacy_json`. `areas`: `description`, `legacy_json`. `subtasks`, `recurrence_rules`: `legacy_json`. `recurrence_rules.paused_at` (D8).
  - `import_records.mapping_version` (backfilled from the writing run).
  - New `reminders` (Class 1, FK tasks RESTRICT, edge `tasks -> reminders` cascadesTombstone, partial unique `uq_reminders_identity`) and `reminder_registrations` (LOCAL-ONLY, no FK on purpose, partial unique on `os_id` while `registered`).
  - Indexes: `idx_tasks_due_date`, `idx_tasks_project_position`, `idx_tasks_status` (partial, live rows), FK/deleted_at/hlc indexes for `reminders`.
  - Dumps `drift_schemas/drift_schema_v3.json`, generated `test/generated_migrations/schema_v3.dart`, regenerated `database.g.dart`. CI "generated code is current" already covers `lib`, `drift_schemas` and `test/generated_migrations`, so no CI change was needed.
  - Backup: `backupMigrations[2]` upgrades v2 backups (new columns defaulted, new tables empty).
  - Tests: v2 -> v3 migration test (seeded v2 rows incl. import ledger, archived project, tombstone), fresh == upgraded index comparison, v1 walks both steps, schema_test v3 group.
- Skipped on purpose: `legacy_id` columns (the P0 importer reuses legacy UUIDs as primary keys).

## Next (what later tasks must consume)

| Column / table | Consumer |
|---|---|
| `tasks.is_template` | T02 (repositories): EVERY task list, count, smart view and search query filters `is_template = 0`. The importer (T24, importer v2) must SET it on recurring-template host tasks; hosts imported by P0 before this bump are `0` and need a one-off backfill on re-run, keyed by the ledger entry `recurringTasks.host/<id>`. Never infer it from "has a rule". |
| `import_records.mapping_version` | T24: write it in `ImportLedger` and re-apply records whose version is below the current mapping version (P0 DEVIATIONS item). Rows from before v3 carry their run's version. |
| `projects.status` / `archived` | T02 project repository: keep `archived` mirrored (true iff status = archived), D12. |
| `recurrence_rules.paused_at` | Recurrence repository and planner: a paused rule plans nothing. |
| `reminders`, `reminder_registrations` | Reminder planner and notification service; registration status feeds S-24. Modes: `at_due`, `before_due`, `absolute`. Registration status: `registered`, `failed`, `cancelled`, `fired`. Validated in repositories (no CHECK, like other enum text columns). |
| `legacy_json` columns | T23 export and T24 importer v2: round-trip opaque. |
| `tasks.category` | T24 importer mapping of the old `category`. |

## Half-finished

Nothing. `ImportWriter` needed no change (it upserts by named companion columns; new columns take their defaults).
