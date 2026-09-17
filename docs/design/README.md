# Reference Images

**The design direction for TaskFlow 2.**

## Status: 62 of 65 landed, 2026-09-17

62 files are in `foundations/`, `shell/`, `screens/`, `boards/`, `canvas/` and `extras/`, picked from an 88-image ChatGPT batch (one best version kept per screen, duplicates and weaker generations discarded). Three items are **not** resolved yet:

- **`shell/SH-02` (desktop compact) and `SH-03` (Android shell) were never generated as their own blank/neutral references.** Every screen so far documents the sidebar and top bar well enough that `SH-01` (a populated Today screen, reused for `S-01`) stands in for now, but a dedicated collapsed-rail and Android-shell reference is still owed before `tf_ui` locks the shell.
- **`extras/EX-03` (Student Mode / Academic Hub) was not generated or filed.** Two candidate images exist outside this repo showing it as a standalone screen, which contradicts the Stage A ruling that student mode is a project template, not its own surface (`../specs/00-STAGE-A-DECISIONS.md` §2.1.1). Needs an owner decision before it's added under any name.
- The 88-image batch was not one consistent brand: dozens of near-identical sidebar/logo/user-name variants appeared across generations. All 62 chosen files land inside one coherent family (dark navy sidebar, copper accent, Tinos serif headings, "PLAN · FOCUS · ACCOMPLISH"-style footer) even though the sample avatar name differs image to image (Jordan Davis, Alex Chen, Jamie Doe, Adeel, ...). Per the direction-not-contract rule above, the name is noise — ignore it when building `tf_ui`. `TOKENS.md` should be written from `F-01` before implementation starts.

---

Approved images define composition, density, hierarchy and character. They are **directional references, not pixel contracts.** Generated images are approximate: hex values, spacing and text drift between generations, so nothing is measured off them.

---

## The chain of authority

```
generated reference image
  -> approved design direction
  -> written design tokens (TOKENS.md, exact values)
  -> implemented Flutter components (tf_ui) and screens
  -> golden tests against those Flutter components
```

| Artefact | Decides | Does not decide |
|---|---|---|
| Reference image | Layout, hierarchy, density, character, which elements are primary | Exact colour, spacing, radius, type sizes |
| `TOKENS.md` | Every exact value: hex, type scale, spacing, radius, elevation, motion | Composition |
| Approved Flutter build | The pixel truth | Nothing upstream |

Golden tests are written against **approved Flutter widgets and screens**, never against these images.

`TOKENS.md` is written once A0 is approved, by extracting and normalising the values the foundation board shows. It does not exist yet.

---

## Starting direction

To be confirmed or corrected at the A0 checkpoint:

- Warm ivory and off-white surfaces
- Deep navy and ink for text and structure
- Restrained copper as the single accent
- Semantic colours for success, warning, danger and info, kept distinct from the accent
- Sharper geometry: small radii, crisp borders over heavy shadows
- Selective serif use for display moments, sans for everything functional, tabular figures for numbers

---

## The plan: 55 images in four gated phases

Each phase is approved before the next is generated. If an A0 decision changes after A1 exists, the affected A1 images are regenerated rather than patched.

| Phase | Images | Gate |
|---|---|---|
| A0 | 6 | Foundations and shells. **The IA is decided here** |
| A1 | 19 | Core product screens. Nothing in B starts until these are consistent |
| B | 25 | Less frequent but structurally unique screens, overlays, system states, Android adaptations |
| C | 5 | Canvas and specialist patterns |

Screens not listed are **derived, not generated**: they reuse a pattern established here and are designed directly in Flutter against the tokens. That covers roughly 50 screens, such as mood, sleep, tags, areas, logbook, accounts and statements.

### A0: Foundations and shells (6)

| # | File | Contents | Spec |
|---|---|---|---|
| 1 | `foundations/F-01-visual-foundation.png` | Colour in light **and** dark with every semantic role, type scale, spacing, radius, borders, elevation, focus ring, contrast notes | `02` tokens section, `03` s8 |
| 2 | `foundations/F-02-core-components.png` | Buttons, inputs, checkboxes, toggles, selects, tabs, chips, nav items, with their states | `02` C-01 to C-24 |
| 3 | `foundations/F-03-domain-components.png` | Task row (including a 200-character title and 12 tags), calendar block, habit row, finance row with money, chart styles, focus timer, RPG card, the five empty-state kinds, error and loading patterns | `02`, `03` s4 |
| 4 | `shell/SH-01-desktop-shell--expanded.png` | Windows shell, sidebar expanded, Today content placeholder | `03` s5, s6 |
| 5 | `shell/SH-02-desktop-shell--compact.png` | Collapsed rail, plus the narrow-window behaviour | `03` s6, ST-10 |
| 6 | `shell/SH-03-android-shell.png` | Android navigation, FAB, top bar, insets | `03` s5, s7.2 |

### A1: Core product screens (19)

| # | File | Screen |
|---|---|---|
| 7 | `screens/S-01-today.png` | Today |
| 8 | `screens/S-02-quick-capture.png` | Quick capture, with natural-language parsing chips |
| 9 | `screens/S-06-daily-plan.png` | Daily plan, time blocking |
| 10 | `screens/S-07-task-workspace-list.png` | Task workspace, list mode |
| 11 | `screens/S-07-task-workspace-kanban.png` | Task workspace, board mode |
| 12 | `screens/S-08-task-detail.png` | Task detail |
| 13 | `screens/S-09-task-form.png` | Task create and edit |
| 14 | `screens/S-21-calendar-week.png` | Calendar week |
| 15 | `screens/S-25-projects.png` | Projects |
| 16 | `screens/S-26-project-detail.png` | Project detail |
| 17 | `screens/S-36-habits.png` | Habits |
| 18 | `screens/S-46-focus-hub.png` | Focus hub |
| 19 | `screens/S-51-notes.png` | Notes |
| 20 | `screens/S-52-note-editor.png` | Note editor |
| 21 | `screens/S-58-finance-dashboard.png` | Finance dashboard |
| 22 | `screens/S-59-transactions.png` | Transactions |
| 23 | `screens/S-77-analytics.png` | Analytics |
| 24 | `screens/S-84-settings.png` | Settings hub, with the appearance section (S-85) open |
| 25 | `screens/S-92-onboarding.png` | Onboarding, first launch (ST-01) |

### B: Structurally unique screens and systems (25)

| # | File | Screen | Why it is generated |
|---|---|---|---|
| 26 | `screens/S-03-inbox.png` | Inbox | Triage interaction |
| 27 | `screens/S-22-calendar-month.png` | Calendar month | Dense month grid |
| 28 | `screens/S-07-task-workspace-table.png` | Task workspace, table mode | Spreadsheet density and interaction |
| 29 | `screens/S-19-recurring-rule-form.png` | Recurring rule form with live preview | Dense conditional form with recurrence logic |
| 30 | `screens/S-54-note-version-history.png` | Note version history | Diff and history pattern |
| 31 | `screens/S-67-receipt-vault.png` | Receipt vault | Image grid inside finance |
| 32 | `screens/S-91-import-conflict.png` | Import conflict resolution | Side-by-side comparison and resolution |
| 33 | `screens/S-11-advanced-filters.png` | Advanced filters plus saved views (S-12) | Query builder |
| 34 | `screens/S-17-eisenhower.png` | Eisenhower matrix | 2x2 grid |
| 35 | `screens/S-29-goals.png` | Goals plus milestones (S-28) | Progress hierarchy |
| 36 | `screens/S-31-weekly-review.png` | Weekly review | Guided retrospective |
| 37 | `screens/S-37-habit-detail.png` | Habit detail and analytics | Streaks and history |
| 38 | `screens/S-40-wellness-hub.png` | Wellness hub | Pattern for mood, sleep, water and gratitude |
| 39 | `screens/S-47-floating-focus.png` | Floating focus widget plus both notification surfaces | Out-of-flow presence |
| 40 | `screens/S-60-transaction-form.png` | Transaction form | Money entry, keypad question |
| 41 | `screens/S-63-budgets.png` | Budgets plus savings goals (S-64) | Limits and progress |
| 42 | `screens/S-70-character.png` | Character and RPG profile | Game layer identity |
| 43 | `screens/S-74-progression.png` | Achievements, records and seasons (S-73, S-76) | Progression pattern |
| 44 | `screens/S-80-automation-builder.png` | Automation rule builder | Trigger, condition, action builder |
| 45 | `screens/S-83-command-palette.png` | Global search and command palette | Keyboard-driven overlay |
| 46 | `boards/BD-01-system-states.png` | Migration, corrupt database, storage full, permission denied | ST-04 to ST-07 |
| 47 | `boards/BD-02-overlays.png` | Confirmations, create and edit dialogs, side panels, context menus | `03` s2.1 to s2.3 |
| 48 | `boards/BD-03-pickers-feedback.png` | Date, time and colour pickers, toast, snackbar, tooltip, banners | `03` s2.3, s2.4 |
| 49 | `boards/BD-04-android-time.png` | Android structures: calendar week, daily plan, energy zones, heatmap | `03` s7.5 |
| 50 | `boards/BD-05-android-work.png` | Android structures: notes, analytics, search, filters, Eisenhower, table, transaction keypad | `03` s7.5 |

### C: Canvas and specialist patterns (5)

| # | File | Covers |
|---|---|---|
| 51 | `canvas/CV-01-spatial.png` | Free spatial canvas: whiteboard (S-55) |
| 52 | `canvas/CV-02-node-graph.png` | Nodes and connectors: dependency graph (S-32), knowledge graph (S-56), mind map (S-07). Includes the touch alternative to drag-to-connect |
| 53 | `canvas/CV-03-time-axis.png` | Time-axis canvas: Gantt roadmap (S-33), timeline mode (S-07) |
| 54 | `screens/S-49-S-50-focus-audio-blocker.png` | Ambient and binaural audio, distraction blocker with its honest per-platform capability statement |
| 55 | `boards/ST-12-voice-capture.png` | Voice capture: idle, permission, listening, transcribing, edit before commit, no speech, denied, unavailable on this platform |

Student mode (S-35) needs no image: it is a project template rendered through S-26.

---

## Coverage inside each image

Full state coverage lives on the boards, not in every screen image.

- **Screens** show realistic content on desktop in light theme, with at least one overflow case visible (a long title, many tags, a large number).
- **Dark theme** is defined on F-01 and verified on the Flutter build, not generated per screen.
- **Empty, error and loading** patterns are defined on F-03 and applied per screen during implementation.
- **Android** gets its own image only where `03` s7.5 requires a different structure (BD-04, BD-05, SH-03). Everything else adapts from the desktop image using `03` s6 and s7.

---

## Generating a batch

1. Attach every approved A0 image to every prompt from A1 onward. This is the main defence against drift.
2. Paste the screen's entry from `../specs/01-SCREEN-INVENTORY.md` as the content brief.
3. **Data lists are availability inventories, not layouts.** The design decides what is primary, secondary, configurable or hidden. Showing everything at once is the failure being corrected.
4. **Empty states come in five kinds:** first-use, no-results, all-done, not-configured, unavailable. They must feel different.
5. Only approved images land in this folder. Work in progress lives elsewhere.

## Naming

Pattern: `<id>-<slug>[--<variant>].png`, in `foundations/`, `shell/`, `screens/`, `boards/` or `canvas/`.

The id ties the image to its spec entry: `S-` and `ST-` from `01`, `C-` from `02`, section references from `03`. `F-`, `SH-`, `BD-` and `CV-` are ids for the composite references defined in this file.
