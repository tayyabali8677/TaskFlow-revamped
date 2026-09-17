# Design Tokens

> **Extracted from `foundations/F-01-visual-foundation.png`** (colour, type, spacing, radius, elevation, focus ring, density, touch target) and `foundations/F-02-core-components.png` (component states). Cross-checked against `screens/S-84-settings.png`, which independently generated an accent of `#B8735A` against this board's `#B87333` — a 1-step drift inside the same "Copper" family, not a second palette. This file is canonical; the boards are illustrative.
>
> This is the **exact-value layer** in the chain of authority described in `README.md`: reference images set direction, this file sets numbers, `tf_ui` implements this file. Where a token below is inferred rather than read directly off a board, it is marked **(inferred)** — verify it in Phase 0 rather than trusting it blindly.

---

## 1. Colour — light theme

| Token | Value | Use |
|---|---|---|
| `color.background` | `#FAF8F3` | App canvas, ivory base |
| `color.surface` | `#FFFFFF` | Cards, sheets, elevated panels |
| `color.surfaceSubtle` | `#F1EDE6` | Muted surface, secondary panels |
| `color.primary` (Navy 900) | `#0F2747` | Structural elements, sidebar, high-emphasis fills |
| `color.copper` (Copper 600) | `#B87333` | Accent — primary buttons, active states, brand moments |
| `color.success` | `#16A34A` | Completed, positive, on track |
| `color.danger` | `#DC2626` | Errors, destructive actions |
| `color.warning` | `#F59E0B` | Caution, attention needed |
| `color.info` | `#2563EB` | Informational, links, guidance |

## 2. Colour — dark theme

| Token | Value | Use |
|---|---|---|
| `color.background` | `#0B1220` | App canvas |
| `color.surface` | `#111B2E` | Cards, sheets |
| `color.surfaceSubtle` | `#1B263B` | Muted surface |
| `color.primary` | `#E8EDF7` | Structural elements (inverted — light on dark) |
| `color.copper` | `#D28B57` | Accent, lightened for dark contrast |
| `color.success` | `#22C55E` | |
| `color.danger` | `#EF4444` | |
| `color.warning` | `#FBBF24` | |
| `color.info` | `#3B82F6` | |

## 3. Copper accent ramp (both themes pull from this)

| Step | Value | Use |
|---|---|---|
| Copper 600 | `#B87333` | Default accent (light theme primary) |
| Copper 500 | `#C98954` | Hover state |
| Copper 400 | `#E0B08A` | Subtle fills, badges, chip backgrounds |

## 4. Semantic ramps (2-step: strong / light, both themes)

| Family | 600 (strong) | 500 (light fill) |
|---|---|---|
| Success (green) | `#16A34A` | `#22C55E` |
| Danger (red) | `#DC2626` | `#EF4444` |
| Warning (amber) | `#D97706` | `#F59E0B` |
| Info (blue) | `#2563EB` | `#3B82F6` |

## 5. Text colour (light theme)

| Token | Value | Use |
|---|---|---|
| `color.text.primary` | `#0F172A` | Main content, high emphasis |
| `color.text.secondary` | `#475569` | Supporting content |
| `color.text.muted` | `#94A3B8` | Less emphasis, meta content (timestamps, counts) |
| `color.text.disabled` | `#CBD5E1` | Disabled state |

Dark-theme text colours are not on the board — **(inferred)**: invert the ramp (`#F1F5F9` primary, `#94A3B8` secondary unchanged, `#64748B` muted, `#475569` disabled). Verify against `F-01`'s dark palette swatches in Phase 0 rather than trusting this inversion outright.

## 6. Border colour

| Token | Value | Use |
|---|---|---|
| `color.border.default` | `#E2E8F0` | Default 1px borders |
| `color.border.strong` | `#CBD5E1` | Emphasised borders |
| `color.border.subtle` | `#F1E5EB` | Barely-there dividers |
| `color.border.inverse` | `#334155` | Borders on dark surfaces |
| `color.border.focus` | `#3B82F6` | Focus ring colour (light theme; see §11) |

---

## 7. Typography

Two families: **Tinos** (serif, headings — a Google-Fonts metric match for Times New Roman) and **Inter** (sans, everything else). Both are available via `google_fonts` in Flutter — pin exact versions when wiring up `tf_ui`.

| Style | Font | Size | Weight | Line height | Example |
|---|---|---|---|---|---|
| Display Heading | Tinos | 48 | 700 | 1.1 | "Productive days" |
| Page Heading | Tinos | 32 | 600 | 1.2 | "My Tasks" |
| Section Heading | Tinos | 20 | 600 | 1.3 | "Today" |
| Body | Inter | 16 | 400 | 1.6 | "Get things done calmly." |
| Caption | Inter | 14 | 400 | 1.4 | "Last updated 2m ago" |
| Label (UI) | Inter | 14 | 600 | 1.4 | "Task name" |
| Button Text | Inter | 14 | 600 | 1.0 | "Create Task" |
| Numeric / Tabular | Inter (tabular figures) | 16 | 500 | 1.2 | "1,024" |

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

| State | Width | Colour |
|---|---|---|
| Default | 1px | `#E2E8F0` |
| Hover | 1px | `#CBD5E1` |
| Focus | 2px | `#3B82F6` |
| Strong | 1px | `#94A3B8` |

## 13. Density

Three density options, all built into `tf_ui` from the start rather than retrofitted — `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §6 ties compact/comfortable to breakpoint, but the user can also override manually per the Settings > Appearance screen (`screens/S-84-settings.png`, which shows "Comfortable" / "Compact" as a direct toggle).

| Density | Row height |
|---|---|
| Compact | 24px |
| Comfortable (default) | 32px |
| Spacious | 40px |

## 14. Touch target

| Rule | Value |
|---|---|
| Minimum touch target | 44×44px |
| Recommended | 48×48px |

Applies to buttons, icons, checkboxes, radio buttons and tabs on Android. Desktop mouse targets can go smaller (down to the sizing scale's `S` = 28px) but never below 44px on any control that must also work by touch, since the app is a single Flutter codebase across both platforms.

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
| Tooltip | auto | 8px | `radius.sm` | Dark surface regardless of theme (`#0F172A` fill, white text) |
| Badge | 20px | 6px | full-round | Default (neutral), accent (info-blue), success (green) variants |
| Validation message | auto | 0 (inline, no padding box) | — | Icon + `color.danger`/`color.info` text, 14px |
| Status indicator | 8px dot + label | — | full-round dot | 5 states: on track (green), at risk (amber), blocked (red), in progress (blue), not started (grey) |

---

## 17. Open gaps — not yet defined by any reference image

- **Motion.** No reference image documents animation durations, easing curves, or which transitions are used where, despite `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §9 listing "motion specification" as part of Wave 1. Until a motion reference exists, use conservative Material-style defaults in `tf_ui` (150–200ms `Curves.easeOut` for most transitions, 250–300ms for sheets/modals) and treat them as placeholders, not locked tokens.
- **Icon set.** No dedicated icon-coverage reference was generated (`03` §9 also lists this under Wave 1). The component and domain boards show enough icons in context to infer a rounded-line style, but there's no canonical icon-by-icon reference. Recommend Material Symbols (rounded) as the placeholder set for Phase 0 unless a custom icon set gets designed later.
- **Dark-theme text colours** (§5 above) are inferred by inversion, not read directly off a board — `F-01`'s dark palette section only gives the 9 base semantic swatches, not the 4-step text ramp. Confirm before shipping dark mode.

---

## 18. How to use this file

- `tf_ui`'s `ThemeData`/`ColorScheme` should be generated directly from §1–§6.
- `tf_ui`'s `TextTheme` should be generated directly from §7, using `google_fonts`' `GoogleFonts.tinos()` and `GoogleFonts.inter()`.
- Every new component in `tf_ui` gets its states (default/hover/focus/pressed/disabled, plus error where relevant) from §16 before it gets built, not after.
- If a screen reference image (`screens/`, `boards/`, `canvas/`) shows a value that conflicts with this file, **this file wins** — file a note here rather than trusting the pixel, per the direction-not-contract rule in `README.md`.
