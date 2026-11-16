# Status

Updated 2026-11-16 (end of P17). P0 to P7 and P9 to P16 are built, audited and gated on `main`: the final full gate (gate 106) passed on `2e894a9`, together with the full overflow sweep (42 cases, 7 languages). P17 fixed the small leftovers (drawer predictive back, reduced-motion back visual, weekly review follows the first day of the week, uncategorised drill-down, payee grouping) and ran a visual audit of every screen (`docs/audit/p17-ui-audit.md`, shots in `docs/screenshots/p17/`): shared page header, clearer text buttons, compact Today and Calendar phone headers, system navigation bar clearance for sheets (found on a real phone). Open audit items are listed in that file (text fields look top-aligned in headless renders: check on a phone). P16 closed every leftover: heatmap focus minutes, finance trends depth, statements as recorded, week start setting, Today now line and planned focus, capture defaults, starter templates, fewer settings up front, scheduled blocking, voice models for zh, es, ar, the ninth theme Hero, FAB hide on scroll, predictive back, strike-through sweep, theme screenshots (`docs/screenshots/p16/`) and the `copper*` to `accent*` token rename. What is left is owner-only: device checks (voice, blocker, scheduled blocking, predictive back), translation review, the Urdu voice model decision, signing keys, GitHub Actions billing, golden approval, publishing `version.json`. Run log: `docs/handoff/AUTONOMOUS-RUN.md`.

What is left after that is owner-only: translation review, signing keys, GitHub Actions billing, device checks (now including voice, the blocker and the themes on a real screen), golden approval and publishing `version.json` with releases (see `OWNER-CHECKLIST.md`, sections S, V and "Before v1").

## Where we are

| Phase | State |
|---|---|
| P0 Scaffold | Done. Needs owner checks on real devices. |
| P1 Daily driver | Done, hardened (360 px, 2x text, semantics, retry states). |
| P2 Sync | Built and gated. **Not proven on real devices.** Needs the owner's 3-device run and OK on 3 decisions (below). |
| P3 Time | Done, hardened. Android foreground service has **never run on a device**. |
| P4 Habits, wellness, goals, rituals | Done and audited (5 bugs fixed). |
| P5 Notes, reading list, templates | Done and audited (13 bugs fixed). Editor uses flutter_quill 11.5.1. Not run on a device: Android IME, Windows shortcuts, FTS5 trigram search on both platforms (see OWNER-CHECKLIST section P). |
| P6 Money | Done and audited: accounts, transactions, transfers, dashboard, budgets, savings, debts, receipts (schema v8). 11 bugs fixed in the data audit. Receipts and ledger rules need real-device checks. |
| P7 Extended | Screens, engines and data on `main` (schema v9): custom fields, people and votes, Eisenhower, sprints, Gantt, mind map, dependencies, whiteboard, knowledge graph, analytics, automations, RPG progression, dashboard, student mode, onboarding modules, export and print outputs. Game and automation audit done. Canvas and graph audit running. Census gaps S-04, S-12, S-14, S-20, S-23, S-68, S-69, ST-11 went to the owner list as T45-a to T45-h; all are built since P15. |
| P9 Ship-ready | Built and gated, except owner items. Five languages (en, ur, zh-Hans, ar, es; the four translations are machine, unreviewed) with a Language and Number format setting, RTL layout pass (Gantt axis not mirrored, P9-R2), folded search for Arabic, Urdu, Chinese and Spanish (schema v10), locale collation and formats, large-data budgets, accessibility audit and fixes (docs/a11y), text-size and long-string sweep, release pipelines for Windows and Android (never run in CI), pre-update backup, final cross-phase audit (docs/handoff/P9-final-audit.md), docs (README, docs/user-guide.md, docs/handoff/P9-ship-report.md). **Design pass (2026-11-14, owner request: colours dull, wants better design, screens, animations):** audit with all design skills (docs/handoff/P9-design-audit.md), new Tidewater palette in light and dark (teal, mint-white, light sidebar; TOKENS.md revised, tool/verify_tokens.py covers 279 pairs), Today in two columns, styled action rows and a Filters sheet on Android Tasks, distinct empty states, two-column onboarding, motion (page transitions, list enter and exit, task-complete tick, press feedback, number tweens, chart draw-in; TOKENS 17.7), charts with one lead colour. Not built: golden screenshot tests (need the owner approval flow), notification text in the chosen language (P9-N1), Gantt RTL mirroring, hiding the FAB on scroll, predictive back, the copper* to accent* rename in Dart (names kept, values changed). |
| P8 Old app retirement | Dropped. The old app has no real data. |
| P10 Theme engine | Built, gated (gate 103). `TfPalette` registry, theme preference separate from light and dark, Appearance picker grouped by character, `tool/verify_tokens.py` checks every pair of every palette in light and dark (TOKENS.md section 21). |
| P11 Fonts and themes | Built, gated (gate 103). Eight themes: Grove (default), Alpine Ledger, Velvet Graphite, Ember Moss, Kiln, Etch, Tidewater, Classic. Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display bundled; a `TfSymbols` subset for the rupee signs; a signal colour with a source-scanned allow-list. |
| P12 Today v2 | Built, gated (gate 103). Lead card with a segmented ring, schedule, focus, mini calendar, habits, projects and money panels; Simple, Balanced (default), Full dashboard and Custom layouts; bigger priority and status pills. Screenshots in `docs/screenshots/p12/`. |
| P13 UX pass | Built, gated (gate 103). Smart defaults, onboarding progress from real choices with a live look step, honest backup-age notice, streaks from Day 1, anchored amounts, progressive disclosure, reworded strings. |
| P14 Verification | T01 (theme matrix) done in lane H: `apps/taskflow/test/theme/` walks every P12, P13 and P15 screen in all eight themes, light and dark, at 360 px with 2x text (framework errors, text contrast, labelled tap targets; a broken palette proves it fails), plus per-theme overflow and guideline subsets on five key routes. It found and fixed one layout defect (Saved views sheet inset and row alignment). Candidate screenshots in Grove, Etch and Tidewater: `docs/screenshots/p14/`. T02 to T04 are lane I. |
| P15 Old-version gaps | Built. T01 to T12 gated (gate 103). Logbook, Today's note, Saved views, Schedule, year heatmap, monthly statements, finance trends, guided tour, update check, offline voice input (Android) and app blocking (Android). Voice, blocker and the update check against a real release are device-bound and **not proven on a phone**. The census has no gaps left (`docs/specs/coverage.txt`, `P7-census.md`). |

### What each finished phase contains

- **P1:** Tasks list (smart views, filters, grouping, sorting, bulk actions, guarded undo), task form and quick capture, task detail, Inbox triage, Projects, Areas, Tags, recurrence (rule form, rule list, occurrences in lists), reminders (list, notification settings, quiet hours, test notification), command palette and search (Ctrl+K, Android search route).
- **P2:** field-level merge engine with a simulator that checks convergence and zero loss (also on real SQLite), capture triggers, transports (shared folder, same Wi-Fi over HTTP, LAN discovery), AES-GCM with a pairing code, garbage collection, Sync settings screen (`/settings/sync`).
- **P3:** time logic and natural-language parser, Calendar week and month, Daily plan, Energy zones, Tasks board and table, quick capture with parse chips, focus timer (hub, history, floating bar, phase-end alert), Android foreground service for a running session.
- **P4:** Habits (list, detail, challenges, skip, backfill), Routine (and a Today card), Wellness hub (mood, sleep, gratitude, water, steps, weekly report), Goals with key results, Milestones, Daily ritual wizard, Weekly review.

Automated tests at the last full gate (Karachi time zone): tf_domain 2101, tf_sync 377, tf_data 1185, tf_import 319, tf_ui 996, apps/taskflow 2085. Run `tool/gate.sh` for current numbers.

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
