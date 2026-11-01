# Deviations from frozen specs and plans

Newest last. Each entry: what, why, where.

## P0-T16..T23 (importer lane)

1. **Formatter version drift (pre-existing).** `dart format --set-exit-if-changed`
   on the current stable SDK (3.13) reports 20 pre-existing files in
   `packages/tf_domain` as changed (they were formatted with the older
   "short" style). Reformatting them would create merge conflicts with other
   lanes, so this lane formats only the files it creates or edits. A
   repo-wide `dart format .` pass is a separate chore for the coordinator.
