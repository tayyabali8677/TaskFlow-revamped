# Design Tokens

> **Extracted from `foundations/F-01-visual-foundation.png`** (colour, type, spacing, radius, elevation, focus ring, density, touch target) and `foundations/F-02-core-components.png` (component states). Cross-checked against `screens/S-84-settings.png`, which independently generated an accent of `#B8735A` against this board's `#B87333` — a 1-step drift inside the same "Copper" family, not a second palette. This file is canonical; the boards are illustrative.
>
> This is the **exact-value layer** in the chain of authority described in `README.md`: reference images set direction, this file sets numbers, `tf_ui` implements this file. Where a token below is inferred rather than read directly off a board, it is marked **(inferred)** — verify it in Phase 0 rather than trusting it blindly.

> **Theme engine, 2026-11-15 (P10).** The colour values are now per palette: section 21 holds every palette's full light and dark tables (Grove, the default; Tidewater (current); Classic). The colour sections below (1 to 6b, 11, 12, 16.1, 16.2, 19) define the roles and keep Tidewater's measured values as the worked example. Fonts come from the palette's three roles (heading, body, numerals; section 7).

> ### Palette revision, 2026-11-14 (Tidewater)
>
> Owner request: the navy and copper palette read as dull, so every colour token was replaced in both themes. Source: `docs/handoff/P9-design-audit.md`, section (g), option A "Tidewater" (fresh teal on mint-tinted white, a light sidebar in light mode, its own dark set). Token NAMES are stable; only values changed, plus these additions: `color.surfaceRaised`, `color.accent.pressed`, `color.selected` and `color.chart.*` (section 6b). The Dart field names keep the old spelling (`copperText`, `copperFill`, `copperSubtle`, `onCopper`): in this file the copper family is now the **accent** family (section 3).
>
> Deviations from the audit's hex table, all made so the audit's own targets hold (each re-verified by `tool/verify_tokens.py`):
>
> - **Dark layers.** The audit's dark canvas to surface step was 1.09:1, the same as the old palette (audit finding 6 and 7). Dark is now canvas `#08100E`, surface `#15251F` (1.21:1), raised `#1C3029`, subtle `#22392F`, divider `#2E453B` (1.54:1 on surface), and the dark sidebar `#060C0B` is darker than the canvas.
> - Light `color.selected` `#E2F3EE` (audit `#DDF0EA` left accent text at 4.39:1 on a selected row). Dark selected `#183832`. Dark `border.interactive` `#65807A`, dark chart steps 2 to 4 and dark accent subtle `#163B35` retuned to the new dark surfaces.
> - Light `warning.fill` `#C58100` (audit `#C98400` was 2.93:1 on the canvas; this is the same value as the pending status dot). Dark on-danger `#0A1311`.
> - `color.primary` (the primary button fill) is now the accent text value in both themes, so the primary action and the accent are one colour. In dark it is a light teal with a dark label.
>
> The ten contrast pairs the audit found untested (finding 5) are fixed by value and now tested: `text.muted` on `surfaceSubtle` and on a selected row, the label on the accent hover and pressed fills (hover now steps darker in light, so the white label rises from 2.92:1 to 7.33:1), semantic text on its own soft background, and dark info and danger text on their soft backgrounds. `tool/verify_tokens.py` now reads the values from `tf_ui` and tests every pair the app draws, in both themes (279 pairs).

---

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
| `color.background` | `#F5F9F7` | App canvas, mint-tinted white |
| `color.surface` | `#FFFFFF` | Cards, sheets, elevated panels |
| `color.surfaceSubtle` | `#E9F1ED` | Muted surface, secondary panels, progress track |
| `color.surfaceRaised` | `#FFFFFF` | A layer above `surface` (same as surface in light; shadow separates it) |
| `color.primary` | `#0B7A71` | Primary button fill and accent marks (checked boxes, tab underline). Equal to `accent.text` |
| `color.primary.hover` | `#096159` | Hover on a primary fill (7.33:1 with the white label) |
| `color.primary.pressed` | `#074A44` | Pressed (10.14:1) |
| `color.onPrimary` | `#FFFFFF` | Label on a primary fill (5.20:1) |
| `color.selected` | `#E2F3EE` | Selected row or list item |

Text, border and semantic values are in §4 to §6. Canvas to surface is 1.06:1 and the hairline on a card is 1.28:1; cards rely on that hairline (or the low elevation shadow). If cards look washed out, raise the divider one step, not the canvas.

## 2. Colour — dark theme

Dark has its own character: surface steps and hairlines instead of shadows, an accent that is lighter and less saturated, its own semantic, status and priority values, and a sidebar darker than the page.

| Token | Value | Contrast |
|---|---|---|
| `color.background` | `#08100E` | App canvas (green-black) |
| `color.surface` | `#15251F` | Cards, sheets. 1.21:1 over the canvas |
| `color.surfaceRaised` | `#1C3029` | Popovers, raised cards. 1.14:1 over the surface |
| `color.surfaceSubtle` | `#22392F` | Muted surface, progress track |
| `color.primary` / `accent.text` | `#3CC9B5` | 7.76:1 on surface |
| `color.primary.hover` | `#62D8C7` | Lighter on hover (9.88:1 with the label) |
| `color.primary.pressed` | `#2BAE9C` | Deeper on press (6.20:1) |
| `color.onPrimary` | `#06201C` | Label on a primary fill (8.30:1) |
| `color.selected` | `#183832` | Selected row |
| `color.success` | `#6FCB7A` | 7.98:1 |
| `color.danger` | `#F27A72` | 5.93:1 |
| `color.warning` | `#E8B04A` | 8.16:1 |
| `color.info` | `#6DB4EE` | 7.15:1 |

Dark accents all clear 4.5:1 on `color.surface`, so they need no text/fill split. Dark on-danger (the label on a destructive fill) is `#0A1311` (7.00:1).

## 3. Accent ramp (Tidewater teal; was the copper ramp)

| Step | Light | Dark | Use |
|---|---|---|---|
| Accent text (`accent.text`) | `#0B7A71` (4.90:1 on canvas) | `#3CC9B5` | Accent used as **text**: links, due-today, active labels. Also `color.primary` |
| Accent fill (`accent.fill`) | `#0E9488` (3.53:1 on canvas) | `#3CC9B5` | Bars, indicators, icons, active marks, the lead chart series |
| Accent hover (`primary.hover`) | `#096159` | `#62D8C7` | Hover on a primary fill |
| Accent pressed (`accent.pressed`) | `#074A44` | `#2BAE9C` | Pressed |
| Accent subtle (`accent.subtle`) | `#E2F4F0` | `#163B35` | Chip and tile backgrounds. Accent text on it: 4.57:1 light, 6.4:1 dark |
| `onAccent` (icon on `accent.fill`) | `#FFFFFF` (3.74:1) | `#06201C` | Icons only (FAB glyph), never labels |

Hover darkens in light mode and lightens in dark mode, so the label contrast always rises. The subtle step is a background; never set body text in a ramp step other than accent text.

**Custom accent** (Settings > Appearance): a chosen colour is moved along its lightness until the fill is 3:1 on the surface and the text 4.5:1 on the canvas and surface; `primary`, hover, pressed, `onPrimary`, `selected`, the focus ring and the chart lead follow it. The default, **Theme default** (id `theme`), returns the palette's tokens untouched; a stored `teal`, the pre-P10 default id, is read as Theme default so nobody keeps an unwanted teal override. Curated overrides: teal (id `teal-accent`), copper, navy, blue, green, purple, slate. The accent applies on top of any palette (section 21).

## 4. Semantic colours — text and fill

Each family carries two values. **Text** clears 4.5:1 and is for words. **Fill** clears 3:1 and is for bars, dots, icons, borders and indicators. Using a fill value for small text is the failure the 2026-09-17 revision fixed. Success is a warm, yellow-leaning green so it stays distinct from the teal accent; every status also carries an icon.

| Family | Light text | Light fill | Light soft | Dark text and fill | Dark soft |
|---|---|---|---|---|---|
| Success | `#2B7A33` (5.03) | `#3E9B47` (3.30) | `#E6F3E4` | `#6FCB7A` (7.98) | `#15301C` |
| Warning | `#8A5A00` (5.58) | `#C58100` (3.04) | `#FBF0D6` | `#E8B04A` (8.16) | `#33290F` |
| Danger | `#C42B2B` (5.31) | `#D23A3A` (4.49) | `#FCE9E6` | `#F27A72` (5.93) | `#3A1E1D` |
| Info | `#1A62B0` (5.79) | `#2B7BD0` (4.08) | `#E4EFFA` | `#6DB4EE` (7.15) | `#14283B` |

Ratios are on the canvas (light) and the surface (dark). Semantic text on its own soft background is tested and passes in both themes (light 4.65 to 5.27, dark 5.6 to 7.3); `text.primary`, `text.secondary` and `text.muted` on every soft background pass 4.5:1.

**A filled control carrying a label uses the family's *text* value as its fill**, with `onPrimary` (white in light, ink in dark) as the label: primary 5.20:1, destructive (`#C42B2B` fill, white label) 5.63:1 light and (`#F27A72` fill, `#0A1311` label) 7.00:1 dark. Destructive hover and pressed step toward `text.primary` by 8 and 16 percent, which only raises the label contrast. A white **icon** on a bright fill is fine at 3:1; a white **label** is not.

## 5. Text colour

Tinted from the Tidewater green-black, so every step shares the accent's hue family.

| Token | Light | Contrast (canvas) | Dark | Contrast (surface) |
|---|---|---|---|---|
| `color.text.primary` | `#0F231E` | 15.46:1 | `#E5F1ED` | 13.78:1 |
| `color.text.secondary` | `#3B544D` | 7.72:1 | `#B3C7C0` | 9.00:1 |
| `color.text.muted` | `#4F685F` | 5.69:1 | `#93ABA3` | 6.53:1 |
| `color.text.disabled` | `#8CA39A` | 2.53:1 | `#62796F` | 3.41:1 |

`text.muted` carries timestamps, counts and metadata at 14px, so it is normal text and must hold 4.5:1 on **every** neutral background it sits on: canvas, surface, raised, `surfaceSubtle` (light 5.25:1, dark 5.0:1) and the selected row. The old muted value failed on `surfaceSubtle` (4.33:1); that pair is now tested.

`text.disabled` is exempt: WCAG 1.4.3 places no contrast requirement on an inactive control. The values stay visible rather than vanishing, because an invisible disabled control teaches the user nothing.

## 6. Border colour

| Token | Light | Dark | Requirement |
|---|---|---|---|
| `color.border.divider` | `#D9E6E0` | `#2E453B` | Exempt, decorative rules only. Targets: 1.28:1 light, 1.54:1 dark on surface (a hairline replaces the shadow in dark) |
| `color.border.interactive` | `#6F8A81` | `#65807A` | 3:1. Input and control outlines (3.51:1 canvas light, 3.74:1 surface dark) |
| `color.border.strong` | `#51695F` | `#8FA89F` | 3:1. Emphasised and selected outlines |
| `color.border.focus` | `#0E8A80` | `#5FD8C8` | 3:1. Focus ring, see §11 (3.98:1 light, 11.13:1 dark on canvas) |

The split matters. A rule that merely separates two rows carries no meaning, so WCAG 1.4.11 does not apply and it may stay light. A border that shows a control's boundary or its state does carry meaning and must hold 3:1.

### 6b. Chart colours (new)

One accent per chart: the lead series is the accent fill, every other series is a neutral step, so six hues per chart are gone. A sixth series reuses step 4. Status colour stays on dots and chips, not on chart marks. Every step holds 3:1 on `surface` and `surfaceRaised`.

| Token | Light | Dark |
|---|---|---|
| `color.chart.lead` | `#0E9488` | `#3CC9B5` |
| `color.chart.step1` | `#4C6A61` | `#A5BDB5` |
| `color.chart.step2` | `#6A877D` | `#8CA79E` |
| `color.chart.step3` | `#6D897F` | `#71897F` |
| `color.chart.step4` | `#7A968C` | `#68827A` |

In Dart: `TfColorSet.chart` (index 0 is the lead). `chartSeriesColors` in the analytics chart painters still returns the old six-hue list; switching it to `c.chart` is a one-line change left for after the chart-animation work lands.

---

## 7. Typography

> **Weight revision, 2026-10-31 (owner approved).** Headings dropped from 700/600 to 400 and UI labels from 600 to 500. Hierarchy now comes from size and colour, not weight. Two reasons: heavy serif headings on every card made every widget title shout equally (visible in `SH-01`), and the bundled Tinos only ships Regular and Bold, so a 600 heading was silently rendering at 700 anyway. Inter is a variable font, so `tf_ui` sets its `wght` axis explicitly. Weight 600 is reserved for rare emphasis; 700 and above are not used.

> **Palette roles, 2026-11-15 (P10).** The families now come from the palette's `TfFontSet` (section 21): `heading` for the Display, Page and Section headings, `body` for everything else, `numerals` (default: body) for the Numeric / Tabular style. Grove, Tidewater and Classic all use Tinos + Inter today; P11 bundles the other families. The table below names the Tinos + Inter set.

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
| `focusRing.color` (light) | `#0E8A80` |
| `focusRing.color` (dark) | `#5FD8C8` |

Applies to every interactive element per `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 (accessibility requirements) — keyboard-navigable focus must be visible on buttons, inputs, checkboxes, tabs, chips and nav items without exception.

## 12. Border treatment

| State | Width | Colour | Contrast |
|---|---|---|---|
| Default (control outline) | 1px | `#6F8A81` | 3.51:1 |
| Hover | 1px | `#51695F` | 5.59:1 |
| Focus | 2px | `#0E8A80` | 3.98:1 |
| Strong / selected | 1px | `#51695F` | 5.59:1 |
| Divider (decorative) | 1px | `#D9E6E0` | exempt |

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
| Segmented control | 36px | 4px (outer), 12px (segment) | `radius.md` | Selected segment gets `color.primary` fill (hover and pressed use `primary.hover` / `primary.pressed`) |
| Chip / tag | 28px | 12px | full-round | Default, selected (tinted), removable (with × ), dashed "Add" variant |
| Nav item (top/sidebar/bottom) | 40px (row), 56px (bottom-nav item) | 12px | `radius.md` (sidebar row) | Active state = `accent` icon + label, or filled pill on sidebar |
| Tooltip | auto | 8px | `radius.sm` | Dark surface regardless of theme (`#0F231E` fill, white text, 16:1). Desktop only; Android uses long-press |
| Badge | 20px | 6px | full-round | Default (neutral), accent (info-blue), success (green) variants |
| Validation message | auto | 0 (inline, no padding box) | — | Icon + `color.danger`/`color.info` text, 14px |
| Status indicator | 8px dot + label | — | full-round dot | **Six** states, see §16.1. Never "on track" / "at risk" / "blocked" |
| Priority indicator | 16px glyph + label | — | — | Five levels, see §16.2. Shape carries the level, not colour alone |

---

### 16.1 Status colours

TaskFlow has exactly **six** task statuses. They come from the original app's `TaskStatus` type and are frozen. The component board generated a generic project-management vocabulary ("on track", "at risk", "blocked") that does not exist in this product; it is replaced here. Dark has its own values (`TfStatusTone.darkColor`), lighter and less saturated, not copies of the light ones.

| Status | Light dot | On canvas | Dark dot | On surface |
|---|---|---|---|---|
| Completed | `#3E9B47` | 3.30:1 | `#6FCB7A` | 7.98:1 |
| In progress | `#2B7BD0` | 4.08:1 | `#6DB4EE` | 7.15:1 |
| Pending | `#C58100` | 3.04:1 | `#E8B04A` | 8.16:1 |
| Not started | `#6F8A81` | 3.51:1 | `#93ABA3` | 6.53:1 |
| On hold | `#7A5AA8` | 5.13:1 | `#B096DA` | 6.25:1 |
| Cancelled | `#D23A3A` | 4.49:1 | `#F27A72` | 5.93:1 |

Statuses are user-editable (`01-SCREEN-INVENTORY.md` S-86), so `tf_ui` reads them from the database rather than hard-coding this list. These six are the seeded defaults.

### 16.2 Priority colours

Five levels, and **each needs a distinct glyph as well as its colour**. `03-OVERLAYS-RESPONSIVE-PLATFORM.md` §8 forbids colour as the only signal, and priority is the most common place that rule gets broken.

| Priority | Light | On canvas | Dark | On surface |
|---|---|---|---|---|
| Very high | `#B3261E` | 6.16:1 | `#F27A72` | 5.93:1 |
| High | `#A4500C` | 5.30:1 | `#E69452` | 6.63:1 |
| Medium | `#6E5A00` | 6.33:1 | `#D0BC4E` | 8.35:1 |
| Low | `#1F6283` | 6.31:1 | `#6FB0D2` | 6.70:1 |
| Very low | `#51695F` | 5.59:1 | `#93ABA3` | 6.53:1 |

These clear the 4.5:1 text bar, not merely 3:1, because priority commonly renders as a text label rather than only a glyph. Priority also holds 4.5:1 on the selected row.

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

**Swatch palette** (colour picker; a stored-data palette, so it keeps its pre-Tidewater values on purpose: saved entity colours must keep matching their swatch; revised 2026-11-14): copper fill (3), info blue,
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


## 19. Sidebar colours (revised 2026-11-14: per theme, no longer fixed navy)

The desktop sidebar is a per-theme set carried by `TfColorSet.sidebar` (`TfSidebarSet`). Light mode uses a light mint rail, which removes the old navy slab (17 percent of every desktop screen). Dark mode uses a rail **darker than the canvas** (`#060C0B` against `#08100E`), so depth does not invert. The accent appears on the active item only. (The original section, added 2026-11-01, fixed the sidebar to navy `#0F2747` in both themes.)

| Token | Light | Contrast (light) | Dark | Contrast (dark) | Use |
|---|---|---|---|---|---|
| `sidebar.background` | `#EBF3EF` | | `#060C0B` | | Sidebar fill |
| `sidebar.text` | `#1C3A33` | 10.93:1 | `#C7D9D3` | 13.42:1 | Idle label and icon |
| `sidebar.textActive` | `#085F57` | 6.68:1 (5.86:1 on the pill) | `#6BE0D0` | 12.39:1 (8.87:1 on the pill) | Active label and icon |
| `sidebar.pillActive` | `#D0E8E1` | text 9.58:1 | `#14302B` | text 9.61:1 | Active and pressed row |
| `sidebar.pillHover` | `#DDEEE8` | text 10.26:1 | `#0D1E1B` | text 11.73:1 | Hovered row (midpoint of background and pill) |
| `sidebar.wordmark` | `#0F231E` | 14.54:1 | `#E5F1ED` | 17.03:1 | Wordmark |
| `sidebar.focusRing` | `#0E8A80` | 3.75:1 (needs 3:1) | `#5FD8C8` | 11.40:1 | Focus ring |
| `sidebar.textMuted` | `#4B665E` | 5.53:1 | `#93ABA3` | 8.07:1 | Quiet counts on the rail |
| `sidebar.textDisabled` | `#7A9188` | 2.98:1, exempt | `#62796F` | 4.21:1 | Disabled row |
| `sidebar.divider` | `#D3E1DB` | decorative | `#1E302B` | decorative | Rules |

`onAccent` (an icon on `accent.fill`): `#FFFFFF` light (3.74:1), `#06201C` dark (8.30:1). Icons only, never labels.

---

## 21. Palettes (theme engine, P10, 2026-11-15)

Every colour the app draws comes from a **palette**: a `TfPalette` in `packages/tf_ui/lib/src/tokens/palettes/<id>.dart` (one const file per palette, the only files in `tf_ui` that write a colour). A palette has:

- an **id** (stored in `device_preferences` as `appearance.theme`, never shown, never renamed) and a **name** (a proper name, shown untranslated in every language);
- a **group** for the picker (`TfPaletteGroup`: Recommended, Calm, Warm, Minimal, Previous looks; a group with no palette is not shown);
- a **light** and a **dark** `TfColorSet`, each carrying every token of sections 1 to 6b plus the signal, tooltip, scrim, status (16.1), priority (16.2) and sidebar (19) tokens;
- a **font set** (`TfFontSet`) with three roles, heading, body and numerals (numerals defaults to body), plus a fallback list tried before the script fallbacks of section 7 (Naskh, then the system CJK fonts). Every family must be declared in `packages/tf_ui/pubspec.yaml` (a test checks it);
- a **signal rule** (`TfSignalRule`): the signal tokens are `signal.text` (words, 4.5:1) and `signal.fill` (marks, 3:1), with `signal.soft` behind signal text and `onSignal` on a signal fill. The rule lists where the signal may appear (today label, now line, in progress, high priority, the one bright moment); never on buttons, links, tabs, selection, charts or decoration. In this phase the signal draws the due-today label and the now line.

`TfPalettes` is the ordered registry (`all`, `byId`, `resolve`, `grouped`); the default is **Grove** (decision D-1). An unknown or removed id falls back to the default. `TfColorSet.light` and `.dark` are the default palette's sets. The custom accent (section 3, Settings > Appearance) is applied on top of whichever palette is chosen; its default is **Theme default**, which leaves the palette untouched.

**Verification.** `python3 tool/verify_tokens.py` reads every palette file and checks every pair the app draws, in light and dark (text 4.5:1; large text, icons, borders, marks, focus rings 3:1; the dark layer separation targets of section 2; the rail against the canvas), and checks that every hex in a palette file appears in that palette's subsection below (the `<!-- palette:id -->` markers). `packages/tf_ui/test/tokens/palette_contrast_test.dart` runs the same pairs in Dart, `palette_registry_test.dart` checks ids, the default and the fonts, and `verify_tokens_script_test.dart` proves the script fails on `tool/fixtures/verify_tokens/broken_palette.dart.txt`. Refresh a table below with `python3 tool/verify_tokens.py --tables <id>`.

Sections 1 to 6b, 11, 12, 16.1, 16.2 and 19 above define the roles and keep Tidewater's measured ratios as the worked example. The values of each palette are here.

<!-- palette:grove -->
### 21.1 Grove (default, group Recommended)

Deep evergreen on warm paper with one tangerine signal. Light uses the paper rail (decision D-4); dark keeps the forest rail, lighter than the canvas. Fonts: **Tinos + Inter for now**; the target is Newsreader (headings, `opsz` axis) + Figtree (body and numerals) with the `TfSymbols` subset first in the fallback, bundled by P11-T01 (`groveTargetFonts` records it). Signal: tangerine, its own hue, allowed on the today label, the now line, the in-progress dot, the high priority glyph and the one bright moment.

Source: `docs/design/options-2026-11-15/README.md` section 3A (every light and dark role) and section 8 (the paper rail). Derived here (not in the README):

- Dark canvas `#0B100D` (README `#0F1511`) and dark divider `#2E3A32` (README `#2A352E`): the README's canvas to surface step was 1.11:1 and the divider 1.31:1 on the surface, below the dark separation targets every palette meets (1.15:1 and 1.4:1, section 2). Every README text ratio on the canvas rises slightly.
- `onDanger` `#FFFFFF` light, `#1F0C0F` dark; `onAccent` (icon on the accent fill) `#FFFFFF` light, `#0A2016` dark (the dark on-primary).
- Tooltip `#17211C` light (the text primary), `#2A372F` dark (a step above the raised surface, so it reads as a layer), white text; scrim ink at 40 percent light, near-black at 60 percent dark.
- Paper rail: disabled `#8C8A7C` (exempt), hover pill `#D8E1D0` (the README's midpoint), focus ring `#1B6B8A` (the light focus ring, 4.71:1 on the rail), wordmark `#1F3A2D` (the idle text). Dark rail: disabled `#6B8274`, hover `#1C382C` (midpoint of rail and pill), focus ring `#7CC4E8`, wordmark `#EDF0E6`.

| Group | Token | Light | Dark |
|---|---|---|---|
| Surfaces | `color.background` | `#F5F2EA` | `#0B100D` |
| Surfaces | `color.surface` | `#FCFAF5` | `#17201B` |
| Surfaces | `color.surfaceSubtle` | `#ECE7DB` | `#212C26` |
| Surfaces | `color.surfaceRaised` | `#FFFFFF` | `#1E2923` |
| Surfaces | `color.selected` | `#E2EADF` | `#1B3126` |
| Primary and accent | `color.primary` | `#1B5E45` | `#86D4A7` |
| Primary and accent | `color.primary.hover` | `#144A36` | `#A3E2BC` |
| Primary and accent | `color.primary.pressed` | `#0E3828` | `#6BC693` |
| Primary and accent | `color.onPrimary` | `#FFFFFF` | `#0A2016` |
| Primary and accent | `accent.text` | `#1B5E45` | `#86D4A7` |
| Primary and accent | `accent.fill` | `#2A7A5A` | `#4DB07F` |
| Primary and accent | `accent.subtle` | `#DFEBE2` | `#1A3328` |
| Primary and accent | `onAccent (icon)` | `#FFFFFF` | `#0A2016` |
| Signal | `signal.text` | `#B14510` | `#FF8F5E` |
| Signal | `signal.fill` | `#E55D1F` | `#FF7B45` |
| Signal | `signal.soft` | `#FBE6D6` | `#38200F` |
| Signal | `onSignal` | `#1A0E07` | `#1F0C04` |
| Semantic | `success.text` | `#1C7647` | `#6CCB98` |
| Semantic | `success.fill` | `#2E9163` | `#6CCB98` |
| Semantic | `success.soft` | `#E1F0E4` | `#15301F` |
| Semantic | `warning.text` | `#85580A` | `#E8B64C` |
| Semantic | `warning.fill` | `#B87D0A` | `#E8B64C` |
| Semantic | `warning.soft` | `#F7EBCF` | `#33290F` |
| Semantic | `danger.text` | `#B3213A` | `#F2808B` |
| Semantic | `danger.fill` | `#C93047` | `#F2808B` |
| Semantic | `danger.soft` | `#F8E1E3` | `#3A1E22` |
| Semantic | `info.text` | `#285E94` | `#7DB5EC` |
| Semantic | `info.fill` | `#3C78B5` | `#7DB5EC` |
| Semantic | `info.soft` | `#E1EBF5` | `#16283B` |
| Semantic | `color.onDanger` | `#FFFFFF` | `#1F0C0F` |
| Text | `text.primary` | `#17211C` | `#EDF0E6` |
| Text | `text.secondary` | `#414B44` | `#BAC3B5` |
| Text | `text.muted` | `#5B655D` | `#98A394` |
| Text | `text.disabled` | `#9AA195` | `#66705F` |
| Borders | `border.divider` | `#E2DCCD` | `#2E3A32` |
| Borders | `border.interactive` | `#85806F` | `#6B796F` |
| Borders | `border.strong` | `#625D4E` | `#95A498` |
| Borders | `border.focus (focus ring)` | `#1B6B8A` | `#7CC4E8` |
| Tooltip and scrim | `tooltip` | `#17211C` | `#2A372F` |
| Tooltip and scrim | `onTooltip` | `#FFFFFF` | `#FFFFFF` |
| Tooltip and scrim | `scrim (ARGB)` | `#6617211C` | `#99060A08` |
| Chart | `chart.lead` | `#2A7A5A` | `#4DB07F` |
| Chart | `chart.step1` | `#4A524B` | `#B6C0B1` |
| Chart | `chart.step2` | `#666D63` | `#98A394` |
| Chart | `chart.step3` | `#7F867A` | `#7D8A7A` |
| Chart | `chart.step4` | `#8A9185` | `#6B7868` |
| Status (16.1) | `status.completed` | `#2E9163` | `#6CCB98` |
| Status (16.1) | `status.inProgress` | `#E55D1F` | `#FF7B45` |
| Status (16.1) | `status.pending` | `#B87D0A` | `#E8B64C` |
| Status (16.1) | `status.notStarted` | `#85806F` | `#98A394` |
| Status (16.1) | `status.onHold` | `#7A5AA8` | `#B096DA` |
| Status (16.1) | `status.cancelled` | `#C93047` | `#F2808B` |
| Priority (16.2) | `priority.veryHigh` | `#B3213A` | `#F2808B` |
| Priority (16.2) | `priority.high` | `#B14510` | `#FF8F5E` |
| Priority (16.2) | `priority.medium` | `#7B5C0E` | `#D8B04A` |
| Priority (16.2) | `priority.low` | `#3F6B58` | `#7CBFA0` |
| Priority (16.2) | `priority.veryLow` | `#5F685F` | `#98A394` |
| Sidebar (19) | `sidebar.background` | `#EAE4D6` | `#14271E` |
| Sidebar (19) | `sidebar.text` | `#1F3A2D` | `#D8E4D8` |
| Sidebar (19) | `sidebar.textMuted` | `#475A50` | `#9DB3A4` |
| Sidebar (19) | `sidebar.textActive` | `#144A36` | `#F0F6EE` |
| Sidebar (19) | `sidebar.textDisabled` | `#8C8A7C` | `#6B8274` |
| Sidebar (19) | `sidebar.pillActive` | `#C6DAC6` | `#24493A` |
| Sidebar (19) | `sidebar.pillHover` | `#D8E1D0` | `#1C382C` |
| Sidebar (19) | `sidebar.divider` | `#D9D2C0` | `#20382C` |
| Sidebar (19) | `sidebar.focusRing` | `#1B6B8A` | `#7CC4E8` |
| Sidebar (19) | `sidebar.wordmark` | `#1F3A2D` | `#EDF0E6` |

<!-- palette:tidewater -->
### 21.2 Tidewater (current) (group Previous looks)

Teal on mint-tinted white, a light mint sidebar, its own dark set: the look built on 2026-11-14, kept unchanged as a selectable theme (decision D-3). Fonts: Tinos (headings) + Inter (body and numerals). Signal: no separate hue, the signal tokens repeat the accent, exactly as the due-today label and the now line drew before P10. New in P10 only: `onSignal` `#06201C` (unused by Tidewater's own screens).

| Group | Token | Light | Dark |
|---|---|---|---|
| Surfaces | `color.background` | `#F5F9F7` | `#08100E` |
| Surfaces | `color.surface` | `#FFFFFF` | `#15251F` |
| Surfaces | `color.surfaceSubtle` | `#E9F1ED` | `#22392F` |
| Surfaces | `color.surfaceRaised` | `#FFFFFF` | `#1C3029` |
| Surfaces | `color.selected` | `#E2F3EE` | `#183832` |
| Primary and accent | `color.primary` | `#0B7A71` | `#3CC9B5` |
| Primary and accent | `color.primary.hover` | `#096159` | `#62D8C7` |
| Primary and accent | `color.primary.pressed` | `#074A44` | `#2BAE9C` |
| Primary and accent | `color.onPrimary` | `#FFFFFF` | `#06201C` |
| Primary and accent | `accent.text` | `#0B7A71` | `#3CC9B5` |
| Primary and accent | `accent.fill` | `#0E9488` | `#3CC9B5` |
| Primary and accent | `accent.subtle` | `#E2F4F0` | `#163B35` |
| Primary and accent | `onAccent (icon)` | `#FFFFFF` | `#06201C` |
| Signal | `signal.text` | `#0B7A71` | `#3CC9B5` |
| Signal | `signal.fill` | `#0E9488` | `#3CC9B5` |
| Signal | `signal.soft` | `#E2F4F0` | `#163B35` |
| Signal | `onSignal` | `#06201C` | `#06201C` |
| Semantic | `success.text` | `#2B7A33` | `#6FCB7A` |
| Semantic | `success.fill` | `#3E9B47` | `#6FCB7A` |
| Semantic | `success.soft` | `#E6F3E4` | `#15301C` |
| Semantic | `warning.text` | `#8A5A00` | `#E8B04A` |
| Semantic | `warning.fill` | `#C58100` | `#E8B04A` |
| Semantic | `warning.soft` | `#FBF0D6` | `#33290F` |
| Semantic | `danger.text` | `#C42B2B` | `#F27A72` |
| Semantic | `danger.fill` | `#D23A3A` | `#F27A72` |
| Semantic | `danger.soft` | `#FCE9E6` | `#3A1E1D` |
| Semantic | `info.text` | `#1A62B0` | `#6DB4EE` |
| Semantic | `info.fill` | `#2B7BD0` | `#6DB4EE` |
| Semantic | `info.soft` | `#E4EFFA` | `#14283B` |
| Semantic | `color.onDanger` | `#FFFFFF` | `#0A1311` |
| Text | `text.primary` | `#0F231E` | `#E5F1ED` |
| Text | `text.secondary` | `#3B544D` | `#B3C7C0` |
| Text | `text.muted` | `#4F685F` | `#93ABA3` |
| Text | `text.disabled` | `#8CA39A` | `#62796F` |
| Borders | `border.divider` | `#D9E6E0` | `#2E453B` |
| Borders | `border.interactive` | `#6F8A81` | `#65807A` |
| Borders | `border.strong` | `#51695F` | `#8FA89F` |
| Borders | `border.focus (focus ring)` | `#0E8A80` | `#5FD8C8` |
| Tooltip and scrim | `tooltip` | `#0F231E` | `#0F231E` |
| Tooltip and scrim | `onTooltip` | `#FFFFFF` | `#FFFFFF` |
| Tooltip and scrim | `scrim (ARGB)` | `#660F231E` | `#99030907` |
| Chart | `chart.lead` | `#0E9488` | `#3CC9B5` |
| Chart | `chart.step1` | `#4C6A61` | `#A5BDB5` |
| Chart | `chart.step2` | `#6A877D` | `#8CA79E` |
| Chart | `chart.step3` | `#6D897F` | `#71897F` |
| Chart | `chart.step4` | `#7A968C` | `#68827A` |
| Status (16.1) | `status.completed` | `#3E9B47` | `#6FCB7A` |
| Status (16.1) | `status.inProgress` | `#2B7BD0` | `#6DB4EE` |
| Status (16.1) | `status.pending` | `#C58100` | `#E8B04A` |
| Status (16.1) | `status.notStarted` | `#6F8A81` | `#93ABA3` |
| Status (16.1) | `status.onHold` | `#7A5AA8` | `#B096DA` |
| Status (16.1) | `status.cancelled` | `#D23A3A` | `#F27A72` |
| Priority (16.2) | `priority.veryHigh` | `#B3261E` | `#F27A72` |
| Priority (16.2) | `priority.high` | `#A4500C` | `#E69452` |
| Priority (16.2) | `priority.medium` | `#6E5A00` | `#D0BC4E` |
| Priority (16.2) | `priority.low` | `#1F6283` | `#6FB0D2` |
| Priority (16.2) | `priority.veryLow` | `#51695F` | `#93ABA3` |
| Sidebar (19) | `sidebar.background` | `#EBF3EF` | `#060C0B` |
| Sidebar (19) | `sidebar.text` | `#1C3A33` | `#C7D9D3` |
| Sidebar (19) | `sidebar.textMuted` | `#4B665E` | `#93ABA3` |
| Sidebar (19) | `sidebar.textActive` | `#085F57` | `#6BE0D0` |
| Sidebar (19) | `sidebar.textDisabled` | `#7A9188` | `#62796F` |
| Sidebar (19) | `sidebar.pillActive` | `#D0E8E1` | `#14302B` |
| Sidebar (19) | `sidebar.pillHover` | `#DDEEE8` | `#0D1E1B` |
| Sidebar (19) | `sidebar.divider` | `#D3E1DB` | `#1E302B` |
| Sidebar (19) | `sidebar.focusRing` | `#0E8A80` | `#5FD8C8` |
| Sidebar (19) | `sidebar.wordmark` | `#0F231E` | `#E5F1ED` |

<!-- palette:classic -->
### 21.3 Classic (group Previous looks)

The original navy and copper: ivory canvas, a navy sidebar in both themes, copper accent (decision D-2). Fonts: Tinos + Inter. Signal: the copper accent.

Source: `colors.dart` and this file before the Tidewater commit `ba21ab0` (`git show ba21ab0^:packages/tf_ui/lib/src/tokens/colors.dart`). The original set had no raised surface, hover and pressed steps, selected row, chart steps, signal or dark status values, its dark soft colours were translucent, and several pairs fail checks added since. Derived here:

- Light: `text.muted` and very low priority `#5E6C7F` (was `#617083`, 4.33:1 on the subtle surface); accent and signal text `#965E29` (was `#A0642C`, 4.13:1 on the subtle surface); accent subtle `#F7ECE2` (was `#E0B08A`, which carried copper text at about 2.4:1); semantic text `#117D39`, `#986207`, `#D12222`, `#2361EB` (each failed on its own soft background); selected row `#F3EEE6`; primary hover `#1B3A63` (the old active pill) and pressed `#0A1B33`; `onSignal` `#0B1B32`; chart steps `#4A5B72`, `#5E6C7F`, `#717D8C`, `#838E9A`.
- Dark: canvas `#060A12` (was `#0B1220`: the 1.09:1 canvas to surface step was the audit finding the Tidewater revision fixed); raised `#192538`; divider `#2D3649`; selected `#1E2A40`; primary hover `#FFFFFF`, pressed `#C9D3E6`; danger `#F16060` and info `#5392F7` (lighter steps of the original `#EF4444` and `#3B82F6`, which failed on their soft backgrounds); soft backgrounds flattened to opaque (the original 16 percent tints over the surface: `#302D35`, `#143636`, `#37352C`, `#352232`, `#182C4E`); real dark status values (`#22C55E`, `#5392F7`, `#FBBF24`, `#9DA4B1`, `#B096DA`, `#F16060`; the original reused the light ones); very low priority `#9DA4B1` (the original `#617083` was below 4.5:1); chart steps `#B2B8C5`, `#9DA4B1`, `#858D9C`, `#727988`.

| Group | Token | Light | Dark |
|---|---|---|---|
| Surfaces | `color.background` | `#FAF8F3` | `#060A12` |
| Surfaces | `color.surface` | `#FFFFFF` | `#111B2E` |
| Surfaces | `color.surfaceSubtle` | `#F1EDE6` | `#1B263B` |
| Surfaces | `color.surfaceRaised` | `#FFFFFF` | `#192538` |
| Surfaces | `color.selected` | `#F3EEE6` | `#1E2A40` |
| Primary and accent | `color.primary` | `#0F2747` | `#E8EDF7` |
| Primary and accent | `color.primary.hover` | `#1B3A63` | `#FFFFFF` |
| Primary and accent | `color.primary.pressed` | `#0A1B33` | `#C9D3E6` |
| Primary and accent | `color.onPrimary` | `#FFFFFF` | `#0B1220` |
| Primary and accent | `accent.text` | `#965E29` | `#D28B57` |
| Primary and accent | `accent.fill` | `#B87333` | `#D28B57` |
| Primary and accent | `accent.subtle` | `#F7ECE2` | `#302D35` |
| Primary and accent | `onAccent (icon)` | `#FFFFFF` | `#0B1220` |
| Signal | `signal.text` | `#965E29` | `#D28B57` |
| Signal | `signal.fill` | `#B87333` | `#D28B57` |
| Signal | `signal.soft` | `#F7ECE2` | `#302D35` |
| Signal | `onSignal` | `#0B1B32` | `#0B1220` |
| Semantic | `success.text` | `#117D39` | `#22C55E` |
| Semantic | `success.fill` | `#16A34A` | `#22C55E` |
| Semantic | `success.soft` | `#E7F3EA` | `#143636` |
| Semantic | `warning.text` | `#986207` | `#FBBF24` |
| Semantic | `warning.fill` | `#C68009` | `#FBBF24` |
| Semantic | `warning.soft` | `#FAF0DE` | `#37352C` |
| Semantic | `danger.text` | `#D12222` | `#F16060` |
| Semantic | `danger.fill` | `#DC2626` | `#F16060` |
| Semantic | `danger.soft` | `#FBE9E7` | `#352232` |
| Semantic | `info.text` | `#2361EB` | `#5392F7` |
| Semantic | `info.fill` | `#2563EB` | `#5392F7` |
| Semantic | `info.soft` | `#E8EDFB` | `#182C4E` |
| Semantic | `color.onDanger` | `#FFFFFF` | `#0B1220` |
| Text | `text.primary` | `#0F2747` | `#E8EDF7` |
| Text | `text.secondary` | `#4A5B72` | `#B2B8C5` |
| Text | `text.muted` | `#5E6C7F` | `#9DA4B1` |
| Text | `text.disabled` | `#84909D` | `#727988` |
| Borders | `border.divider` | `#E6E1D8` | `#2D3649` |
| Borders | `border.interactive` | `#84909D` | `#727988` |
| Borders | `border.strong` | `#617083` | `#9DA4B1` |
| Borders | `border.focus (focus ring)` | `#3B82F6` | `#60A5FA` |
| Tooltip and scrim | `tooltip` | `#0F2747` | `#0F2747` |
| Tooltip and scrim | `onTooltip` | `#FFFFFF` | `#FFFFFF` |
| Tooltip and scrim | `scrim (ARGB)` | `#660F2747` | `#99050A14` |
| Chart | `chart.lead` | `#B87333` | `#D28B57` |
| Chart | `chart.step1` | `#4A5B72` | `#B2B8C5` |
| Chart | `chart.step2` | `#5E6C7F` | `#9DA4B1` |
| Chart | `chart.step3` | `#717D8C` | `#858D9C` |
| Chart | `chart.step4` | `#838E9A` | `#727988` |
| Status (16.1) | `status.completed` | `#16A34A` | `#22C55E` |
| Status (16.1) | `status.inProgress` | `#2563EB` | `#5392F7` |
| Status (16.1) | `status.pending` | `#C68009` | `#FBBF24` |
| Status (16.1) | `status.notStarted` | `#84909D` | `#9DA4B1` |
| Status (16.1) | `status.onHold` | `#7A5AA8` | `#B096DA` |
| Status (16.1) | `status.cancelled` | `#DC2626` | `#F16060` |
| Priority (16.2) | `priority.veryHigh` | `#B3261E` | `#F0746C` |
| Priority (16.2) | `priority.high` | `#A85410` | `#E39052` |
| Priority (16.2) | `priority.medium` | `#6B5E16` | `#CDB84C` |
| Priority (16.2) | `priority.low` | `#2F5E7A` | `#6AA6C8` |
| Priority (16.2) | `priority.veryLow` | `#5E6C7F` | `#9DA4B1` |
| Sidebar (19) | `sidebar.background` | `#0F2747` | `#0F2747` |
| Sidebar (19) | `sidebar.text` | `#E8EDF7` | `#E8EDF7` |
| Sidebar (19) | `sidebar.textMuted` | `#B2B8C5` | `#B2B8C5` |
| Sidebar (19) | `sidebar.textActive` | `#E0B08A` | `#E0B08A` |
| Sidebar (19) | `sidebar.textDisabled` | `#8798B0` | `#8798B0` |
| Sidebar (19) | `sidebar.pillActive` | `#1B3A63` | `#1B3A63` |
| Sidebar (19) | `sidebar.pillHover` | `#16314F` | `#16314F` |
| Sidebar (19) | `sidebar.divider` | `#2B4468` | `#2B4468` |
| Sidebar (19) | `sidebar.focusRing` | `#60A5FA` | `#60A5FA` |
| Sidebar (19) | `sidebar.wordmark` | `#FFFFFF` | `#FFFFFF` |

<!-- /palettes -->
