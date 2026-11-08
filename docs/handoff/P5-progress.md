# P5 progress (data layer, then screens)

Current lane: P5 data layer only (`packages/tf_data`, plus the decision record). No `apps/` and no `tf_ui` work, no editor widget, no importer (master plan, scope change 2026-11-02). Newest entries last.

## Lane (2026-11-02)

Tasks built: P5-T01 (decision record only), T02 (schema, repositories, FTS), T08 (reading list data layer), T10 (templates data layer and built-ins), T12 (search and links), T13 (sync registration), in ONE schema step so there is one migration. Branch base: schema v6 (P4) and the P2 sync stack.

Commits, in order: editor decision record; schema v7 (all tables, registry, migration, dumps, backup step); note folders, notes, versions, links and the indexer; reading list; templates; search; sync (store tests, resolver, maintenance, simulation, backup tests, docs).

## Schema v7

- `_migrateV6ToV7`, inside the one upgrade transaction. Dump `drift_schemas/drift_schema_v7.json`, generated `test/generated_migrations/schema_v7.dart`, regenerated `database.g.dart`. Tables in `lib/src/tables/tables_p5.dart`.
- New tables: `note_folders`, `notes`, `note_versions`, `note_tags`, `note_task_links`, `reading_items`, `reading_item_tags`, `templates`, `template_items` (all sync-enabled), and the local-only `note_link_index`. The FTS5 virtual table `notes_fts` is created by raw SQL in the same step (`createNoteSearchIndex`). No existing table gained a column, so nothing is backfilled and the step queues nothing.
- Atomic: rollback tests on the in-process and the `createInBackground` connection, with two sabotages (a table clash after the first new tables; a clash with an FTS5 shadow table after every table and index exist), each followed by a successful retry (`migration_test.dart`, "v7 upgrade is atomic").
- Backup: registry-derived, so the nine synced tables travel; `note_link_index` and `notes_fts` are in `backupExcludedTables`; `backupMigrations[6]` upgrades v6 backups; `BackupService.restore` rebuilds both indexes inside the restore transaction.
- Handshake: the sync schema version is `db.schemaVersion` (7). A v6 build in a v7 group is blocked until it updates. `apps/taskflow/test/features/sync/support/sync_fakes.dart` `currentTestSchema` is 7 (not run here).
- Tests changed because of the bump: `schema_test` (table listing ignores the five `notes_fts_*` shadow tables, collation test knows the composite-key `note_link_index` and the virtual table), `migration_test` (v7 versions and trigger count 144), `trigger_test` (enabled set), `no_raw_delete_test` (`note_indexer.dart` touches only local-only tables), `random_db` (value generators for the new CHECK columns), `sim_drift_test` (`schemaVersion: 7`).

## Classes and identity

| Table | Class | Id | Notes |
|---|---|---|---|
| `note_folders` | 1 | v7 | `parent_id` soft reference |
| `notes` | 1, `body` is Class 6 | v7 | `folder_id` soft reference; loser of a body conflict is in `sync_conflict` |
| `note_versions` | 2 | v7 | every content column immutable; user delete is a tombstone |
| `note_tags`, `reading_item_tags` | 5 | `noteTagId`, `readingItemTagId` | removing then adding revives the same row |
| `note_task_links` | 5 | `noteTaskLinkId` | follows the task (cascading edge from `tasks`) |
| `reading_items` | 1, `notes` is Class 6 | v7 | `converted_task_id` soft reference |
| `templates` | 1, `description` and `body` Class 6 | v7, built-ins `builtinTemplateId(key)` | |
| `template_items` | 1 | v7, built-ins `builtinTemplateItemId(key, n)` | |
| `note_link_index`, `notes_fts` | local-only, derived | | rebuilt from the notes; never synced or backed up |

Namespaces for these ids are in `notes_ids.dart` (frozen). Edges (all cascading): notes to versions, tags and task links; tags to note tags and reading item tags; tasks to note task links; reading items to their tags; templates to items. The three soft references have no edge and no foreign key (`DECISIONS.md` P5-D1).

## Repositories

All stamp inside the repository, filter tombstones on read, never hard delete (`no_raw_delete_test` holds), and write nothing when nothing changes. Deletes go through `TombstoneService`; each returns `SubtreeCounts.deleteHlc` for an undo-safe `restore`.

- `NoteFolderRepository`: create, rename, `move` (refuses a cycle), `reorder`, `tree()` (a `FolderTree`, orphans and cycles repaired the same on every device), `delete` (notes to the root, subfolders to the parent, folder tombstoned, one transaction) and `restoreDeleted` (puts back only the rows still where the delete left them; refused if the folder changed).
- `NoteRepository`: create, `saveBody` (version policy, no write when nothing differs, a malformed body refused), `setMeta`/`pin`/`move`/`duplicate`, `list` (folder, subfolders, unfiled, tag, pinned; sort updated, created, title; pinned first), `watchList`, `counts`, `summaryOf` (derived excerpt, word count, checklist), tags (`addTag`, `removeTag`, `setTags` diff), `delete`/`deleteCounts`/`restore`.
- `NoteVersionRepository`: list, `snapshot`, `restore` (writes a `pre_restore` version first, so restoring twice returns the original), delete a version and undo, `applyRetention`, `conflictsOf`/`keepConflictAsVersion` (bridge from `sync_conflict`).
- `NoteLinkRepository`: explicit task links, backlinks of a note or task, outgoing notes, `linkedTaskIds`/`linkedTaskCount` (explicit plus text links, live tasks only).
- `NoteSearchRepository`: trigram FTS5 with title-weighted `bm25`, snippets and highlight ranges, folder and tag scopes, one- and two-character terms by `LIKE`, the scanning fallback, `pickByTitle` for the `[[` picker.
- `NoteIndexer`: the only writer of `notes_fts` and `note_link_index` (`indexNote`, `reindexIds`, `refreshClocks`, `rebuildAll`, `repairStale`, `isConsistent`).
- `ReadingRepository`: CRUD, status and rating, `queue()` (counts per status, open estimate total), tags, atomic idempotent `convertToTask`, `UrlCheck`.
- `TemplateRepository`: `ensureBuiltIns`, CRUD, `setItems`, `duplicate`, `createFromTasks`, `createFromProject`; `TemplatePlan.resolve` (dates); `TemplateApplier.apply` (one transaction through the ordinary repositories).

## Sync (recipe section 7)

1. Classes and flags: above, asserted in `schema_test` (v7 group) and `drift_store_p5_test`.
2. Schema: SyncColumns, CHECKs on every enumerated or ranged column, partial unique indexes, indexes on `deleted_at`/`hlc`, FK children `RESTRICT`.
3. Identity: deterministic ids; two simulated devices write the same id for the same pair (store test, named scenarios).
4. Edges: declared and asserted both ways (`schema_test`).
5. Repositories: stamping, tombstone filters, no hard delete: per-repository tests.
6. Descriptor: `longTextColumns`, `immutableColumns`, `naturalKey` in the registry; `SyncSchemaAdapter` needed no change (no self edge exists, which the engine's descriptor would reject).
7. Migration: above. 8. Simulation: `DriftSimDevice` gained the P5 ops (`nfolder-*`, `note-*`, `read-*`, `tmpl-*`); `driftScenario` draws them from a fourth independent stream (`seed * 150001 + 71`), so every older op of every seed is unchanged. Extra per-device checks: no live child under a deleted parent (eight edges), no fact or membership table in conflict, the two indexes consistent with the notes on every device, no duplicated built-in template, every reader copes with the merged state.
9. Class-specific: Class 1 (title edit vs pin and move), Class 5 (add/remove/re-add, same tag made on two devices), Class 6 (two bodies: the loser is kept, can be kept as a version and restored), Class 2 (history is the union; a rewrite is an anomaly), built-ins seeded on three devices are one set.
10. GC: `drift_store_p5_test` purges a note after its versions, tags and links, a folder tombstone a note still names, and checks a purged note leaves no index entry.
11. Files: none. 12. UI: none. 13. Phase exit needs the owner's devices: not run here.
14. Docs: this file, `DECISIONS.md` (P5-D1..D10) and `packages/tf_data/README.md`.

## Tests (run here, one process at a time)

New: `schema_test` v7 group 14, `migration_test` 10 (6 step tests, 4 rollback runs: two sabotages on each connection kind), `note_repository_test` 38, `reading_repository_test` 34, `template_repository_test` 16, `note_search_test` 21 (including the 5,000-note bound), `drift_store_p5_test` 30, `backup_p5_test` 8, `sim_drift_test` +17 (reach test, 12 named scenarios, 4 oracle-can-fail). That is 188 new tests. Whole `tf_data` after the bump: 931 tests in `test/*_test.dart` plus the `test/sync` files, all green (`sim_drift_test`: 60 tests, 200 seeds x 3 devices and 12 seeds x 5 devices with all P5 tables enabled). `dart analyze --fatal-infos` and the format check are clean. `tf_domain`, `tf_sync`, `tf_ui` and `apps/taskflow` were not run (the app's `currentTestSchema` is bumped to 7 and untested).

## Not done (out of scope or deferred)

- The editor widget and every screen (S-51..S-54, S-57, S-16, S-34), providers, the palette source for notes (`SearchKind` has no `note` yet), the `[[` picker UI, Markdown export.
- Importer mappers and old-app work (master plan).
- The simulator's exact reference comparison still covers only the base task tables; the P5 tables are covered by convergence, the orphan check, the extra per-device checks and the named scenarios.
- A resolver for two devices converting one reading item (two tasks result), and for two custom templates of one name (allowed, no uniqueness).
- Verifying FTS5 with the trigram tokenizer on the Windows and Android builds (owner checklist). If a build lacks it the migration skips the table and search scans; the fallback is tested.
- Android and Windows editor checks listed in `P5-T01-editor-decision.md`.

## App lane: screens (2026-11-08)

Lane: `apps/taskflow` (plus one enum value in `tf_domain`). Tasks built: P5-T05, T06, T07, T09, T11, the app side of T12, and the T14 gate notes. Old-app import and export work is skipped (master plan). The unfinished screens branch (`origin/backup/p5-notes-screens-wip`) was merged first: it held the notes list, folders, providers and a read-only note pane, all of which compiled and were kept; it had no tests, so tests came first for it, and they found three layout overflows at 2x text (fixed).

### What exists

- **Notes S-51 and folders S-53** (`features/notes/`): list or grid, sort, tag filter, search through `NoteSearchRepository`, pin, duplicate, move (drag on Windows, picker on Android), delete with a guarded Undo, folder create, rename, recolour, reorder, move (a cycle is refused), delete (notes go to the top level) with Undo. Three panes from 1000 px, two from 640 px, one with a folders panel below. "No notes" and "empty place" are different states. The third pane is the editor.
- **Editor S-52** (`features/notes/editor/`): `NoteEditorController` is the seam; `quill_note_editor.dart` is the only file that imports `flutter_quill`. Title field, our own toolbar (bold, italic, two headings, bullets, numbers, checklist, quote, code, divider, link, link a note, link a task, undo, redo), tag row, save chip, word count, menu (save a version, history, related, pin, duplicate, delete), related panel (backlinks, outgoing links, linked tasks), link picker, link cards in the text. Route `/notes/:id`, the target of `taskflow://note/<id>`. Ctrl+K inserts a link, Ctrl+S saves a version.
- **Version history S-54** (`features/notes/versions/`): list, preview, line comparison (own `text_diff.dart`, not in `tf_domain`) against the current note or another version, restore with confirmation (the repository keeps what it replaces as a pre-restore version, so restoring that returns the original), delete with a guarded Undo, texts that lost a concurrent edit offered with "Keep as a version". Two panes from 640 px, list then preview below.
- **Reading list S-57** (`features/reading/`): counts per status as filter chips, queue totals, grouped list, filters (priority, tag), sorts, form (a doubtful link is kept and flagged), open link (`url_launcher` behind `UrlOpener`), mark read with an optional rating, move, make a task (once), delete, each with a guarded Undo; Android swipe to mark read or drop.
- **Templates S-16 and S-34** (`features/templates/`): one screen with a switch; built-ins (written by `ensureBuiltIns` on open) and your own; preview of items; editor with day offsets, priority, estimate, milestones for project templates; copy; delete with Undo; use (start date, project or name and area; shows what will be created; whole or nothing, the dialog stays open with a plain message when it fails).
- **Palette**: `SearchKind.note` (added to `tf_domain`), `NoteSearchSource`, three commands (Notes, Reading list, Templates).

### The editor's rules (what the tests pin)

Autosave 800 ms after the last key; also on pause, on losing focus, on route pop and at dispose (the last save no longer needs the widget). A stored value never replaces typing; with nothing unsaved and no focus the editor follows the stored text. A failed save keeps the text, shows a banner and a chip, offers a retry, and does not retry by itself; a note that cannot be saved any more says so and offers no retry. Leaving with a failed save asks (O-04). Versions come from `VersionPolicy` (first save, 5 minutes, 400 changed characters, manual, pre-restore, conflict loser).

### Tests added (apps/taskflow, run one process at a time)

`notes_screen_test` 18, `note_editor_test` 27, `quill_note_editor_test` 7, `version_history_test` 18, `note_route_test` 4, `note_palette_test` 3, `fts_app_sqlite_test` 4, `reading_screen_test` 26, `templates_screen_test` 19: 126 new. Also run and green: `l10n_conventions_test`, `no_hardcoded_text_test`, `architecture_test`, `app_router_test`, `app_routes_test`, `app_shell_test` (one expectation changed: Notes is a real screen now), the three palette test files, and `search_source_test` in `tf_domain`. `flutter analyze --fatal-infos` and `dart format --output=none` are clean. Every screen test runs 360 px wide at 2x text on both platform kinds, and keyboard operation, empty, loading and error states.

### Not done

- Markdown export of a note (the plan lists it under the unified export; export work is out of scope).
- Creating a template from existing tasks or a project is in the repository (`createFromTasks`, `createFromProject`) but has no button yet.
- The whiteboard and the knowledge graph are P7.
- Everything on devices: see `OWNER-CHECKLIST.md`, section P.

## Audit fixes (adversarial pass on P5)

- `NoteRepository.saveBody` keeps the replaced text: a note with no history gets its current text as a first version before an edit overwrites it, and a save built on a stored body that has since changed (`baseBody`, passed by the editor) keeps the other text as a `conflict_loser` version. The sync clock cannot see this case (the local write follows the synced one), so no `sync_conflict` row exists for it.
- Search: at most 16 terms of 256 characters, control characters read as spaces (a NUL threw), short terms and the `[[` title picker fold case in Dart or by case variants (SQLite `lower()`/`LIKE` know only ASCII).
- Editor: unknown embeds draw a placeholder instead of throwing, a Delta without a final newline or `[]` opens as text, links open only through `UrlCheck` rules, a note switch during a load ends on the last note, closing with a failed save tries once more, Delete from the menu writes pending text first, `noteProvider` reads one row.
- Tests: `packages/tf_data/test/audit_p5_*_test.dart`, `apps/taskflow/test/audit_p5/`.
