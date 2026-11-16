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
| 6 | Everywhere text buttons are used (Today's note, Customise, Back, Show completed, Reconcile, View transactions, Rename, Remove ...) | Tertiary buttons draw in body-text colour with no border, so they look like captions and have little affordance | M | no. Tried the accent text step; it fails the theme matrix (Tidewater light, the info banner: 4.47:1 on the tinted background), so it was reverted. Needs a per-surface rule or a subtle underline, which is a token decision |
| 7 | Blocker settings, "What this build can block" | A three-line sentence set in the headline size and serif, the same as the card title above it | M | yes (body size) |
| 8 | Sleep | "Choose both times to see how long you slept." in headline size | L | yes |
| 9 | More sheet, blocker app picker (real phone, three-button navigation) | Last row and Done button under the system bar | H | found on a real phone and fixed on the work branch in da3c74e; not redone here |
| 10 | Other sheets, panels, dialogs and bars with a 48 px system inset: Saved views, quick capture, command palette, new task form (Save bar), select sheet, onboarding footer, tour card, bottom navigation, FAB | Checked with the inset bar painted: all clear it | n/a | no change needed |
| 11 | Today, phone | The three header actions (Today's note, Layout, Customise) wrap onto two rows and cost about 90 px above the lead number | M | no |
| 12 | Calendar week, phone | Title wraps to two lines, then navigation, view switch, Plan this day, Week 45, filter chips and the week strip sit above the timeline, which gets about a quarter of the screen. The chip row is clipped at the right | M | no |
| 13 | Transfers, phone, nothing to show | The filter block is capped at 40 percent of the height and scrolls inside itself, so the "To" date field is cut off above an empty state about transfers that cannot exist yet | M | no |
| 14 | Page headers | Back affordance varies: arrow icon (Logbook, Schedule, Heatmap, Energy zones, Transactions, Budgets), text link "Back" (Areas, Tags, Notes), nothing (Sprints, Student, Eisenhower, Milestones, Roadmap, Templates, Recurring). Title sizes differ (Inbox shows a smaller title with a count) | M | no (needs one header component; larger than this lane) |
| 15 | Settings sub-pages, Projects, Notes | The text back link is indented about 20 px from the title (button padding), so the two do not share a left edge | L | no |
| 16 | Empty states | One inbox glyph is reused for sprints, student mode, milestones, dependencies, custom fields, people, rituals, receipts; several are first-use pages where a more specific glyph helps. Copy is good | L | no |
| 17 | Habit detail and Habits | A habit started ten days ago shows six red crossed circles for days before it was used; loud in dark | L | no |
| 18 | Tasks Files mode | "Files on tasks are not available yet" is offered as a view switch option | L | no (feature gap, product decision) |
| 19 | Mind map, phone | The map is tiny and the zoom column sits at the right edge under the add button | L | no |
| 20 | Table view, Tags column | A long tag renders as a grey bar with no text | L | no |
| 21 | Receipts | "No receipt files using 0 bytes" reads oddly | L | no |
| 22 | Progress, Focus hub | Tab and link rows scroll sideways with no cue (the fourth tab is cut to "Ac") | L | no |
| 23 | Quick capture sheet, phone | Close and Add task stack and centre; the primary action is last and disabled until typing | L | no |
| 24 | RTL (ur, ar) | Mirroring is correct on the screens looked at (navigation, back arrows, bars, lists, chips). Value text in the task detail Estimate field keeps left alignment | L | no |
| 25 | Hero, Classic, dark | No contrast or layout problem seen beyond what is above; accents stay single | n/a | no change needed |

Not covered by pictures: error states (they need a failing repository; covered by `states_test`), and the settings pages below the first screenful.

## Fixed in this lane

Findings 1 to 5, 7 and 8. Files: `apps/taskflow/lib/l10n/app_*.arb` (+ generated), `tasks_screen.dart`, `wellbeing_report_screen.dart`, `blocker_screen.dart`, `sleep_entry.dart`, `packages/tf_ui/lib/src/components/button.dart` and `adaptive_panel.dart`.

## Before and after

`docs/screenshots/p17/`: `before-*` are Grove light phone shots from the base; `after-*` the same screens after the fixes.
