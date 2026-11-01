# Status

Written 2026-11-01 while the owner was away. Update it at the end of every working session.

## Where we are

- **P0 (scaffold and import): built and tested.** Needs the owner's checks on real devices and a real export (below).
- **P1 (daily driver): in progress.** Done: schema v3, all repositories, smart views, reminder planner, the design system (all components, overlays, pickers, task row) and the app plumbing (providers, routes, undo, selection, view state, shortcuts). Being built now: task list and bulk actions, task form and quick capture, projects/areas/tags screens, reminder scheduling, export back to the old app, importer v2.
- **P2 to P9: planned in detail** in `docs/superpowers/plans/`, not started.

## Paused work (backed up, NOT on main, NOT audited)

Four P1 lanes were stopped mid-build on 2026-11-01. Each is a branch on GitHub; none has passed its audit or the full gate, so none is merged.

| Branch | What | State |
|---|---|---|
| `backup/p1-task-list-bulk` | Task list (smart views, grouping, sort, filters, quick add) and bulk actions | Partly built, unaudited |
| `backup/p1-task-form-capture` | Task form and quick capture overlay | Built, its audit was stopped before it reported |
| `backup/p1-projects-areas-tags` | Projects, project detail, areas, tags, merge | Built, audit found 3 blockers (an l10n placeholder named `other`, an 18px overflow at 2x text, undo-delete safety in `TombstoneService.restore`), fixes partly done |
| `backup/p1-reminders-export-importer` | Reminder reconciler, export for the old app, importer v2 | Partly built, unaudited |

To resume: for each branch, create a worktree from it, merge `main` into it, finish and audit it, then run `tool/gate.sh` on the merged tree before merging to main. Run one lane's tests at a time, the box only has 4 cores.

## What works today (headless-verified)

- Desktop shell (navy sidebar, 12 destinations, collapse) and Android shell (bottom nav, More sheet, add button).
- Today on real data: overdue and due-today, complete, quick add, live updates, midnight rollover.
- Import from the old app's export (plain or gzip): dry run, reconciliation of money to the paisa against the old app's own balance math, all-or-nothing run, re-import creates no duplicates, owner override only as a deliberate second confirmation.
- Backup, restore (safety backup first, refuses corrupt or newer-schema files), auto-backup every 7 days.
- An end-to-end test covers import, Today, backup, mutate, restore, restart on a real file database.
- Merge gate: `tool/gate.sh`. Rendered screens: `docs/screenshots/p0/`.

## Needs the owner

1. **GitHub Actions does not run.** Jobs fail in 2 seconds with no runner assigned, which is usually a billing or spending-limit block (Settings, Billing and plans, Actions). Until fixed, CI has never run on any of this work, including the Windows MSIX and Android APK jobs. Local `tool/gate.sh` is the only check.
2. **Run the importer on a real export.** Use `tool/inspect_export.dart` first (prints structure only, no values) and share its output if anything looks off. P0's exit criterion needs this.
3. **Device checks** in `docs/handoff/OWNER-CHECKLIST.md`: install the test MSIX, native file pickers, notifications with the app closed, the Android build.
4. **Decisions that change frozen specs** (agents took the default, nothing is final until you agree):
   - Task number prefixes collide about 1 time in 64 per pair of devices (measured). Fix proposed for P2: longer prefix plus deterministic renumbering at merge. See `DECISIONS.md`, "Task number prefix collisions".
   - P2: deterministic ids for task-tag links (amends 04 section 7), and a wider P2 sync scope than "tasks and projects".
   - P6: reconcile balances against the old app's recomputed balance, not its stored one (the stored one is corrupted by "contribute to goal").
   - Reminders default to 09:00 for tasks with a due date but no due time (not in spec 01 S-24).
   - Inbox keeps undated, unfiled tasks forever (the old app dropped them after 24 hours).
   - Chinese defaults to Simplified (P9).

## Known gaps and risks

- The old app's attachments are exported as empty objects, so file bytes cannot be recovered from an export.
- Some old-app data lives only in the browser's localStorage and is not in the export (student mode, whiteboard, dashboard widgets, automation extras). P7 adds a console script to dump it.
- Windows toast with the app closed and Android exact alarms are unverified (spike code only).
- Sync (P2) is where the largest unproven design risk sits; nothing in P0 or P1 depends on it.

## Where to look

- Plans: `docs/superpowers/plans/` (start with the master plan).
- Per-phase progress and open items: `docs/handoff/P1-progress.md`.
- Decisions and deviations from plans or specs: `DECISIONS.md`, `DEVIATIONS.md`.
