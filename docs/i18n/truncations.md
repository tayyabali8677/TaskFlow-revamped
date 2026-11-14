# Long strings, text scale and intentional truncation (P9-T06)

Rule (spec 03 section 6.3): long text truncates with the full value reachable,
never clips silently, and nothing overflows its box at any language, text scale
or width. This file says how that is checked, how to run the full check, which
overflows the sweep found and how each was fixed, and which truncations are
deliberate.

## The sweep

`apps/taskflow/test/hardening/overflow_sweep_test.dart` (engine and route list
in `overflow_sweep_support.dart`) mounts the real router and shell once per
case, seeds light data (the shared world, a 120-character task title, a tag
that is one long word, a project named "Reorganizacion de la fecha de
vencimiento", a task called "Bandeja de entrada", two overlapping calendar
blocks, a habit, a note, two ledger rows, a debt), then visits every route and
records every framework error (`RenderFlex overflowed`, layout exceptions,
"modified a provider while building"). A case fails with the route, the
message and the widget's source line.

* Routes: `sweepRoutes`, 85 locations: every screen, the seven Tasks view
  modes, both Calendar views, the progression tabs, the settings pages and
  onboarding. A test fails when a path constant of `app_routes.dart` or
  `app_router.dart` is missing from the list, so a new screen cannot escape.
* Languages: `en`, `es` (longest real language), `ar`, `ur` (RTL), `zh`, and
  two pseudo-locales: `en-XA` (+40%, accented, bracketed) and `ar-XB` (Arabic
  letters, right-to-left embedding).
* Text scales 1.0, 1.5, 2.0; widths 360 (Compact, Android shell) and 1280
  (Large, desktop shell).

### Pseudo-locales

`flutter gen-l10n` only loads locales that have an ARB in the app, and the
pseudo-locales must not become selectable languages. So
`dart tool/gen_pseudo_l10n.dart` writes
`test/support/pseudo_l10n.g.dart`, a test-only subclass of the generated
English localisations that returns every message transformed on the way out
(`pseudo_l10n.dart` holds the transform and a `PseudoDelegate`; `pumpApp` takes
`delegates:`). Run the generator again after the English ARB gains a key;
`test/support/pseudo_l10n_test.dart` fails when the file is stale.
(`dart tool/l10n_check.dart --write-pseudo <dir>` still writes the pseudo ARBs
for inspection; the sweep does not use them.)

### Running it

* Merge gate (`tool/gate.sh`, about 1.5 minutes): the fast subset, which is
  six full-route cases (en 2x at 360, es 1.5x at 360, es 1x at 1280, en-XA 2x
  at 360, ar-XB 1.5x at 360, ur 1.5x at 1280), the dense surfaces in Spanish at
  2x on both widths and en-XA at 2x on Large, and Spanish at 2x on an empty
  database. The tagged full matrix is skipped (`flutter test -x sweep`).
* Full matrix (7 languages x 3 scales x 2 widths = 42 cases, about 10 to 15
  minutes), tag `sweep`:

  ```bash
  cd apps/taskflow
  flutter test -t sweep test/hardening/overflow_sweep_test.dart
  # or the whole gate with it:
  tool/gate.sh --sweep
  ```

  `SWEEP_TRACE=1` prints each route as it is visited; `SWEEP_VERBOSE=1` prints
  the full framework error. Run it before a release and after any language
  lands or changes.

## What the sweep found and how it was fixed

| Where | Symptom | Fix |
|---|---|---|
| `tf_ui` `TfSkeletonList` | Loading skeleton taller than a short area (Dependencies, Roadmap, Knowledge graph at 2x) | Scrolls inside its box (never user-scrolled) so it is cut, not overflowed |
| `tf_ui` `TfBanner` | Action beside the text at 1280 and 2x/long labels squeezed the text to nothing (Reminders, Notification settings) | The "narrow" switch (action under the text) scales with the text scale |
| Reminders screen | "Tried to modify a provider while the widget tree was building" on every visit (reconcile in `initState`) | Reconcile runs after the frame |
| Knowledge graph | Controls took 45% of an unbounded height, canvas overflowed | Share is read from the outer constraint |
| Tags | Add button pushed the field off screen; usage text in a row overflowed | Button wraps inside 40% of the width; usage text is `Flexible` |
| Onboarding | "Skip setup" overflowed beside the step counter | Wraps inside half the row |
| Task detail top bar | Edit button pushed the more-menu off | Wraps inside a third of the bar |
| Calendar header | Prev / Today / Next row too wide at 2x | Today is `Flexible` |
| Command palette result | Actions beside the text at 520 px and 2x | The 520 px threshold scales with the text scale |
| Wellness trend chart | Axis labels taller than the 96 px plot at 2x | Plot is at least two labels tall |
| Finance header (all finance sections), Budgets, Savings, Dependencies, Transactions | Header taller than the window, body got no room | `CappedHeader` (`lib/src/core/layout/capped_header.dart`): header capped at 35% of the window height, scrolls inside |

A button that is given a bounded width fills it (`TfButton` is a container with
an alignment), so every place that caps a button's width wraps it in
`IntrinsicWidth` as well.

## Intentional truncations

Single-line ellipsis is used where a row must keep its height and the full text
is on the detail screen, in a tooltip (desktop) or in the semantics label
(screen reader). The sweep proves nothing overflows; it does not prove every
truncated string has a tooltip, so a new truncation should add one.

| Surface | Truncation | Full text reachable by |
|---|---|---|
| Task row title (`TfTaskRow`) | 2 lines, then ellipsis | Detail screen; tooltip; semantics label |
| Task row metadata (project, due, tags) | One line each, "+N more" tags | Detail screen; semantics label |
| Chips and filter chips (`TfChip`, `TfParsedTokenChip`) | One line, ellipsis | Tooltip |
| Sidebar and bottom-nav labels (`TfNavItem`) | One line | Tooltip (desktop), semantics label |
| Task detail breadcrumb | One line | Title below; project screen |
| Tag, project, area names in lists | 2 lines | Edit / detail screen |
| Table cells (`TfDataTable`, S-07 table) | One line per cell | Detail screen; header and cells are in the semantics tree (no hover tooltip yet) |
| Calendar blocks, week strip, kanban cards, energy bands | Ellipsis by block size | Block / task detail; semantics label (no hover tooltip yet) |
| Command palette results | Title and subtitle one line each | The opened item |

The Spanish shortenings suggested in `review-es.md` (Bandeja de entrada ->
Bandeja, Fecha de vencimiento -> Vence, ...) were not needed: nothing
overflowed with the full strings, at 2x on Compact.

## What is not covered

* Overlays opened by a tap (dialogs, sheets, menus, pickers) are not part of
  the route sweep. The earlier hardening tests (`narrow_scale_test.dart`,
  `p3_narrow_scale_test.dart`) cover the task form, quick capture, the rule
  form and the palette at 360 px and 2x in English only.
* Medium width (600 to 1023) is not in the matrix.
* Seeded data is light: a screen that only breaks with 50 rows, or with a
  right-to-left title in a left-to-right sentence, is covered by the RTL tests
  (`test/rtl`), not here.
* Pixel-level appearance is P9-T08 (goldens).
