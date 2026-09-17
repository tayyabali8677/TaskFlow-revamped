# TaskFlow Roadmap

Date: 2026-09-17
Status: **Adopted.** Pressure-tested by an LLM council (five advisors, anonymised peer review, chairman synthesis), then finalised by owner decisions recorded in §6.

---

## 1. The organising principle

**Progress is measured by what you have stopped using in the old web app, not by screens built.**

The first draft of this roadmap followed the spec's feature areas (tasks, time, habits, notes, money). The council rejected that ordering unanimously: a rebuild organised by feature area reaches "parity" only after dozens of screens, and parity with a working tool is where rebuilds die. Each phase below instead ends when a real area of daily use has moved over and the old app has gone unopened for that area.

### The fact that shaped the order

The old TaskFlow (`tayyabali8677/taskflow`) has **no backend and no cross-device sync.** It stores everything locally per device in Dexie (IndexedDB, about 45 tables). Its `src/lib/sync/` folder is export, import, ICS export and a weekly `.taskflow.gz` auto-backup, nothing more. Android reminders use `@capacitor/local-notifications`.

Two consequences:

- **A Flutter app without sync is not a regression.** Every device already holds its own copy today. Sync is therefore not a switching prerequisite.
- **A Flutter app without backup would be a regression.** The old app already exports, imports and auto-backs-up. Backup ships in P0, before any real use.

---

## 2. Phases

| Phase | Name | Exit criterion |
|---|---|---|
| **P0** | Scaffold and import | Real export imports with matching counts; re-import creates zero duplicates; backup restore is identical |
| **P1** | Daily driver | Tasks area of the web app unopened for 14 days on the main PC |
| **P2** | Sync proof | Scripted conflict test loses zero edits; 7 days on all 3 devices loses nothing |
| **P3** | Time | Calendar, planning and focus areas unopened in the web app for 14 days; their tables sync |
| **P4** | Habits and reflection | That area unopened for 14 days; its tables sync |
| **P5** | Notes and knowledge | That area unopened for 14 days; its tables sync |
| **P6** | Money | That area unopened for 14 days; imported balances reconcile to the paisa; its tables sync |
| **P7** | Extended | All 20 locked features built, each with a written acceptance test and 7 days of real use |
| **P8** | Retirement | Web app unopened for 30 days; every table syncs; web app kept read-only as fallback |
| **P9** | Ship-ready | Set at the moment the sell/don't-sell decision is made (§6) |

P4, P5 and P6 may be reordered by whichever area hurts most at the time. P0–P3 and P7–P9 keep their order.

### P0 — Scaffold and import (~2 weeks)

- **App scaffold** — `apps/taskflow` + `tf_ui` (all 22 components) + Today on real data + MSIX build in CI. Spec: [`superpowers/specs/2026-09-17-app-scaffold-design.md`](superpowers/specs/2026-09-17-app-scaffold-design.md) (approved).
- **i18n setup, no translations.** ARB files and `context.l10n` from the first widget, English only. Retrofitting localisation onto 96 finished screens is the expensive path.
- **Re-runnable importer** from the old app's full JSON export (`AppData`, produced by its `exportAppData()`):
  - idempotent, keyed on the old app's record ids, so running it twice creates nothing new;
  - maps old records into valid domain objects: ledger entries, HLC stamps, recurrence rules, streak history;
  - emits a **reconciliation report** — record counts per table, and for finance, account balances.
- **Flutter export and auto-backup**, matching what the old app already offers.
- **Two notification spikes only:** a scheduled Windows toast that fires while the app is closed (MSIX package identity), and an Android local notification. No FCM — see §4.
- **Not in P0 any more:** the remaining ~23 tables (each arrives in the phase that uses it) and the distraction-blocker and voice-capture spikes (moved to P7).

### P1 — Daily driver (~3 weeks)

Inbox, basic capture form, task list view, task detail and form, projects and areas, tags, recurrence UI, local reminders, command palette, and **export back to the old app's format** (the way out if the rebuild stalls).

Deliberately deferred to P3: board and table views, natural-language capture parsing.

**Kill rule:** if P1's exit criterion is not met within **8 working weeks of starting the app scaffold**, freeze the rebuild and stay on the web app. Declared exam pauses (§5) do not count toward the 8 weeks.

### P2 — Sync proof (~2 weeks)

Narrow on purpose: **tasks and projects only**, across two PCs and the Android phone.

- **Field-level merge,** not whole-row last-writer-wins. Row-level LWW silently loses a concurrent edit to a different field.
- Tombstone garbage collection running for real, not just tested.
- **Schema-version refusal:** a device on an older app version must not push old-shape data. MSIX and APK builds will not update on the same day.
- A transport that works from inside China (§4).

Why here and not last: the sync-ready schema (`04-SYNC-READINESS.md`) is a design nobody has run. Finding an HLC or tombstone flaw with 20 tables built is cheap; finding it with 40 is not. And sync is the clearest thing the old app cannot do at all.

From P3 onward, **every phase extends sync to its own tables** as part of its exit criterion.

### P3 — Time

Calendar week and month, daily plan and time blocking, focus hub and floating focus widget, task board and table views, natural-language capture.

### P4 — Habits and reflection

Habits, routine, daily ritual, wellness trackers, weekly review, goals and milestones.

### P5 — Notes and knowledge

Notes, note editor, version history, reading list, templates.

### P6 — Money

Accounts, transactions, transfers, budgets, savings goals, debts, receipt vault, statements, finance analytics. The ledger domain layer (`tf_domain`) already exists and is tested; this phase is its UI and import reconciliation. **Imported balances must match the old app exactly, to the paisa.**

### P7 — Extended

All 20 features from the audit's cut list, **none cut** (`00-STAGE-A-DECISIONS.md` §2.1), plus the other extended screens: RPG and progression, analytics, automations, dashboard customisation, student mode, sprints, the three canvases (spatial, node graph, time axis), distraction blocker, voice capture, focus audio. The distraction-blocker and voice-capture feasibility spikes run at the start of this phase.

Placed **before** retirement by owner decision (§6): the web app is not retired while any feature it offers is missing from Flutter.

### P8 — Retirement

Sync covers every table. The web app is switched to read-only and kept as a fallback, not deleted.

### P9 — Ship-ready

Translations into the remaining four languages (setup already done in P0), accessibility audit, golden tests against approved Flutter screens, MSIX release, APK release, and a Play Store release only if the distribution decision in §6 changes.

---

## 3. Running two apps at once

For every phase from P1 to P8, both apps are in use. These rules keep the data honest:

1. **One owner per area.** When an area moves to Flutter, that area of the web app is treated as read-only. No area is ever edited in both.
2. **Import is re-run, not run once.** Until an area moves, new data keeps landing in the old app. The P0 importer is idempotent precisely so it can be re-run before each area moves.
3. **Every import is reconciled.** Counts per table, and balances for finance. A mismatch blocks the move.
4. **There is always a way back.** P1 ships export to the old app's format. The old app is never deleted, only made read-only in P8.

---

## 4. China constraints

The primary user lives in China. These are design constraints, not afterthoughts:

- **No dependency on Google Play Services or FCM.** All reminders are local notifications, on both platforms.
- **Android ships as a sideloaded APK.** A Play Store release is not assumed (§6).
- **Sync transport must work from inside China.** Hosted services that are slow or blocked there are ruled out. Choosing the transport is the first question of the P2 spec.

---

## 5. Surviving interruptions

MBBS exams and MDCAT season will stop work for weeks at a time. The roadmap is built to survive that:

- **Work in 1–2 week slices, each leaving the app usable.** A phase is never paused half-built in a state that breaks daily use.
- **Pause checklist**, run before any planned break:
  1. A handoff note in the repo: current phase, what is done, what is next, anything half-finished.
  2. Every spec's status updated (draft, approved, in progress, done).
  3. Flutter, Dart and Drift versions pinned, so returning does not start with an upgrade.
  4. A fresh backup exported from both apps.
- **Declared pauses** stop the P1 kill-rule clock (§2, P1). A pause is declared by writing its start date in the handoff note.

---

## 6. Decisions recorded while adopting this roadmap

Made 2026-09-17, after the council reopened four locked decisions openly rather than letting them slip quietly.

| Decision | Ruling |
|---|---|
| Roadmap structure | **Council's restructure adopted as recommended**, including migration-driven phases, importer and backup in P0, sync proof as P2, and the P1 kill rule. |
| Five UI languages | **Setup in P0, translations in P9.** All strings are localisable from the first widget; the product is English-only until ship-ready. The Stage A ruling that v1 ships in five languages stands — v1 is P9. |
| The 20 locked features | **Built before retirement.** Extended (P7) comes before Retirement (P8). None are cut. |
| Android distribution and selling | **Sideloaded APK; selling stays undecided until Retirement (P8).** The Play Store and a student edition are decided then, with real usage behind the decision. |

### Rejected by the council

- **A "Titan Planner" student edition, a 100-student beta, LMS integration and a local MCP server during the rebuild.** Every reviewer judged it scope growth on an unfinished rebuild. It can be reconsidered at the P8 decision point.
- **Using the old web app's backend as the sync hub.** Proposed by several reviewers; impossible, since the old app has no backend.

---

## 7. How each phase gets built

Every phase follows the same cycle, the one already used for the app scaffold:

1. `superpowers:brainstorming` → a design spec in `docs/superpowers/specs/`, approved by the owner.
2. `superpowers:writing-plans` → an implementation plan.
3. Build in 1–2 week slices, each with passing tests and a usable app.
4. Phase ends only when its **exit criterion** is met in real use — not when the code is written.

A phase may be split into several specs (P0 is at least three: app scaffold, importer and backup, notification spikes).
