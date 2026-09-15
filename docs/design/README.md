# Reference Images

**The visual source of truth for TaskFlow 2.**

Approved images placed here are contracts, not suggestions. Implementation matches them rather than improvising. Golden tests are written against them, so a screen that drifts from its reference fails CI.

Currently empty. Design is in progress.

---

## What belongs here

Only **approved** images. Work in progress lives elsewhere until it is signed off.

## Naming

```
docs/design/
  foundations/
    colour-light.png
    colour-dark.png
    type-scale.png
    spacing-radius-elevation.png
    motion.png
    focus-ring.png
  components/
    C-01-button--light.png
    C-01-button--dark.png
    C-55-task-row--desktop-light.png
    C-55-task-row--android-dark.png
  screens/
    S-01-today--desktop-light.png
    S-01-today--desktop-dark.png
    S-01-today--android-light.png
    S-01-today--android-dark.png
  overlays/
    O-02-destructive-confirm--desktop-light.png
  shell/
    desktop-shell--sidebar-expanded.png
    android-shell--bottom-nav.png
```

Pattern: `<id>-<slug>--<platform>-<theme>.png`

The id ties the image back to its spec entry. `S-` and `ST-` from `01-SCREEN-INVENTORY.md`, `C-` from `02-COMPONENT-INVENTORY.md`, `O-` from `03-OVERLAYS-RESPONSIVE-PLATFORM.md`. Keep the ids exact so the mapping stays mechanical.

Platform is omitted when the design is genuinely identical on both. It is required for the 13 screens listed in `03` section 7.5 that need structurally different designs.

---

## Coverage required per item

From `02-COMPONENT-INVENTORY.md` section 10:

1. Every state listed in the spec entry
2. Light and dark
3. Comfortable and compact, where density-sensitive
4. Desktop and Android, where behaviour differs
5. **Overflow and truncation** — long titles, many tags, large numbers
6. Smallest and largest size the item must handle

Point 5 is the one most often skipped and it causes the most implementation guesswork. A task row with a 200-character title and 12 tags is a real case and needs a defined answer.

---

## Order

Per `03-OVERLAYS-RESPONSIVE-PLATFORM.md` section 9.

| Wave | Contents |
|---|---|
| 1 | Foundations: colour, type, spacing, motion, focus, icons |
| 2 | Primitives, form controls, the task row, empty/error/loading patterns |
| 3 | **Desktop Shell and Android Shell. The IA is decided here.** |
| 4 | Today, task workspace, task detail, quick capture, inbox, search |
| 5 | Calendar week and month, daily plan, recurring rule form |
| 6 | Habits, routine, focus and its notification surfaces |
| 7 | Finance dashboard, transactions, transaction form, budgets, debts |
| 8 | Everything remaining, in phase order |

Waves 1 and 2 do not depend on the IA, so they can start immediately.

---

## Before designing a screen

Read its entry in `../specs/01-SCREEN-INVENTORY.md` first. Each entry lists the data available, every interaction, all four state categories, both platform behaviours and the overlays involved.

Two things to keep in mind:

**Data lists are availability inventories, not layouts.** Especially S-01 Today. The design decides what is primary, what is secondary, what is configurable and what is hidden. Showing everything at once is the failure being corrected.

**Empty states come in five kinds.** First-use, no-results, all-done, not-configured, unavailable. They are not interchangeable. "You finished everything" and "nothing matches your filters" must feel different.
