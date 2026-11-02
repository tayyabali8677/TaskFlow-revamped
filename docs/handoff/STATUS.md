# Status

Updated 2026-11-02 (the owner was away; work ran unattended). P1 and P2 built, P3 about half built, P4 to P6 started (domain logic done). Update it at the end of every working session.

## Where we are

- **P0 (scaffold and import): built and tested.** Needs the owner's checks on real devices and a real export (below).
- **P1 (daily driver): built.** On main and gated: schema v3, all repositories, smart views, the reminder planner and reconciler, the whole design system, the app plumbing, and these screens and services:
  - Tasks list with smart views, filters, grouping, sorting and bulk actions, with undo that skips rows that changed
  - Task form and quick capture, saved in one transaction
  - Task detail (drawer on wide windows, page on narrow) and Inbox triage with keyboard and swipe
  - Projects, project detail, areas, tags, tag merge, with safe delete-undo
  - Recurrence: rule form, rule list (reached from a link beside the Tasks title), occurrences in Today and Tasks with skip, move and put back
  - Reminder scheduling and reconciling behind a notification abstraction (Windows toast, Android alarms; the fake scheduler in tests)
  - P1-T25 hardening: every P1 screen is tested at 360 px wide and 2x text scale on both platform kinds (plus dark theme and empty data), has no unnamed interactive control in its semantics tree, tabs in reading order, and shows a retry (never the exception text) when a load fails.
- **Reminders and search:** a Reminders screen (Settings, Reminders: list, change, cancel, test notification) and Notification settings (permission, quiet hours, default time, per-platform advice) are built. The command palette (Ctrl+K, Android search route) searches tasks, projects, areas, tags and commands. Not verified on a real device: opening Android system pages, notifications with the app closed.
- **P2 (sync): built, gated, not proven on real devices.** On main: the merge engine (field-level, property-tested), a simulator that checks convergence and zero loss over thousands of seeded runs (also on real SQLite databases), schema v4 capture triggers (audited, 4 bugs fixed), transports (shared folder, same Wi-Fi over HTTP, LAN discovery), AES-GCM encryption with a pairing code, garbage collection of deleted rows, and a Sync settings screen (`/settings/sync`: set up, pair, status, diagnostics). The real-device proof (3 devices, 7 days) is the owner's: `docs/runbooks/p2-sync-proof.md` and the checklist, sections G to I. Needs the owner's OK: task-number prefix change, deterministic task-tag ids, wider sync scope (see DECISIONS.md).
- **P3 (time): about half.** On main: time logic and natural-language parser (tf_domain), time components (tf_ui), schema v5 (focus sessions, energy zones, scheduling) with repositories and sync, Calendar week and month, Daily plan, Energy zones. Left: board and table views, capture with parse chips (in progress), focus timer and hub, Android foreground service, floating widget, hardening.
- **P4 to P6:** domain logic on main (habit statistics, notes logic, money and ledger extension, finance calculators; the money code was audited, seven bugs fixed). Data layers for P4 (schema v6) and P5 notes, reading list and templates (schema v7: `docs/handoff/P5-progress.md`, editor decision `docs/handoff/P5-T01-editor-decision.md`) are built and synced in the real-SQLite simulation. P5 screens and the editor widget are not started.
- **P3 (time): built, hardened, not proven on devices.** Time logic and parser (tf_domain), time components (tf_ui), schema v5 with repositories and sync, Calendar week and month, Daily plan, Energy zones, Tasks board and table, quick capture with parse chips, the focus timer (controller, hub, history, floating bar, phase-end alert) and, new, the Android foreground service for a running session (`flutter_local_notifications`' service, type `specialUse`, Pause/Resume/End buttons; only the Dart side and the manifest are tested, the native side never ran). P3-T18 added 129 hardening tests under `apps/taskflow/test/hardening/p3_*` (360 px, 2x text, both platforms, light and dark, unnamed controls, Tab order, retry states) and fixed six bugs they found (calendar week overflow on phones, table tags cell overflow, a Tab trap on the empty toast region, board, week-grid and energy-zones Tab order); see `P3-progress.md`. Left for the owner: `OWNER-CHECKLIST.md` sections J to O, then the 14-day use criterion. Known: the desktop top bar's New button is the last Tab stop of each page.
- **P4 to P6:** domain logic on main (habit statistics, notes logic, money and ledger extension, finance calculators; the money code was audited, seven bugs fixed). Data layer for P4 in progress. Screens not started.
- **P7, P9:** planned, not started. P8 is dropped (old app has no data).

Automated test counts at the last full gate (before wave two and T25; rerun `tool/gate.sh` for current numbers): tf_domain 382, tf_data 490, tf_import 319, tf_ui 821, apps/taskflow 727. T25 added 73 widget tests under `apps/taskflow/test/hardening/`, run singly, not yet through the full gate.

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

1. **GitHub Actions does not run.** Jobs fail in 2 seconds with no runner assigned, which is usually a billing or spending-limit block (Settings, Billing and plans, Actions). Until fixed, CI has never run on any of this work. Local `tool/gate.sh` is the only check.
2. **Device checks** in `docs/handoff/OWNER-CHECKLIST.md` (the P3 ones are sections J to O: foreground service, focus on Windows, calendar and plan, board, table, capture): install the test MSIX, native file pickers, the Android build, and the new section "P1 daily-driver checks on devices" (task capture, reminders with the app closed on Windows and Android, search palette placeholder, recurrence, narrow window, dark mode, TalkBack, largest fonts).
3. **Decisions that change frozen specs** (agents took the default, nothing is final until you agree):
   - Task number prefixes collide about 1 time in 64 per pair of devices (measured). Fix proposed for P2: longer prefix plus deterministic renumbering at merge. See `DECISIONS.md`, "Task number prefix collisions".
   - P2: deterministic ids for task-tag links (amends 04 section 7), and a wider P2 sync scope than "tasks and projects".
   - Reminders default to 09:00 for tasks with a due date but no due time (not in spec 01 S-24).
   - Chinese defaults to Simplified (P9).

**Old app:** the owner says nobody uses it and it holds no real data (2026-11-02). Nothing needs importing. Importer, exporter and backup stay as they are; no more work goes into them. See `DECISIONS.md`.

## Known gaps and risks

- Windows toast with the app closed and Android exact alarms are unverified (spike code and fake-scheduler tests only).
- Small known gaps: tag-undo reads its "before" snapshot outside the transaction; an edited recurring occurrence loses its assignee override on export; pasting multi-line text through the soft keyboard or context menu joins the lines (Ctrl+V is handled); the Tasks "created" sort uses recently edited, and filters are remembered for the session only.
- Sync (P2) is where the largest unproven design risk sits; nothing in P0 or P1 depends on it.

## Working notes for the next session

- Merging lanes by hand tripped the gate four times, always on the same few shared files: the l10n file (merge by key; if one side deleted a key and the other did not change it, the deletion wins; regenerate the generated l10n files), the icon registry, redundant `drift` imports (tf_data re-exports `Value`), and tests that expected placeholder screens that a lane replaced. Check those first.
- Run `tool/gate.sh` chained to the push (`gate && git push`) in a background command so completion wakes the session; do not run lane test suites in parallel on the 4-core box.
- Plans: `docs/superpowers/plans/` (start with the master plan). Decisions and deviations: `DECISIONS.md`, `DEVIATIONS.md`. Per-phase progress: `P1-progress.md`.
