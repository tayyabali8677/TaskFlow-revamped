# TaskFlow

A local-first personal operating system for **Windows** and **Android**, built in Flutter.

A ground-up rebuild of [TaskFlow](https://github.com/tayyabali8677/taskflow) (Next.js / React / Capacitor) — same product name, new codebase. The original repository is **read-only reference material** and stays intact and deployable; where this README or the specs need to distinguish them, the rebuild is "TaskFlow" (this repo) and the source is "the old app" or "the original repository".

---

## Status: P0 complete, P1 in progress

**The plan is [`docs/ROADMAP.md`](docs/ROADMAP.md)** (ten phases, P0 to P9, each ending when an area of daily use has actually moved off the old web app). **The build plan is [`docs/superpowers/plans/2026-11-01-MASTER-PLAN.md`](docs/superpowers/plans/2026-11-01-MASTER-PLAN.md)**, with one detailed plan per phase beside it. **Where things stand right now is [`docs/handoff/STATUS.md`](docs/handoff/STATUS.md).**

| Stage | State |
|---|---|
| Specs, design references, tokens, roadmap | Frozen and complete |
| P0: scaffold and import | **Built and tested.** App shell (desktop and Android), Today on real data, full importer with reconciliation, backup and restore, notification spikes, CI. Owner checks on real devices and a real export are listed in `docs/handoff/OWNER-CHECKLIST.md` |
| P1: daily driver | **In progress.** Data layer, design system and app plumbing are done. Task list, forms, capture, projects, areas, tags, reminders, export back to the old app and importer v2 are being built |
| P2 to P9 | Planned in detail, not started |

Run everything the merge gate runs with `tool/gate.sh` (format, analyze and test every package; `--large` adds the tests tagged `large`, the large-database migration, about a minute). The cloud box needs Flutter on `PATH`.

---

## What is in here

```
apps/
  taskflow/            The Flutter app: shells, routing, Today, Settings (import, backup, restore).
packages/
  tf_domain/           Pure Dart rules: money, dates, HLC, recurrence, smart views, reminder planner, ledger.
  tf_data/             Drift schema v3, sync enforcement, repositories, backup and restore.
  tf_import/           Reader, mappers and pipeline for the old app's export, with reconciliation.
  tf_ui/               Design system: tokens, theme, components, overlays, pickers, task row.
docs/
  ROADMAP.md           Phases P0 to P9, exit criteria, decisions. The plan.
  specs/               Frozen Stage A/B specification. The contract.
  design/              65 approved reference images plus TOKENS.md.
  superpowers/plans/   The master plan and the per-phase build plans.
  handoff/             STATUS, OWNER-CHECKLIST, DECISIONS, DEVIATIONS, per-phase progress.
  screenshots/         Rendered screens from the real app, refreshed by a test harness.
tool/                  gate.sh (the merge gate) and verify_tokens.py (contrast checks).
```

---

## The specification

Read in this order.

| Doc | What it settles |
|---|---|
| [`00-STAGE-A-DECISIONS.md`](docs/specs/00-STAGE-A-DECISIONS.md) | Targets, architecture, platform rulings. What is locked and what is deliberately open |
| [`01-SCREEN-INVENTORY.md`](docs/specs/01-SCREEN-INVENTORY.md) | 96 screens and 12 non-route states. Data, interactions, states, platform differences |
| [`02-COMPONENT-INVENTORY.md`](docs/specs/02-COMPONENT-INVENTORY.md) | 73 components and every state each one needs designed |
| [`03-OVERLAYS-RESPONSIVE-PLATFORM.md`](docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md) | 88 overlays, breakpoints, desktop vs Android rules, canonical state definitions |
| [`04-SYNC-READINESS.md`](docs/specs/04-SYNC-READINESS.md) | Identity, change tracking, tombstones, conflict classes, the immutable finance ledger. Binding on schema v1 |

These are **frozen**. They change only by explicit owner decision, recorded as a revision in the document.

---

## Architecture

Locked in Stage A.

| Layer | Choice |
|---|---|
| Framework | Flutter |
| State | Riverpod 3, code generation, `AsyncNotifier` |
| Database | Drift over SQLite, foreign keys enabled, strict transactions |
| Routing | GoRouter, `StatefulShellRoute.indexedStack` |
| Domain | `tf_domain`, pure Dart, zero Flutter imports |
| Data | `tf_data`, the only thing features may call for persistence |
| Design system | `tf_ui`, no business logic |

```
packages/
  tf_domain/   Pure Dart. Entities, value objects, rules. 90% coverage floor.
  tf_data/     Drift, DAOs, repositories, migrations.
  tf_ui/       Design system. Tokens, theme, components.
apps/
  taskflow/    Features, routing, DI, shell, platform code.
```

**The rule that keeps it clean:** widgets never touch Drift, and a feature never imports another feature. Enforced by `custom_lint`, not by discipline. The original app's central failure was 101 components querying the database directly.

### Non-negotiables

- **Money is integer minor units.** `double` is banned in finance.
- **`LocalDate` is a distinct type from `DateTime`.** Calendar dates and instants never mix.
- **Derived values are computed, never stored and synced.** Balances, streaks, XP totals.
- **Money records are immutable.** Correct, reverse and void. Never mutate a ledger fact.
- **Deletion is soft.** Physical cascade is reserved for tombstone garbage collection.

---

## Platform decisions

| | |
|---|---|
| Targets | Windows and Android, both first-class |
| Web / PWA | **Not a target.** The original repository remains the web implementation |
| Windows distribution | MSIX primary. Portable optional, later |
| Windows notifications | **Real native notifications.** Full parity with Android, never in-app only |
| Working data | App-managed internal storage on both platforms |
| User-chosen paths | Export and backup only |
| Desktop windowing | Single window for v1 |
| Cross-device sync | Intended later. **Not built now.** Schema is sync-ready from v1 |

---

## Navigation

Resolved via the Desktop and Android shell designs, as always intended — see `docs/specs/00-STAGE-A-DECISIONS.md` §2.2 (revision 4). Desktop keeps a full 12-item sidebar; Android surfaces a 5-slot bottom nav (Today, Tasks, Calendar, Focus, More) with Focus promoted to a primary destination and everything else behind "More". Deliberate per-platform divergence in depth, not destination set.

---

## Relationship to the original repository

[`tayyabali8677/taskflow`](https://github.com/tayyabali8677/taskflow) is the functional specification and the behaviour reference. It stays intact so both versions can run side by side during development, behaviour can be compared, overlooked logic can be recovered, and the rebuild can be abandoned safely if needed.

It is never modified. No code is ported from it. Intended behaviour is preserved; implementation details are not.
