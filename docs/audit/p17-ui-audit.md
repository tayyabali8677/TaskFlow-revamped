# P17-O visual UI audit

Date: 16 November 2026. Base: main at 53ec12f. Lane O of P17.

## Method

Every route of `sweepRoutes` (`apps/taskflow/test/hardening/overflow_sweep_support.dart`, 97 routes), the four Today layouts, the command palette, the new task form, quick capture, Saved views, the blocker app picker, the guided tour, the More sheet and a select sheet were rendered to PNG by `apps/taskflow/test/screenshots/p17_ui_audit_test.dart` (tag `screenshot`, excluded from the gate; it skips itself unless `--update-goldens` and `P17_SHOT_DIR` are given). Fonts are the real ones; the data is the sweep seed (long titles, a long tag, a debt, a ledger) on 2 November 2026, or empty.

Runs made and looked at (PNG contact sheets from `tool/make_audit_sheets.py`):

| Run | Looked at |
|---|---|
| Grove light, phone 360x800, seeded | all 100 screens |
| Grove light, desktop 1280x800, seeded | first 18 screens plus spot checks |
| Grove dark, phone and desktop, seeded | calendar, plan, habits, wellness, finance sample |
| Grove light, phone and desktop, empty | Today, Inbox, Tasks modes and the empty states |
| Hero light and dark, Classic light and dark, phone | Today, Tasks, spot checks of contrast |
| Grove light, phone, Urdu and Arabic | Tasks, projects, areas, tags (mirroring) |
| Grove light, phone, 48 px bottom system inset | every sheet, panel, dialog and bottom bar |

Reproduce, from `apps/taskflow`:

```
P17_SHOT_DIR=/tmp/p17 P17_PALETTES=grove,hero,classic P17_MODES=light,dark \
  P17_FORMS=phone,desktop P17_DATA=seeded,empty P17_LOCALES=en,ur,ar \
  flutter test --tags screenshot --update-goldens test/screenshots/p17_ui_audit_test.dart
python3 tool/make_audit_sheets.py /tmp/p17/<run> /tmp/p17-sheets
```

`P17_INSET=48` renders with a 48 px system bar; add `--inset 48` to the sheet tool to paint it. The corner banner is the debug banner of the harness. Emoji and some glyphs (mood faces, template and achievement icons, the note editor toolbar) draw as boxes in the headless font set; they are not findings.

## Findings

Severity: H (hides meaning or blocks use), M (visible inconsistency or wasted space), L (polish). Fixed: yes, no (left for the owner or a later lane).

| # | Screen | Issue | Sev | Fixed |
|---|---|---|---|---|
| 1 | Gantt, Roadmap (all palettes) | Legend said "The copper line is today" while the line is the palette accent (green in Grove, blue in Hero). Stale since the P16 rename | M | yes (`ganttLegend`, 5 locales) |
| 2 | Tasks, empty first use, phone | "capture one with Ctrl+N" shown on a phone, which has no keyboard shortcut | M | yes (`tasklistEmptyFirstTouch`, used on touch platforms) |
| 3 | Wellbeing report, phone | The next-week arrow wrapped to its own line under the date field (fixed 280 px field) | M | yes |
| 4 | Task form and every full-screen panel on a phone | The back arrow sat at the trailing edge of the header, away from where back is expected | M | yes (`tf_ui` adaptive panel; the arrow leads) |
| 5 | Settings sub-pages | Back links read "Back to Settings", "Back to settings" and just "Settings" depending on the page | M | yes (Data and backup, Export, Modules, People, Categories, Custom fields, Sync now say "Back to Settings"; tests updated) |
| 6 | Everywhere text buttons are used (Today's note, Customise, Back, Show completed, Reconcile, View transactions, Rename, Remove ...) | Tertiary buttons draw in body-text colour with no border, so they look like captions and have little affordance | M | yes (P17-P). Tertiary labels keep the body-text colour and are now underlined in it (contrast unchanged in all nine themes, new_screens_theme_matrix green); a back link is the arrow icon button of `TfPageHeader`; a dialog's dismissive action stays plain |
| 7 | Blocker settings, "What this build can block" | A three-line sentence set in the headline size and serif, the same as the card title above it | M | yes (body size) |
| 8 | Sleep | "Choose both times to see how long you slept." in headline size | L | yes |
| 9 | More sheet, blocker app picker (real phone, three-button navigation) | Last row and Done button under the system bar | H | found on a real phone and fixed on the work branch in da3c74e; not redone here |
| 10 | Other sheets, panels, dialogs and bars with a 48 px system inset: Saved views, quick capture, command palette, new task form (Save bar), select sheet, onboarding footer, tour card, bottom navigation, FAB | Checked with the inset bar painted: all clear it | n/a | no change needed |
| 11 | Today, phone | The three header actions (Today's note, Layout, Customise) wrap onto two rows and cost about 90 px above the lead number | M | yes (P17-P). One row: title and date on the left, three icon buttons (tooltip and spoken label unchanged; keys `today-daily-note`, `dash-layout`, `dash-customise` kept). About 100 px regained |
| 12 | Calendar week, phone | Title wraps to two lines, then navigation, view switch, Plan this day, Week 45, filter chips and the week strip sit above the timeline, which gets about a quarter of the screen. The chip row is clipped at the right | M | yes (P17-P). Title (one serif line) with the week number under it and the two arrows; the next row is Week/Month, Today and one Filters and more button that opens a sheet with the three filters, Plan this day and Year view (a dot on the button when a filter is off). The timeline now gets about 60 percent of the phone. Large text or a long language stacks the switch on its own row |
| 13 | Transfers, phone, nothing to show | The filter block is capped at 40 percent of the height and scrolls inside itself, so the "To" date field is cut off above an empty state about transfers that cannot exist yet | M | yes (P17-P). The filter block is not drawn while there is no transfer and no filter is set (it filtered nothing); with transfers it is unchanged |
| 14 | Page headers | Back affordance varies: arrow icon (Logbook, Schedule, Heatmap, Energy zones, Transactions, Budgets), text link "Back" (Areas, Tags, Notes), nothing (Sprints, Student, Eisenhower, Milestones, Roadmap, Templates, Recurring). Title sizes differ (Inbox shows a smaller title with a count) | M | yes (P17-P). One `TfPageHeader` in `tf_ui`: leading back arrow icon button (tooltip and spoken label are the page's back label), title as `headlineLarge`, actions wrap under the title on a phone. `TfBackButton` is the arrow alone for detail pages with their own title row. Applied to the Settings sub-pages (through `SettingsPage`), Areas, Tags, Logbook, Schedule, Heatmap, Energy zones, the finance scaffold, Wellbeing report, Sprints, Student, Eisenhower, Milestones, Roadmap, Templates and Recurring, and the arrow on Project, Area, Habit and Note detail. Inbox, Tasks and Notes keep their own titles (destinations, not sub-pages) |
| 15 | Settings sub-pages, Projects, Notes | The text back link is indented about 20 px from the title (button padding), so the two do not share a left edge | L | yes (P17-P), by the header pattern: the arrow leads, there is no indented text link |
| 16 | Empty states | One inbox glyph is reused for sprints, student mode, milestones, dependencies, custom fields, people, rituals, receipts; several are first-use pages where a more specific glyph helps. Copy is good | L | no. Left (needs new glyphs) |
| 17 | Habit detail and Habits | A habit started ten days ago shows six red crossed circles for days before it was used; loud in dark | L | yes (P17-P). A missed day in the week strip is a soft grey disc with a muted cross, not a red crossed circle; the danger colour stays on the at-risk badge and the legend |
| 18 | Tasks Files mode | "Files on tasks are not available yet" is offered as a view switch option | L | no. Left (feature gap, product decision) |
| 19 | Mind map, phone | The map is tiny and the zoom column sits at the right edge under the add button | L | no. Left (the zoom of the mind map is a canvas change) |
| 20 | Table view, Tags column | A long tag renders as a grey bar with no text | L | yes (P17-P). Each tag badge ellipsises in its cell; the row is no longer scaled down to a grey bar |
| 21 | Receipts | "No receipt files using 0 bytes" reads oddly | L | yes (P17-P). The size moves into the non-empty plural branches, so zero reads "No receipt files" |
| 22 | Progress, Focus hub | Tab and link rows scroll sideways with no cue (the fourth tab is cut to "Ac") | L | no. Left (a scroll cue on tab rows is a `tf_ui` tabs change) |
| 23 | Quick capture sheet, phone | Close and Add task stack and centre; the primary action is last and disabled until typing | L | yes (P17-P). More options is a link on its own line; Close and Add task share the next one |
| 24 | RTL (ur, ar) | Mirroring is correct on the screens looked at (navigation, back arrows, bars, lists, chips). Value text in the task detail Estimate field keeps left alignment | L | not reproduced after the header work: the Estimate value sits at the start (right) edge in Urdu. What does show is a different thing, see 26 |
| 25 | Hero, Classic, dark | No contrast or layout problem seen beyond what is above; accents stay single | n/a | no change needed |
| 26 | Every single-line text field (Today quick add, New tag name, Estimate, Sync device name) | Typed and hint text sit at the top of the 48 px box instead of centred; search fields with an icon are centred. Found while checking 24 | L | no (new; a `TfTextInput` change that touches every field) |
| 27 | Wellbeing report, phone | The week label cut its year ("Nov 2 to Nov 8, ...") | L | yes (P17-P). The connector is a dash, the row gives the field its full width, and a week of the current year leaves the year out (`wbrWeekLabelThisYear`); a week of another year still names it and can cut on the narrowest phones |
| 28 | Calendar day on a phone (a11y guideline run) | With the shorter header the timeline shows blocks near its top edge; a 25 minute focus block was 22 px tall, under the 48 px target | M | yes (P17-P). `TfTimeGrid` keeps a finger-sized minimum height for a block on a touch screen; the next block in its lane is drawn over the foot |

Not covered by pictures: error states (they need a failing repository; covered by `states_test`), and the settings pages below the first screenful.

## Fixed in this lane (P17-O)

Findings 1 to 5, 7 and 8. Files: `apps/taskflow/lib/l10n/app_*.arb` (+ generated), `tasks_screen.dart`, `wellbeing_report_screen.dart`, `blocker_screen.dart`, `sleep_entry.dart`, `packages/tf_ui/lib/src/components/button.dart` and `adaptive_panel.dart`.

## Fixed in lane P (P17-P)

Findings 6, 11 to 15, 17, 20, 21, 23, 27 and 28; 24 could not be reproduced.

- **Tertiary affordance (6).** `TfButton.tertiary` underlines its label in the label's own colour (`text.primary`), so contrast is exactly what it was on every surface in all nine themes, the tinted info banner included (`test/theme` is green). `underline: false` for a dialog's dismissive action. A test in `tf_ui` pins the underline and the colour.
- **One header (14, 15).** `TfPageHeader` and `TfBackButton` (`packages/tf_ui/lib/src/components/page_header.dart`), described in `docs/design/TOKENS.md` section 16. Routes and test keys are unchanged (`heatmap-back` and `roadmap-projects-link` are now the arrow's key). Back arrows are icon buttons, so tests find them by label (`test/support/back_finder.dart`).
- **Phone chrome (11, 12, 13).** Today header and Calendar header collapse on a phone and fall back to the wide layout with large text (2x). Calendar keeps Plan this day and Year view behind the Filters and more sheet; the `calendar-heatmap-link` key exists on wider windows only.
- **Small items (17, 20, 21, 23, 27).** See the table.

Strings added in all five locales: `commonBackToTasks`, `commonBackToProjects` (the `common` block), `calMoreLabel` (the `cal` block), `wbrWeekLabelThisYear` (the `wbr` block); `frcptStorage` and `wbrWeekLabel` reworded.

Left, as agreed: 18 (files view note), 19 (mind map zoom), 22 (tab scroll cue), 16 (glyphs), 26 (new: field text alignment).

## Before and after

`docs/screenshots/p17/`: `before-*` are Grove light phone shots from the base; `after-*` the same screens after the fixes. Lane P adds `before/after-today-phone`, `-calendar-week-phone`, `-transfers-empty-phone`, `-quick-capture-phone`, `-headers-sheet-2` (Sprints to Habits, one header pattern), and after-only shots of Hero and dark Today and Calendar, desktop dark Today, the wellbeing week label and the Urdu task detail.
