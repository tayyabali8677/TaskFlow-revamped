# Etch theme tokens (from the owner's Etch app)

Source: `tayyabali8677/cut-tracker` (the Etch Android app), `src/app.css`, commit `1dfa55a` (v9.3.0). The owner liked this look and asked for it as a TaskFlow theme (2026-11-15).
Etch's own stylesheet credits an unslop pass by Damir Sokolovsky (@heydamir), CC BY 4.0; keep that credit with any copy of this design.

## Character
"Honest, gritty, warm." Warm graphite neutrals, **one ember accent**, scoreboard numerals. Primary buttons are INK (near-black on light, off-white on dark), not the accent. The accent is for progress, marks, the signature and the single hot call to action. No hue gradients, no glows, spacing on a 4 px grid, one easing curve `cubic-bezier(.22,1,.36,1)`. Radii: cards 16, buttons 12, inputs 10. Signature: a six-segment ring (6 habits = 6 plates = six-pack). Hairline border = ink at 10% (light) or 8% (dark).

## Colours

| Role | Light | Dark |
|---|---|---|
| Background | `#F6F5F2` | `#141312` |
| Surface (cards) | `#FFFFFF` | `#1B1A18` |
| Surface 2 (inputs, soft buttons) | `#EFEDE9` | `#262422` |
| Ink (text, primary button fill) | `#1C1B19` | `#EEEBE5` |
| Muted text | `#57544E` | `#A8A399` |
| Faint text | `#6F6B64` | `#8F8A81` |
| Line | ink at 10% | ink at 8% |
| Accent (ember) | `#C2410C` | `#FF7A3D` |
| On accent | `#FFFFFF` | `#1C1B19` |
| Accent soft (tint) | accent at 10% | accent at 14% |
| Good | `#15803D` | `#4CC38A` |
| Bad | `#C62828` | `#F0585C` |
| Button fill / label | `#1C1B19` / `#FFFFFF` | `#EEEBE5` / `#1C1B19` |

## Contrast (WCAG, computed 2026-11-15; all pass 4.5:1)

| Pair | Light | Dark |
|---|---|---|
| Ink on background | 15.79 | 15.60 |
| Ink on surface | 17.21 | 14.62 |
| Muted on background | 6.92 | 7.39 |
| Muted on surface 2 | 6.45 | 6.16 |
| Faint on background | 4.86 | 5.41 |
| Faint on surface | 5.30 | 5.07 |
| Accent on background | 4.75 | 7.16 |
| Accent on surface | 5.18 | 6.71 |
| On accent on accent | 5.18 | 6.64 |
| Good on surface | 5.02 | 7.85 |
| Bad on surface | 5.62 | 5.18 |
| Button label on button | 17.21 | 14.47 |

## Fonts
- UI: **Sora** (Etch default). Etch also offers Inter, Poppins, Nunito, Space Grotesk, Lora, Playfair Display and the phone font as user choices.
- Numerals: **Big Shoulders Display**, weight 800, tabular figures, for scoreboard numbers (Etch uses it for the big figures on Today, set inputs, steppers and totals).
- Both are open fonts (SIL OFL). Flutter needs TTF or OTF files (Etch ships woff2): fetch the TTFs from the Google Fonts repo. Add the symbol fallback (`TfSymbols`, P11-T02) because these fonts lack the Pakistani rupee sign.

## How it maps to TaskFlow
- Theme name: **Etch**. Light and dark follow the table above.
- Primary button = ink; accent (ember) = progress bars, active marks, the signal colour (today, now, deadline, high priority) and one hot CTA per screen. Ember text on light must stay at or above `#C2410C` (4.75:1 on the canvas).
- This theme already is the black-and-white minimal option a friend asked for, so the planned **Mono** theme is merged into Etch (decision D-8).
- Sidebar (not in Etch, which is phone-only): light rail = Surface 2 `#EFEDE9` with ink text and a white active pill; dark rail = `#0F0E0D` (darker than the `#141312` canvas) with off-white text and an ink-tinted active pill. Verify contrast when built.
- Numerals role: dashboard counts, money totals, the focus timer and habit counts use Big Shoulders. The font model therefore needs three roles: heading, body, numerals (P10-T01).
- Signature for TaskFlow: a segmented ring for Today progress (one segment per task or habit), the counterpart of Etch's six-segment mark.
- Reference screenshots: `etch-today-light.jpg`, `etch-today-dark.jpg`, `etch-stats-*.jpg`, `etch-gym-*.jpg` in this folder.
