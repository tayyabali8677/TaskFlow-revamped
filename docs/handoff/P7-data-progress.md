# P7 data layer progress (schema v9)

Newest entries last. Decisions and deviations: `docs/handoff/DECISIONS.md`, section "P7 data layer (schema v9, 2026-11-08)" (P7-D1 to P7-D14).

Scope: `packages/tf_data` and two small tf_domain additions. Plan tasks P7-T05 (schema A), T14 (B, data layer and repositories only, no canvas engine or UI), T18 (C), T27 and T25 (D), T30 (E). Skipped by the 2026-11-02 scope change: importer mappers, reconciliation, P7-T44, anything P8. Schema step F (P7-T36) is not built (P7-D2).

## Commits, in order

1. Schema v9: the one migration 8 to 9, 24 tables, two `tasks` columns, registry, edges, indexes, guards, backup step, Drift dump `drift_schemas/drift_schema_v9.json`, generated `test/generated_migrations/schema_v9.dart`, regenerated `database.g.dart`, migration tests.
2. Step A repositories: custom fields, assignees, votes, relations, sprints, story points.
3. Step B: whiteboard repository, `FractionalIndex` (tf_domain).
4. Step C: RPG record, `RpgAwarder`, program repository, `TaskRepository` write listener.
5. Step D: automation rules, run log, scheduled triggers, activity log, `AutomationRunner`.
6. Step E: student repositories and `StudentReader`, grading rules (tf_domain), dashboard widget layout, backup tests.
7. Simulation, store and test-support updates.
8. This record.

## Files

- Tables: `lib/src/tables/tables_p7.dart`; `tasks.assignee_id` and `tasks.story_points` in `tables.dart`. Registry: `registry/table_registry.dart` (24 `TableSpec`s, 17 edges, `appendOnlyGuards`). Migration: `database.dart` (`_migrateV8ToV9`, `installAppendOnlyGuards`, `appendOnlyGuardStatements`, `_v9IndexStatements`). Backup: `backup_service.dart` (`backupMigrations[8]`); the backup order and the dump follow the registry.
- Repositories (`lib/src/repository/`): `custom_field_repository`, `assignee_repository`, `vote_repository`, `relation_repository`, `sprint_repository`, `whiteboard_repository`, `rpg_award_repository` (award rows, badges, cards, profile, `characterState`), `rpg_awarder`, `rpg_program_repository`, `automation_repository` (rules, run log, scheduled triggers, activity log, `ActivityRecorder`), `automation_runner`, `student_repository` (subjects, assignments, exams, study logs, `StudentReader`), `dashboard_widget_repository`, `write_events` (`TaskWriteListener`), `p7_ids` (deterministic ids).
- tf_domain: `src/canvas/fractional_index.dart`, `src/student/grading.dart`.
- `TaskRepository` takes an optional `listener` and `create` an optional `id` (the runner's deterministic task ids).

## Sync recipe, per table

All 24 tables: classified in `schemaTables` with `syncEnabled`, declared edges, tracking columns, soft delete and hlc where mutable, partial unique indexes for every natural key, CHECKs for every enumeration and range, deterministic ids where a natural key exists, repository stamping and tombstone filtering, backup coverage (round trip, v8 backup into v9, clocks and queue rebuilt on restore, guards back after restore), the simulation. Classes: Class 1 for the definitions, values, whiteboards, elements, sprints, programs and program days, rules, scheduled triggers, subjects, assignments, exams and widgets; Class 2 for `xp_events`, `badges`, `rpg_cards`, `automation_logs`, `activity_log` and `study_logs`; Class 4 for `rpg_profiles`; Class 5 for `task_votes`, `task_relations` and `sprint_tasks`. Class 3 values (vote counts, totals, levels, streaks, hard mode, season ranks, run counts and health, GPA) are repository or domain reads; a test scans every new table for such a column.

## Tests (run on this box, one process at a time)

| File | Tests |
|---|---|
| `tf_domain/test/fractional_index_test` | 6 |
| `tf_domain/test/student_grading_test` | 16 |
| `tf_data/test/p7_tasks_extras_test` | 42 |
| `tf_data/test/p7_whiteboard_test` | 19 |
| `tf_data/test/p7_rpg_test` | 30 |
| `tf_data/test/p7_automation_test` | 30 |
| `tf_data/test/p7_student_test` | 17 |
| `tf_data/test/backup_p7_test` | 7 |
| `tf_data/test/migration_test` (new v8 to v9 group, v9 atomic on both connection kinds) | 66 |
| `tf_data/test/sync/drift_store_p7_test` (store-level class tests) | 17 |
| `tf_data/test/sync/sim_drift_test` (200 seeds x 3 devices, 12 x 5 devices, 15 new named scenarios) | 92 |
| Whole `tf_data` suite, one process (`dart test -j 1`), before the store tests were added: 1,646 tests; one failure (a clock count in `drift_store_behaviour_test` that did not expect the two new `tasks` columns), fixed and re-run green | |
| `tf_data/test/schema_test`, `sync/trigger_test`, `sync/audit_migration_test`, `sync/drift_replica_store_test`, `sync/sync_service_test`, `import_writer_test`, `no_raw_delete_test`, `tombstone_test`, `backup_test`, `backup_property_test` | green |

Updated pins: trigger counts (188 to 284 capture triggers, 200 to 296 with the ledger guards, 311 with the append-only guards), `migrateAndValidate` target 9, `v=9` after a retry, task clock counts, the sim `schemaVersion`, the sync skew test (9), `apps/taskflow/test/features/sync/support/sync_fakes.dart` (`currentTestSchema = 9`; the app suites were not run), the registry list in `trigger_test`, and `test/support/random_db.dart` (constraint-aware values for the new columns).

## Not built, listed so nobody assumes them

- Schema step F (statuses as data), importer and exporter mappers, reconciliation, the old-app dump, P8.
- A `seasons` table (P7-D8), the SQL view `task_vote_counts` (a query instead, P7-D4).
- Habit completions, focus sessions and the other repositories do not yet call the awarder; only tasks, sprint completion and the program check-in do. The activity log records task writes only. The app must give `TaskRepository` a `CompositeTaskListener` of the awarder, the automation runner and the activity recorder (P7-D9, P7-D11).
- Whiteboard document engine (hit testing, serialisation, stroke simplification), canvas, custom field type strategies, every screen.
- Sections (so the "move to section" automation action fails by design), assignments linked to tasks on demand, GPA semester ordering other than text.
- Real device checks: none of this touches a platform API.

## Risks

- **Sync-applied awards are not re-settled.** A badge unlocks on the device that earned it; the other device receives the badge row and the XP row by sync. Two devices that each unlock the same badge write the same natural-key row (merged), but the badge's XP row is a function of the key too, so one award results. A badge whose condition holds only after a merge is not evaluated until the next local award on a device (settle runs on local events only).
- **The fold reads every award row** (`RpgAwardRepository.ledger`). Fine at personal scale (a few thousand rows); a long-lived install should cache the fold in memory per write.
- **The runner and the awarder run inside the writing transaction**: a slow listener slows the write that raised the event, and a listener that throws rolls the write back. The runner catches failures per action; the awarder does not.
- **Two voters per person** (P7-D4) and **two open-sprint memberships after a concurrent move** (P7-D5) are visible states, resolved by the readers.
- **Owner decisions** are listed at the end of the P7 section in `DECISIONS.md`.
