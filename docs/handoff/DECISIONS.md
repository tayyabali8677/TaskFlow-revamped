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
- `ImportWriter` revives (clears `deleted_at`, re-stamps) a tombstoned row
  when an upsert targets its id, for every table, not only natural-key ones.
  The planner (T22) decides whether a tombstoned target should be touched.
- `ensureTag` reuses an existing live tag with the same name, compared
  case-insensitively (ASCII), and returns that tag's id; callers must use the
  returned id. `ensureTaskTag` likewise reuses a live pair under any id.
- `recurrence_rules.end_kind` values written by the importer: `never`, `date`,
  `count` (no earlier writer defined them).
- Natural-key upserts (`habit_completions`, `habit_skips`,
  `recurrence_overrides`) take the id but reject any id other than the derived
  one, so the primary key and unique constraint cannot disagree.
