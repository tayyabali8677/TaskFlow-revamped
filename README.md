# TaskFlow 2

A local-first personal operating system for **Windows** and **Android**, built in Flutter.

A ground-up rebuild of [TaskFlow](https://github.com/tayyabali8677/taskflow) (Next.js / React / Capacitor). The original repository is **read-only reference material** and stays intact and deployable.

---

## Status: specification stage

**No application code exists yet. This is deliberate.**

| Stage | State |
|---|---|
| Audit of the original app | Complete |
| Stage A: platform and architecture decisions | **Frozen** |
| Stage B: screen, component and overlay specification | **Frozen** |
| Reference-image design | **In progress** |
| Phase 0: foundations | Not started |

The next artefact is a set of approved reference images. Those images become the visual source of truth, and `tf_ui` and the screens are built to match them rather than improvised.

---

## What is in here

```
docs/
  specs/     Frozen Stage A/B specification. The contract.
  design/    Reference images. The visual source of truth. Currently empty.
```

Nothing else yet. No `pubspec.yaml`, no Dart, no Flutter scaffold. Those arrive in Phase 0, after the reference images are approved.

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

## Open by decision

Two items are unresolved on purpose. They are not gaps.

1. **The feature cut list.** 20 features from the original app are proposed for removal and await a ruling item by item. Until then every one of them is specified and in scope.
2. **The information architecture.** Navigation is an *output* of the Desktop Shell and Android Shell designs, not an input to them. No document assumes a navigation structure.

---

## Relationship to the original repository

[`tayyabali8677/taskflow`](https://github.com/tayyabali8677/taskflow) is the functional specification and the behaviour reference. It stays intact so both versions can run side by side during development, behaviour can be compared, overlooked logic can be recovered, and the rebuild can be abandoned safely if needed.

It is never modified. No code is ported from it. Intended behaviour is preserved; implementation details are not.
