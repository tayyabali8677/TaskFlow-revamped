# Accessibility audit (P9-T07, headless part)

Scope: the automated half of P9-T07 against `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md`
section 8 (the ten requirements). The half that needs a person with a screen
reader on a real device is `docs/a11y/manual-checklist.md`.

All tests are in `apps/taskflow/test/a11y/` and run with the normal gate
(`flutter test` in `apps/taskflow`). Together they add about 2 minutes (130 s measured, 180 tests); nothing needed a tag.

| Requirement (03 section 8) | Test | Result |
|---|---|---|
| Contrast, touch target, screen reader labels | `guidelines_sweep_test.dart` | passes, 0 allow-list entries |
| Screen reader labels, progress, charts | `semantics_scan_test.dart` | passes, 5 canvases excused below |
| Focus visibility, keyboard completeness, no traps | `keyboard_sweep_test.dart` | passes, 1 route excused below |
| Colour is never the only signal | `colour_not_only_test.dart` | passes |
| Reduced motion | `reduced_motion_test.dart` | passes after fixes |
| Error announcement | `error_announce_test.dart` | passes |
| Time limits | `error_announce_test.dart`, `tf_ui` `toast_test.dart` | passes after fix |
| Text scaling | existing `hardening/narrow_scale_test.dart` (P1-T25), not repeated | n/a |

Design tokens did not change, so `tool/verify_tokens.py` is unchanged and
still green.

## 1. Guideline sweep

`guidelines_sweep_test.dart` mounts every reachable route (70 paths from
`a11yRoutes` in `a11y_support.dart`, the same set the route census in
`spec_coverage_test.dart` accounts for, plus the task and project detail
routes with seeded ids) in the real router and shell at 360 x 740, Android
platform, 1x text. Each route is mounted empty; the 15 routes that show lists
or plans are also mounted with seed data. On each mount Flutter's
`textContrastGuideline`, `androidTapTargetGuideline` and
`labeledTapTargetGuideline` run in light, then the system brightness flips
and they run again in dark (the test asserts the theme really is dark).

Failures are compacted to one line per control, filtered through
`allowlist.txt` (route, guideline, text the failure contains, reason). The
file is empty: every failure the sweep found was fixed.

### What failed and what was done

| Finding | Where | Fix |
|---|---|---|
| Every single-line text field reported a 26 px tall semantics node (the text line, not the 48 px control): 17 routes (search fields, inline add, tag name, command palette, sync) | `tf_ui` `TfTextInput` | the field's decoration now has `minHeight` equal to the control height, so the node is as tall as the control |
| Pickers and selects (day picker, due date, status and so on) exposed a second unnamed tap and focus node under the labelled one | `tf_ui` `PickerField`, `TfSelect` | one named node carries label, value, tap and focus, the inner interactive layer is excluded |
| Task rows exposed an unnamed tap, long press and swipe node next to the labelled row node (Inbox, Tasks) | `tf_ui` `TfTaskRow` | the row's own `Semantics` already carries tap, long press and the custom actions; the inner `GestureDetector` is excluded from semantics |
| Command palette result rows were unnamed buttons | `palette_view.dart` | the row `Semantics` carries "title, subtitle"; the inner text and gesture node are excluded |
| Roadmap (Gantt) group headers, row labels and bars each had a duplicate unnamed node; a 20 x 18 bar node | `gantt_chart.dart` | outer `Semantics` excludes the inner interactive node; bar gesture excluded from semantics |
| Calendar week strip: day buttons 47 px wide at 360 px | `week_view.dart` | the strip bleeds into the page padding to 7 x 48 dp when the page is narrower |
| Calendar all-day items 24 px tall and unnamed; time slots unnamed; the empty-time gesture surface exposed an unnamed tap | `tf_ui` `TfTimeGrid` | all-day items are one named node with the 48 dp hit area on touch, slots likewise, the pointer-only creation surface is excluded from semantics (a screen reader uses "Plan this day" and the New button) |

Contrast: no text contrast failures in light or dark on any route. The
tokens were already verified by `tool/verify_tokens.py`; the sweep confirms
what actually renders.

### Not covered by the sweep (so not claimed)

* Desktop tap targets: `androidTapTargetGuideline` is an Android rule, desktop
  controls are 32 px by design (spec 03 section 8 asks for the Android
  minimum on touch).
* Routes that need a record id other than task and project (habit, note
  editor, area, debt, automation rule, whiteboard board) and routes behind
  overlays (task form, quick capture and so on, covered for overflow in P1-T25
  and for Escape below).
* Text rendered with test fonts: contrast is exact, glyph shapes are not.

## 2. Semantics scans

`semantics_scan_test.dart` scans `lib/`:

* Every `LinearProgressIndicator` / `CircularProgressIndicator` has a
  `semanticsLabel` or sits in a `Semantics`. Found and fixed: the backup list
  loading bar (`backup_section.dart`) now says "Loading".
* Every Material `IconButton` has a tooltip or a `Semantics` label. All
  project icon buttons are `TfIconButton`, whose `semanticLabel` is required by
  the type. The one `IconButton` left (the celebration card, above the
  navigator where a tooltip has no Overlay) is named by a `Semantics` label.
* Every `CustomPaint` chart canvas has a text alternative near it. The
  analytics charts all go through `ChartBody`, which carries a summary
  sentence and the data rows (the table fallback); finance donut, wellness
  charts, habits and burndown carry summaries.

### Intentional exceptions and gaps (in `_canvasExceptions`)

| Painter | Reason |
|---|---|
| `_LegendPainter` (sprints burndown) | a 24 px legend swatch; the legend text beside it is the alternative |
| `_HeaderPainter` (Gantt axis) | decoration of the time axis; every bar and row is a labelled node |
| `_LiveStrokePainter` (whiteboard pen) | the in-progress pen stroke, pointer-only |
| `_StrokePainter`, `_ShapePainter` (whiteboard items) | **gap**: whiteboard strokes and shapes have no text alternative. Text items are real text. Needs an item list or a summary; see "What remains" |
| Bootstrap spinner (`bootstrap_gate.dart`) | shown before localisation exists, so it cannot have a translated label; it is on screen for a moment at start |

## 3. Keyboard traversal

`keyboard_sweep_test.dart`, desktop 1280 x 900:

* On every route, repeated Tab walks a closed cycle (it comes back to a stop
  it has seen) within 160 presses, never lands on the empty toast region
  (the old trap, fixed in P1-T25) and each new stop is inside the window.
* Escape closes the task form and quick capture, as a dialog on desktop and as
  a sheet on Android.
* Focus visibility: the ring is drawn by `TfInteractive` / `tfFocusRing` and
  is tested per component in `tf_ui` (button, text inputs, dialog, month grid,
  time grid and others). This sweep does not take pictures; the golden task
  (P9-T08) adds those.

Known limitations (not fixed, not hidden):

* When Tab wraps from the last stop to the first, Flutter does not scroll the
  first stop back into view. The wrapping stop is therefore not asserted.
* `/wellness`: after the hub list scrolls, Tab can land on an earlier card
  that stays above the viewport. Excused in `_offscreenKnown`.

## 4. Colour is never the only signal

`colour_not_only_test.dart` enumerates each coloured component and the second
signal it has, and fails if two values share one signal or a new value has
none:

| Component | Second signal |
|---|---|
| Priority | a different glyph per level (double up, up, dash, down, double down) and its spoken name |
| Task status | a different glyph per status tone and its name |
| Gantt statuses | the status glyph in the row label; the critical path is spoken ("on the critical path") and drawn with a thicker outline |
| Budget state | a written state per budget (six distinct labels), not only the bar colour |
| Mood | a face per level and the name beside it |
| Rarity | the rarity written out on every card, locked or not |
| Validation message | a glyph per kind (error, warning, info, success) |

Weak spot: the Gantt critical path is distinguished by outline width and a
spoken value, not by a glyph. Acceptable under the rule (shape and label), but
a glyph would be clearer; listed under "What remains".

## 5. Reduced motion

`reduced_motion_test.dart` (under `MediaQuery.disableAnimations`):

| Piece | Before | Now |
|---|---|---|
| Celebration | already reduced (opacity only, shown at once), tested in `celebration_test.dart` | unchanged |
| Toast, sheet, dialog | already reduced through `TfMotion`, tested in `tf_ui` | unchanged |
| Page transitions | platform slide and zoom always ran | `ReducedMotionRoutes` (new, mounted above the navigator in `app.dart`) gives every platform a plain swap; the task detail route's fade and its duration are zero |
| Projects group chevron | fixed 120 ms rotation | duration from `TfMotion.fast` (zero when reduced) |
| Plan "jump to now" | 200 ms scroll animation | `jumpTo` when reduced |
| Focus timer | no animation (digits tick) | asserted: no animation runs while a session ticks under reduced motion |
| Collection card reveal | already reduced | unchanged |

## 6. Error announcements

`error_announce_test.dart`:

* `TfValidationMessage` (and so every form field error through `TfErrorSlot`),
  the settings `InlineNotice` used for import and export failures,
  `TfBanner` (error) and `TfErrorState` are live regions.
* Export: a real failing save (`StateError` from the file gateway) shows
  "The export did not finish..." and the test asserts that node is a live
  region. Import failures use the same `InlineNotice`.
* Error toasts announce assertively with `SemanticsService` (tested in
  `tf_ui` `toast_test.dart`, "errors announce assertively").

## 7. Time limits (toasts)

Found: error toasts and plain warning toasts disappeared after 8 and 5 seconds.
Fixed in `tf_ui` `TfToastData.staysUntilDismissed`:

* error toasts and warnings without an action now stay until dismissed (the
  close button, Escape in the stack, or a newer toast pushing them out of the
  stack of three);
* info and success toasts, and toasts with an undo action (an undo window is
  time-limited by nature), still leave on a timer, paused by hover and focus;
* the task draft-restore toast is now persistent instead of 12 seconds.

Tests: `toast_test.dart` ("errors and plain warnings stay until dismissed",
"only news and undo windows leave on a timer").

## What remains

* Manual passes: `docs/a11y/manual-checklist.md` (Narrator, TalkBack). The
  duplicate-node fixes above matter most there; the headless tree is clean but
  speech order and grouping are only judged by listening.
* Whiteboard: no screen reader alternative for strokes and shapes.
* Tab wrap-around does not scroll to the first stop; `/wellness` focus order.
* Gantt critical path glyph.
* Routes with ids not swept (habit, note, area, debt, rule, whiteboard).
* A `a11y` CI job is just this directory (`flutter test test/a11y`); the gate
  already runs it.
