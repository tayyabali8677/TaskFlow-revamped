# tf_ui

TaskFlow's design system. Tokens, theme and components, transcribed from
`../../docs/design/TOKENS.md`.

## Rules for this package

1. **No business logic.** A component takes data and callbacks; it never
   reasons about what a task or a habit is. That belongs in feature code.
2. **No `tf_data` import.** This package must build and test without a
   database existing anywhere.
3. **Every token traces to a `TOKENS.md` section number.** If a value here
   does not match the spec, the spec is authoritative — fix the code, and if
   the spec itself looks wrong, say so rather than silently diverging (see
   `docs/design/README.md`'s chain of authority).
4. **Every component ships every documented state**, and a widget test that
   renders each one. See `lib/src/components/button.dart` for the pattern.

## Fonts

Tinos and Inter are bundled as files in `fonts/`, not fetched via
`google_fonts`, because `fonts.gstatic.com` is not reliably reachable from
China (`docs/ROADMAP.md` section 4). See `fonts/LICENSES.md` for their
licence.

## Components: 22 of 22

All 22 items of `docs/design/foundations/F-02-core-components.png` are built,
each with every documented state and a widget test in light and dark:

| F-02 | Component | File |
|---|---|---|
| 1-4 | `TfButton.primary/secondary/tertiary/destructive` | `components/button.dart` |
| 5 | `TfIconButton` (semantic label required) | `components/button.dart` |
| 6 | `TfTextField` | `components/text_field.dart` |
| 7 | `TfSearchField` | `components/search_field.dart` |
| 8 | `TfTextArea` | `components/text_area.dart` |
| 9 | `TfCheckbox` | `components/checkbox.dart` |
| 10 | `TfRadio`, `TfRadioGroup` | `components/radio.dart` |
| 11 | `TfToggle` (async, pending state) | `components/toggle.dart` |
| 12 | `TfSelect` (menu on desktop, bottom sheet on Android) | `components/select.dart` |
| 13 | `TfTabs` | `components/tabs.dart` |
| 14 | `TfSegmentedControl` | `components/segmented_control.dart` |
| 15 | `TfChip` (static, selectable, removable, add, coloured) | `components/chip.dart` |
| 16-18 | `TfNavItem.top/sidebar/bottom`, `TfNavDestinationIcon` | `components/nav_item.dart` |
| 19 | `TfTooltip` | `components/tooltip.dart` |
| 20 | `TfBadge`, plus `TfCount` (muted text, used in navigation) | `components/badge.dart` |
| 21 | `TfValidationMessage` | `components/validation_message.dart` |
| 22 | `TfStatusIndicator` (six tones plus custom) | `components/status_indicator.dart` |

Also: `TfPriorityIndicator`, and `TfFormField` (label, marker, help text and an
error slot that reserves its height so an error never shifts the layout).

## Wave A: overlays and states (P1-T06)

| Component | File |
|---|---|
| `showTfConfirmDialog`, `showTfDestructiveDialog` (with `TfConsequenceList`), `showTfTypedConfirmDialog`, `showTfUnsavedChangesDialog`, `showTfProgressDialog`, `TfDialog`, `showTfDialog` | `components/dialog.dart` |
| `showTfPanel` (side drawer from 1024 wide, resizable; full route or sheet below) | `components/adaptive_panel.dart` |
| `showTfSheet`, `TfSheetSurface` (fixed or snap points) | `components/sheet.dart` |
| `showTfMenu`, `showTfContextMenu`, `showTfMenuSheet`, `TfContextMenuRegion` | `components/menu.dart` |
| `TfOverlayScope` (toast host, F6 into toasts), `tfPushOverlay` (one modal at a time, focus return), `TfUnsavedGuard`, `TfDismissOnEscape` | `components/overlay_scope.dart` |
| `TfToastData`, `showTfToast` (stack of three, undo, progress, keeps off its subject) | `components/toast.dart` |
| `TfBanner`, `TfBannerSlot` | `components/banner.dart` |
| `TfEmptyState.firstUse / noResults / allDone / notConfigured / unavailable` | `components/empty_state.dart` |
| `TfErrorState.field / component / screen` (never raw exception text) | `components/error_state.dart` |
| `TfSkeleton`, `TfSkeletonList`, `TfSkeletonLines`, `TfLoadingValue`, `TfProgressBar` | `components/skeleton.dart` |

Toasts sit outside every route's focus scope, so Tab cannot reach them: press
F6 to move keyboard focus into the toast stack and Escape to give it back
(announcements stay quiet; they do not say "press F6"). Mount `TfOverlayScope` once in `MaterialApp.builder`. To look at a component,
`test/support/render_png.dart` renders it to a PNG under `TF_RENDER_DIR`
(`test/render/render_overlays_test.dart`; nothing is written when the variable
is unset). Call `loadTfFonts()` from `setUpAll`.

Shared plumbing lives in `lib/src/foundation/`: `TfInteractive` (hover,
pressed, focus, Enter/Space), `tfFocusRing`, `TfDensityScope` (40/32 on
desktop, always 48 on Android), and the disabled-reason helper (tooltip on
desktop, semantics hint everywhere).

Conventions every component follows: all text comes from constructor
parameters (no English in this package); colours from `TfColorSet.of`;
durations only through `TfMotion.of`; a disabled control takes a
`disabledReason`; `test/components/catalogue_test.dart` pumps every component
in both themes, both densities, both platforms, at 1x and 2x text scale, in a
phone and a desktop view, and fails on any Flutter exception.

Where a build choice departs from a spec or plan, it is written down in
`docs/handoff/DEVIATIONS.md`.

## Wave B: pickers and task components (P1-T07)

| Component | File |
|---|---|
| `showTfAdaptivePicker` (popover on desktop, sheet on Android) | `components/adaptive_picker.dart` |
| `TfCalendar`, `TfDatePickerPanel`, `TfDateField`, `TfDatePickerLabels` (quick picks, has-content markers, week start parameter, arrow/PageUp/PageDown/Home/End) | `components/date_picker.dart` |
| `TfTimePanel`, `TfTimeField` (minutes after midnight, 5 minute list, typed entry) | `components/time_picker.dart` |
| `TfDurationField`; pure `parseTfDuration`/`formatTfDuration`/`parseTfTime`/`formatTfTime` | `components/duration_field.dart`, `foundation/duration_parse.dart` |
| `TfEntityPickerPanel`, `TfEntityPicker.single/.multiple`, `TfEntityOption` (project, tag with inline create, priority, status) | `components/entity_picker.dart` |
| `TfColourPicker`, `TfColourField`, `TfPaletteColour` | `components/colour_picker.dart` |
| `TfIconPicker`, `TfIconField` (`TfIcons.projectIcons`) | `components/icon_picker.dart` |
| `TfTaskRow`, `TfTaskRowSkeleton` | `components/task_row.dart` |
| `TfDueLabel`, `TfRecurrenceSummary` | `components/due_label.dart`, `components/recurrence_summary.dart` |
| `TfDate` (date without time zone), `tfMonthGrid`, `tfQuickPicks` | `foundation/tf_date.dart` |

No component reads the clock or a locale: pass `today`, formatted text and
label objects in. Look at them with
`TF_RENDER_DIR=... flutter test test/render/render_pickers_test.dart`.
