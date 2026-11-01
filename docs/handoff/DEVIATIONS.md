# Deviations from frozen specs and plans

Newest last. Each entry: what, why, where.

## P0-T16..T23 (importer lane)

1. **Formatter version drift (pre-existing).** `dart format --set-exit-if-changed`
   on the current stable SDK (3.13) reports 20 pre-existing files in
   `packages/tf_domain` as changed (they were formatted with the older
   "short" style). Reformatting them would create merge conflicts with other
   lanes, so this lane formats only the files it creates or edits. A
   repo-wide `dart format .` pass is a separate chore for the coordinator.
2. **`TaskNumberAllocator` is a copy, not an extraction (P0-T18).** The plan
   says to extract `TaskRepository._nextTaskNumber` into a shared allocator.
   `task_repository.dart` is being edited by another lane (P0-T09), so the
   allocator was written as a new file with identical logic and prefix rule
   (`packages/tf_data/lib/src/import/task_number_allocator.dart`). Follow-up:
   point `TaskRepository` at it once both branches have merged. It also has a
   cached variant, because a per-row `MAX()` over 20,000 tasks is quadratic.
3. **`SyncContext.importStamp` added (P0-T18)** as planned. It is the only edit
   to an existing repository file (`sync_context.dart`, additive).
4. **Ledger-row immutability applied to the importer (P0-T18).** The plan's
   rule 3 ("hash changed, row untouched: update") would, taken literally,
   edit a transaction's amount in place, which spec 04 section 6.1 forbids.
   `ImportWriter.upsertTransaction/Transfer` therefore update only category
   and description in place and throw `MoneyFactChangedException` for a
   changed money-bearing field. P0-T22 must turn that into a correction
   (a superseding row) or a reported conflict; it must not catch-and-overwrite.
