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

## 17. Open gaps — not yet defined by any reference image

- **Motion.** No reference image documents animation durations, easing curves, or which transitions are used where, despite `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §9 listing "motion specification" as part of Wave 1. Until a motion reference exists, use conservative Material-style defaults in `tf_ui` (150–200ms `Curves.easeOut` for most transitions, 250–300ms for sheets/modals) and treat them as placeholders, not locked tokens.
- **Icon set.** No dedicated icon-coverage reference was generated (`03` §9 also lists this under Wave 1). The component and domain boards show enough icons in context to infer a rounded-line style, but there's no canonical icon-by-icon reference. Recommend Material Symbols (rounded) as the placeholder set for Phase 0 unless a custom icon set gets designed later.
- ~~**Dark-theme text colours** are inferred by inversion.~~ **Closed 2026-09-17.** §5 now carries a measured dark ramp verified by `tool/verify_tokens.py`, rather than an inversion guess. The originally suggested `#64748B` muted would have failed at 3.62:1.

---

## 18. How to use this file

- **Run `python3 tool/verify_tokens.py` after changing any colour.** It measures every token against its background and exits non-zero on failure. A colour that is not in that script is a colour nobody has checked. Wire it into CI alongside `dart analyze`.
- `tf_ui`'s `ThemeData`/`ColorScheme` should be generated directly from §1–§6.
- `tf_ui`'s `TextTheme` should be generated directly from §7, using `google_fonts`' `GoogleFonts.tinos()` and `GoogleFonts.inter()`.
- Every new component in `tf_ui` gets its states (default/hover/focus/pressed/disabled, plus error where relevant) from §16 before it gets built, not after.
- If a screen reference image (`screens/`, `boards/`, `canvas/`) shows a value that conflicts with this file, **this file wins** — file a note here rather than trusting the pixel, per the direction-not-contract rule in `README.md`.
