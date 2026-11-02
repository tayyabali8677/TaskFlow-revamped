# Status

Updated 2026-11-02 (the owner was away; work ran unattended). Update it at the end of every working session.

## Where we are

- **P0 (scaffold and import): built and tested.** Needs the owner's checks on real devices and a real export (below).
- **P1 (daily driver): about two thirds built.** On main and gated: schema v3, all repositories, smart views, reminder planner, the whole design system, the app plumbing, and these screens and services:
  - Tasks list with smart views, filters, grouping, sorting and bulk actions, with undo that skips rows that changed
  - Task form and quick capture, saved in one transaction
  - Projects, project detail, areas, tags, tag merge, with safe delete-undo
  - Reminder scheduling (behind a notification abstraction), export back to the old app, importer v2
- **Left in P1 (wave two):** task detail, inbox, recurrence rule form and occurrences in lists, reminders and notification settings screen, command palette and search, P1 hardening and the owner checklist. See the P1 plan (P1-T10, T13, T18, T19, T21, T22, T25).
- **P2 to P9: planned in detail** in `docs/superpowers/plans/`, not started.

Automated tests passing on main at the last gate (Karachi time zone): tf_domain 382, tf_data 490, tf_import 319, tf_ui 821, apps/taskflow 727.

## What works today (headless-verified)

- Desktop shell (navy sidebar, 12 destinations, collapse) and Android shell (bottom nav, More sheet, add button).
- Today on real data; Tasks, Projects, Areas, Tags screens; task form and quick capture.
- Import from the old app's export (plain or gzip): dry run, reconciliation of money to the paisa against the old app's own balance math, all-or-nothing run, re-import creates no duplicates, owner override only as a deliberate second confirmation.
- Export back to the old app: merge-safe file, checked against the old app's own import logic (merge leaves every table the file does not contain untouched; replace would wipe them, so the file name and a confirm step say MERGE-ONLY).
- Backup, restore (safety backup first, refuses corrupt or newer-schema files), auto-backup every 7 days.
- Delete-undo everywhere it is offered: refuses when anything changed since, never revives a child under a deleted parent, reports what it skipped.
- An end-to-end test covers import, Today, backup, mutate, restore, restart on a real file database.
- Merge gate: `tool/gate.sh` (run before every push to main). Rendered screens: `docs/screenshots/p0/`.

## Needs the owner

1. **GitHub Actions does not run.** Jobs fail in 2 seconds with no runner assigned, which is usually a billing or spending-limit block (Settings, Billing and plans, Actions). Until fixed, CI has never run on any of this work, including the Windows MSIX and Android APK jobs. Local `tool/gate.sh` is the only check.
2. **Run the importer on a real export.** Use `tool/inspect_export.dart` first (prints structure only, no values) and share its output if anything looks off. The old app was never published and the owner is its only user, so this one file is the only real test data.
3. **Device checks** in `docs/handoff/OWNER-CHECKLIST.md`: install the test MSIX, native file pickers, notifications with the app closed, importing the exported file into the old app on a throwaway profile in MERGE mode first, the Android build.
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
- Windows toast with the app closed and Android exact alarms are unverified (spike code and fake-scheduler tests only).
- Small known gaps: tag-undo reads its "before" snapshot outside the transaction; an edited recurring occurrence loses its assignee override on export; pasting multi-line text through the soft keyboard or context menu joins the lines (Ctrl+V is handled); the Tasks "created" sort uses recently edited, and filters are remembered for the session only.
- Sync (P2) is where the largest unproven design risk sits; nothing in P0 or P1 depends on it.

## Working notes for the next session

- Merging lanes by hand tripped the gate four times, always on the same few shared files: the l10n file (merge by key; if one side deleted a key and the other did not change it, the deletion wins; regenerate the generated l10n files), the icon registry, redundant `drift` imports (tf_data re-exports `Value`), and tests that expected placeholder screens that a lane replaced. Check those first.
- Run `tool/gate.sh` chained to the push (`gate && git push`) in a background command so completion wakes the session; do not run lane test suites in parallel on the 4-core box.
- Plans: `docs/superpowers/plans/` (start with the master plan). Decisions and deviations: `DECISIONS.md`, `DEVIATIONS.md`. Per-phase progress: `P1-progress.md`.
