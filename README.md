# TaskFlow

A local-first personal operating system for **Windows** and **Android**, built in Flutter.

A ground-up rebuild of [TaskFlow](https://github.com/tayyabali8677/taskflow) (Next.js / React / Capacitor) — same product name, new codebase. The original repository is **read-only reference material** and stays intact and deployable; where this README or the specs need to distinguish them, the rebuild is "TaskFlow" (this repo) and the source is "the old app" or "the original repository".

---

## Status: Phase 0 in progress

**The plan from here is [`docs/ROADMAP.md`](docs/ROADMAP.md):** ten phases (P0–P9), each ending when an area of daily use has actually moved off the old web app, not when its screens exist.

| Stage | State |
|---|---|
| Audit of the original app | Complete |
| Stage A: platform and architecture decisions | **Frozen, fully resolved** (including information architecture) |
| Stage B: screen, component and overlay specification | **Frozen** |
| Reference-image design | **Complete — 65 of 65 images landed** |
| Design tokens | **Written** — `docs/design/TOKENS.md` |
| Roadmap | **Adopted** — `docs/ROADMAP.md` |
| P0: scaffold and import | **In progress.** `tf_domain` and `tf_data` (task-core repositories) built and tested; app scaffold spec approved; importer/backup and notification spikes not yet specced |

All 65 reference images are approved and in `docs/design/` — foundations, both shells, every core and structurally-unique screen, the system/overlay/pattern boards, the three canvas patterns, and 10 extra screens beyond the original spec. `docs/design/TOKENS.md` extracts the exact colour, type, spacing, radius, elevation and component values from them. `tf_ui` and the screens are built against the tokens and the approved direction, not improvised. See `docs/design/README.md` for the full picture, including a few open gaps (motion, icon set) still owed before implementation.

---

## What is in here

```
docs/
  ROADMAP.md           Phases P0–P9, exit criteria, decisions. The plan.
  specs/               Frozen Stage A/B specification. The contract.
  design/              65 approved reference images plus TOKENS.md.
  superpowers/specs/   Per-phase design specs.
packages/
  tf_domain/           Pure Dart rules: money, dates, HLC, recurrence, streaks, ledger.
  tf_data/             Drift schema v1, sync enforcement, task-core repositories.
tool/                  verify_tokens.py (contrast checks, run in CI).
```

No Flutter app yet. `apps/taskflow` and `packages/tf_ui` arrive with the P0 app scaffold.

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
