# TaskFlow palette and UI recommendations (final)

Date: 2026-11-15. Source: the design audit (`docs/handoff/P9-design-audit.md`), the exact values in `docs/design/TOKENS.md`, and what is built on `main`.

> **Update 2026-11-15 (P10, theme engine).** Tidewater is now one of three selectable themes, named "Tidewater (current)" under Previous looks, with its values unchanged. The default is **Grove** (decision D-1); **Classic** (the original navy and copper) is the third. Each theme's full light and dark tables are in `docs/design/TOKENS.md` section 21; `tool/verify_tokens.py` now checks every theme (888 pairs). The custom accent defaults to "Theme default".

## 1. The palette: Tidewater

Fresh teal on mint-tinted white. One strong hue, calm neutrals that share its green-black tint, a light sidebar in light mode, and a separately designed dark set. Every text pair passes WCAG AA (4.5:1 text, 3:1 large text and icons). `tool/verify_tokens.py` checks 279 colour pairs and passes.

### Light

| Role | Value | Notes |
|---|---|---|
| Canvas (background) | `#F5F9F7` | Mint-tinted white |
| Surface (cards, sheets) | `#FFFFFF` | |
| Surface subtle | `#E9F1ED` | Muted panels, progress track |
| Selected row | `#E2F3EE` | |
| Text primary | `#0F231E` | 15.46:1 |
| Text secondary | `#3B544D` | 7.72:1 |
| Text muted | `#4F685F` | 5.69:1 |
| Accent, text and primary button | `#0B7A71` | 4.90:1 on canvas, white label 5.20:1 |
| Accent fill (bars, icons, lead chart series) | `#0E9488` | 3.53:1 |
| Accent hover / pressed | `#096159` / `#074A44` | Darkens, so contrast rises |
| Accent subtle (chips, tiles) | `#E2F4F0` | |
| Divider / control border / strong border | `#D9E6E0` / `#6F8A81` / `#51695F` | |
| Focus ring | `#0E8A80` | 3.98:1 |
| Sidebar | `#EBF3EF` background, `#1C3A33` text, `#085F57` active text on `#D0E8E1` pill | Light rail, no navy slab |
| Success / warning / danger / info (text) | `#2B7A33` / `#8A5A00` / `#C42B2B` / `#1A62B0` | Soft backgrounds `#E6F3E4` `#FBF0D6` `#FCE9E6` `#E4EFFA` |

### Dark

| Role | Value | Notes |
|---|---|---|
| Canvas | `#08100E` | Green-black |
| Surface | `#15251F` | 1.21:1 over the canvas (was 1.09) |
| Surface raised / subtle | `#1C3029` / `#22392F` | |
| Selected row | `#183832` | |
| Text primary | `#E5F1ED` | 13.78:1 |
| Text secondary | `#B3C7C0` | 9.00:1 |
| Text muted | `#93ABA3` | 6.53:1 |
| Accent (text, fill, primary) | `#3CC9B5` | 7.76:1; label on it `#06201C` 8.30:1 |
| Accent hover / pressed | `#62D8C7` / `#2BAE9C` | Lightens on hover |
| Accent subtle | `#163B35` | |
| Divider / control border / strong border | `#2E453B` / `#65807A` / `#8FA89F` | |
| Focus ring | `#5FD8C8` | 11.13:1 |
| Sidebar | `#060C0B` background (darker than the canvas), `#C7D9D3` text, `#6BE0D0` active on `#14302B` | |
| Success / warning / danger / info | `#6FCB7A` / `#E8B04A` / `#F27A72` / `#6DB4EE` | Soft backgrounds `#15301C` `#33290F` `#3A1E1D` `#14283B`; real dark values, not copies of light |

### Charts

One lead accent per chart, everything else in neutral steps, so colour is never the only carrier of meaning.

| | Lead | Step 1 | Step 2 | Step 3 | Step 4 |
|---|---|---|---|---|---|
| Light | `#0E9488` | `#4C6A61` | `#6A877D` | `#6D897F` | `#7A968C` |
| Dark | `#3CC9B5` | `#A5BDB5` | `#8CA79E` | `#71897F` | `#68827A` |

### Other options that were considered

- **B, Sunbaked:** terracotta and sand with a deep green sidebar. Closest to the old look, but terracotta sits near the danger red.
- **C, Daylight:** clean cobalt on near-white with a white sidebar. Cobalt collides with the info colour.
- Switching is a token swap, so B or C can replace A quickly if you prefer.
- Previews: `docs/screenshots/design-audit/palettes/` (comparison sheet, swatches, contact sheets). Before and after of what is built: `docs/screenshots/design-after/`.

Users can still change the accent in Settings, Appearance (teal is the default; copper, navy, blue, green, purple, slate are kept, each contrast-checked).

## 2. UI recommendations

### Done and on `main`

1. **Today on desktop:** two columns (tasks about two thirds, side panels one third), 1120 px wide, large serif title. No quote, no sparkle, no row of identical stat cards.
2. **Buttons:** they now fit their label in loose space and only fill the width when stretched. This fixed full-width stacked buttons on Habits, Goals, Notes, Plan and Finance.
3. **Android Tasks:** the chip rows became one Filters button with a count and one overflow menu; the first task starts much higher; at huge text sizes the Filters button drops under the search field.
4. **Empty states:** five different compositions (first use, all done, no results, not set up, unavailable) with distinct icons per screen.
5. **Onboarding:** two columns on desktop with a Today preview (hidden at big text sizes).
6. **Dark mode:** visible canvas to surface steps, a sidebar darker than the canvas, its own status colours.
7. **Contrast:** the 10 pairs the old check missed are fixed and now tested.
8. **Motion** (durations and curves in TOKENS 17, all off under reduced motion): page transitions (fade and 24 px slide, direction aware for Arabic and Urdu), list rows fade in and collapse out, task complete draws the tick (light haptic on Android), press feedback on buttons, cards and the FAB, sheets, dialogs and menus fade and rise, dashboard numbers tween, charts draw in once.
9. **Accessibility:** controls are named, 48 px targets on touch, errors stay on screen until dismissed, reduced motion respected.

### Not done yet

1. **Today schedule and calendar panel** (the reference design has one). No easy data source existed.
2. **Finance dashboard and Analytics restructure:** one lead card and a ranked list instead of repeated tiles.
3. **Strings to reword.** They are listed with proposed text in the audit, section (f). Examples: "Something went wrong" to "Could not load this screen"; "Spending is {percent} percent more than last month." to "Spending is up {percent}% on last month."; "Unlock once" to "Allow once".
4. **Money totals stay static.** Your own design rules say money never animates. Say so if you want that rule changed.
5. **FAB hiding on scroll, predictive back, a strike-through sweep on completed titles.**
6. **Rename `copper*` to `accent*` in the Dart code.** Names were kept, only the values changed.
7. **Golden screenshot tests** need you to approve the screenshots first.

## 3. Where to look

- Exact values: `docs/design/TOKENS.md` (sections 1 to 6b, 11, 12, 16, 17.7, 19).
- Full findings, grades from each design skill, and the contrast tables: `docs/handoff/P9-design-audit.md`.
- Images: `docs/screenshots/design-audit/palettes/` and `docs/screenshots/design-after/`.
