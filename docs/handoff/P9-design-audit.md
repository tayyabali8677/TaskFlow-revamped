# P9 design, colour and UI audit

Branch: `worktree-agent-a8a2f70d0ec9116c4`. Report only: no app code, token or ARB file was changed. Screenshots are in `docs/screenshots/design-audit/` (76 baseline renders) and `docs/screenshots/design-audit/palettes/` (palette renders, swatch sheets, contact sheets). Clock fixed at 2026-11-01, seeded through the real repositories.

## (a) Verdict

The structure of TaskFlow is sound and the token discipline is unusually good (93 of 93 token pairs pass `tool/verify_tokens.py`, spacing is on the 4px grid, motion tokens exist and are respected by the shared components). What fails is composition and colour life. A navy slab takes 17.4 percent of every desktop screen, ivory takes 74 percent, and the copper accent covers under 0.01 percent of Today (measured on `today-desktop-light.png`): the app is effectively monochrome. Today on a 1280px window is a 712px column in a 1048px content area while `docs/design/screens/S-01-today.png` is a two-column dashboard with schedule, habits and focus. Several desktop screens (Habits, Focus, Notes, Goals, Plan, Calendar, the Finance cards) render their sub-navigation and actions as full-width stacked buttons or bare centred text, which reads as unfinished. Charts use six hues per chart, against the "one accent per chart" rule, and fail a colour-blind separation check. Motion is almost absent beyond component states. The palette is worth changing, but a palette alone will not fix the flat feel: the same six screens rendered in three fresher palettes (below) look better in colour yet keep the same composition, so the Today restructure and the sub-navigation fixes must ship with it.

Recommended palette: **A, Tidewater** (fresh teal on mint-tinted white with a light sidebar), with **B, Sunbaked** as the warmer runner-up. Reasons in section (g).

## (b) Ranked findings

Evidence image names are in `docs/screenshots/design-audit/` unless a path is given.

### P1

| # | Screen | Evidence | Rule broken | Fix |
|---|---|---|---|---|
| 1 | Today, desktop | `today-desktop-light.png`. `apps/taskflow/lib/src/shell/page_column.dart:9` `pageColumnMaxWidth = 760`; `features/today/today_screen.dart:50` wraps the board in `PageColumn`; `features/dashboard/dashboard_model.dart:253-255` built-in panels always span all columns, so the 3-column grid (`dashboardColumns`, line 247) never engages for them. Content 712px of 1048px; first screen shows one list and no schedule, habits or focus. | Reference composition S-01; hierarchy; empty desktop width; Material 3 says cap long text, not the whole page. | Today only: content max width 1120 with a 2-column grid at 960px and up: left 2/3 (task list, grouped Overdue / Due today), right 1/3 (Schedule, Habits for today, Focus). Let built-in panels declare a span (task list = 2 of 3 columns, others 1). Keep 760 for reading screens (notes, settings). Gap 24, card padding 16, card radius 12. |
| 2 | Whole app, colour | Share of pixels on Today: navy `#0F2747` 17.4 percent, ivory 74 percent, copper-ish 0.008 percent. Accent appears only on the active nav icon, the New button is navy, the short "today" rule is 24px wide. | Brief: "dull colour use"; one accent must mark the primary action and selection. | Adopt one of the palette options (g). Make the primary button, selected row, active nav, progress, focus and the lead chart series carry the accent. |
| 3 | Habits, Focus, Notes, Goals, Plan, Calendar (desktop); Finance cards | `habits-desktop-light.png` (Daily routine / Wellness / Goals / Progress as bare centred lines), `focus-desktop-light.png` (History / Sound / Blocker / Timer settings as full-width outlined buttons), `notes-desktop-light.png` ("Reading list" centred), `goals-desktop-light.png`, `plan-desktop-dark.png` (the "<" and ">" day arrows stacked above and below a full-width "Pick a day" bar), `calendar-desktop-light.png` ("Plan this day" and "Add task" as two full-width bars), `finance-desktop-light.png` ("View budgets" centred in each card). Android versions are acceptable. | Hierarchy, consistency with TOKENS 16 (tabs, tertiary buttons, icon buttons); looks like an unstyled Column. | Desktop: render sibling destinations as the Tabs component (underline, 40px), page actions as a right-aligned button row in the page header (primary right, tertiary left), card links as tertiary text buttons aligned to the card header's right edge. Day stepper as `[<] Today [>]` inline. Hit these before any recolour. |
| 3b | Tasks, Android | `tasks-android-light.png`: first task starts at y about 520 of 844 (62 percent of the screen). Layers above it: top bar, title, two link buttons, smart-view tabs, view-mode tabs, search, filter chips, sort/group row, quick-add row. Filter chips measure about 28px tall. The FAB overlaps the third row's action. | mobile-first (core content first); TOKENS 14 (Android target 48px); TOKENS 16 chip 28px contradicts it. | Collapse to: title row with search icon, one row of smart-view tabs, a single "Filters" button with a count that opens a sheet (Project, Tag, Priority, Status, Sort, Group), view mode in an overflow menu. Move "Recurring tasks / Eisenhower matrix" into the overflow. Chips on Android get a 48px hit area (visual 32px + 8px padding each side). Reserve 88px bottom padding in lists so the FAB never covers a row action. |
| 4 | Charts | `chart_painters.dart:17-24` `chartSeriesColors`: info, copper, success, warning, danger, muted. Dataviz validator on those six (light): chroma floor FAIL (`#617083`, 0.035), CVD FAIL (`#16A34A` vs `#B87333`, deutan delta E 2.9; tritan 12.5). `charts.dart:187-192` status donut maps on-hold to copper and in-progress to info. | "One accent per chart"; colour-not-only; dataviz non-negotiables. | Lead series = accent fill; every other series a neutral step (5 steps per option in (g)); direct labels or legend plus a table view. For the status donut use the lead accent for the status being tracked and neutral steps for the rest; status colour stays on dots and chips only. |

### P2

| # | Screen | Evidence | Rule broken | Fix |
|---|---|---|---|---|
| 5 | Contrast gaps the verifier does not test | Baseline (g table): `text.muted` `#617083` on `surfaceSubtle` `#F1EDE6` = 4.33 (needs 4.5), on a selected row the same. White label on copper hover `#C98954` = 2.92. Semantic text on its soft background: success 4.19, warning 4.32, danger 4.12, info 4.41 light; danger 3.91 and info 3.82 dark. | WCAG 1.4.3. `verify_tokens.py` tests `text.primary` on soft backgrounds and icons at 3:1, but not muted on subtle, hover labels, or semantic text on soft. | Add those pairs to `verify_tokens.py`. Light muted becomes `#566377` (about 5.2 on subtle) or stop using muted on subtle. Hover on a filled accent button darkens (pressed darker still) instead of lightening, so the white label stays above 4.5. |
| 6 | Dark mode | `today-desktop-dark.png`. Sidebar `#0F2747` is lighter than the canvas `#0B1220`, so depth is inverted. Canvas to surface is 1.09:1 and the divider on surface is 1.38:1: cards are barely separated. `TfStatusTone.colorFor` ignores brightness (`colors.dart`, "Dark reuses them"). | Dark mode should keep surface steps and hairlines, sidebar darker than the page. | Dark has its own sidebar (darker than canvas), surface step of about +6 percent lightness per level (canvas, surface, raised), hairline `border.divider` at 1.4 to 1.6:1, status colours with dark values. All three palettes below do this. |
| 7 | Empty states | `finance-desktop-light.png`, `habits-desktop-light.png`, `notes-desktop-light.png`, `goals-desktop-light.png`: the same outline inbox icon, centred, with a 300px blank above and below. README requires five kinds that feel different. | Consistency, "five empty-state kinds". | Per-kind icon (32px, accent tint on a `surfaceSubtle` 56px rounded square), first-use shows one primary action and one starter list, all-done shows a quiet check and today's count. Top-align at 15 percent of the height, not dead centre. |
| 8 | Motion | `app_router.dart:262-265` hard-codes 300ms and the default curve (token `slow` is 280, curve `emphasized`). No `AnimatedList` or list enter/exit anywhere (grep). Checkbox, toggle, chip and tabs already use `TfMotion` (good). No page transition for Android routes other than task detail. No FAB, sheet-origin or number-tween motion. | TOKENS 17.3. | See (h). |
| 9 | Hierarchy on list screens | Today rows: 16px title, 14px muted meta, priority glyph 12px at the far right edge (`today-desktop-light.png`). Section label "Overdue 4 tasks" is Inter 14 500 in navy, the same weight as row titles. Page title 32px Tinos 400 beside a 14px sidebar reads light. | Hierarchy by size and colour (TOKENS 7 states weights 400 for headings by owner decision). | Keep 400. Raise the Today title to Display 40 (a true display moment), give section labels `text.secondary` and a trailing count in `text.muted`, show the priority glyph at 16px (TOKENS 18.4) with its label hidden on Android, overdue date in `danger.text` (already) with an icon. |
| 10 | Onboarding | `onboarding-desktop-light.png`: a 600px column, checkbox list, a full-width navy "Next" bar pinned to the bottom with 300px of nothing above it. | Composition, first impression. | Two-column welcome on desktop (left copy and choices, right a quiet preview of the Today screen built from real components), "Next" right-aligned under the choices. |

### P3

| # | Screen | Evidence | Fix |
|---|---|---|---|
| 11 | Progress (RPG) | `rpg-desktop-light.png`: three thin copper bars and a text list. | Give "Level 2" one large figure and a single bar with the lead accent; attributes become a quiet two-column list. |
| 12 | Analytics tiles | `analytics-desktop-light.png`: five equal stat cards, each ending "Nothing in the previous 30 days to compare with". The README lists "rows of identical stat cards". | One lead card (productivity score) plus compact tiles; replace the repeated no-comparison line with a muted dash. |
| 13 | Calendar all-day chips | `calendar-desktop-light.png`: titles truncated ("Renew car insur..."). | Tooltip with full title, 2-line wrap at 80px minimum width. |
| 14 | Appearance accent | `appearance-android-light.png` text under "Accent colour" runs under the FAB. | 88px bottom padding on scrollables (same as finding 3b). |

Cross-checks that came back clean: off-grid spacing (a regex scan of `EdgeInsets` and `SizedBox` values across `apps/taskflow/lib` and `packages/tf_ui/lib` found 2 values of 1px, 2 of 3px and 1 of 150px out of 1,192 SizedBox sites: `search/palette_view.dart:666`, `analytics/chart_frame.dart:327`, `automations/automation_logs.dart:347`); hard-coded colours (28 `Color(0x` literals outside `tokens/colors.dart`, 4 `Colors.white` uses in tooltip, colour picker and theme); focus ring `#3B82F6` is 3.47:1 on canvas and `#60A5FA` is 7.36:1 in dark (passes). Focus and keyboard behaviour were not rendered in these stills, so they were checked by token ratio only.

## (c) Already good, do not fix

- Token system and `verify_tokens.py` gate (93 of 93 pass), accent split into text and fill values, filled buttons using the text value for a white label.
- Priority as glyph plus colour (shape carries the level, TOKENS 16.2), status dots with labels.
- 4px spacing grid held almost everywhere; density toggle that never shrinks Android targets.
- Serif page title with the short "now" rule, Inter UI, quiet chrome, sentence case, no sparkle icons, no uppercase tracked labels, no emoji, no red count badges. The unslop audit found none of the listed generated tells in the app.
- Nav icons from one set with outline idle and filled active; sidebar 40px rows with a pill.
- `TfMotion` with a reduced-motion alternative in checkbox, toggle, chip, tabs, sheet, dialog, toast, nav item; skeleton shimmer.
- Copy: of 5,991 English strings only 18 match common AI or stock phrases (list in (f)); short strings are mostly free of exclamation marks and em dashes.
- Android shell: five destinations, one FAB, bottom nav matching `SH-03`.

## (d) Contrast summary

Method: WCAG 2.x relative luminance, computed in `palettes.py` (scratch) and cross-checked with `design-auditor/scripts/color_contrast_checker.py` on a scratch JSON of 632 pairs (every pair below, four palettes, light and dark). Requirements: 4.5:1 text, 3:1 large text and non-text (icons, dots, borders, chart marks, focus ring). `text.disabled` is exempt (WCAG 1.4.3) and listed for information. The full per-pair tables for all four palettes are in the appendix. Baseline fails ten pairs (finding 5); options A, B and C fail none.

| Palette | Mode | Lowest required pair (ratio) | text primary / secondary / muted on canvas | Accent text on canvas | Label on accent fill | Sidebar text / active on pill | Focus ring on canvas | Control border on canvas |
|---|---|---|---|---|---|---|---|---|
| Baseline | Light | onAccent on hover fill 2.92 (FAIL) | 14.12 / 6.53 / 4.76 | 4.54 | 4.82 | 12.76 / 5.87 | 3.47 | 3.06 |
| Baseline | Dark | info text on info soft 3.82 (FAIL) | 15.95 / 9.41 / 7.47 | 6.75 | 6.75 | 12.76 / 5.87 | 7.36 | 4.28 |
| A Tidewater | Light | status pending dot on canvas 3.04 | 15.46 / 7.72 / 5.69 | 4.90 | 5.20 | 10.93 / 5.86 | 3.98 | 3.51 |
| A Tidewater | Dark | chart step 4 on surface 3.61 | 16.28 / 10.63 / 7.71 | 9.17 | 8.30 | 13.26 / 8.87 | 10.90 | 4.05 |
| B Sunbaked | Light | status pending dot on canvas 3.11 | 14.94 / 8.35 / 6.11 | 4.96 | 5.34 | 10.49 / 6.49 | 5.64 | 3.95 |
| B Sunbaked | Dark | chart step 4 on surface 3.33 | 16.03 / 10.52 / 7.35 | 7.10 | 6.70 | 13.29 / 8.27 | 10.33 | 3.81 |
| C Daylight | Light | status pending dot on canvas 3.07 | 16.22 / 8.31 / 5.95 | 6.00 | 6.38 | 12.72 / 7.04 | 6.00 | 3.95 |
| C Daylight | Dark | control border on surface 3.60 | 16.07 / 10.43 / 7.35 | 7.30 | 7.05 | 12.05 / 8.58 | 9.39 | 3.90 |

(The lowest pair on the new palettes is a 3:1 non-text pair, so every text pair is at least 4.5:1.) Surface separation is the soft spot in all four: canvas to surface is only 1.06:1 in light and 1.06 to 1.09:1 in dark, so cards rely on a 1px divider (1.27 to 1.44:1 on surface, decorative and exempt) or the low elevation shadow. That is acceptable under WCAG, but if cards look washed out in review, raise the divider one step, not the canvas.

## (e) Per-skill verdicts

Scope note: for skills that ship long references I applied the checklist in SKILL.md; I did not run any script against the repo other than the two named below.

| Skill | Verdict | Basis |
|---|---|---|
| accessibility-review | B | Contrast holds except finding 5; Android target 48px is violated by 28px chips (3b); focus ring passes 3:1; no keyboard or screen-reader pass on stills. |
| design-critique | C+ | First impression: monochrome, dull. Hierarchy weak on Today and list screens; strong consistency. Findings 1, 2, 9. |
| design-system | A- | Token coverage is high, 28 hard-coded colour literals outside tokens, naming consistent, the missing tokens are `surfaceRaised`, `accent.pressed`, `selected`, `chart.*`. |
| design-system-creation | A- | Foundations, components and patterns are layered; dark-mode values are generated per role, but dark status colours reuse light. |
| design-review | B- | 7-phase check on stills: layout bugs on desktop sub-navigation (3), Android density (3b); phases 5 to 7 (forms, console) not run. |
| design-auditor | B | `color_contrast_checker.py` on 632 pairs: baseline fails 10, options fail 0. No other script run against the repo. Slop detector not run (rule). |
| ux-copy | A- | Strings are clear and short; a few awkward lines in (f). |
| design-handoff | Delivered | (g) token mapping with light and dark values, (h) motion with durations and curves. |
| material-3 | B | Adaptive layout is the gap: 760px cap and full-width panels ignore the "constrain to 840 to 1000 and use panes" guidance on 1200dp. Tonal surfaces and 8dp rhythm are followed. |
| interaction-design | B | Micro-interactions at `fast`/`base` are right; missing list enter/exit, completion feedback and sheet origin motion (h). |
| mobile-first-design | C+ | Tasks Android puts the first row at 62 percent of the screen (3b); FAB overlap. Bottom nav of 5 is right. |
| nielsen-heuristics-audit | B | Visibility of status good (toasts with undo); consistency broken by the sub-navigation variants (3) severity 3; minimalist design broken on Tasks Android (3b) severity 3; recognition vs recall fine. |
| wcag-accessibility-audit | B | As accessibility-review; WCAG 2.2 target size 24px minimum met everywhere, 48px app rule not met by chips. 1.4.11 holds for borders (3.06 minimum in baseline). |
| ux-audit-rethink | B- | Useful: yes; desirable: weak (colour, empty states); findable: sub-navigation unclear on desktop. Rethink list in (h). |
| internationalization-i18n | B+ (not re-tested) | Seven locales, ICU plurals, script fallbacks, RTL tests exist; relies on the P9-T06 sweep. The new palettes do not touch text length. |
| flutter-fix-layout-issues | A- | No overflow in the 76 renders (no yellow-black stripes, no console overflow messages in the render logs). |
| flutter-build-responsive-layout | C+ | Breakpoints exist but the desktop pages use one capped column; the dashboard grid supports 3 columns and is unused for the main panels (1). |
| flutter-add-widget-preview | N/A, advice | Add `@Preview` for the token swatch and one task row per palette to make the owner's choice testable; not added (report only). |
| unslop (audit only) | A- | No glow, gradient, emoji, sparkle, uppercase labels, hype copy or pulsing found. Template check: a screen swapped to another product would still fit (weak signature beyond the copper rule and serif), which is finding 2. |
| ui-ux-pro-max | Partial | The skill's `search.py` scripts are not present in `/root/.claude/skills/synced/*/ui-ux-pro-max/` (only SKILL.md and references exist), so `--design-system`, `--domain color/typography/style/chart` could not be run. I applied its priority rule table instead: accessibility, touch, layout and chart rules drive findings 3b, 4, 5. Not reproduced here: its palette database. |
| humanizer | A- | Ran the pattern list over `app_en.arb`: no em or en dashes, no exclamation marks, no "seamless", "journey" or sparkle words in 5,991 strings. 18 stock-phrase hits ("Something went wrong", "Unlock"), see (f). |
| dataviz | C+ | Charts fail the single-accent rule and CVD separation (finding 4). Fixed by the lead-plus-neutral ramp in (g): the option previews use it. |

## (f) Strings to reword

All are in `apps/taskflow/lib/l10n/app_en.arb`. The ARB was not changed.

| Key | Current | Proposed |
|---|---|---|
| `errorGenericTitle` | Something went wrong | Could not load this screen |
| `notesLoadError` | Something went wrong while reading your notes. Nothing was lost. | Your notes did not load. Nothing was lost. |
| `neditLoadError` | Something went wrong while reading the note. Nothing was changed. | This note did not load. Nothing was changed. |
| `readingLoadError` | Something went wrong while reading your list. Nothing was lost. | Your reading list did not load. Nothing was lost. |
| `templatesLoadError` | Something went wrong while reading your templates. Nothing was lost. | Your templates did not load. Nothing was lost. |
| `templatesApplyFailed` | Nothing was created. Something went wrong, and no task, milestone or project was added. Try again. | The template was not applied, so nothing was added. Try again. |
| `anlDeltaNoBase` | Nothing in the previous {days} days to compare with | No data in the previous {days} days (or show a muted dash) |
| `anlFigHabitsNeeds` | Needs a scheduled habit day in this period | Schedule a habit day to see this |
| `habitsEmptyTitle` | Habits you repeat, counted for you | Track habits you repeat |
| `habitsStarterAdd` / `routineStarterAdd` | Add {name} (renders "Add Drink water") | {name} (the row is already a button; a "+" icon carries "add") |
| `fdashChangeMore` | Spending is {percent} percent more than last month. | Spending is up {percent}% on last month. |
| `fdashRate` | Savings rate: {percent} percent of income. | You saved {percent}% of income. |
| `appearAccentBody` | Used for buttons, highlights and progress. A colour is adjusted when needed so text on it stays readable. | Used for buttons, highlights and progress. We adjust it where needed so text stays readable. |
| `appearDensityBody` | How much room rows and controls take on a computer. Phones keep full-size touch targets, and a task list you set yourself keeps its own choice. | Row and control spacing on a computer. Phones keep full-size touch targets. A task list you set up yourself keeps its own density. |
| `onboardWelcomeBody` | Tasks, time, habits, notes and money in one place that stays on your devices. Two quick choices make it fit you; both can be changed later. | Tasks, time, habits, notes and money in one app, stored on your devices. Two quick choices set it up; you can change both later. |
| `sysstMigratingBody` | TaskFlow is opening your database. After an update this can take a moment. Please keep the app open. | TaskFlow is updating your data. This can take a minute. Keep the app open. |
| `rcardHintHeading` / `blockerOverrideOnce` | How to unlock / Unlock once | How to earn it / Allow once (game and blocker wording differ; "unlock" is a stock word) |

## (g) Palette options

All four are complete light and dark sets, each designed separately: dark is not an inversion. It has its own surface steps (canvas, surface, raised at about 5 to 6 percent lightness apart), hairline borders instead of shadows, an accent that is lighter and slightly less saturated, its own priority and status values, and a sidebar darker than the page. Every colour is solid, no gradients, glow or purple-to-blue. Swatches: `docs/screenshots/design-audit/palettes/<option>/swatches-light.png` and `swatches-dark.png`. Renders: Today desktop, Money (finance) dashboard desktop, Analytics desktop, Tasks Android, Settings > Appearance Android, in light and dark, in the same folders; `contact-sheet.png` per option (light left, dark right); `docs/screenshots/design-audit/palettes/comparison-all.png` for all four.

Preview honesty: the renders recolour tokens only (a scratch copy of the repo patched `tokens/colors.dart` and `chart_painters.dart`; the audit tree is untouched). Layout is identical to the baseline, which is why Today still looks like one column. In the chart renders the lead-plus-neutral series are real; the pill of accent on the Finance net-worth bars shows how the lead colour lands. The Money dashboard is seeded with three accounts and a month of transactions.

### Baseline: Navy and Copper (current)

Navy `#0F2747` sidebar in both modes, ivory `#FAF8F3` canvas, copper `#A0642C` text and `#B87333` fill, dark canvas `#0B1220`. Values in the appendix table and in `TOKENS.md` 1 to 6. Verdict: accessible and consistent, but dull (finding 2) and its chart palette fails (finding 4).

### A. Tidewater: fresh teal on mint-white, light sidebar

Energy: calm, clear water, a clean desk. A light mint sidebar removes the 17 percent navy slab; the teal accent is the only strong colour, so the primary action, selection and lead chart series are unmistakable. Success green is a warmer, yellower green so it stays distinct from the teal; every status also carries an icon. Dark: green-black canvas, teal lifted to `#3CC9B5` with dark `#06201C` labels (8.30:1).

### B. Sunbaked: terracotta and sand, deep-green sidebar

Energy: warm, grounded, craft. Keeps the ivory and serif warmth and the copper lineage, but the accent is a livelier terracotta `#B8461F` with a deep green `#1E3B30` sidebar in light and a green-black in dark. Danger is a cooler crimson `#B3142E` so overdue never reads as the accent; red text always has an icon. Risk: terracotta and danger sit close in hue, so rely on the icon, never colour alone.

### C. Daylight: clean cobalt on near-white, white sidebar

Energy: crisp and quick. A cool near-white canvas, a white sidebar with a pale blue pill, a vivid cobalt `#2250E0`. The most conventional of the three. Info moves to a cyan `#0B6A94` so it is not confused with the accent. Dark: ink-blue canvas, periwinkle accent `#7C9CFF` with dark labels (7.05:1).

### Token mapping (light L and dark D, hex without `#`)

New tokens needed: `color.surfaceRaised`, `color.accent.pressed`, `color.selected`, `color.chart.1..5` (lead plus four neutral steps; a sixth series reuses step 4). Rename `copper.*` to `accent.*` when the palette is chosen. `color.primary` (primary button fill) becomes the accent text value; in the baseline it stays navy, so the primary action and the accent are one colour in A, B and C. `TfSidebarColors` stops being fixed: it becomes a per-theme set (A light sidebar, B and C light and dark).

| TOKENS.md / Tf name | A L | A D | B L | B D | C L | C D |
|---|---|---|---|---|---|---|
| color.background | F5F9F7 | 0A1311 | FBF6EE | 14100D | F6F8FC | 0B101B |
| color.surface | FFFFFF | 111D1A | FFFDF9 | 1C1713 | FFFFFF | 121927 |
| color.surfaceSubtle | E9F1ED | 1B2E29 | F3EADC | 2E261F | ECF0F7 | 1F2A40 |
| color.surfaceRaised (new) | FFFFFF | 182824 | FFFFFF | 27201A | FFFFFF | 1A2335 |
| color.primary / primary button fill | 0B7A71 | 3CC9B5 | B8461F | E8845A | 2250E0 | 7C9CFF |
| color.onPrimary | FFFFFF | 06201C | FFFFFF | 2A1008 | FFFFFF | 0A1230 |
| color.copper.text -> color.accent.text | 0B7A71 | 3CC9B5 | B8461F | E8845A | 2250E0 | 7C9CFF |
| color.copper.fill -> color.accent.fill | 0E9488 | 3CC9B5 | D0623A | E8845A | 3366F0 | 7C9CFF |
| accent hover (copper 500) | 096159 | 62D8C7 | 9C3715 | F19B76 | 1A40BC | 9BB4FF |
| accent pressed (new) | 074A44 | 2BAE9C | 842D0F | D06E45 | 143397 | 6285F2 |
| accentSubtle -> accent.subtle | E2F4F0 | 143530 | FCEBE2 | 3A2519 | E0E8FF | 1B2A52 |
| color.text.primary | 0F231E | E5F1ED | 2A1F17 | F3EBE2 | 101A33 | E7ECF7 |
| color.text.secondary | 3B544D | B3C7C0 | 574638 | CDBFB0 | 3E4A66 | B6C0D8 |
| color.text.muted | 4F685F | 93ABA3 | 6B5A4C | AE9F8F | 536079 | 96A1BC |
| color.text.disabled | 8CA39A | 62796F | A09080 | 766859 | 8791A6 | 66718C |
| color.border.divider | D9E6E0 | 25382F | E8DCC9 | 3A3027 | DFE5EF | 2A3550 |
| color.border.interactive | 6F8A81 | 5F7A71 | 8A7863 | 7E6D5B | 6F7C96 | 62709A |
| color.border.strong | 51695F | 8FA89F | 6A5948 | AA9983 | 505C77 | 93A0C0 |
| color.border.focus / focusRing.color | 0E8A80 | 5FD8C8 | 1F6F55 | 7FD0A4 | 2250E0 | 9BB4FF |
| selected row (new color.selected) | DDF0EA | 173530 | F8E6DB | 2F2319 | E3EAFF | 1B2A52 |
| success.text | 2B7A33 | 6FCB7A | 2A7A4A | 62C48A | 1A7B43 | 5CCB8B |
| success.fill | 3E9B47 | 6FCB7A | 3A9560 | 62C48A | 2E9A5E | 5CCB8B |
| success.soft | E6F3E4 | 15301C | E3F2E7 | 15301F | E3F4EA | 14301F |
| warning.text | 8A5A00 | E8B04A | 8A5600 | E7B04C | 8A5800 | E6B04C |
| warning.fill | C98400 | E8B04A | C27E00 | E7B04C | C48000 | E6B04C |
| warning.soft | FBF0D6 | 33290F | FBEFD3 | 352A12 | FBF0D5 | 352A12 |
| danger.text | C42B2B | F27A72 | B3142E | F0738A | C9283C | F27583 |
| danger.fill | D23A3A | F27A72 | C8283F | F0738A | D9364A | F27583 |
| danger.soft | FCE9E6 | 3A1E1D | FBE6E6 | 3C1D25 | FCE8EA | 3A1E25 |
| info.text | 1A62B0 | 6DB4EE | 2A66A8 | 6FAEE8 | 0B6A94 | 52BCDF |
| info.fill | 2B7BD0 | 6DB4EE | 3F80C4 | 6FAEE8 | 1688B5 | 52BCDF |
| info.soft | E4EFFA | 14283B | E4EEF8 | 16283A | E1F2F8 | 12303B |
| TfSidebarColors.background | EBF3EF | 070E0D | 1E3B30 | 0E1A15 | FFFFFF | 080C15 |
| TfSidebarColors.text | 1C3A33 | C7D9D3 | E8F0EA | D3E2D9 | 26324F | C3CBE0 |
| TfSidebarColors.textMuted | 4B665E | 93ABA3 | B7CABF | 9FB5A8 | 536079 | 8F9AB5 |
| TfSidebarColors.textActive | 085F57 | 6BE0D0 | FFD6BC | FFC8A6 | 1A40BC | B0C3FF |
| TfSidebarColors.pillActive | D0E8E1 | 14302B | 2E5243 | 1E3A2E | E4EBFF | 1A2646 |
| TfSidebarColors.divider | D3E1DB | 1E302B | 36594A | 22392F | E1E6F0 | 1B2438 |
| priority veryHigh/high/medium/low/veryLow (16.2) | B3261E A4500C 6E5A00 1F6283 51695F | F27A72 E69452 D0BC4E 6FB0D2 93ABA3 | B3142E A0480C 6A5A12 2D6280 6A5948 | F0738A E8924E D2BC52 74B0D0 AE9F8F | B3261E A4500C 6E5A00 2A5F9A 536079 | F27583 E8924E D2BC52 74A6E0 96A1BC |
| status completed..cancelled (16.1) | 3E9B47 2B7BD0 C58100 6F8A81 7A5AA8 D23A3A | 6FCB7A 6DB4EE E8B04A 93ABA3 B096DA F27A72 | 3A9560 3F80C4 C27E00 8A7863 7A5AA8 C8283F | 62C48A 6FAEE8 E7B04C AE9F8F B096DA F0738A | 2E9A5E 3366F0 C48000 6F7C96 7A5AA8 D9364A | 5CCB8B 7C9CFF E6B04C 96A1BC B096DA F27583 |
| chart series 1..5 (new color.chart.*) | 0E9488 4C6A61 6A877D 6D897F 7A968C | 3CC9B5 A5BDB5 82A097 678379 5D786F | D0623A 5E4D3E 7C6B5B 8A7967 968573 | E8845A BDAE9D 9C8D7C 7E6F60 76695A | 3366F0 47546F 66738D 76829C 8390A8 | 7C9CFF B3BDD6 919CB8 74809C 66728F |
Sidebar fields map to `TfSidebarColors` (`background`, `text`, `textMuted`, `textActive`, `pillActive`, `divider`); `pillHover` is the midpoint of background and pill. Priority is `veryHigh high medium low veryLow`; status is `completed inProgress pending notStarted onHold cancelled`; chart is `lead step1 step2 step3 step4`.

### Recommendation

**A, Tidewater**, then B. Why: (1) it is the only option that removes the heavy dark slab in light mode and so changes the feel of every desktop screen, not only the buttons; (2) one strong hue against mint-tinted neutrals reads fresh and calm, which suits a focus and task product, and keeps the "quiet chrome" identity; (3) it has the widest contrast headroom for the accent (4.90:1 as text on canvas, 5.20:1 white label) and the dark set is the most comfortable (canvas `#0A1311`, text 16.28:1, accent 9.17:1); (4) teal does not collide with a semantic colour the way cobalt collides with info (C) or terracotta with danger (B). Choose B instead if the owner wants to keep the warm ivory and copper heritage: it is the safest continuity from the current brand. Choose C only if the owner wants the most neutral SaaS look. Whichever is chosen, ship it with the Today restructure and the sub-navigation fixes, because colour alone leaves the layout flat.

Implementation order once chosen: update the two `TfColorSet` constants and `TfSidebarColors`, add the five new tokens, extend `verify_tokens.py` with the pairs in finding 5, change `chartSeriesColors`, regenerate goldens.

## (h) Screen and motion improvements

### Screens to restructure, in order

1. **Today (desktop first).** Two columns at 960px and up, 1120 max. Left 2/3: quick add, the task list in two groups (Overdue, Due today) as one card with row dividers, then a collapsed "Later this week". Right 1/3: Today's schedule (events and time blocks; colour only by area or project), Habits for today (check circles), Focus (a start button and today's total), a compact month strip. Header: "Today" Display 40, date and the short accent rule, one primary "Add task". No stat-card row. Android stays one column: header, quick add, tasks, then horizontally scrollable Habits and Focus cards below.
2. **Desktop sub-navigation (finding 3):** Habits, Focus, Notes, Goals, Plan, Calendar, Finance cards. Tabs for siblings, header action row, card header links.
3. **Tasks Android (3b):** one Filters button and sheet, overflow menu for secondary links, 48px chips, FAB clearance.
4. **Finance dashboard:** one lead card (net worth, large figure, change versus last month), spending-by-category as a list with thin bars and the donut, accounts as a compact list, upcoming bills. Figures in tabular numerals.
5. **Analytics:** one lead chart (completion trend, lead accent), a ranked list for status, compact tiles; remove repeated no-comparison lines.
6. **Empty states and onboarding:** per-kind icons, top-aligned, one starter list; onboarding two-column with a live preview.
7. **Dark mode pass:** sidebar darker than canvas, hairlines at 1.4 to 1.6:1, dark status colours.

### Animations (TOKENS 17 durations and curves; every one has a reduced-motion alternative from 17.5)

| Where | Motion | Duration and curve | Reduced |
|---|---|---|---|
| Android page transition | Shared-axis: new page slides 24px from the right and fades; predictive back drives it (progress-driven, interruptible) | `slow` 280ms, `emphasized` | 100ms crossfade, no movement |
| Desktop sidebar navigation | None (stays instant per 17.3) | `instant` | same |
| Task detail drawer | Fade plus 16px slide from the right (replace the hard-coded 300ms in `app_router.dart:262-265`) | `slow`, `emphasized` | 100ms fade |
| List item enter | Fade and 8px rise, staggered 30ms, first 8 rows only, only on user-triggered insertion, never on a background data update (17.4) | `base`, `enter` | none, appears |
| List item exit (complete, delete) | Row collapses height and fades, the "Undo" toast appears | `base`, `exit` | opacity only |
| Checkbox complete | Check draws in, the title strikes through left to right, the row dims to 60 percent, then moves to Completed after 600ms | `fast` check, `base` strike | instant state change |
| Quick-add commit | New row fades in at its sorted place, input keeps focus | `base`, `enter` | none |
| FAB | Appears with a 0.9 to 1.0 scale and fade on route enter; presses scale to 0.97; hides while scrolling down, shows on scroll up (translate 16px) | `fast` press, `base` show/hide | opacity only, no hide |
| Sheets and dialogs | Rise from the trigger side (bottom sheet slides 32px; dialog scales 0.96 to 1.0 with fade) | `slow`, `emphasized` | 100ms fade |
| Number tween | Only for non-money counts: task counts, streaks, focus minutes, XP. A change tweens over 400ms with `standard`. Money, timers and balances never animate (17.4) | `deliberate` for celebration figures, `base` for counts | instant |
| Progress bars and donut | Fill from 0 on first appearance only | `base`, `standard` | static |
| Tab indicator and segmented selection | Slide to the new tab | `base`, `standard` | instant |
| Level up or badge | Single scale 1.0 to 1.06 to 1.0 with `celebrate` (easeOutBack) | `deliberate` | static badge |

Constraints: transform and opacity only (low-end Android floor, 17.6), no spring or bounce, no entrance animation before first paint, a single `TfMotion.of(context)` entry point for every addition, plus a widget test that pumps with `disableAnimations: true` for each new animation.

## Not done and why

- `ui-ux-pro-max` scripts: not present on this machine (see (e)); no palette database results are quoted.
- The scratch harnesses (`apps/taskflow/test/screenshots/audit_scratch_test.dart` and the palette harness) are not committed: `tool/gate.sh` runs `flutter test -x sweep`, so a harness there would run in the gate and it leaves pending timers (it fails after writing its PNG). The palette patcher lives in the session scratchpad only.
- No focus-ring, hover or pressed states were rendered; those were checked by token ratio.

## Appendix: full contrast tables

Columns: pair, required ratio, foreground / background hex, ratio. "FAIL" marks a miss.

#### Contrast table: baseline

| Pair | Need | Light fg / bg | Light | Dark fg / bg | Dark |
|---|---|---|---|---|---|
| text.primary on canvas | 4.5 | 0F2747 / FAF8F3 | 14.12 | E8EDF7 / 0B1220 | 15.95 |
| text.primary on surface | 4.5 | 0F2747 / FFFFFF | 14.98 | E8EDF7 / 111B2E | 14.66 |
| text.primary on raised | 4.5 | 0F2747 / FFFFFF | 14.98 | E8EDF7 / 1B263B | 12.90 |
| text.primary on subtle | 4.5 | 0F2747 / F1EDE6 | 12.84 | E8EDF7 / 1B263B | 12.90 |
| text.primary on selected row | 4.5 | 0F2747 / F1EDE6 | 12.84 | E8EDF7 / 1B263B | 12.90 |
| text.secondary on canvas | 4.5 | 4A5B72 / FAF8F3 | 6.53 | B2B8C5 / 0B1220 | 9.41 |
| text.secondary on surface | 4.5 | 4A5B72 / FFFFFF | 6.93 | B2B8C5 / 111B2E | 8.65 |
| text.secondary on raised | 4.5 | 4A5B72 / FFFFFF | 6.93 | B2B8C5 / 1B263B | 7.61 |
| text.secondary on subtle | 4.5 | 4A5B72 / F1EDE6 | 5.94 | B2B8C5 / 1B263B | 7.61 |
| text.secondary on selected row | 4.5 | 4A5B72 / F1EDE6 | 5.94 | B2B8C5 / 1B263B | 7.61 |
| text.muted on canvas | 4.5 | 617083 / FAF8F3 | 4.76 | 9DA4B1 / 0B1220 | 7.47 |
| text.muted on surface | 4.5 | 617083 / FFFFFF | 5.06 | 9DA4B1 / 111B2E | 6.87 |
| text.muted on raised | 4.5 | 617083 / FFFFFF | 5.06 | 9DA4B1 / 1B263B | 6.04 |
| text.muted on subtle | 4.5 | 617083 / F1EDE6 | 4.33 FAIL | 9DA4B1 / 1B263B | 6.04 |
| text.muted on selected row | 4.5 | 617083 / F1EDE6 | 4.33 FAIL | 9DA4B1 / 1B263B | 6.04 |
| text.disabled on canvas (exempt, info) | n/a | 84909D / FAF8F3 | 3.06 | 727988 / 0B1220 | 4.28 |
| accent text on canvas | 4.5 | A0642C / FAF8F3 | 4.54 | D28B57 / 0B1220 | 6.75 |
| accent text on surface | 4.5 | A0642C / FFFFFF | 4.82 | D28B57 / 111B2E | 6.21 |
| accent text on accentSubtle | 4.5 | A0642C / F3E4D6 | 3.88 FAIL | D28B57 / 2A2A33 | 5.12 |
| onAccent label on accent fill | 4.5 | FFFFFF / A0642C | 4.82 | 0B1220 / D28B57 | 6.75 |
| onAccent on accent hover | 4.5 | FFFFFF / C98954 | 2.92 FAIL | 0B1220 / E0A070 | 8.41 |
| onAccent on accent pressed | 4.5 | FFFFFF / 8A5424 | 6.22 | 0B1220 / B87333 | 4.94 |
| accent fill (indicator) on canvas | 3.0 | B87333 / FAF8F3 | 3.57 | D28B57 / 0B1220 | 6.75 |
| accent fill (indicator) on surface | 3.0 | B87333 / FFFFFF | 3.79 | D28B57 / 111B2E | 6.21 |
| control border on canvas | 3.0 | 84909D / FAF8F3 | 3.06 | 727988 / 0B1220 | 4.28 |
| control border on surface | 3.0 | 84909D / FFFFFF | 3.25 | 727988 / 111B2E | 3.94 |
| strong border on canvas | 3.0 | 617083 / FAF8F3 | 4.76 | 9DA4B1 / 0B1220 | 7.47 |
| focus ring on canvas | 3.0 | 3B82F6 / FAF8F3 | 3.47 | 60A5FA / 0B1220 | 7.36 |
| focus ring on surface | 3.0 | 3B82F6 / FFFFFF | 3.68 | 60A5FA / 111B2E | 6.77 |
| sidebar text on sidebar | 4.5 | E8EDF7 / 0F2747 | 12.76 | E8EDF7 / 0F2747 | 12.76 |
| sidebar muted on sidebar | 4.5 | B2B8C5 / 0F2747 | 7.53 | B2B8C5 / 0F2747 | 7.53 |
| sidebar active text on active pill | 4.5 | E0B08A / 1B3A63 | 5.87 | E0B08A / 1B3A63 | 5.87 |
| sidebar text on active pill | 4.5 | E8EDF7 / 1B3A63 | 9.76 | E8EDF7 / 1B3A63 | 9.76 |
| success text on canvas | 4.5 | 12843C / FAF8F3 | 4.51 | 22C55E / 0B1220 | 8.22 |
| success text on surface | 4.5 | 12843C / FFFFFF | 4.78 | 22C55E / 111B2E | 7.55 |
| success text on success soft | 4.5 | 12843C / E7F3EA | 4.19 FAIL | 22C55E / 14301F | 6.26 |
| text.primary on success soft | 4.5 | 0F2747 / E7F3EA | 13.13 | E8EDF7 / 14301F | 12.15 |
| success fill on surface (icon/bar) | 3.0 | 16A34A / FFFFFF | 3.30 | 22C55E / 111B2E | 7.55 |
| warning text on canvas | 4.5 | 9D6507 / FAF8F3 | 4.60 | FBBF24 / 0B1220 | 11.22 |
| warning text on surface | 4.5 | 9D6507 / FFFFFF | 4.89 | FBBF24 / 111B2E | 10.31 |
| warning text on warning soft | 4.5 | 9D6507 / FAF0DE | 4.32 FAIL | FBBF24 / 36352C | 7.39 |
| text.primary on warning soft | 4.5 | 0F2747 / FAF0DE | 13.26 | E8EDF7 / 36352C | 10.51 |
| warning fill on surface (icon/bar) | 3.0 | C68009 / FFFFFF | 3.23 | FBBF24 / 111B2E | 10.31 |
| danger text on canvas | 4.5 | DC2626 / FAF8F3 | 4.55 | EF4444 / 0B1220 | 4.98 |
| danger text on surface | 4.5 | DC2626 / FFFFFF | 4.83 | EF4444 / 111B2E | 4.57 |
| danger text on danger soft | 4.5 | DC2626 / FBE9E7 | 4.12 FAIL | EF4444 / 352232 | 3.91 FAIL |
| text.primary on danger soft | 4.5 | 0F2747 / FBE9E7 | 12.78 | E8EDF7 / 352232 | 12.54 |
| danger fill on surface (icon/bar) | 3.0 | DC2626 / FFFFFF | 4.83 | EF4444 / 111B2E | 4.57 |
| info text on canvas | 4.5 | 2563EB / FAF8F3 | 4.87 | 3B82F6 / 0B1220 | 5.09 |
| info text on surface | 4.5 | 2563EB / FFFFFF | 5.17 | 3B82F6 / 111B2E | 4.68 |
| info text on info soft | 4.5 | 2563EB / E8EDFB | 4.41 FAIL | 3B82F6 / 182B4E | 3.82 FAIL |
| text.primary on info soft | 4.5 | 0F2747 / E8EDFB | 12.80 | E8EDF7 / 182B4E | 11.97 |
| info fill on surface (icon/bar) | 3.0 | 2563EB / FFFFFF | 5.17 | 3B82F6 / 111B2E | 4.68 |
| priority veryHigh on canvas (text) | 4.5 | B3261E / FAF8F3 | 6.16 | F0746C / 0B1220 | 6.62 |
| priority veryHigh on surface (text) | 4.5 | B3261E / FFFFFF | 6.54 | F0746C / 111B2E | 6.08 |
| priority high on canvas (text) | 4.5 | A85410 / FAF8F3 | 5.02 | E39052 / 0B1220 | 7.47 |
| priority high on surface (text) | 4.5 | A85410 / FFFFFF | 5.33 | E39052 / 111B2E | 6.87 |
| priority medium on canvas (text) | 4.5 | 6B5E16 / FAF8F3 | 6.11 | CDB84C / 0B1220 | 9.41 |
| priority medium on surface (text) | 4.5 | 6B5E16 / FFFFFF | 6.49 | CDB84C / 111B2E | 8.65 |
| priority low on canvas (text) | 4.5 | 2F5E7A / FAF8F3 | 6.59 | 6AA6C8 / 0B1220 | 7.04 |
| priority low on surface (text) | 4.5 | 2F5E7A / FFFFFF | 6.99 | 6AA6C8 / 111B2E | 6.48 |
| priority veryLow on canvas (text) | 4.5 | 617083 / FAF8F3 | 4.76 | 9DA4B1 / 0B1220 | 7.47 |
| priority veryLow on surface (text) | 4.5 | 617083 / FFFFFF | 5.06 | 9DA4B1 / 111B2E | 6.87 |
| status completed dot on surface | 3.0 | 16A34A / FFFFFF | 3.30 | 22C55E / 111B2E | 7.55 |
| status completed dot on canvas | 3.0 | 16A34A / FAF8F3 | 3.11 | 22C55E / 0B1220 | 8.22 |
| status inProgress dot on surface | 3.0 | 2563EB / FFFFFF | 5.17 | 3B82F6 / 111B2E | 4.68 |
| status inProgress dot on canvas | 3.0 | 2563EB / FAF8F3 | 4.87 | 3B82F6 / 0B1220 | 5.09 |
| status pending dot on surface | 3.0 | C68009 / FFFFFF | 3.23 | FBBF24 / 111B2E | 10.31 |
| status pending dot on canvas | 3.0 | C68009 / FAF8F3 | 3.05 | FBBF24 / 0B1220 | 11.22 |
| status notStarted dot on surface | 3.0 | 84909D / FFFFFF | 3.25 | 9DA4B1 / 111B2E | 6.87 |
| status notStarted dot on canvas | 3.0 | 84909D / FAF8F3 | 3.06 | 9DA4B1 / 0B1220 | 7.47 |
| status onHold dot on surface | 3.0 | 7A5AA8 / FFFFFF | 5.45 | A58AD0 / 111B2E | 5.86 |
| status onHold dot on canvas | 3.0 | 7A5AA8 / FAF8F3 | 5.13 | A58AD0 / 0B1220 | 6.37 |
| status cancelled dot on surface | 3.0 | DC2626 / FFFFFF | 4.83 | EF4444 / 111B2E | 4.57 |
| status cancelled dot on canvas | 3.0 | DC2626 / FAF8F3 | 4.55 | EF4444 / 0B1220 | 4.98 |
| chart series 1 on surface | 3.0 | 2563EB / FFFFFF | 5.17 | 3B82F6 / 111B2E | 4.68 |
| chart series 2 on surface | 3.0 | B87333 / FFFFFF | 3.79 | D28B57 / 111B2E | 6.21 |
| chart series 3 on surface | 3.0 | 16A34A / FFFFFF | 3.30 | 22C55E / 111B2E | 7.55 |
| chart series 4 on surface | 3.0 | C68009 / FFFFFF | 3.23 | FBBF24 / 111B2E | 10.31 |
| chart series 5 on surface | 3.0 | DC2626 / FFFFFF | 4.83 | EF4444 / 111B2E | 4.57 |

#### Contrast table: A-tidewater

| Pair | Need | Light fg / bg | Light | Dark fg / bg | Dark |
|---|---|---|---|---|---|
| text.primary on canvas | 4.5 | 0F231E / F5F9F7 | 15.46 | E5F1ED / 0A1311 | 16.28 |
| text.primary on surface | 4.5 | 0F231E / FFFFFF | 16.41 | E5F1ED / 111D1A | 14.93 |
| text.primary on raised | 4.5 | 0F231E / FFFFFF | 16.41 | E5F1ED / 182824 | 13.26 |
| text.primary on subtle | 4.5 | 0F231E / E9F1ED | 14.28 | E5F1ED / 1B2E29 | 12.34 |
| text.primary on selected row | 4.5 | 0F231E / DDF0EA | 13.85 | E5F1ED / 173530 | 11.42 |
| text.secondary on canvas | 4.5 | 3B544D / F5F9F7 | 7.72 | B3C7C0 / 0A1311 | 10.63 |
| text.secondary on surface | 4.5 | 3B544D / FFFFFF | 8.20 | B3C7C0 / 111D1A | 9.75 |
| text.secondary on raised | 4.5 | 3B544D / FFFFFF | 8.20 | B3C7C0 / 182824 | 8.66 |
| text.secondary on subtle | 4.5 | 3B544D / E9F1ED | 7.13 | B3C7C0 / 1B2E29 | 8.06 |
| text.secondary on selected row | 4.5 | 3B544D / DDF0EA | 6.92 | B3C7C0 / 173530 | 7.46 |
| text.muted on canvas | 4.5 | 4F685F / F5F9F7 | 5.69 | 93ABA3 / 0A1311 | 7.71 |
| text.muted on surface | 4.5 | 4F685F / FFFFFF | 6.04 | 93ABA3 / 111D1A | 7.08 |
| text.muted on raised | 4.5 | 4F685F / FFFFFF | 6.04 | 93ABA3 / 182824 | 6.28 |
| text.muted on subtle | 4.5 | 4F685F / E9F1ED | 5.25 | 93ABA3 / 1B2E29 | 5.85 |
| text.muted on selected row | 4.5 | 4F685F / DDF0EA | 5.10 | 93ABA3 / 173530 | 5.41 |
| text.disabled on canvas (exempt, info) | n/a | 8CA39A / F5F9F7 | 2.53 | 62796F / 0A1311 | 4.02 |
| accent text on canvas | 4.5 | 0B7A71 / F5F9F7 | 4.90 | 3CC9B5 / 0A1311 | 9.17 |
| accent text on surface | 4.5 | 0B7A71 / FFFFFF | 5.20 | 3CC9B5 / 111D1A | 8.41 |
| accent text on accentSubtle | 4.5 | 0B7A71 / E2F4F0 | 4.57 | 3CC9B5 / 143530 | 6.46 |
| onAccent label on accent fill | 4.5 | FFFFFF / 0B7A71 | 5.20 | 06201C / 3CC9B5 | 8.30 |
| onAccent on accent hover | 4.5 | FFFFFF / 096159 | 7.33 | 06201C / 62D8C7 | 9.88 |
| onAccent on accent pressed | 4.5 | FFFFFF / 074A44 | 10.14 | 06201C / 2BAE9C | 6.20 |
| accent fill (indicator) on canvas | 3.0 | 0E9488 / F5F9F7 | 3.53 | 3CC9B5 / 0A1311 | 9.17 |
| accent fill (indicator) on surface | 3.0 | 0E9488 / FFFFFF | 3.74 | 3CC9B5 / 111D1A | 8.41 |
| control border on canvas | 3.0 | 6F8A81 / F5F9F7 | 3.51 | 5F7A71 / 0A1311 | 4.05 |
| control border on surface | 3.0 | 6F8A81 / FFFFFF | 3.73 | 5F7A71 / 111D1A | 3.71 |
| strong border on canvas | 3.0 | 51695F / F5F9F7 | 5.59 | 8FA89F / 0A1311 | 7.42 |
| focus ring on canvas | 3.0 | 0E8A80 / F5F9F7 | 3.98 | 5FD8C8 / 0A1311 | 10.90 |
| focus ring on surface | 3.0 | 0E8A80 / FFFFFF | 4.23 | 5FD8C8 / 111D1A | 10.00 |
| sidebar text on sidebar | 4.5 | 1C3A33 / EBF3EF | 10.93 | C7D9D3 / 070E0D | 13.26 |
| sidebar muted on sidebar | 4.5 | 4B665E / EBF3EF | 5.53 | 93ABA3 / 070E0D | 7.98 |
| sidebar active text on active pill | 4.5 | 085F57 / D0E8E1 | 5.86 | 6BE0D0 / 14302B | 8.87 |
| sidebar text on active pill | 4.5 | 1C3A33 / D0E8E1 | 9.58 | C7D9D3 / 14302B | 9.61 |
| success text on canvas | 4.5 | 2B7A33 / F5F9F7 | 5.03 | 6FCB7A / 0A1311 | 9.42 |
| success text on surface | 4.5 | 2B7A33 / FFFFFF | 5.34 | 6FCB7A / 111D1A | 8.64 |
| success text on success soft | 4.5 | 2B7A33 / E6F3E4 | 4.65 | 6FCB7A / 15301C | 7.14 |
| text.primary on success soft | 4.5 | 0F231E / E6F3E4 | 14.31 | E5F1ED / 15301C | 12.33 |
| success fill on surface (icon/bar) | 3.0 | 3E9B47 / FFFFFF | 3.51 | 6FCB7A / 111D1A | 8.64 |
| warning text on canvas | 4.5 | 8A5A00 / F5F9F7 | 5.58 | E8B04A / 0A1311 | 9.64 |
| warning text on surface | 4.5 | 8A5A00 / FFFFFF | 5.93 | E8B04A / 111D1A | 8.84 |
| warning text on warning soft | 4.5 | 8A5A00 / FBF0D6 | 5.23 | E8B04A / 33290F | 7.33 |
| text.primary on warning soft | 4.5 | 0F231E / FBF0D6 | 14.49 | E5F1ED / 33290F | 12.38 |
| warning fill on surface (icon/bar) | 3.0 | C98400 / FFFFFF | 3.10 | E8B04A / 111D1A | 8.84 |
| danger text on canvas | 4.5 | C42B2B / F5F9F7 | 5.31 | F27A72 / 0A1311 | 7.00 |
| danger text on surface | 4.5 | C42B2B / FFFFFF | 5.63 | F27A72 / 111D1A | 6.42 |
| danger text on danger soft | 4.5 | C42B2B / FCE9E6 | 4.81 | F27A72 / 3A1E1D | 5.64 |
| text.primary on danger soft | 4.5 | 0F231E / FCE9E6 | 14.02 | E5F1ED / 3A1E1D | 13.11 |
| danger fill on surface (icon/bar) | 3.0 | D23A3A / FFFFFF | 4.77 | F27A72 / 111D1A | 6.42 |
| info text on canvas | 4.5 | 1A62B0 / F5F9F7 | 5.79 | 6DB4EE / 0A1311 | 8.45 |
| info text on surface | 4.5 | 1A62B0 / FFFFFF | 6.14 | 6DB4EE / 111D1A | 7.75 |
| info text on info soft | 4.5 | 1A62B0 / E4EFFA | 5.27 | 6DB4EE / 14283B | 6.74 |
| text.primary on info soft | 4.5 | 0F231E / E4EFFA | 14.09 | E5F1ED / 14283B | 12.99 |
| info fill on surface (icon/bar) | 3.0 | 2B7BD0 / FFFFFF | 4.33 | 6DB4EE / 111D1A | 7.75 |
| priority veryHigh on canvas (text) | 4.5 | B3261E / F5F9F7 | 6.16 | F27A72 / 0A1311 | 7.00 |
| priority veryHigh on surface (text) | 4.5 | B3261E / FFFFFF | 6.54 | F27A72 / 111D1A | 6.42 |
| priority high on canvas (text) | 4.5 | A4500C / F5F9F7 | 5.30 | E69452 / 0A1311 | 7.83 |
| priority high on surface (text) | 4.5 | A4500C / FFFFFF | 5.63 | E69452 / 111D1A | 7.18 |
| priority medium on canvas (text) | 4.5 | 6E5A00 / F5F9F7 | 6.33 | D0BC4E / 0A1311 | 9.86 |
| priority medium on surface (text) | 4.5 | 6E5A00 / FFFFFF | 6.72 | D0BC4E / 111D1A | 9.05 |
| priority low on canvas (text) | 4.5 | 1F6283 / F5F9F7 | 6.31 | 6FB0D2 / 0A1311 | 7.91 |
| priority low on surface (text) | 4.5 | 1F6283 / FFFFFF | 6.70 | 6FB0D2 / 111D1A | 7.26 |
| priority veryLow on canvas (text) | 4.5 | 51695F / F5F9F7 | 5.59 | 93ABA3 / 0A1311 | 7.71 |
| priority veryLow on surface (text) | 4.5 | 51695F / FFFFFF | 5.94 | 93ABA3 / 111D1A | 7.08 |
| status completed dot on surface | 3.0 | 3E9B47 / FFFFFF | 3.51 | 6FCB7A / 111D1A | 8.64 |
| status completed dot on canvas | 3.0 | 3E9B47 / F5F9F7 | 3.30 | 6FCB7A / 0A1311 | 9.42 |
| status inProgress dot on surface | 3.0 | 2B7BD0 / FFFFFF | 4.33 | 6DB4EE / 111D1A | 7.75 |
| status inProgress dot on canvas | 3.0 | 2B7BD0 / F5F9F7 | 4.08 | 6DB4EE / 0A1311 | 8.45 |
| status pending dot on surface | 3.0 | C58100 / FFFFFF | 3.22 | E8B04A / 111D1A | 8.84 |
| status pending dot on canvas | 3.0 | C58100 / F5F9F7 | 3.04 | E8B04A / 0A1311 | 9.64 |
| status notStarted dot on surface | 3.0 | 6F8A81 / FFFFFF | 3.73 | 93ABA3 / 111D1A | 7.08 |
| status notStarted dot on canvas | 3.0 | 6F8A81 / F5F9F7 | 3.51 | 93ABA3 / 0A1311 | 7.71 |
| status onHold dot on surface | 3.0 | 7A5AA8 / FFFFFF | 5.45 | B096DA / 111D1A | 6.77 |
| status onHold dot on canvas | 3.0 | 7A5AA8 / F5F9F7 | 5.13 | B096DA / 0A1311 | 7.38 |
| status cancelled dot on surface | 3.0 | D23A3A / FFFFFF | 4.77 | F27A72 / 111D1A | 6.42 |
| status cancelled dot on canvas | 3.0 | D23A3A / F5F9F7 | 4.49 | F27A72 / 0A1311 | 7.00 |
| chart series 1 on surface | 3.0 | 0E9488 / FFFFFF | 3.74 | 3CC9B5 / 111D1A | 8.41 |
| chart series 2 on surface | 3.0 | 4C6A61 / FFFFFF | 5.93 | A5BDB5 / 111D1A | 8.68 |
| chart series 3 on surface | 3.0 | 6A877D / FFFFFF | 3.91 | 82A097 / 111D1A | 6.11 |
| chart series 4 on surface | 3.0 | 6D897F / FFFFFF | 3.79 | 678379 / 111D1A | 4.20 |
| chart series 5 on surface | 3.0 | 7A968C / FFFFFF | 3.20 | 5D786F / 111D1A | 3.61 |

#### Contrast table: B-sunbaked

| Pair | Need | Light fg / bg | Light | Dark fg / bg | Dark |
|---|---|---|---|---|---|
| text.primary on canvas | 4.5 | 2A1F17 / FBF6EE | 14.94 | F3EBE2 / 14100D | 16.03 |
| text.primary on surface | 4.5 | 2A1F17 / FFFDF9 | 15.82 | F3EBE2 / 1C1713 | 15.06 |
| text.primary on raised | 4.5 | 2A1F17 / FFFFFF | 16.07 | F3EBE2 / 27201A | 13.61 |
| text.primary on subtle | 4.5 | 2A1F17 / F3EADC | 13.48 | F3EBE2 / 2E261F | 12.59 |
| text.primary on selected row | 4.5 | 2A1F17 / F8E6DB | 13.26 | F3EBE2 / 2F2319 | 12.94 |
| text.secondary on canvas | 4.5 | 574638 / FBF6EE | 8.35 | CDBFB0 / 14100D | 10.52 |
| text.secondary on surface | 4.5 | 574638 / FFFDF9 | 8.84 | CDBFB0 / 1C1713 | 9.88 |
| text.secondary on raised | 4.5 | 574638 / FFFFFF | 8.98 | CDBFB0 / 27201A | 8.93 |
| text.secondary on subtle | 4.5 | 574638 / F3EADC | 7.53 | CDBFB0 / 2E261F | 8.26 |
| text.secondary on selected row | 4.5 | 574638 / F8E6DB | 7.41 | CDBFB0 / 2F2319 | 8.49 |
| text.muted on canvas | 4.5 | 6B5A4C / FBF6EE | 6.11 | AE9F8F / 14100D | 7.35 |
| text.muted on surface | 4.5 | 6B5A4C / FFFDF9 | 6.48 | AE9F8F / 1C1713 | 6.90 |
| text.muted on raised | 4.5 | 6B5A4C / FFFFFF | 6.58 | AE9F8F / 27201A | 6.24 |
| text.muted on subtle | 4.5 | 6B5A4C / F3EADC | 5.52 | AE9F8F / 2E261F | 5.77 |
| text.muted on selected row | 4.5 | 6B5A4C / F8E6DB | 5.43 | AE9F8F / 2F2319 | 5.93 |
| text.disabled on canvas (exempt, info) | n/a | A09080 / FBF6EE | 2.87 | 766859 / 14100D | 3.51 |
| accent text on canvas | 4.5 | B8461F / FBF6EE | 4.96 | E8845A / 14100D | 7.10 |
| accent text on surface | 4.5 | B8461F / FFFDF9 | 5.25 | E8845A / 1C1713 | 6.67 |
| accent text on accentSubtle | 4.5 | B8461F / FCEBE2 | 4.61 | E8845A / 3A2519 | 5.40 |
| onAccent label on accent fill | 4.5 | FFFFFF / B8461F | 5.34 | 2A1008 / E8845A | 6.70 |
| onAccent on accent hover | 4.5 | FFFFFF / 9C3715 | 7.07 | 2A1008 / F19B76 | 8.24 |
| onAccent on accent pressed | 4.5 | FFFFFF / 842D0F | 8.89 | 2A1008 / D06E45 | 5.10 |
| accent fill (indicator) on canvas | 3.0 | D0623A / FBF6EE | 3.56 | E8845A / 14100D | 7.10 |
| accent fill (indicator) on surface | 3.0 | D0623A / FFFDF9 | 3.76 | E8845A / 1C1713 | 6.67 |
| control border on canvas | 3.0 | 8A7863 / FBF6EE | 3.95 | 7E6D5B / 14100D | 3.81 |
| control border on surface | 3.0 | 8A7863 / FFFDF9 | 4.18 | 7E6D5B / 1C1713 | 3.58 |
| strong border on canvas | 3.0 | 6A5948 / FBF6EE | 6.23 | AA9983 / 14100D | 6.84 |
| focus ring on canvas | 3.0 | 1F6F55 / FBF6EE | 5.64 | 7FD0A4 / 14100D | 10.33 |
| focus ring on surface | 3.0 | 1F6F55 / FFFDF9 | 5.97 | 7FD0A4 / 1C1713 | 9.70 |
| sidebar text on sidebar | 4.5 | E8F0EA / 1E3B30 | 10.49 | D3E2D9 / 0E1A15 | 13.29 |
| sidebar muted on sidebar | 4.5 | B7CABF / 1E3B30 | 7.09 | 9FB5A8 / 0E1A15 | 8.20 |
| sidebar active text on active pill | 4.5 | FFD6BC / 2E5243 | 6.49 | FFC8A6 / 1E3A2E | 8.27 |
| sidebar text on active pill | 4.5 | E8F0EA / 2E5243 | 7.52 | D3E2D9 / 1E3A2E | 9.21 |
| success text on canvas | 4.5 | 2A7A4A / FBF6EE | 4.90 | 62C48A / 14100D | 8.82 |
| success text on surface | 4.5 | 2A7A4A / FFFDF9 | 5.19 | 62C48A / 1C1713 | 8.28 |
| success text on success soft | 4.5 | 2A7A4A / E3F2E7 | 4.55 | 62C48A / 15301F | 6.63 |
| text.primary on success soft | 4.5 | 2A1F17 / E3F2E7 | 13.87 | F3EBE2 / 15301F | 12.07 |
| success fill on surface (icon/bar) | 3.0 | 3A9560 / FFFDF9 | 3.66 | 62C48A / 1C1713 | 8.28 |
| warning text on canvas | 4.5 | 8A5600 / FBF6EE | 5.72 | E7B04C / 14100D | 9.65 |
| warning text on surface | 4.5 | 8A5600 / FFFDF9 | 6.06 | E7B04C / 1C1713 | 9.07 |
| warning text on warning soft | 4.5 | 8A5600 / FBEFD3 | 5.39 | E7B04C / 352A12 | 7.18 |
| text.primary on warning soft | 4.5 | 2A1F17 / FBEFD3 | 14.07 | F3EBE2 / 352A12 | 11.93 |
| warning fill on surface (icon/bar) | 3.0 | C27E00 / FFFDF9 | 3.29 | E7B04C / 1C1713 | 9.07 |
| danger text on canvas | 4.5 | B3142E / FBF6EE | 6.39 | F0738A / 14100D | 6.78 |
| danger text on surface | 4.5 | B3142E / FFFDF9 | 6.76 | F0738A / 1C1713 | 6.37 |
| danger text on danger soft | 4.5 | B3142E / FBE6E6 | 5.75 | F0738A / 3C1D25 | 5.40 |
| text.primary on danger soft | 4.5 | 2A1F17 / FBE6E6 | 13.44 | F3EBE2 / 3C1D25 | 12.76 |
| danger fill on surface (icon/bar) | 3.0 | C8283F / FFFDF9 | 5.40 | F0738A / 1C1713 | 6.37 |
| info text on canvas | 4.5 | 2A66A8 / FBF6EE | 5.48 | 6FAEE8 / 14100D | 8.02 |
| info text on surface | 4.5 | 2A66A8 / FFFDF9 | 5.80 | 6FAEE8 / 1C1713 | 7.53 |
| info text on info soft | 4.5 | 2A66A8 / E4EEF8 | 5.02 | 6FAEE8 / 16283A | 6.36 |
| text.primary on info soft | 4.5 | 2A1F17 / E4EEF8 | 13.69 | F3EBE2 / 16283A | 12.72 |
| info fill on surface (icon/bar) | 3.0 | 3F80C4 / FFFDF9 | 4.06 | 6FAEE8 / 1C1713 | 7.53 |
| priority veryHigh on canvas (text) | 4.5 | B3142E / FBF6EE | 6.39 | F0738A / 14100D | 6.78 |
| priority veryHigh on surface (text) | 4.5 | B3142E / FFFDF9 | 6.76 | F0738A / 1C1713 | 6.37 |
| priority high on canvas (text) | 4.5 | A0480C / FBF6EE | 5.70 | E8924E / 14100D | 7.80 |
| priority high on surface (text) | 4.5 | A0480C / FFFDF9 | 6.03 | E8924E / 1C1713 | 7.32 |
| priority medium on canvas (text) | 4.5 | 6A5A12 / FBF6EE | 6.33 | D2BC52 / 14100D | 9.96 |
| priority medium on surface (text) | 4.5 | 6A5A12 / FFFDF9 | 6.70 | D2BC52 / 1C1713 | 9.36 |
| priority low on canvas (text) | 4.5 | 2D6280 / FBF6EE | 6.16 | 74B0D0 / 14100D | 7.99 |
| priority low on surface (text) | 4.5 | 2D6280 / FFFDF9 | 6.52 | 74B0D0 / 1C1713 | 7.50 |
| priority veryLow on canvas (text) | 4.5 | 6A5948 / FBF6EE | 6.23 | AE9F8F / 14100D | 7.35 |
| priority veryLow on surface (text) | 4.5 | 6A5948 / FFFDF9 | 6.59 | AE9F8F / 1C1713 | 6.90 |
| status completed dot on surface | 3.0 | 3A9560 / FFFDF9 | 3.66 | 62C48A / 1C1713 | 8.28 |
| status completed dot on canvas | 3.0 | 3A9560 / FBF6EE | 3.46 | 62C48A / 14100D | 8.82 |
| status inProgress dot on surface | 3.0 | 3F80C4 / FFFDF9 | 4.06 | 6FAEE8 / 1C1713 | 7.53 |
| status inProgress dot on canvas | 3.0 | 3F80C4 / FBF6EE | 3.83 | 6FAEE8 / 14100D | 8.02 |
| status pending dot on surface | 3.0 | C27E00 / FFFDF9 | 3.29 | E7B04C / 1C1713 | 9.07 |
| status pending dot on canvas | 3.0 | C27E00 / FBF6EE | 3.11 | E7B04C / 14100D | 9.65 |
| status notStarted dot on surface | 3.0 | 8A7863 / FFFDF9 | 4.18 | AE9F8F / 1C1713 | 6.90 |
| status notStarted dot on canvas | 3.0 | 8A7863 / FBF6EE | 3.95 | AE9F8F / 14100D | 7.35 |
| status onHold dot on surface | 3.0 | 7A5AA8 / FFFDF9 | 5.36 | B096DA / 1C1713 | 6.96 |
| status onHold dot on canvas | 3.0 | 7A5AA8 / FBF6EE | 5.06 | B096DA / 14100D | 7.41 |
| status cancelled dot on surface | 3.0 | C8283F / FFFDF9 | 5.40 | F0738A / 1C1713 | 6.37 |
| status cancelled dot on canvas | 3.0 | C8283F / FBF6EE | 5.09 | F0738A / 14100D | 6.78 |
| chart series 1 on surface | 3.0 | D0623A / FFFDF9 | 3.76 | E8845A / 1C1713 | 6.67 |
| chart series 2 on surface | 3.0 | 5E4D3E / FFFDF9 | 7.93 | BDAE9D / 1C1713 | 8.22 |
| chart series 3 on surface | 3.0 | 7C6B5B / FFFDF9 | 5.03 | 9C8D7C / 1C1713 | 5.51 |
| chart series 4 on surface | 3.0 | 8A7967 / FFFDF9 | 4.12 | 7E6F60 / 1C1713 | 3.67 |
| chart series 5 on surface | 3.0 | 968573 / FFFDF9 | 3.50 | 76695A / 1C1713 | 3.33 |

#### Contrast table: C-daylight

| Pair | Need | Light fg / bg | Light | Dark fg / bg | Dark |
|---|---|---|---|---|---|
| text.primary on canvas | 4.5 | 101A33 / F6F8FC | 16.22 | E7ECF7 / 0B101B | 16.07 |
| text.primary on surface | 4.5 | 101A33 / FFFFFF | 17.25 | E7ECF7 / 121927 | 14.86 |
| text.primary on raised | 4.5 | 101A33 / FFFFFF | 17.25 | E7ECF7 / 1A2335 | 13.28 |
| text.primary on subtle | 4.5 | 101A33 / ECF0F7 | 15.09 | E7ECF7 / 1F2A40 | 12.12 |
| text.primary on selected row | 4.5 | 101A33 / E3EAFF | 14.36 | E7ECF7 / 1B2A52 | 11.83 |
| text.secondary on canvas | 4.5 | 3E4A66 / F6F8FC | 8.31 | B6C0D8 / 0B101B | 10.43 |
| text.secondary on surface | 4.5 | 3E4A66 / FFFFFF | 8.84 | B6C0D8 / 121927 | 9.65 |
| text.secondary on raised | 4.5 | 3E4A66 / FFFFFF | 8.84 | B6C0D8 / 1A2335 | 8.62 |
| text.secondary on subtle | 4.5 | 3E4A66 / ECF0F7 | 7.73 | B6C0D8 / 1F2A40 | 7.87 |
| text.secondary on selected row | 4.5 | 3E4A66 / E3EAFF | 7.36 | B6C0D8 / 1B2A52 | 7.68 |
| text.muted on canvas | 4.5 | 536079 / F6F8FC | 5.95 | 96A1BC / 0B101B | 7.35 |
| text.muted on surface | 4.5 | 536079 / FFFFFF | 6.33 | 96A1BC / 121927 | 6.80 |
| text.muted on raised | 4.5 | 536079 / FFFFFF | 6.33 | 96A1BC / 1A2335 | 6.08 |
| text.muted on subtle | 4.5 | 536079 / ECF0F7 | 5.54 | 96A1BC / 1F2A40 | 5.55 |
| text.muted on selected row | 4.5 | 536079 / E3EAFF | 5.27 | 96A1BC / 1B2A52 | 5.42 |
| text.disabled on canvas (exempt, info) | n/a | 8791A6 / F6F8FC | 2.98 | 66718C / 0B101B | 3.90 |
| accent text on canvas | 4.5 | 2250E0 / F6F8FC | 6.00 | 7C9CFF / 0B101B | 7.30 |
| accent text on surface | 4.5 | 2250E0 / FFFFFF | 6.38 | 7C9CFF / 121927 | 6.75 |
| accent text on accentSubtle | 4.5 | 2250E0 / E0E8FF | 5.21 | 7C9CFF / 1B2A52 | 5.37 |
| onAccent label on accent fill | 4.5 | FFFFFF / 2250E0 | 6.38 | 0A1230 / 7C9CFF | 7.05 |
| onAccent on accent hover | 4.5 | FFFFFF / 1A40BC | 8.39 | 0A1230 / 9BB4FF | 9.08 |
| onAccent on accent pressed | 4.5 | FFFFFF / 143397 | 10.77 | 0A1230 / 6285F2 | 5.39 |
| accent fill (indicator) on canvas | 3.0 | 3366F0 / F6F8FC | 4.59 | 7C9CFF / 0B101B | 7.30 |
| accent fill (indicator) on surface | 3.0 | 3366F0 / FFFFFF | 4.88 | 7C9CFF / 121927 | 6.75 |
| control border on canvas | 3.0 | 6F7C96 / F6F8FC | 3.95 | 62709A / 0B101B | 3.90 |
| control border on surface | 3.0 | 6F7C96 / FFFFFF | 4.20 | 62709A / 121927 | 3.60 |
| strong border on canvas | 3.0 | 505C77 / F6F8FC | 6.29 | 93A0C0 / 0B101B | 7.27 |
| focus ring on canvas | 3.0 | 2250E0 / F6F8FC | 6.00 | 9BB4FF / 0B101B | 9.39 |
| focus ring on surface | 3.0 | 2250E0 / FFFFFF | 6.38 | 9BB4FF / 121927 | 8.68 |
| sidebar text on sidebar | 4.5 | 26324F / FFFFFF | 12.72 | C3CBE0 / 080C15 | 12.05 |
| sidebar muted on sidebar | 4.5 | 536079 / FFFFFF | 6.33 | 8F9AB5 / 080C15 | 6.95 |
| sidebar active text on active pill | 4.5 | 1A40BC / E4EBFF | 7.04 | B0C3FF / 1A2646 | 8.58 |
| sidebar text on active pill | 4.5 | 26324F / E4EBFF | 10.67 | C3CBE0 / 1A2646 | 9.18 |
| success text on canvas | 4.5 | 1A7B43 / F6F8FC | 4.99 | 5CCB8B / 0B101B | 9.39 |
| success text on surface | 4.5 | 1A7B43 / FFFFFF | 5.31 | 5CCB8B / 121927 | 8.68 |
| success text on success soft | 4.5 | 1A7B43 / E3F4EA | 4.65 | 5CCB8B / 14301F | 7.04 |
| text.primary on success soft | 4.5 | 101A33 / E3F4EA | 15.11 | E7ECF7 / 14301F | 12.05 |
| success fill on surface (icon/bar) | 3.0 | 2E9A5E / FFFFFF | 3.56 | 5CCB8B / 121927 | 8.68 |
| warning text on canvas | 4.5 | 8A5800 / F6F8FC | 5.68 | E6B04C / 0B101B | 9.67 |
| warning text on surface | 4.5 | 8A5800 / FFFFFF | 6.04 | E6B04C / 121927 | 8.94 |
| warning text on warning soft | 4.5 | 8A5800 / FBF0D5 | 5.33 | E6B04C / 352A12 | 7.16 |
| text.primary on warning soft | 4.5 | 101A33 / FBF0D5 | 15.22 | E7ECF7 / 352A12 | 11.90 |
| warning fill on surface (icon/bar) | 3.0 | C48000 / FFFFFF | 3.26 | E6B04C / 121927 | 8.94 |
| danger text on canvas | 4.5 | C9283C / F6F8FC | 5.13 | F27583 / 0B101B | 6.93 |
| danger text on surface | 4.5 | C9283C / FFFFFF | 5.45 | F27583 / 121927 | 6.40 |
| danger text on danger soft | 4.5 | C9283C / FCE8EA | 4.64 | F27583 / 3A1E25 | 5.49 |
| text.primary on danger soft | 4.5 | 101A33 / FCE8EA | 14.68 | E7ECF7 / 3A1E25 | 12.74 |
| danger fill on surface (icon/bar) | 3.0 | D9364A / FFFFFF | 4.59 | F27583 / 121927 | 6.40 |
| info text on canvas | 4.5 | 0B6A94 / F6F8FC | 5.64 | 52BCDF / 0B101B | 8.71 |
| info text on surface | 4.5 | 0B6A94 / FFFFFF | 5.99 | 52BCDF / 121927 | 8.05 |
| info text on info soft | 4.5 | 0B6A94 / E1F2F8 | 5.21 | 52BCDF / 12303B | 6.36 |
| text.primary on info soft | 4.5 | 101A33 / E1F2F8 | 15.00 | E7ECF7 / 12303B | 11.73 |
| info fill on surface (icon/bar) | 3.0 | 1688B5 / FFFFFF | 4.02 | 52BCDF / 121927 | 8.05 |
| priority veryHigh on canvas (text) | 4.5 | B3261E / F6F8FC | 6.15 | F27583 / 0B101B | 6.93 |
| priority veryHigh on surface (text) | 4.5 | B3261E / FFFFFF | 6.54 | F27583 / 121927 | 6.40 |
| priority high on canvas (text) | 4.5 | A4500C / F6F8FC | 5.29 | E8924E / 0B101B | 7.84 |
| priority high on surface (text) | 4.5 | A4500C / FFFFFF | 5.63 | E8924E / 121927 | 7.25 |
| priority medium on canvas (text) | 4.5 | 6E5A00 / F6F8FC | 6.32 | D2BC52 / 0B101B | 10.01 |
| priority medium on surface (text) | 4.5 | 6E5A00 / FFFFFF | 6.72 | D2BC52 / 121927 | 9.26 |
| priority low on canvas (text) | 4.5 | 2A5F9A / F6F8FC | 6.17 | 74A6E0 / 0B101B | 7.49 |
| priority low on surface (text) | 4.5 | 2A5F9A / FFFFFF | 6.56 | 74A6E0 / 121927 | 6.93 |
| priority veryLow on canvas (text) | 4.5 | 536079 / F6F8FC | 5.95 | 96A1BC / 0B101B | 7.35 |
| priority veryLow on surface (text) | 4.5 | 536079 / FFFFFF | 6.33 | 96A1BC / 121927 | 6.80 |
| status completed dot on surface | 3.0 | 2E9A5E / FFFFFF | 3.56 | 5CCB8B / 121927 | 8.68 |
| status completed dot on canvas | 3.0 | 2E9A5E / F6F8FC | 3.35 | 5CCB8B / 0B101B | 9.39 |
| status inProgress dot on surface | 3.0 | 3366F0 / FFFFFF | 4.88 | 7C9CFF / 121927 | 6.75 |
| status inProgress dot on canvas | 3.0 | 3366F0 / F6F8FC | 4.59 | 7C9CFF / 0B101B | 7.30 |
| status pending dot on surface | 3.0 | C48000 / FFFFFF | 3.26 | E6B04C / 121927 | 8.94 |
| status pending dot on canvas | 3.0 | C48000 / F6F8FC | 3.07 | E6B04C / 0B101B | 9.67 |
| status notStarted dot on surface | 3.0 | 6F7C96 / FFFFFF | 4.20 | 96A1BC / 121927 | 6.80 |
| status notStarted dot on canvas | 3.0 | 6F7C96 / F6F8FC | 3.95 | 96A1BC / 0B101B | 7.35 |
| status onHold dot on surface | 3.0 | 7A5AA8 / FFFFFF | 5.45 | B096DA / 121927 | 6.88 |
| status onHold dot on canvas | 3.0 | 7A5AA8 / F6F8FC | 5.12 | B096DA / 0B101B | 7.45 |
| status cancelled dot on surface | 3.0 | D9364A / FFFFFF | 4.59 | F27583 / 121927 | 6.40 |
| status cancelled dot on canvas | 3.0 | D9364A / F6F8FC | 4.32 | F27583 / 0B101B | 6.93 |
| chart series 1 on surface | 3.0 | 3366F0 / FFFFFF | 4.88 | 7C9CFF / 121927 | 6.75 |
| chart series 2 on surface | 3.0 | 47546F / FFFFFF | 7.59 | B3BDD6 / 121927 | 9.35 |
| chart series 3 on surface | 3.0 | 66738D / FFFFFF | 4.77 | 919CB8 / 121927 | 6.41 |
| chart series 4 on surface | 3.0 | 76829C / FFFFFF | 3.86 | 74809C / 121927 | 4.45 |
| chart series 5 on surface | 3.0 | 8390A8 / FFFFFF | 3.22 | 66728F / 121927 | 3.66 |