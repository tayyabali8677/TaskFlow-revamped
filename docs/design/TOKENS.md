# Design Tokens

> **Extracted from `foundations/F-01-visual-foundation.png`** (colour, type, spacing, radius, elevation, focus ring, density, touch target) and `foundations/F-02-core-components.png` (component states). Cross-checked against `screens/S-84-settings.png`, which independently generated an accent of `#B8735A` against this board's `#B87333` — a 1-step drift inside the same "Copper" family, not a second palette. This file is canonical; the boards are illustrative.
>
> This is the **exact-value layer** in the chain of authority described in `README.md`: reference images set direction, this file sets numbers, `tf_ui` implements this file. Where a token below is inferred rather than read directly off a board, it is marked **(inferred)** — verify it in Phase 0 rather than trusting it blindly.

---

> ### Contrast revision, 2026-09-17
>
> The colour sections below were re-derived after an audit found the values first extracted from the boards were Tailwind defaults (`#94A3B8`, `#475569`, `#E2E8F0`, `#CBD5E1` and the four semantic hues). Two problems came with them:
>
> 1. **Cool greys in a warm palette.** Tailwind's slate ramp is blue-tinted. Against an ivory canvas it reads slightly muddy and generic.
> 2. **Failing contrast.** `text.muted` at `#94A3B8` measured **2.42:1** on the canvas against a 4.5:1 requirement, and it is spec'd for timestamps, counts and metadata at 14px. Warning measured 2.02:1 and borders 1.16:1.
>
> The grey ramp is now derived from `color.primary` (`#0F2747`) toward the canvas, so text shares the structural navy's hue instead of borrowing another system's palette. Accents are split into **text** and **fill** variants, because one value cannot clear 4.5:1 as text and still read as a bright indicator.
>
> Every value below is verified by `tool/verify_tokens.py`. Run it after any colour change. Light values are measured against the **canvas**, not the white surface, because the canvas is darker and therefore the harder test.

## 1. Colour — light theme

| Token | Value | Use |
|---|---|---|
| `color.background` | `#FAF8F3` | App canvas, ivory base |
| `color.surface` | `#FFFFFF` | Cards, sheets, elevated panels |
| `color.surfaceSubtle` | `#F1EDE6` | Muted surface, secondary panels |
| `color.primary` (Navy 900) | `#0F2747` | Structural elements, sidebar, high-emphasis fills |
| `color.copper` (Copper 600) | `#B87333` | Accent fill — buttons, active states, brand moments |

Surfaces are unchanged from the board extraction. Text, border and semantic values are in §4 to §6.

## 2. Colour — dark theme

| Token | Value | Contrast on surface |
|---|---|---|
| `color.background` | `#0B1220` | App canvas |
| `color.surface` | `#111B2E` | Cards, sheets |
| `color.surfaceSubtle` | `#1B263B` | Muted surface |
| `color.copper` | `#D28B57` | 6.21:1 |
| `color.success` | `#22C55E` | 7.55:1 |
| `color.danger` | `#EF4444` | 4.57:1 |
| `color.warning` | `#FBBF24` | 10.31:1 |
| `color.info` | `#3B82F6` | 4.68:1 |

Dark accents all clear 4.5:1 on `color.surface` as generated, so they need no text/fill split.

## 3. Copper accent ramp

| Step | Value | Contrast | Use |
|---|---|---|---|
| Copper text | `#A0642C` | 4.54:1 | Copper used as **text**: links, emphasis, active labels |
| Copper 600 (fill) | `#B87333` | 3.57:1 | Default accent fill: buttons, indicators, icons, active bars |
| Copper 500 | `#C98954` | — | Hover state on a copper fill |
| Copper 400 | `#E0B08A` | — | Subtle fills, badge and chip backgrounds |

Copper 500 and 400 are background and hover values. Never set text in them.

## 4. Semantic colours — text and fill

Each family carries two values. **Text** clears 4.5:1 and is for words. **Fill** clears 3:1 and is for bars, dots, icons, borders and indicators. Using a fill value for small text is the failure this revision fixes.

| Family | Text (4.5:1) | Fill (3:1) | Soft background |
|---|---|---|---|
| Success | `#12843C` (4.51) | `#16A34A` (3.11) | `#E7F3EA` |
| Warning | `#9D6507` (4.60) | `#C68009` (3.05) | `#FAF0DE` |
| Danger | `#DC2626` (4.55) | `#DC2626` (4.55) | `#FBE9E7` |
| Info | `#2563EB` (4.87) | `#2563EB` (4.87) | `#E8EDFB` |

Danger and info clear both bars at a single value, so they need no split. Success and warning do.

**A filled control carrying a white label uses the family's *text* value as its fill.** This is a third, separate test: a button's own label is text sitting on the fill, not on the canvas, and the bright fills fail it. White on copper `#B87333` measures **3.79:1**, white on success `#16A34A` 3.30:1, white on warning `#C68009` 3.23:1.

Conveniently the text values already clear it, so no new colours are needed:

| Filled button | Fill | White label |
|---|---|---|
| Primary | `#0F2747` navy | 14.98:1 |
| Copper | `#A0642C` | 4.82:1 |
| Success | `#12843C` | 4.78:1 |
| Warning | `#9D6507` | 4.89:1 |
| Destructive | `#DC2626` | 4.83:1 |
| Info | `#2563EB` | 5.17:1 |

The bright fill values stay correct for bars, dots, icons and indicators, where 3:1 applies and no text sits on top. A white **icon** on `#B87333` is fine at 3.79:1; a white **label** is not.

## 5. Text colour

Derived from `color.primary` toward the canvas, so every step shares the navy hue.

| Token | Light | Contrast | Dark | Contrast |
|---|---|---|---|---|
| `color.text.primary` | `#0F2747` | 14.12:1 | `#E8EDF7` | 14.66:1 |
| `color.text.secondary` | `#4A5B72` | 6.53:1 | `#B2B8C5` | 8.65:1 |
| `color.text.muted` | `#617083` | 4.76:1 | `#9DA4B1` | 6.87:1 |
| `color.text.disabled` | `#84909D` | 3.06:1 | `#727988` | 3.94:1 |

`text.muted` carries timestamps, counts and metadata at 14px, so it is normal text and must hold 4.5:1. It is the token that failed before.

`text.disabled` is exempt: WCAG 1.4.3 places no contrast requirement on an inactive control. The values above still stay visible rather than vanishing, because an invisible disabled control teaches the user nothing.

Dark text is no longer inferred by inversion. It is a measured ramp from `#E8EDF7` toward `color.surface`, and the previously suggested `#64748B` muted is dropped: it measured 3.62:1 and would have failed.

## 6. Border colour

| Token | Light | Dark | Requirement |
|---|---|---|---|
| `color.border.divider` | `#E6E1D8` | `#2B3446` | Exempt. Decorative rules only |
| `color.border.interactive` | `#84909D` | `#727988` | 3:1. Input and control outlines |
| `color.border.strong` | `#617083` | `#9DA4B1` | 3:1. Emphasised and selected outlines |
| `color.border.focus` | `#3B82F6` | `#60A5FA` | 3:1. Focus ring, see §11 |

The split matters. A rule that merely separates two rows carries no meaning, so WCAG 1.4.11 does not apply and it may stay light. A border that shows a control's boundary or its state does carry meaning and must hold 3:1. The old single `#E2E8F0` at 1.16:1 was doing both jobs.

---

## 7. Typography

> **Weight revision, 2026-10-31 (owner approved).** Headings dropped from 700/600 to 400 and UI labels from 600 to 500. Hierarchy now comes from size and colour, not weight. Two reasons: heavy serif headings on every card made every widget title shout equally (visible in `SH-01`), and the bundled Tinos only ships Regular and Bold, so a 600 heading was silently rendering at 700 anyway. Inter is a variable font, so `tf_ui` sets its `wght` axis explicitly. Weight 600 is reserved for rare emphasis; 700 and above are not used.

Two families: **Tinos** (serif, headings — a Google-Fonts metric match for Times New Roman) and **Inter** (sans, everything else). Both are available via `google_fonts` in Flutter — pin exact versions when wiring up `tf_ui`.

| Style | Font | Size | Weight | Line height | Example |
|---|---|---|---|---|---|
| Display Heading | Tinos | 48 | 400 | 1.1 | "Productive days" |
| Page Heading | Tinos | 32 | 400 | 1.2 | "My Tasks" |
| Section Heading | Tinos | 20 | 400 | 1.3 | "Today" |
| Body | Inter | 16 | 400 | 1.6 | "Get things done calmly." |
| Caption | Inter | 14 | 400 | 1.4 | "Last updated 2m ago" |
| Label (UI) | Inter | 14 | 500 | 1.4 | "Task name" |
| Button Text | Inter | 14 | 500 | 1.0 | "Create Task" |
| Numeric / Tabular | Inter (tabular figures) | 16 | 500 | 1.2 | "1,024" |

**Material slot mapping.** `tf_ui` fills every one of Flutter's 15 `TextTheme` slots from the eight styles above, so no widget falls back to a platform font. Colour is `color.text.primary` except Caption.

| Slot | Style |
|---|---|
| `displayLarge`, `displayMedium` | Display Heading |
| `displaySmall` | Page Heading |
| `headlineLarge`, `headlineMedium` | Page Heading |
| `headlineSmall` | Section Heading |
| `titleLarge` | Section Heading |
| `titleMedium`, `titleSmall` | Label (UI) |
| `bodyLarge` | Body |
| `bodyMedium` | Caption size, primary colour |
| `bodySmall` | Caption (muted) |
| `labelLarge` | Label (UI) |
| `labelMedium` | Button Text |
| `labelSmall` | Numeric / Tabular |

> **Script revision, 2026-11-09 (P9-T02, decisions D-01 and D-14).** Tinos and Inter have no Arabic, Urdu or CJK glyphs. Every text style now carries a `fontFamilyFallback`: bundled **Noto Naskh Arabic** (Arabic and Urdu), then the system CJK fonts (`Microsoft YaHei`, `Noto Sans SC`, `Noto Sans CJK SC`, `Source Han Sans SC`, `PingFang SC`); no CJK font is bundled. In an Arabic or Urdu UI Naskh is the primary family for headings and body and Latin falls back to Tinos or Inter. **Line height is locale-specific**: the value in the table above is the Latin value; for other locales it is multiplied and raised to a floor (Arabic x1.2, floor 1.45; Urdu x1.3, floor 1.6; Chinese x1.1, floor 1.3; English and Spanish unchanged). Implemented in `tf_ui` `TfScripts` and `TfTheme.light/dark({locale})`; the values are pinned by `test/theme/scripts_test.dart`. They are starting values and need an on-device check for clipped marks.

Numeric/tabular style must use `FontFeature.tabularFigures()` in Flutter wherever numbers appear in a column (finance rows, stat tiles) — the board calls this out as its own row, and it matters most in the finance module (`04-SYNC-READINESS.md`-adjacent work).

---

## 8. Spacing scale (8px system)

| Step | Value |
|---|---|
| 0 | 0px |
| 1 | 2px |
| 2 | 4px |
| 3 | 8px |
| 4 | 12px |
| 5 | 16px |
| 6 | 24px |
| 7 | 32px |
| 8 | 48px |

Base unit is 8px with 2px and 4px half-steps for tight spots (icon-to-label gaps, chip padding). Use step 5 (16px) as the default page-margin/gutter and step 3 (8px) as the default gap between related elements — **(inferred** from how the boards space their own cards, not a labelled rule).

## 9. Radius system

| Token | Value |
|---|---|
| `radius.none` | 0px |
| `radius.sm` | 4px |
| `radius.md` | 8px |
| `radius.lg` | 12px |
| `radius.xl` | 16px |

`radius.md` (8px) is the default for buttons, inputs and small cards. `radius.lg` (12px) for larger cards and sheets. `radius.xl` for modals and bottom sheets — **(inferred**, cross-check against overlay images (`boards/BD-02-overlays.png`) when implementing `tf_ui` overlays.

## 10. Elevation

| Level | Shadow | Use |
|---|---|---|
| None | no shadow | Flat surfaces, inline elements |
| Low | `0 1px 2px rgba(15,23,42,0.06)` | Cards resting on the background |
| Medium | `0 4px 12px rgba(15,23,42,0.10)` | Popovers, dropdowns, hover-raised cards |
| High | `0 12px 24px rgba(15,23,42,0.16)` | Modals, dialogs |

## 11. Focus ring

| Token | Value |
|---|---|
| `focusRing.width` | 2px |
| `focusRing.offset` | 2px |
| `focusRing.color` (light) | `#3B82F6` |
| `focusRing.color` (dark) | `#60A5FA` |

Applies to every interactive element per `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 (accessibility requirements) — keyboard-navigable focus must be visible on buttons, inputs, checkboxes, tabs, chips and nav items without exception.

## 12. Border treatment

| State | Width | Colour | Contrast |
|---|---|---|---|
| Default (control outline) | 1px | `#84909D` | 3.06:1 |
| Hover | 1px | `#617083` | 4.76:1 |
| Focus | 2px | `#3B82F6` | 3.47:1 |
| Strong / selected | 1px | `#617083` | 4.76:1 |
| Divider (decorative) | 1px | `#E6E1D8` | exempt |

A control's own outline is a state indicator under WCAG 1.4.11, so it holds 3:1. Only the decorative divider is exempt. Pulling both from §6.

## 13. Density

**Two** densities, matching `02-COMPONENT-INVENTORY.md` §1 and the Settings > Appearance toggle in `screens/S-84-settings.png`, which offers exactly "Comfortable" and "Compact". The earlier three-option table (24 / 32 / 40) is withdrawn: a third "Spacious" option appears on no reference image, and a 24px row cannot contain the 48px touch target §14 requires, so the two rules contradicted each other.

| Density | Desktop row | Android row |
|---|---|---|
| Comfortable (default) | 40px | 48px |
| Compact | 32px | 48px |

**Density changes padding and row height on desktop. It never shrinks an Android touch target.** On Android, Compact tightens internal padding, type and gaps while the row stays at 48px minimum. A pointer can hit a 32px row; a thumb cannot.

## 14. Touch target

| Platform | Minimum | Source |
|---|---|---|
| Android | **48 × 48 px** | Material, and the app's own floor |
| Desktop pointer | **32 × 32 px** | `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §7 |

48px is stated as a single minimum rather than the earlier "44 minimum, 48 recommended" pair, which left two numbers in play and let 44 leak into layouts. WCAG 2.5.5 asks for 44px; 48px clears it with margin and matches the platform.

A Windows device may have a touchscreen, so any control that is plausibly touched carries the Android minimum regardless of platform. Pure hover affordances (resize handles, table column dividers) are the only things allowed below 32px.

## 15. Sizing scale

| Token | Value |
|---|---|
| `size.xs` | 24px |
| `size.s` | 28px |
| `size.m` | 32px |
| `size.l` | 40px |
| `size.xl` | 48px |
| `size.2xl` | 56px |

Icon and control sizing. `size.l` (40px) is the default icon-button/input height at comfortable density; `size.xl` (48px) satisfies the recommended touch target directly.

---

## 16. Component tokens (from `F-02-core-components.png`)

These are read off the component board's states, not separately labelled with pixel values — treat the numbers below as **(inferred)**, consistent with §8/§9/§15 above, and confirm against the live Flutter build once `tf_ui` primitives exist.

| Component | Height | Padding (h) | Radius | Notes |
|---|---|---|---|---|
| Primary / Secondary / Tertiary button | `size.l` (40px) | `spacing.5` (16px) | `radius.md` | 5 states: default, hover, focus, pressed, disabled |
| Destructive button | 40px | 16px | `radius.md` | Same shape as primary, `color.danger` fill |
| Icon button | `size.l` (40px) square | — | `radius.md` | Square, icon-only |
| Text field / search field | 40px | 12px | `radius.md` | Focus = 2px `focusRing.color` border; error = 1px `color.danger` border + inline message below |
| Text area | auto (min 96px) | 12px | `radius.md` | Same focus/error treatment as text field |
| Checkbox / radio | 20px | — | `radius.sm` (checkbox), full-round (radio) | 4 states: unchecked, hover, checked, disabled |
| Toggle | 24px track height | — | full-round | Off/hover/on/disabled |
| Select / dropdown | 40px | 12px | `radius.md` | Open state shows options list with `elevation.medium` |
| Tabs | 40px | 16px | none (underline indicator) | Default/hover/active(underlined)/disabled |
| Segmented control | 36px | 4px (outer), 12px (segment) | `radius.md` | Selected segment gets `color.primary` fill |
| Chip / tag | 28px | 12px | full-round | Default, selected (tinted), removable (with × ), dashed "Add" variant |
| Nav item (top/sidebar/bottom) | 40px (row), 56px (bottom-nav item) | 12px | `radius.md` (sidebar row) | Active state = `color.copper` icon + label, or filled pill on sidebar |
| Tooltip | auto | 8px | `radius.sm` | Dark surface regardless of theme (`#0F2747` fill, white text). Desktop only; Android uses long-press |
| Badge | 20px | 6px | full-round | Default (neutral), accent (info-blue), success (green) variants |
| Validation message | auto | 0 (inline, no padding box) | — | Icon + `color.danger`/`color.info` text, 14px |
| Status indicator | 8px dot + label | — | full-round dot | **Six** states, see §16.1. Never "on track" / "at risk" / "blocked" |
| Priority indicator | 16px glyph + label | — | — | Five levels, see §16.2. Shape carries the level, not colour alone |

---

### 16.1 Status colours

TaskFlow has exactly **six** task statuses. They come from the original app's `TaskStatus` type and are frozen. The component board generated a generic project-management vocabulary ("on track", "at risk", "blocked") that does not exist in this product; it is replaced here.

| Status | Dot | Contrast |
|---|---|---|
| Completed | `#16A34A` | 3.11:1 |
| In progress | `#2563EB` | 4.87:1 |
| Pending | `#C68009` | 3.05:1 |
| Not started | `#84909D` | 3.06:1 |
| On hold | `#7A5AA8` | 5.13:1 |
| Cancelled | `#DC2626` | 4.55:1 |

Statuses are user-editable (`01-SCREEN-INVENTORY.md` S-86), so `tf_ui` reads them from the database rather than hard-coding this list. These six are the seeded defaults.

### 16.2 Priority colours

Five levels, and **each needs a distinct glyph as well as its colour**. `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 forbids colour as the only signal, and priority is the most common place that rule gets broken.

| Priority | Colour | Contrast |
|---|---|---|
| Very high | `#B3261E` | 6.16:1 |
| High | `#A85410` | 5.02:1 |
| Medium | `#6B5E16` | 6.11:1 |
| Low | `#2F5E7A` | 6.59:1 |
| Very low | `#617083` | 4.76:1 |

These clear the 4.5:1 text bar, not merely 3:1, because priority commonly renders as a text label rather than only a glyph.

---

## 17. Motion

No reference image documents motion, and no still image ever could. These values are **decided here rather than extracted**, which makes them a design decision open to revision, not a measurement. They are written down so that 95 screens do not each invent their own timing.

The character to aim for matches the rest of the system: **quick, quiet and physical.** Motion confirms that something happened. It never performs.

### 17.1 Duration

| Token | Value | Use |
|---|---|---|
| `motion.instant` | 0ms | Anything that must feel like direct manipulation: drag follow, scroll, timer digits |
| `motion.fast` | 120ms | Hover, pressed, focus ring, checkbox, toggle, chip selection, icon fill swap |
| `motion.base` | 200ms | The default. Expand and collapse, fade, inline reveal, tab indicator, list item enter |
| `motion.slow` | 280ms | Large surfaces: bottom sheet, side drawer, dialog, page transition |
| `motion.deliberate` | 400ms | Celebration only (XP, level up, badge, streak milestone) |

Five steps is the whole scale. If a transition seems to need a sixth, it is probably doing too much.

### 17.2 Easing

Flutter curve names, so this maps straight into `tf_ui` with no translation step.

| Token | Curve | Use |
|---|---|---|
| `motion.standard` | `Curves.easeOutCubic` | The default for almost everything |
| `motion.enter` | `Curves.easeOutCubic` | Elements arriving; decelerate into place |
| `motion.exit` | `Curves.easeInCubic` | Elements leaving; accelerate away |
| `motion.emphasized` | `Curves.easeInOutCubic` | Large surfaces moving a long distance |
| `motion.celebrate` | `Curves.easeOutBack` | Celebration only, and only a slight overshoot |

**No springs, no bounce, no elastic.** `Curves.elasticOut` and friends read as playful, which contradicts the mature-gamification rule in `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 and the domain-board direction. `easeOutBack` on a single scale is as far as the celebration goes.

### 17.3 What each transition uses

| Transition | Duration | Curve |
|---|---|---|
| Hover, pressed, focus ring | `fast` | `standard` |
| Checkbox, radio, toggle | `fast` | `standard` |
| Chip or filter selection | `fast` | `standard` |
| Icon outline to filled (active state) | `fast` | `standard` |
| Tab or nav indicator slide | `base` | `standard` |
| Expand and collapse (section, tree, accordion) | `base` | `standard` |
| Inline error or helper text reveal | `base` | `standard` |
| List item enter and exit | `base` | `enter` / `exit` |
| Drag lift and drop settle | `fast` lift, `base` settle | `standard` |
| Tooltip and popover | `fast` in, `instant` out | `standard` |
| Toast and snackbar | `base` | `enter` / `exit` |
| Dropdown or context menu | `base` | `standard` |
| Dialog | `slow` | `emphasized` |
| Bottom sheet, side drawer | `slow` | `emphasized` |
| Page transition, Android | `slow` | `emphasized` |
| Page transition, desktop sidebar nav | `instant` | — |
| Skeleton shimmer | 1200ms loop | linear |
| Celebration | `deliberate` | `celebrate` |

Desktop sidebar navigation is deliberately instant. A pointer user who clicks a sidebar item expects the pane to be there, and a 280ms slide on every click becomes a tax paid hundreds of times a day.

### 17.4 What must never animate

- **Money.** No count-up on a balance. An animated number reads as an unsettled number, which is the opposite of what a ledger should convey.
- **Timer digits.** They change once a second for 25 minutes. Animating them costs battery and gains nothing.
- **Data arriving in a list.** Re-running an enter animation because a value changed makes a quiet background update look like a user action.
- **Anything before first paint.** Launch is not a moment for an animation.
- **Focus ring position** when moving between fields by keyboard. It should be where the eye already went.

### 17.5 Reduced motion

Not optional. `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 requires a reduced alternative for every animation, and both platforms expose the preference.

In Flutter, read `MediaQuery.of(context).disableAnimations`. When it is true:

| Normally | Reduced |
|---|---|
| Any translate or scale | Removed. Opacity only |
| `fast` and `base` | 0ms, applied instantly |
| `slow` (sheets, dialogs, pages) | 100ms opacity crossfade, no movement |
| Skeleton shimmer | Static placeholder block, no loop |
| Celebration | Static badge or figure. No overshoot, no particles, no motion |

`tf_ui` should expose a single `TfMotion.of(context)` that already accounts for the preference, so a feature author gets the reduced behaviour without knowing it exists. Leaving it to each call site guarantees some call sites miss it.

### 17.6 Platform notes

- **Android predictive back** (14+) drives the page transition from a gesture, so page transitions must be interruptible and progress-driven, not fire-and-forget. Build them as a driven animation from the start; retrofitting is painful.
- **Windows** has no system back gesture and no predictive back. Desktop navigation is instant per §17.3.
- **Low-end Android** is the performance floor. Keep transitions to opacity and transform, which are cheap. Avoid animating layout, blur or shadow.

---

### 17.7 Motion additions (2026-11-14, owner request: better animations)

- **Page transitions:** a push fades over the first 75% of the run and slides 24 px from the end side (RTL aware); the page below shifts 12 px the other way. 280 ms in, 200 ms back; `emphasized` curve in, `exit` out. Android bottom-bar tab switches use a fade plus a 16 px shift and keep each branch's state. Desktop sidebar navigation stays instant.
- **List rows:** an inserted row fades and rises 8 px, staggered 30 ms over the first 8 rows. A removed row collapses in place over `fast` (120 ms) with the `exit` curve, shorter than the enter. At most 8 inserts and 3 removals animate per update. Nothing animates on first paint, on a sort, density or grouping change, when a section appears or disappears, in lists over 100 rows, or under reduced motion.
- **Complete:** the checkbox draws its tick as a stroke over `fast`; a light haptic fires on Android.
- **Overlays:** dialogs fade and rise 8 px, menus fade and rise 6 px, bottom sheets fade, scale from 0.96 at the bottom centre and slide. They leave over `base` (200 ms). The FAB scales from 0.9 and fades in once.
- **Press feedback:** buttons, icon buttons, cards and the FAB scale to 0.97 while pressed; full-width rows scale to 0.985.
- **Number tweens:** dashboard counts, focus minutes, progress ring and bar, and the analytics score tween to a new value with tabular figures. The first build never animates. **Money totals stay static** (17.4).
- **Charts:** draw in once on first paint over `deliberate` (lines extend, bars grow, donut sweeps). One lead accent plus neutral steps; no chart uses a status hue.
- **Reduced motion** (17.5) turns every item above into an instant change. Page transitions under reduced motion are a plain swap, not a crossfade.

## 18. Iconography

Also decided here rather than extracted. The boards show icons in context and imply a rounded line style, but no board is an icon-by-icon reference.

### 18.1 The set

**Material Symbols, Rounded style.**

| Decision | Detail |
|---|---|
| Family | Material Symbols Rounded |
| Package | `material_symbols_icons`, pinned to an exact version |
| Fallback | Flutter's built-in `Icons` (Material Icons) if the dependency is unwanted. It has no fill axis, so §18.3's active-state convention would need a second icon per concept instead |

Chosen because it is free, covers every concept in this app without gaps, ships as a variable font with a fill axis that the active-state convention needs, and its rounded terminals match the character the boards already show. A custom icon set can replace it later; nothing below depends on the choice except the names in §18.5.

### 18.2 Variable axes

Material Symbols is a variable font. Set the axes deliberately rather than taking defaults.

| Axis | Default | Active / selected |
|---|---|---|
| Weight | 400 | 500 |
| Fill | 0 (outline) | 1 (filled) |
| Grade | 0 | 0 |
| Optical size | matched to the rendered px size | same |

Optical size must track the render size. An icon drawn at 16px with a 24px optical setting looks heavy and muddy.

### 18.3 Fill convention

**Outline is the default. Filled means active or selected.** One rule, everywhere:

- Sidebar and bottom-nav item: outline when idle, filled on the current destination
- Toggleable state (pin, star, flag, bookmark): outline when off, filled when on
- Status and priority glyphs: always filled, since they represent a value rather than a state
- Everything else: outline

### 18.4 Sizes

Pulled from §15 rather than invented.

| Size | Use |
|---|---|
| 16px | Inline with body text: metadata, chips, inline affordances |
| 20px | Toolbar and dense controls |
| 24px | Default. Navigation, buttons, list rows |
| 32px | Feature moments: empty states, onboarding, celebration |

A 24px icon sits centred in a 48px Android target or a 32px desktop target (§14). The icon does not grow to fill the target.

Icons are **non-text UI** under WCAG 1.4.11 and need **3:1**, not 4.5:1, per §4. An icon that carries meaning on its own also needs a label or an accessible name.

### 18.5 Canonical icon map

The point of this table is that "Focus" gets the same icon in every screen anyone builds. Additions go here first, not into a widget.

**The twelve destinations** (per `00-STAGE-A-DECISIONS.md` §2.2)

| Destination | Symbol |
|---|---|
| Today | `today` |
| Inbox | `inbox` |
| Tasks | `task_alt` |
| Calendar | `calendar_month` |
| Projects | `folder` |
| Habits | `local_fire_department` |
| Focus | `center_focus_strong` |
| Notes | `edit_note` |
| Finance | `account_balance_wallet` |
| Analytics | `insights` |
| Automations | `bolt` |
| Settings | `settings` |

**Status** (filled, paired with §16.1 colours)

| Status | Symbol |
|---|---|
| Completed | `check_circle` |
| In progress | `pending` |
| Pending | `schedule` |
| Not started | `radio_button_unchecked` |
| On hold | `pause_circle` |
| Cancelled | `cancel` |

**Priority** (filled, paired with §16.2 colours, shape carries the level)

| Priority | Symbol |
|---|---|
| Very high | `keyboard_double_arrow_up` |
| High | `keyboard_arrow_up` |
| Medium | `remove` |
| Low | `keyboard_arrow_down` |
| Very low | `keyboard_double_arrow_down` |

Arrows are used deliberately: direction survives greyscale, low vision and colour blindness, which a set of coloured dots does not.

**Common actions**

| Action | Symbol |
|---|---|
| Add, quick capture | `add` |
| Search | `search` |
| Filter | `filter_list` |
| Sort | `swap_vert` |
| More, overflow | `more_horiz` |
| Edit | `edit` |
| Delete | `delete` |
| Archive | `archive` |
| Pin | `push_pin` |
| Flag | `flag` |
| Star, rating | `star` |
| Duplicate | `content_copy` |
| Link | `link` |
| Attach | `attach_file` |
| Comment | `chat_bubble` |
| Reorder handle | `drag_indicator` |
| Move up | `arrow_upward` (`TfIcons.moveUp`) |
| Move down | `arrow_downward` (`TfIcons.moveDown`) |
| Close | `close` |
| Back | `arrow_back` |
| Expand | `expand_more` |
| Submenu indicator | `chevron_right` |
| Undo | `undo` |
| Collapse sidebar | `keyboard_double_arrow_left` |
| Expand sidebar | `keyboard_double_arrow_right` |

**Domain concepts**

| Concept | Symbol |
|---|---|
| Recurring | `repeat` |
| Reminder | `notifications` |
| Subtask | `checklist` |
| Goal, key result | `flag_circle` |
| Milestone | `flag` |
| Sprint | `directions_run` |
| Tag | `label` |
| Area | `category` |
| Routine | `list_alt` |
| Streak | `local_fire_department` |
| Timer running | `play_arrow` / `pause` / `stop` |
| Energy zone | `battery_charging_full` |
| Mood | `mood` |
| Sleep | `bedtime` |
| Water | `water_drop` |
| Steps | `directions_walk` |
| Reading | `menu_book` |
| Transaction | `receipt_long` |
| Transfer | `swap_horiz` |
| Budget | `savings` |
| Debt | `handshake` |
| Account | `account_balance` |
| XP, level | `military_tech` |
| Badge, achievement | `emoji_events` |
| RPG card | `style` |
| Export, import | `download` / `upload` |
| Backup | `backup` |

**Task metadata and picker glyphs** (added 2026-11-01, P1-T07; additive)

| Concept | Symbol |
|---|---|
| Due date | `event` |
| Overdue, completed late | `event_busy` |
| Completed on time | `event_available` |
| Time estimate | `timer` |
| Previous / next month | `chevron_left` / `chevron_right` |
| Done, selected | `check` |

**Project icons** (the icon picker's curated set; stored by symbol name):
`folder`, `task_alt`, `calendar_month`, `flag`, `star`, `label`, `category`,
`list_alt`, `checklist`, `edit_note`, `menu_book`, `bolt`, `insights`,
`directions_run`, `directions_walk`, `local_fire_department`, `savings`,
`account_balance_wallet`. All are already concepts above; no emoji grid in P1.

**Swatch palette** (colour picker; no new colours): copper fill (3), info blue,
completed green, pending amber, on-hold purple, danger red (16.1), priority low
slate and medium olive (16.2), not-started grey (16.1), primary navy (1). A
swatch is drawn with a 1px interactive border so navy stays visible on the dark
surface; the selected swatch carries a white check (3:1 or better on each).

**Organisation screens** (added 2026-11-01, P1-T15..T17; additive). `TfIcons` name, then symbol. Checked against the rest of this section and `icons.dart`: no name or concept is registered twice. Back (`arrow_back`), Expand (`expand_more`) and Filter (`filter_list`) were already above and now have `TfIcons.back`, `expandMore` and `filter`; `pause` shares the symbol of the On hold status on purpose (a paused project is on hold).

| Concept | `TfIcons` | Symbol |
|---|---|---|
| Move up (reorder) | `arrowUp` | `arrow_upward` |
| Move down (reorder) | `arrowDown` | `arrow_downward` |
| Back | `back` | `arrow_back` |
| Expand / collapse a group | `expandMore` | `expand_more` |
| Pause a project | `pause` | `pause_circle` |
| Restore (from archive) | `restore` | `restore` |
| Merge tags | `merge` | `merge` |
| Move to an area | `folderMove` | `drive_file_move` |
| Filter | `filter` | `filter_list` |

**Repeating tasks** (added 2026-11-02, P1-T18/T19; additive). Checked against the rest of this section and `icons.dart`: neither concept existed. The repeat glyph (`recurring`), reschedule (`dueDate`), clear changes (`restore`) and pause (`pause`) are reused.

| Concept | `TfIcons` | Symbol |
|---|---|---|
| Skip one occurrence | `skip` | `skip_next` |
| Resume a paused rule | `resume` | `play_circle` |

**Time components** (added 2026-11-02, P3-T04; additive). `timerStart`, `timerPause`, `timerStop` and `energy` are the "Timer running" and "Energy zone" rows above, now named in `TfIcons`. `timeOfDay` (`schedule`) is new, for a time of day in a parsed token chip; `schedule` is also the Pending status glyph, and the two never share a surface (a chip is not a status).

| Concept | `TfIcons` | Symbol |
|---|---|---|
| Start / resume timer | `timerStart` | `play_arrow` |
| Pause timer | `timerPause` | `pause` |
| Stop timer | `timerStop` | `stop` |
| Energy zone | `energy` | `battery_charging_full` |
| Time of day | `timeOfDay` | `schedule` |

### 18.6 Rules

- **Never invent a second icon for a concept already in §18.5.** If a screen needs a concept that is missing, add the row here before using it.
- **Never use an icon alone for a destructive action.** A bin with no label is a guess.
- **Never rely on colour alone** to separate two icons. If red delete and grey archive are the same glyph, the icon is wrong, not the colour.
- **One icon, one meaning.** `flag` is a milestone. It is not also "report a problem".

---

## 19. Remaining gaps

All three gaps recorded on 2026-09-17 are now closed: dark-theme text (§5, measured), motion (§17, decided) and the icon set (§18, decided).

Motion and iconography are **decisions, not measurements**, and are the two sections most likely to be revised once real screens exist. Revise them here rather than drifting per-screen.

---

## 20. How to use this file

- **Run `python3 tool/verify_tokens.py` after changing any colour.** It measures every token against its background and exits non-zero on failure. A colour that is not in that script is a colour nobody has checked. Wire it into CI alongside `dart analyze`.
- `tf_ui`'s `ThemeData`/`ColorScheme` should be generated directly from §1–§6.
- `tf_ui`'s `TextTheme` should be generated directly from §7, using `google_fonts`' `GoogleFonts.tinos()` and `GoogleFonts.inter()`.
- Every new component in `tf_ui` gets its states (default/hover/focus/pressed/disabled, plus error where relevant) from §16 before it gets built, not after.
- **Motion goes through one helper.** Expose `TfMotion.of(context)` returning durations and curves from §17 with the reduced-motion preference already applied. A feature that reaches for a raw `Duration` bypasses §17.5 and will ship an animation that ignores the user's setting.
- **Icons come from §18.5, never from memory.** A concept missing from the map gets a row added there first. Two icons for one concept is how a system stops looking designed.
- If a screen reference image (`screens/`, `boards/`, `canvas/`) shows a value that conflicts with this file, **this file wins** — file a note here rather than trusting the pixel, per the direction-not-contract rule in `README.md`.


## 19. Sidebar colours (added 2026-11-01, derived for the navy sidebar)

The desktop sidebar is `color.primary` navy (section 1). In the dark theme
`primary` is near white, so the sidebar uses a fixed navy `#0F2747` in both
themes, as the tooltip does. Copper appears only on the active item.

| Token | Value | On `#0F2747` | Use |
|---|---|---|---|
| `sidebar.background` | `#0F2747` | | Sidebar fill |
| `sidebar.text` | `#E8EDF7` | 12.76:1 | Idle label and icon |
| `sidebar.textActive` | `#E0B08A` | 7.67:1 | Active label and icon (copper family, lighter step) |
| `sidebar.pillActive` | `#1B3A63` | | Active and pressed row (text 9.76:1, active 5.87:1) |
| `sidebar.pillHover` | `#16314F` | | Hovered row (text 11.28:1) |
| `sidebar.wordmark` | `#FFFFFF` | 14.98:1 | Wordmark |
| `sidebar.focusRing` | `#60A5FA` | 5.89:1 | Focus ring (needs 3:1) |
| `sidebar.textMuted` | `#B2B8C5` | 7.4:1 (5.8:1 on the active pill) | Quiet counts on the rail (added 2026-11-01: the light-theme `text.muted` is about 3:1 on navy) |
| `sidebar.textDisabled` | `#8798B0` | 5.10:1 | Disabled row |
| `sidebar.divider` | `#2B4468` | decorative | Rules |

`onCopper` (an icon on `copper.fill`): `#FFFFFF` light (3.79:1), `#0B1220` dark (6.75:1). Icons only, never labels.
