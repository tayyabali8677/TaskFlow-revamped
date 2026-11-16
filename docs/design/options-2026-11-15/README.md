# TaskFlow colour and font options, 2026-11-15

Report and previews only. No app code, token, font, ARB or pubspec file was changed by this work. The previews were rendered by the real app (real router, shell, Today, Tasks, Finance and Appearance screens, seeded in-memory data) with the colours patched in a scratch copy of `colors.dart` and the fonts loaded in the test harness with `FontLoader`. The scratch harness is not committed.

Files in this folder:

- `comparison-sheet.png`: all four options side by side (Today light, Today dark, Tasks on Android light and dark).
- `<option>/contact-sheet.png`: Today, Finance, Tasks and Settings, Appearance, light left and dark right. `<option>/swatches-light.png`, `swatches-dark.png`: every colour with its hex. `<option>/type-specimen.png`: real UI strings at normal size and at 2x text, light and dark. `<option>/today-bright-moment-mock.png`: a mock (drawn over the real screenshot, not built in the app) of the one bright moment on Today.
- `assets/TfSymbols-subset.ttf`: a 6 KB subset of Inter (SIL OFL) holding only the currency and arrow glyphs the new fonts lack. See the finding in section 4.

## 1. Critique of the current look (Tidewater with Tinos and Inter)

I looked at the Tidewater screenshots in `docs/screenshots/design-after/palette-A/` and re-rendered Tidewater with the same harness. I agree with the owner's brief and add to it.

1. **Mint on mint is calm but washed out.** Canvas `#F5F9F7`, surface `#FFFFFF`, sidebar `#EBF3EF`, selected pill `#D0E8E1`: five near-identical pale greens. The accent is correct but so rare that a screen reads as pale grey-green. There is no memorable moment on Today.
2. **Tinos is Times New Roman in metrics and looks like one.** The big "Today" and the sidebar wordmark read as a system default. Inter for the UI is the font nobody chose.
3. **Today's right column is empty.** Three plain links and a Focus today card showing 0. The left column carries everything.
4. **Dark mode is good, but the sidebar `#060C0B` is only 1.02:1 from the canvas `#08100E`,** so the rail dissolves into the page.
5. **Priority and status glyphs are 12 px chevrons and a dash,** in four muted tones. Very high and high look almost the same at a glance.
6. **Extra: chart neutral steps 3 and 4 are `#6D897F` and `#7A968C` (and step 2 is `#6A877D`),** which cannot be told apart. The lead plus neutrals idea is right; the steps need real lightness spacing. All three new options fix this.
7. **Extra: the due label for today and the accent are the same colour,** so "today" has no identity of its own. Every new option gives today, now and priority one dedicated colour.
8. **Extra: the type scale is fine but headings are 400 weight Tinos at 32 px with no optical sizing,** so the serif never gets a display cut. Newsreader and Fraunces both ship an optical size axis.

## 2. Findings that affect any font change (read before choosing)

1. **The default currency symbol is missing from most candidates.** `Currency.pkr` uses U+20A8 (the Rs sign), and TaskFlow "ships PKR first". Newsreader, Fraunces, Figtree, Instrument Sans, Instrument Serif, Manrope, Source Serif, Public Sans and JetBrains Mono do not have it, and the rupee U+20B9 is also missing from Instrument Sans, Instrument Serif and JetBrains Mono. Without a fix the Finance screen shows empty boxes (I saw it in the first render: `Net worth` printed as a box then `772.2K`). Fix: a tiny fallback family `TfSymbols`, a subset of Inter with U+20A8, U+20B9, U+20A6, U+20A9, U+2192 and U+2713, 6 KB, placed first in `fontFamilyFallback` (the previews use exactly this, `assets/TfSymbols-subset.ttf`). IBM Plex Sans, Plus Jakarta Sans and Inter itself cover everything, which is why they stay on the shortlist.
2. **The PDF export does not embed Inter or Tinos.** `packages/tf_data/lib/src/export/pdf_writer.dart` draws Latin with the built-in Helvetica and only embeds Noto Naskh Arabic (see `apps/taskflow/lib/src/di/export_providers.dart`). So a font change has no effect on the PDF export and costs nothing there. Embedding the new UI font in print PDFs would be an optional later change.
3. **Variable fonts need their axes set by hand in Flutter,** as the app already does for Inter's weight. Newsreader and Fraunces should get `FontVariation('opsz', size)` (clamped to the font's range) in the heading style. Fraunces also takes `SOFT` (I used 60) and `WONK` 0. This is two lines in `theme.dart`.
4. **Tabular figures:** Figtree, Instrument Sans, Manrope, Onest, Plus Jakarta Sans, Public Sans and Newsreader have `tnum`; JetBrains Mono is tabular by design; IBM Plex Sans figures are tabular by default. **DM Sans has no `tnum`, so it is out for money.** Fraunces has no `tnum` but only sets headings (a figure drawn in a heading should use the UI font).
5. **Arabic and Urdu stay Noto Naskh Arabic and Chinese stays on the system fallback.** The specimen sheets show an Arabic line in Naskh next to each pairing and nothing else about those scripts changes.

## 3. Font candidates

Every file was downloaded from the google/fonts repository on GitHub, checked with `file`, and read with fontTools (license text, axes, tnum). Sizes are the full variable file as shipped; a Latin subset (Basic Latin, Latin-1, general punctuation, euro, minus, with all layout features) is in brackets.

| Family | Role | Size | License | Verdict |
|---|---|---|---|---|
| Newsreader | heading serif | 441 KB (228 KB) | OFL | **Used in Grove.** Calm, literary, optical size axis, tnum. No Rs sign, no arrow. |
| Fraunces | heading serif | 351 KB (183 KB) | OFL | **Used in Kiln.** Soft old style with real character. Use SOFT 60, WONK 0. No tnum, no Rs sign. |
| Instrument Serif | heading serif | 68 KB (49 KB) | OFL | **Used in Highlighter.** Condensed display serif, one weight, runs small (add about 10 percent to sizes). Headlines only. |
| Source Serif 4 | heading serif | 1,181 KB | OFL | Rejected: alone is 79 percent of the whole 1.5 MB budget. |
| Literata | heading serif | 932 KB | OFL | Rejected: size, and it reads as a book face. |
| Figtree | UI sans | 61 KB (39 KB) | OFL | **Used in Grove.** Friendly geometric, very small, tnum. Needs `TfSymbols` for Rs. |
| Instrument Sans | UI sans | 189 KB (153 KB) | OFL | **Used in Kiln.** Slightly narrow humanist, distinct at small sizes, tnum. Needs `TfSymbols`. |
| Manrope | UI sans | 160 KB (59 KB) | OFL | **Used in Highlighter.** Technical, semi-rounded, tnum. Needs `TfSymbols`. |
| JetBrains Mono | mono for meta and figures | 182 KB (91 KB) | OFL | **Used in Highlighter** for captions and the numeric style only. Needs `TfSymbols`. |
| DM Sans | UI sans | 234 KB | OFL | Rejected: no `tnum`. |
| Plus Jakarta Sans | UI sans | 172 KB | OFL | Rejected on taste: round startup look. Full glyph coverage, a safe fallback. |
| IBM Plex Sans | UI sans | 524 KB | OFL | Rejected on size and character (a corporate face). Full glyph coverage. |
| Public Sans | UI sans | 100 KB | OFL | Rejected: neutral to the point of being the default again. |
| Onest | UI sans | 188 KB | OFL | Rejected: quirky letterforms, no rupee. |
| IBM Plex Mono | mono | 133 KB per weight | OFL | Alternative to JetBrains Mono with full coverage; needs two files. |

Size cost, as a net change. Today the app bundles Inter (860 KB) and Tinos (512 KB regular and 584 KB bold), 1,956 KB. Grove replaces them with 502 KB (267 KB subset), Kiln with 540 KB (336 KB), Highlighter with 410 KB (198 KB), plus 6 KB for `TfSymbols`. **Every option makes the app smaller, by 1.4 to 1.7 MB, so the added weight is negative and well under the 1.5 MB ceiling.** The Noto Naskh files (520 KB) are unchanged.

Weights used: 400 for headings and body, 500 for labels and buttons, no 600. Sentence case throughout, as built.

## 3A. Grove (best pick)

**Energy word: grounded.** Deep evergreen on warm paper with one tangerine signal. A task manager is a daily tool people live in, so it should feel like a good notebook on a wooden desk rather than a dashboard: paper neutrals, a serif that reads like print, a dark green sidebar as the one solid mass, and a single hot colour that says only "this is today, this is now, this matters".

**Fonts:** Newsreader 400 for headings (optical size axis, `opsz` = font size) and Figtree 400 and 500 for everything else. Both have tabular figures. `TfSymbols` as the first fallback for the Rs sign.

**Sidebar:** Light: deep evergreen `#163A2D` with paper text `#EAF0E4`, active item `#255140` pill with white text. This is a rich green, not the navy slab of the old look, and it is the one big block of colour, so the page can stay paper. Dark: a visible forest green `#14271E` that is lighter than the canvas `#0F1511` (1.2:1 plus a divider), which fixes the sidebar that dissolved into the canvas.

**Signal colour and where it is allowed:** Tangerine (light text `#B14510`, fill `#E55D1F`, dark text `#FF8F5E`, fill `#FF7B45`). Allowed on: the Today due label, the now line, the in-progress status dot, the high priority glyph, and the one bright moment (a small solid block on Today). Not allowed on: buttons, links, tabs, selection, charts, anything decorative. Danger is a crimson `#B3213A`, clearly separate from tangerine, and overdue always carries its words and icon.

**Specific rules:** Success green and primary green share a family on purpose (done is the brand colour). Warning ochre `#85580A` sits next to the signal; the two never appear on the same element and both carry text.

Pictures: `grove/contact-sheet.png` (six screens, light left and dark right), `grove/swatches-light.png`, `grove/swatches-dark.png`, `grove/type-specimen.png`, `grove/today-bright-moment-mock.png`.

### Colours (light and dark designed separately)

| Role | Light | Dark |
|---|---|---|
| Surfaces: canvas | `#F5F2EA` | `#0F1511` |
| Surfaces: surface | `#FCFAF5` | `#17201B` |
| Surfaces: raised | `#FFFFFF` | `#1E2923` |
| Surfaces: muted surface | `#ECE7DB` | `#212C26` |
| Surfaces: selected row | `#E2EADF` | `#1B3126` |
| Borders: divider (decor.) | `#E2DCCD` | `#2A352E` |
| Borders: control border | `#85806F` | `#6B796F` |
| Borders: strong border | `#625D4E` | `#95A498` |
| Borders: focus ring | `#1B6B8A` | `#7CC4E8` |
| Text: text primary | `#17211C` | `#EDF0E6` |
| Text: text secondary | `#414B44` | `#BAC3B5` |
| Text: text muted | `#5B655D` | `#98A394` |
| Text: text disabled | `#9AA195` | `#66705F` |
| Primary and accent: primary | `#1B5E45` | `#86D4A7` |
| Primary and accent: primary hover | `#144A36` | `#A3E2BC` |
| Primary and accent: primary pressed | `#0E3828` | `#6BC693` |
| Primary and accent: on primary | `#FFFFFF` | `#0A2016` |
| Primary and accent: accent text | `#1B5E45` | `#86D4A7` |
| Primary and accent: accent fill | `#2A7A5A` | `#4DB07F` |
| Primary and accent: accent subtle | `#DFEBE2` | `#1A3328` |
| Signal: signal text | `#B14510` | `#FF8F5E` |
| Signal: signal fill | `#E55D1F` | `#FF7B45` |
| Signal: signal soft | `#FBE6D6` | `#38200F` |
| Signal: on signal | `#1A0E07` | `#1F0C04` |
| Sidebar: sidebar bg | `#163A2D` | `#14271E` |
| Sidebar: sidebar text | `#EAF0E4` | `#D8E4D8` |
| Sidebar: sidebar muted | `#B3C6B8` | `#9DB3A4` |
| Sidebar: active text | `#FFFFFF` | `#F0F6EE` |
| Sidebar: active pill | `#255140` | `#24493A` |
| Sidebar: sidebar divider | `#294C3D` | `#20382C` |
| Semantic: success | `#1C7647` | `#6CCB98` |
| Semantic: success fill | `#2E9163` | `#6CCB98` |
| Semantic: success soft | `#E1F0E4` | `#15301F` |
| Semantic: warning | `#85580A` | `#E8B64C` |
| Semantic: warning fill | `#B87D0A` | `#E8B64C` |
| Semantic: warning soft | `#F7EBCF` | `#33290F` |
| Semantic: danger | `#B3213A` | `#F2808B` |
| Semantic: danger fill | `#C93047` | `#F2808B` |
| Semantic: danger soft | `#F8E1E3` | `#3A1E22` |
| Semantic: info | `#285E94` | `#7DB5EC` |
| Semantic: info fill | `#3C78B5` | `#7DB5EC` |
| Semantic: info soft | `#E1EBF5` | `#16283B` |
| Priority: very high | `#B3213A` | `#F2808B` |
| Priority: high | `#B14510` | `#FF8F5E` |
| Priority: medium | `#7B5C0E` | `#D8B04A` |
| Priority: low | `#3F6B58` | `#7CBFA0` |
| Priority: very low | `#5F685F` | `#98A394` |
| Status: completed | `#2E9163` | `#6CCB98` |
| Status: in progress | `#E55D1F` | `#FF7B45` |
| Status: pending | `#B87D0A` | `#E8B64C` |
| Status: not started | `#85806F` | `#98A394` |
| Status: on hold | `#7A5AA8` | `#B096DA` |
| Status: cancelled | `#C93047` | `#F2808B` |
| Chart: lead | `#2A7A5A` | `#4DB07F` |
| Chart: step 1 | `#4A524B` | `#B6C0B1` |
| Chart: step 2 | `#666D63` | `#98A394` |
| Chart: step 3 | `#7F867A` | `#7D8A7A` |
| Chart: step 4 | `#8A9185` | `#6B7868` |

Focus ring: see the table (3:1 or more against canvas and surface in both themes). Charts use one lead colour and four neutral steps of different lightness, so colour is never the only carrier of meaning.

### WCAG ratios, every pair (text 4.5:1, icons, graphics and large text 3:1). Failures: 0

| Pair | Need | Light | Dark |
|---|---|---|---|
| text on canvas | 4.5:1 | 14.77 | 16.03 |
| text 2 on canvas | 4.5:1 | 8.11 | 10.18 |
| muted on canvas | 4.5:1 | 5.42 | 7.05 |
| text on surface | 4.5:1 | 15.84 | 14.46 |
| text 2 on surface | 4.5:1 | 8.70 | 9.18 |
| muted on surface | 4.5:1 | 5.81 | 6.36 |
| text on subtle | 4.5:1 | 13.39 | 12.53 |
| text 2 on subtle | 4.5:1 | 7.35 | 7.96 |
| muted on subtle | 4.5:1 | 4.91 | 5.51 |
| text on selected | 4.5:1 | 13.43 | 12.03 |
| text 2 on selected | 4.5:1 | 7.37 | 7.64 |
| muted on selected | 4.5:1 | 4.93 | 5.29 |
| accent text on canvas | 4.5:1 | 6.87 | 10.56 |
| accent text on surface | 4.5:1 | 7.36 | 9.52 |
| accent text on subtle | 4.5:1 | 6.23 | 8.25 |
| accent text on accentSubtle | 4.5:1 | 6.26 | 7.74 |
| on-primary on primary | 4.5:1 | 7.68 | 9.74 |
| on-primary on primary hover | 4.5:1 | 10.18 | 11.50 |
| on-primary on primary pressed | 4.5:1 | 13.00 | 8.22 |
| primary fill vs canvas (graphic) | 3:1 | 6.87 | 10.56 |
| accent fill vs surface (icons, bars) | 3:1 | 5.00 | 6.22 |
| accent fill vs canvas | 3:1 | 4.66 | 6.90 |
| signal text on canvas | 4.5:1 | 5.04 | 8.23 |
| signal text on surface | 4.5:1 | 5.40 | 7.42 |
| signal text on signal soft | 4.5:1 | 4.66 | 6.76 |
| on-signal on signal fill | 4.5:1 | 5.33 | 7.34 |
| control border vs surface | 3:1 | 3.79 | 3.65 |
| control border vs canvas | 3:1 | 3.53 | 4.04 |
| strong border vs canvas | 3:1 | 5.88 | 7.08 |
| focus ring vs canvas | 3:1 | 5.34 | 9.61 |
| focus ring vs surface | 3:1 | 5.72 | 8.67 |
| sidebar text on sidebar | 4.5:1 | 10.78 | 11.96 |
| sidebar muted on sidebar | 4.5:1 | 6.97 | 7.03 |
| sidebar active on pill | 4.5:1 | 9.01 | 9.15 |
| sidebar text on pill | 4.5:1 | 7.76 | 7.66 |
| success text on canvas | 4.5:1 | 5.03 | 9.36 |
| success text on surface | 4.5:1 | 5.39 | 8.45 |
| success text on successSoft | 4.5:1 | 4.77 | 7.21 |
| success fill vs surface (graphic) | 3:1 | 3.77 | 8.45 |
| warning text on canvas | 4.5:1 | 5.52 | 9.89 |
| warning text on surface | 4.5:1 | 5.93 | 8.92 |
| warning text on warningSoft | 4.5:1 | 5.22 | 7.66 |
| warning fill vs surface (graphic) | 3:1 | 3.37 | 8.92 |
| danger text on canvas | 4.5:1 | 5.87 | 7.25 |
| danger text on surface | 4.5:1 | 6.30 | 6.54 |
| danger text on dangerSoft | 4.5:1 | 5.28 | 5.93 |
| danger fill vs surface (graphic) | 3:1 | 5.04 | 6.54 |
| info text on canvas | 4.5:1 | 6.02 | 8.53 |
| info text on surface | 4.5:1 | 6.45 | 7.70 |
| info text on infoSoft | 4.5:1 | 5.58 | 6.92 |
| info fill vs surface (graphic) | 3:1 | 4.43 | 7.70 |
| on-danger on danger fill | 4.5:1 | 5.25 | 7.25 |
| priority very high on surface | 4.5:1 | 6.30 | 6.54 |
| priority very high on canvas | 4.5:1 | 5.87 | 7.25 |
| priority high on surface | 4.5:1 | 5.40 | 7.42 |
| priority high on canvas | 4.5:1 | 5.04 | 8.23 |
| priority medium on surface | 4.5:1 | 5.96 | 8.13 |
| priority medium on canvas | 4.5:1 | 5.55 | 9.01 |
| priority low on surface | 4.5:1 | 5.83 | 7.80 |
| priority low on canvas | 4.5:1 | 5.43 | 8.64 |
| priority very low on surface | 4.5:1 | 5.54 | 6.36 |
| priority very low on canvas | 4.5:1 | 5.17 | 7.05 |
| status completed vs surface (glyph) | 3:1 | 3.77 | 8.45 |
| status in progress vs surface (glyph) | 3:1 | 3.40 | 6.49 |
| status pending vs surface (glyph) | 3:1 | 3.37 | 8.92 |
| status not started vs surface (glyph) | 3:1 | 3.79 | 6.36 |
| status on hold vs surface (glyph) | 3:1 | 5.22 | 6.53 |
| status cancelled vs surface (glyph) | 3:1 | 5.04 | 6.54 |
| chart lead vs surface | 3:1 | 5.00 | 6.22 |
| chart step 1 vs surface | 3:1 | 7.74 | 8.87 |
| chart step 2 vs surface | 3:1 | 5.12 | 6.36 |
| chart step 3 vs surface | 3:1 | 3.60 | 4.60 |
| chart step 4 vs surface | 3:1 | 3.11 | 3.58 |

## 3B. Kiln (runner-up)

**Energy word: warm.** Clay, sage and sand. Terracotta primary on a sand canvas, sage for everything that means done or good, walnut-brown ink. It suits a product about making a home, a day and a budget feel handled, and it is the most characterful of the four.

**Fonts:** Fraunces 400 for headings (`opsz` = size, `SOFT` 60, `WONK` 0) and Instrument Sans 400 and 500 for the UI. `TfSymbols` as the first fallback.

**Sidebar:** Light: a sand rail `#EEE4D2` slightly darker than the canvas, text `#3A2C20`, active item on a `#E3D2BB` pill with clay text `#7F3318`. Dark: a warm raised rail `#27201A`, lighter than the canvas `#16110E`, active text `#F5A27F`.

**Signal colour and where it is allowed:** There is no separate signal: clay is both primary and signal, which keeps the palette to three families. Sage (`#3B6F47` text, `#5F8F66` fill) means done, so a screen shows clay for what to do, sage for what is finished, and sand and brown for everything else. Allowed for clay: primary buttons, active nav, the today label, the now line, in-progress. Danger is a cool crimson `#B0173A` to keep distance from clay.

**Specific rules:** Clay and crimson are 24 degrees apart in hue, the closest pair of any option. Overdue must keep its icon and words, and clay must never be used for destructive buttons.

Pictures: `kiln/contact-sheet.png` (six screens, light left and dark right), `kiln/swatches-light.png`, `kiln/swatches-dark.png`, `kiln/type-specimen.png`, `kiln/today-bright-moment-mock.png`.

### Colours (light and dark designed separately)

| Role | Light | Dark |
|---|---|---|
| Surfaces: canvas | `#F7F1E6` | `#16110E` |
| Surfaces: surface | `#FDF9F1` | `#1F1915` |
| Surfaces: raised | `#FFFFFF` | `#29221C` |
| Surfaces: muted surface | `#EDE4D3` | `#2D251F` |
| Surfaces: selected row | `#F1E0D3` | `#33211A` |
| Borders: divider (decor.) | `#E5D9C4` | `#3A312A` |
| Borders: control border | `#8A7A64` | `#7D6F61` |
| Borders: strong border | `#685A47` | `#A89A8B` |
| Borders: focus ring | `#2F6F8F` | `#7EB8DA` |
| Text: text primary | `#261C15` | `#F1E9DC` |
| Text: text secondary | `#53463A` | `#C7BBAA` |
| Text: text muted | `#6B5D4F` | `#A39685` |
| Text: text disabled | `#A39784` | `#6F6456` |
| Primary and accent: primary | `#A04526` | `#E0825C` |
| Primary and accent: primary hover | `#853A20` | `#EE9A78` |
| Primary and accent: primary pressed | `#6B2E19` | `#CF6A44` |
| Primary and accent: on primary | `#FFFFFF` | `#2B1208` |
| Primary and accent: accent text | `#A04526` | `#E0825C` |
| Primary and accent: accent fill | `#B9562F` | `#D9714A` |
| Primary and accent: accent subtle | `#F3E0D3` | `#3A241A` |
| Signal: signal text | `#A04526` | `#E0825C` |
| Signal: signal fill | `#B9562F` | `#D9714A` |
| Signal: signal soft | `#F3E0D3` | `#3A241A` |
| Signal: on signal | `#FFFFFF` | `#2B1208` |
| Sidebar: sidebar bg | `#EEE4D2` | `#27201A` |
| Sidebar: sidebar text | `#3A2C20` | `#E8DDCC` |
| Sidebar: sidebar muted | `#6B5B49` | `#B3A592` |
| Sidebar: active text | `#7F3318` | `#F5A27F` |
| Sidebar: active pill | `#E3D2BB` | `#3B2B21` |
| Sidebar: sidebar divider | `#DDD0BA` | `#3A312A` |
| Semantic: success | `#3B6F47` | `#A2C79C` |
| Semantic: success fill | `#5F8F66` | `#A2C79C` |
| Semantic: success soft | `#E4ECDD` | `#222E20` |
| Semantic: warning | `#7F5400` | `#E8B64C` |
| Semantic: warning fill | `#B87D0A` | `#E8B64C` |
| Semantic: warning soft | `#F7EBCF` | `#33290F` |
| Semantic: danger | `#B0173A` | `#F08099` |
| Semantic: danger fill | `#C42848` | `#F08099` |
| Semantic: danger soft | `#F8E0E4` | `#3A1E26` |
| Semantic: info | `#2D5F8B` | `#86B6DA` |
| Semantic: info fill | `#4278AA` | `#86B6DA` |
| Semantic: info soft | `#E3ECF4` | `#172636` |
| Priority: very high | `#B0173A` | `#F08099` |
| Priority: high | `#A04526` | `#E0825C` |
| Priority: medium | `#765200` | `#D8B04A` |
| Priority: low | `#4E7556` | `#9DC39A` |
| Priority: very low | `#6B5D4F` | `#A39685` |
| Status: completed | `#5F8F66` | `#A2C79C` |
| Status: in progress | `#B9562F` | `#E0825C` |
| Status: pending | `#B87D0A` | `#E8B64C` |
| Status: not started | `#8A7A64` | `#A39685` |
| Status: on hold | `#7A5AA8` | `#B096DA` |
| Status: cancelled | `#C42848` | `#F08099` |
| Chart: lead | `#B9562F` | `#D9714A` |
| Chart: step 1 | `#5A4B3E` | `#C9BEAE` |
| Chart: step 2 | `#75675A` | `#A89C8B` |
| Chart: step 3 | `#8B7D6F` | `#8C8171` |
| Chart: step 4 | `#968879` | `#76695B` |

Focus ring: see the table (3:1 or more against canvas and surface in both themes). Charts use one lead colour and four neutral steps of different lightness, so colour is never the only carrier of meaning.

### WCAG ratios, every pair (text 4.5:1, icons, graphics and large text 3:1). Failures: 0

| Pair | Need | Light | Dark |
|---|---|---|---|
| text on canvas | 4.5:1 | 14.83 | 15.55 |
| text 2 on canvas | 4.5:1 | 8.10 | 9.92 |
| muted on canvas | 4.5:1 | 5.65 | 6.48 |
| text on surface | 4.5:1 | 15.88 | 14.43 |
| text 2 on surface | 4.5:1 | 8.68 | 9.20 |
| muted on surface | 4.5:1 | 6.05 | 6.01 |
| text on subtle | 4.5:1 | 13.21 | 12.49 |
| text 2 on subtle | 4.5:1 | 7.22 | 7.96 |
| muted on subtle | 4.5:1 | 5.04 | 5.20 |
| text on selected | 4.5:1 | 12.98 | 12.69 |
| text 2 on selected | 4.5:1 | 7.09 | 8.10 |
| muted on selected | 4.5:1 | 4.95 | 5.29 |
| accent text on canvas | 4.5:1 | 5.54 | 6.71 |
| accent text on surface | 4.5:1 | 5.93 | 6.22 |
| accent text on subtle | 4.5:1 | 4.93 | 5.38 |
| accent text on accentSubtle | 4.5:1 | 4.86 | 5.19 |
| on-primary on primary | 4.5:1 | 6.22 | 6.30 |
| on-primary on primary hover | 4.5:1 | 8.00 | 7.99 |
| on-primary on primary pressed | 4.5:1 | 10.34 | 4.86 |
| primary fill vs canvas (graphic) | 3:1 | 5.54 | 6.71 |
| accent fill vs surface (icons, bars) | 3:1 | 4.51 | 5.31 |
| accent fill vs canvas | 3:1 | 4.21 | 5.72 |
| signal text on canvas | 4.5:1 | 5.54 | 6.71 |
| signal text on surface | 4.5:1 | 5.93 | 6.22 |
| signal text on signal soft | 4.5:1 | 4.86 | 5.19 |
| on-signal on signal fill | 4.5:1 | 4.74 | 5.38 |
| control border vs surface | 3:1 | 3.96 | 3.57 |
| control border vs canvas | 3:1 | 3.70 | 3.85 |
| strong border vs canvas | 3:1 | 5.95 | 6.84 |
| focus ring vs canvas | 3:1 | 4.93 | 8.71 |
| focus ring vs surface | 3:1 | 5.27 | 8.07 |
| sidebar text on sidebar | 4.5:1 | 10.67 | 11.96 |
| sidebar muted on sidebar | 4.5:1 | 5.18 | 6.66 |
| sidebar active on pill | 4.5:1 | 5.94 | 6.67 |
| sidebar text on pill | 4.5:1 | 9.10 | 10.07 |
| success text on canvas | 4.5:1 | 5.26 | 9.98 |
| success text on surface | 4.5:1 | 5.63 | 9.26 |
| success text on successSoft | 4.5:1 | 4.88 | 7.56 |
| success fill vs surface (graphic) | 3:1 | 3.57 | 9.26 |
| warning text on canvas | 4.5:1 | 5.89 | 10.02 |
| warning text on surface | 4.5:1 | 6.31 | 9.29 |
| warning text on warningSoft | 4.5:1 | 5.60 | 7.66 |
| warning fill vs surface (graphic) | 3:1 | 3.35 | 9.29 |
| danger text on canvas | 4.5:1 | 6.17 | 7.36 |
| danger text on surface | 4.5:1 | 6.60 | 6.83 |
| danger text on dangerSoft | 4.5:1 | 5.54 | 5.92 |
| danger fill vs surface (graphic) | 3:1 | 5.34 | 6.83 |
| info text on canvas | 4.5:1 | 5.98 | 8.67 |
| info text on surface | 4.5:1 | 6.41 | 8.04 |
| info text on infoSoft | 4.5:1 | 5.63 | 7.11 |
| info fill vs surface (graphic) | 3:1 | 4.45 | 8.04 |
| on-danger on danger fill | 4.5:1 | 5.61 | 7.36 |
| priority very high on surface | 4.5:1 | 6.60 | 6.83 |
| priority very high on canvas | 4.5:1 | 6.17 | 7.36 |
| priority high on surface | 4.5:1 | 5.93 | 6.22 |
| priority high on canvas | 4.5:1 | 5.54 | 6.71 |
| priority medium on surface | 4.5:1 | 6.72 | 8.47 |
| priority medium on canvas | 4.5:1 | 6.27 | 9.13 |
| priority low on surface | 4.5:1 | 5.00 | 8.86 |
| priority low on canvas | 4.5:1 | 4.67 | 9.55 |
| priority very low on surface | 4.5:1 | 6.05 | 6.01 |
| priority very low on canvas | 4.5:1 | 5.65 | 6.48 |
| status completed vs surface (glyph) | 3:1 | 3.57 | 9.26 |
| status in progress vs surface (glyph) | 3:1 | 4.51 | 6.22 |
| status pending vs surface (glyph) | 3:1 | 3.35 | 9.29 |
| status not started vs surface (glyph) | 3:1 | 3.96 | 6.01 |
| status on hold vs surface (glyph) | 3:1 | 5.19 | 6.80 |
| status cancelled vs surface (glyph) | 3:1 | 5.34 | 6.83 |
| chart lead vs surface | 3:1 | 4.51 | 5.31 |
| chart step 1 vs surface | 3:1 | 7.96 | 9.49 |
| chart step 2 vs surface | 3:1 | 5.20 | 6.45 |
| chart step 3 vs surface | 3:1 | 3.80 | 4.55 |
| chart step 4 vs surface | 3:1 | 3.28 | 3.26 |

## 3C. Highlighter

**Energy word: sharp.** Graphite with a lime marker. The idea is a highlighter pen on a printout: text is always ink, and the only colour is a marker stroke behind what matters (the active nav item, the selected row, Today). It suits people who want a tool that feels fast and exact, and it is the boldest of the options.

**Fonts:** Instrument Serif 400 for headings (one weight; add about 10 percent to heading sizes), Manrope 400 and 500 for the UI, JetBrains Mono 400 for captions and the numeric style. `TfSymbols` as the first fallback.

**Sidebar:** Light: a white rail with a hairline, text `#2A2A2D`, the active item is a lime `#D3F268` marker pill with ink text. Dark: graphite `#1D1D20`, lighter than the canvas `#121213`, active item lime text on `#2A3312`.

**Signal colour and where it is allowed:** Lime is the only accent and is also the signal. Allowed: the active nav marker, the selected row tint, the primary button in dark mode, the today label, the now line. In light mode lime is only ever a fill behind ink text (it fails 3:1 as a graphic on white), so accent text, bars and icons use the deep olive `#43580A` and `#6B8E0F`. The light primary button is ink `#1A1A1C`.

**Specific rules:** Success is a blue-green `#0E7A5A` so it cannot be mistaken for lime. The mono meta line is distinctive but is the least readable of the three at small sizes, so it is limited to captions and figures.

Pictures: `highlighter/contact-sheet.png` (six screens, light left and dark right), `highlighter/swatches-light.png`, `highlighter/swatches-dark.png`, `highlighter/type-specimen.png`, `highlighter/today-bright-moment-mock.png`.

### Colours (light and dark designed separately)

| Role | Light | Dark |
|---|---|---|
| Surfaces: canvas | `#F7F7F5` | `#121213` |
| Surfaces: surface | `#FFFFFF` | `#1A1A1C` |
| Surfaces: raised | `#FFFFFF` | `#232326` |
| Surfaces: muted surface | `#EEEEEB` | `#28282B` |
| Surfaces: selected row | `#EDF4CF` | `#232B14` |
| Borders: divider (decor.) | `#E3E3DF` | `#2E2E31` |
| Borders: control border | `#8C8C88` | `#727276` |
| Borders: strong border | `#666663` | `#9C9CA0` |
| Borders: focus ring | `#3A66D6` | `#8DB4FF` |
| Text: text primary | `#151516` | `#EDEDEA` |
| Text: text secondary | `#46464A` | `#ABABB0` |
| Text: text muted | `#5F5F63` | `#8E8E94` |
| Text: text disabled | `#A0A0A3` | `#5E5E63` |
| Primary and accent: primary | `#1A1A1C` | `#C6EE4C` |
| Primary and accent: primary hover | `#34343A` | `#D8F675` |
| Primary and accent: primary pressed | `#000000` | `#A5C93B` |
| Primary and accent: on primary | `#FFFFFF` | `#141415` |
| Primary and accent: accent text | `#43580A` | `#C6EE4C` |
| Primary and accent: accent fill | `#6B8E0F` | `#B5DB42` |
| Primary and accent: accent subtle | `#E9F3BF` | `#2A3312` |
| Signal: signal text | `#43580A` | `#C6EE4C` |
| Signal: signal fill | `#C6EE4C` | `#C6EE4C` |
| Signal: signal soft | `#E9F3BF` | `#2A3312` |
| Signal: on signal | `#141415` | `#141415` |
| Sidebar: sidebar bg | `#FFFFFF` | `#1D1D20` |
| Sidebar: sidebar text | `#2A2A2D` | `#D6D6D8` |
| Sidebar: sidebar muted | `#5F5F63` | `#9A9AA0` |
| Sidebar: active text | `#141415` | `#C6EE4C` |
| Sidebar: active pill | `#D3F268` | `#2A3312` |
| Sidebar: sidebar divider | `#E3E3DF` | `#2E2E31` |
| Semantic: success | `#0E7A5A` | `#4FD1A5` |
| Semantic: success fill | `#18956F` | `#4FD1A5` |
| Semantic: success soft | `#DDF1EA` | `#12302A` |
| Semantic: warning | `#85580A` | `#F2B84B` |
| Semantic: warning fill | `#B87D0A` | `#F2B84B` |
| Semantic: warning soft | `#F7EBCF` | `#33290F` |
| Semantic: danger | `#C8283A` | `#F0707B` |
| Semantic: danger fill | `#D2384A` | `#F0707B` |
| Semantic: danger soft | `#FBE3E5` | `#3A1E22` |
| Semantic: info | `#2563A8` | `#7AB2F0` |
| Semantic: info fill | `#3B7CC4` | `#7AB2F0` |
| Semantic: info soft | `#E3EDF8` | `#16283B` |
| Priority: very high | `#C8283A` | `#F0707B` |
| Priority: high | `#B4540A` | `#F29A58` |
| Priority: medium | `#7E5E00` | `#E6C04A` |
| Priority: low | `#3A6EA5` | `#7AB2F0` |
| Priority: very low | `#66666B` | `#8E8E94` |
| Status: completed | `#18956F` | `#4FD1A5` |
| Status: in progress | `#6B8E0F` | `#C6EE4C` |
| Status: pending | `#B87D0A` | `#F2B84B` |
| Status: not started | `#8C8C88` | `#8E8E94` |
| Status: on hold | `#7A5AA8` | `#B096DA` |
| Status: cancelled | `#D2384A` | `#F0707B` |
| Chart: lead | `#6B8E0F` | `#C6EE4C` |
| Chart: step 1 | `#2F2F33` | `#C9C9CD` |
| Chart: step 2 | `#55555A` | `#A3A3A9` |
| Chart: step 3 | `#737378` | `#85858B` |
| Chart: step 4 | `#8A8A8F` | `#6E6E74` |

Focus ring: see the table (3:1 or more against canvas and surface in both themes). Charts use one lead colour and four neutral steps of different lightness, so colour is never the only carrier of meaning.

### WCAG ratios, every pair (text 4.5:1, icons, graphics and large text 3:1). Failures: 0

| Pair | Need | Light | Dark |
|---|---|---|---|
| text on canvas | 4.5:1 | 17.01 | 15.96 |
| text 2 on canvas | 4.5:1 | 8.76 | 8.19 |
| muted on canvas | 4.5:1 | 5.93 | 5.75 |
| text on surface | 4.5:1 | 18.25 | 14.81 |
| text 2 on surface | 4.5:1 | 9.39 | 7.60 |
| muted on surface | 4.5:1 | 6.36 | 5.33 |
| text on subtle | 4.5:1 | 15.70 | 12.53 |
| text 2 on subtle | 4.5:1 | 8.08 | 6.43 |
| muted on subtle | 4.5:1 | 5.47 | 4.51 |
| text on selected | 4.5:1 | 16.03 | 12.54 |
| text 2 on selected | 4.5:1 | 8.25 | 6.44 |
| muted on selected | 4.5:1 | 5.58 | 4.52 |
| accent text on canvas | 4.5:1 | 7.42 | 14.03 |
| accent text on surface | 4.5:1 | 7.96 | 13.02 |
| accent text on subtle | 4.5:1 | 6.85 | 11.01 |
| accent text on accentSubtle | 4.5:1 | 6.84 | 9.95 |
| on-primary on primary | 4.5:1 | 17.38 | 13.80 |
| on-primary on primary hover | 4.5:1 | 12.37 | 15.22 |
| on-primary on primary pressed | 4.5:1 | 21.00 | 9.66 |
| primary fill vs canvas (graphic) | 3:1 | 16.20 | 14.03 |
| accent fill vs surface (icons, bars) | 3:1 | 3.82 | 10.90 |
| accent fill vs canvas | 3:1 | 3.56 | 11.75 |
| signal text on canvas | 4.5:1 | 7.42 | 14.03 |
| signal text on surface | 4.5:1 | 7.96 | 13.02 |
| signal text on signal soft | 4.5:1 | 6.84 | 9.95 |
| on-signal on signal fill | 4.5:1 | 13.80 | 13.80 |
| control border vs surface | 3:1 | 3.38 | 3.63 |
| control border vs canvas | 3:1 | 3.15 | 3.91 |
| strong border vs canvas | 3:1 | 5.37 | 6.84 |
| focus ring vs canvas | 3:1 | 4.83 | 9.01 |
| focus ring vs surface | 3:1 | 5.18 | 8.36 |
| sidebar text on sidebar | 4.5:1 | 14.31 | 11.59 |
| sidebar muted on sidebar | 4.5:1 | 6.36 | 6.01 |
| sidebar active on pill | 4.5:1 | 14.62 | 9.95 |
| sidebar text on pill | 4.5:1 | 11.36 | 9.15 |
| success text on canvas | 4.5:1 | 4.96 | 9.80 |
| success text on surface | 4.5:1 | 5.32 | 9.10 |
| success text on successSoft | 4.5:1 | 4.52 | 7.42 |
| success fill vs surface (graphic) | 3:1 | 3.77 | 9.10 |
| warning text on canvas | 4.5:1 | 5.76 | 10.46 |
| warning text on surface | 4.5:1 | 6.18 | 9.71 |
| warning text on warningSoft | 4.5:1 | 5.22 | 8.01 |
| warning fill vs surface (graphic) | 3:1 | 3.51 | 9.71 |
| danger text on canvas | 4.5:1 | 5.12 | 6.52 |
| danger text on surface | 4.5:1 | 5.50 | 6.05 |
| danger text on dangerSoft | 4.5:1 | 4.51 | 5.26 |
| danger fill vs surface (graphic) | 3:1 | 4.77 | 6.05 |
| info text on canvas | 4.5:1 | 5.71 | 8.43 |
| info text on surface | 4.5:1 | 6.12 | 7.82 |
| info text on infoSoft | 4.5:1 | 5.17 | 6.75 |
| info fill vs surface (graphic) | 3:1 | 4.32 | 7.82 |
| on-danger on danger fill | 4.5:1 | 4.77 | 6.52 |
| priority very high on surface | 4.5:1 | 5.50 | 6.05 |
| priority very high on canvas | 4.5:1 | 5.12 | 6.52 |
| priority high on surface | 4.5:1 | 4.98 | 7.89 |
| priority high on canvas | 4.5:1 | 4.65 | 8.50 |
| priority medium on surface | 4.5:1 | 6.02 | 9.93 |
| priority medium on canvas | 4.5:1 | 5.61 | 10.70 |
| priority low on surface | 4.5:1 | 5.31 | 7.82 |
| priority low on canvas | 4.5:1 | 4.95 | 8.43 |
| priority very low on surface | 4.5:1 | 5.71 | 5.33 |
| priority very low on canvas | 4.5:1 | 5.32 | 5.75 |
| status completed vs surface (glyph) | 3:1 | 3.77 | 9.10 |
| status in progress vs surface (glyph) | 3:1 | 3.82 | 13.02 |
| status pending vs surface (glyph) | 3:1 | 3.51 | 9.71 |
| status not started vs surface (glyph) | 3:1 | 3.38 | 5.33 |
| status on hold vs surface (glyph) | 3:1 | 5.45 | 6.80 |
| status cancelled vs surface (glyph) | 3:1 | 4.77 | 6.05 |
| chart lead vs surface | 3:1 | 3.82 | 13.02 |
| chart step 1 vs surface | 3:1 | 13.33 | 10.53 |
| chart step 2 vs surface | 3:1 | 7.41 | 6.93 |
| chart step 3 vs surface | 3:1 | 4.72 | 4.74 |
| chart step 4 vs surface | 3:1 | 3.44 | 3.43 |

## 4. Tidewater (reference, as built, not recommended to keep)

**Energy word: calm.** The current teal on mint, with Tinos and Inter, rendered through the same pipeline so it can be compared fairly. It passes every pair; the issues are in section 1.

**Fonts:** Tinos and Inter, as built.

**Sidebar:** Light mint rail `#EBF3EF`; dark rail `#060C0B`.

**Signal colour and where it is allowed:** None (the accent doubles as today).

**Specific rules:** None.

Pictures: `tidewater/contact-sheet.png` (six screens, light left and dark right), `tidewater/swatches-light.png`, `tidewater/swatches-dark.png`, `tidewater/type-specimen.png`, `tidewater/today-bright-moment-mock.png`.

### Colours (light and dark designed separately)

| Role | Light | Dark |
|---|---|---|
| Surfaces: canvas | `#F5F9F7` | `#08100E` |
| Surfaces: surface | `#FFFFFF` | `#15251F` |
| Surfaces: raised | `#FFFFFF` | `#1C3029` |
| Surfaces: muted surface | `#E9F1ED` | `#22392F` |
| Surfaces: selected row | `#DDF0EA` | `#183832` |
| Borders: divider (decor.) | `#D9E6E0` | `#2E453B` |
| Borders: control border | `#6F8A81` | `#65807A` |
| Borders: strong border | `#51695F` | `#8FA89F` |
| Borders: focus ring | `#0E8A80` | `#5FD8C8` |
| Text: text primary | `#0F231E` | `#E5F1ED` |
| Text: text secondary | `#3B544D` | `#B3C7C0` |
| Text: text muted | `#4F685F` | `#93ABA3` |
| Text: text disabled | `#8CA39A` | `#62796F` |
| Primary and accent: primary | `#0B7A71` | `#3CC9B5` |
| Primary and accent: primary hover | `#096159` | `#62D8C7` |
| Primary and accent: primary pressed | `#074A44` | `#2BAE9C` |
| Primary and accent: on primary | `#FFFFFF` | `#06201C` |
| Primary and accent: accent text | `#0B7A71` | `#3CC9B5` |
| Primary and accent: accent fill | `#0E9488` | `#3CC9B5` |
| Primary and accent: accent subtle | `#E2F4F0` | `#163B35` |
| Signal: signal text | `#0B7A71` | `#3CC9B5` |
| Signal: signal fill | `#0E9488` | `#3CC9B5` |
| Signal: signal soft | `#E2F4F0` | `#163B35` |
| Signal: on signal | `#FFFFFF` | `#06201C` |
| Sidebar: sidebar bg | `#EBF3EF` | `#060C0B` |
| Sidebar: sidebar text | `#1C3A33` | `#C7D9D3` |
| Sidebar: sidebar muted | `#4B665E` | `#93ABA3` |
| Sidebar: active text | `#085F57` | `#6BE0D0` |
| Sidebar: active pill | `#D0E8E1` | `#14302B` |
| Sidebar: sidebar divider | `#D3E1DB` | `#1E302B` |
| Semantic: success | `#2B7A33` | `#6FCB7A` |
| Semantic: success fill | `#3E9B47` | `#6FCB7A` |
| Semantic: success soft | `#E6F3E4` | `#15301C` |
| Semantic: warning | `#8A5A00` | `#E8B04A` |
| Semantic: warning fill | `#C98400` | `#E8B04A` |
| Semantic: warning soft | `#FBF0D6` | `#33290F` |
| Semantic: danger | `#C42B2B` | `#F27A72` |
| Semantic: danger fill | `#D23A3A` | `#F27A72` |
| Semantic: danger soft | `#FCE9E6` | `#3A1E1D` |
| Semantic: info | `#1A62B0` | `#6DB4EE` |
| Semantic: info fill | `#2B7BD0` | `#6DB4EE` |
| Semantic: info soft | `#E4EFFA` | `#14283B` |
| Priority: very high | `#B3261E` | `#F27A72` |
| Priority: high | `#A4500C` | `#E69452` |
| Priority: medium | `#6E5A00` | `#D0BC4E` |
| Priority: low | `#1F6283` | `#6FB0D2` |
| Priority: very low | `#51695F` | `#93ABA3` |
| Status: completed | `#3E9B47` | `#6FCB7A` |
| Status: in progress | `#2B7BD0` | `#6DB4EE` |
| Status: pending | `#C58100` | `#E8B04A` |
| Status: not started | `#6F8A81` | `#93ABA3` |
| Status: on hold | `#7A5AA8` | `#B096DA` |
| Status: cancelled | `#D23A3A` | `#F27A72` |
| Chart: lead | `#0E9488` | `#3CC9B5` |
| Chart: step 1 | `#4C6A61` | `#A5BDB5` |
| Chart: step 2 | `#6A877D` | `#8CA79E` |
| Chart: step 3 | `#6D897F` | `#71897F` |
| Chart: step 4 | `#7A968C` | `#68827A` |

Focus ring: see the table (3:1 or more against canvas and surface in both themes). Charts use one lead colour and four neutral steps of different lightness, so colour is never the only carrier of meaning.

### WCAG ratios, every pair (text 4.5:1, icons, graphics and large text 3:1). Failures: 0

| Pair | Need | Light | Dark |
|---|---|---|---|
| text on canvas | 4.5:1 | 15.46 | 16.63 |
| text 2 on canvas | 4.5:1 | 7.72 | 10.86 |
| muted on canvas | 4.5:1 | 5.69 | 7.88 |
| text on surface | 4.5:1 | 16.41 | 13.78 |
| text 2 on surface | 4.5:1 | 8.20 | 9.00 |
| muted on surface | 4.5:1 | 6.04 | 6.53 |
| text on subtle | 4.5:1 | 14.28 | 10.70 |
| text 2 on subtle | 4.5:1 | 7.13 | 6.99 |
| muted on subtle | 4.5:1 | 5.25 | 5.07 |
| text on selected | 4.5:1 | 13.85 | 10.99 |
| text 2 on selected | 4.5:1 | 6.92 | 7.18 |
| muted on selected | 4.5:1 | 5.10 | 5.21 |
| accent text on canvas | 4.5:1 | 4.90 | 9.36 |
| accent text on surface | 4.5:1 | 5.20 | 7.76 |
| accent text on subtle | 4.5:1 | 4.53 | 6.03 |
| accent text on accentSubtle | 4.5:1 | 4.57 | 5.97 |
| on-primary on primary | 4.5:1 | 5.20 | 8.30 |
| on-primary on primary hover | 4.5:1 | 7.33 | 9.88 |
| on-primary on primary pressed | 4.5:1 | 10.14 | 6.20 |
| primary fill vs canvas (graphic) | 3:1 | 4.90 | 9.36 |
| accent fill vs surface (icons, bars) | 3:1 | 3.74 | 7.76 |
| accent fill vs canvas | 3:1 | 3.53 | 9.36 |
| control border vs surface | 3:1 | 3.73 | 3.74 |
| control border vs canvas | 3:1 | 3.51 | 4.51 |
| strong border vs canvas | 3:1 | 5.59 | 7.58 |
| focus ring vs canvas | 3:1 | 3.98 | 11.13 |
| focus ring vs surface | 3:1 | 4.23 | 9.23 |
| sidebar text on sidebar | 4.5:1 | 10.93 | 13.42 |
| sidebar muted on sidebar | 4.5:1 | 5.53 | 8.07 |
| sidebar active on pill | 4.5:1 | 5.86 | 8.87 |
| sidebar text on pill | 4.5:1 | 9.58 | 9.61 |
| success text on canvas | 4.5:1 | 5.03 | 9.63 |
| success text on surface | 4.5:1 | 5.34 | 7.98 |
| success text on successSoft | 4.5:1 | 4.65 | 7.14 |
| success fill vs surface (graphic) | 3:1 | 3.51 | 7.98 |
| warning text on canvas | 4.5:1 | 5.58 | 9.85 |
| warning text on surface | 4.5:1 | 5.93 | 8.16 |
| warning text on warningSoft | 4.5:1 | 5.23 | 7.33 |
| warning fill vs surface (graphic) | 3:1 | 3.10 | 8.16 |
| danger text on canvas | 4.5:1 | 5.31 | 7.15 |
| danger text on surface | 4.5:1 | 5.63 | 5.93 |
| danger text on dangerSoft | 4.5:1 | 4.81 | 5.64 |
| danger fill vs surface (graphic) | 3:1 | 4.77 | 5.93 |
| info text on canvas | 4.5:1 | 5.79 | 8.63 |
| info text on surface | 4.5:1 | 6.14 | 7.15 |
| info text on infoSoft | 4.5:1 | 5.27 | 6.74 |
| info fill vs surface (graphic) | 3:1 | 4.33 | 7.15 |
| on-danger on danger fill | 4.5:1 | 4.77 | 7.15 |
| priority very high on surface | 4.5:1 | 6.54 | 5.93 |
| priority very high on canvas | 4.5:1 | 6.16 | 7.15 |
| priority high on surface | 4.5:1 | 5.63 | 6.63 |
| priority high on canvas | 4.5:1 | 5.30 | 8.00 |
| priority medium on surface | 4.5:1 | 6.72 | 8.35 |
| priority medium on canvas | 4.5:1 | 6.33 | 10.07 |
| priority low on surface | 4.5:1 | 6.70 | 6.70 |
| priority low on canvas | 4.5:1 | 6.31 | 8.08 |
| priority very low on surface | 4.5:1 | 5.94 | 6.53 |
| priority very low on canvas | 4.5:1 | 5.59 | 7.88 |
| status completed vs surface (glyph) | 3:1 | 3.51 | 7.98 |
| status in progress vs surface (glyph) | 3:1 | 4.33 | 7.15 |
| status pending vs surface (glyph) | 3:1 | 3.22 | 8.16 |
| status not started vs surface (glyph) | 3:1 | 3.73 | 6.53 |
| status on hold vs surface (glyph) | 3:1 | 5.45 | 6.25 |
| status cancelled vs surface (glyph) | 3:1 | 4.77 | 5.93 |
| chart lead vs surface | 3:1 | 3.74 | 7.76 |
| chart step 1 vs surface | 3:1 | 5.93 | 8.01 |
| chart step 2 vs surface | 3:1 | 3.91 | 6.18 |
| chart step 3 vs surface | 3:1 | 3.79 | 4.24 |
| chart step 4 vs surface | 3:1 | 3.20 | 3.85 |

## 5. Keeping it unslopped: simple rules (all options)

1. **60 / 30 / 10.** About 60 percent canvas, 30 percent surface, card and sidebar, at most 10 percent colour, and most of that is the sidebar or primary buttons. If a screen looks colourful, remove colour.
2. **Accent budget.** The primary colour is for the one primary action, the selection and the active nav item. The signal colour is for today, now and priority only, at most three small marks on a screen. Count them.
3. **One bright moment per screen.** On Today it is the Focus block (see the mocks): one filled card in the primary colour with a large figure. Other screens get none, or one small filled thing.
4. **No gradients, no glow, no coloured shadows, no tinted card borders.** Depth comes from the surface steps and a 1 px divider.
5. **Neutrals carry the brand tint.** Every grey leans the same way as the primary (green-black, brown-black, graphite), never a pure grey beside a coloured accent.
6. **Quiet chrome.** Icons in the muted or secondary text colour, no filled icon tiles, no emoji, no decorative badges.
7. **Type chosen for character.** A serif only for page and section headings (sentence case, 400), a sans for everything else, figures tabular. No bold headings, no uppercase tracking.
8. **A signature detail.** Keep the short rule beside the Today title and the now line; use the signal colour there.
9. **Colour is never the only carrier.** Status, priority and overdue always have a glyph and words. Chart colour is one lead plus neutral steps.
10. **Both themes designed separately.** Dark is not light inverted: lighter accents, lighter sidebar than canvas, its own semantic hues.

## 6. Ranked recommendation (be decisive)

1. **Grove, Newsreader + Figtree. Best pick.**
   Light: canvas `#F5F2EA`, surface `#FCFAF5`, text `#17211C`, primary `#1B5E45` (white label 7.7:1), sidebar `#163A2D`, signal `#B14510` text and `#E55D1F` fill.
   Dark: canvas `#0F1511`, surface `#17201B`, text `#EDF0E6`, primary `#86D4A7` (label `#0A2016`), sidebar `#14271E`, signal `#FF8F5E`.
   Why: it fixes all five of the owner's complaints at once. Warm paper removes the washed-out mint. A deep green mass plus one tangerine signal gives the screens a clear hierarchy and a memorable moment. Newsreader replaces the Times look with a real text serif and Figtree is a small, friendly, chosen sans. Dark mode gets a visibly separate sidebar. Green keeps continuity with Tidewater (teal), so it will not feel like a different product, while tangerine on deep green is a classic pairing that does not look templated. It has the lowest font cost besides Highlighter (502 KB, or 267 KB as a Latin subset) and the lowest risk: no hue collision with danger.
   Risk to watch: the dark green rail is a big block of colour; the owner disliked the old navy slab. If it feels heavy, the same palette works with a paper rail `#EEEADD` and a `#255140` active pill (I did not render that variant).
2. **Kiln, Fraunces + Instrument Sans. Runner-up.** The most characterful and warmest, and the Fraunces headings are the nicest of all. It loses because clay is close to danger and warning (needs discipline), it has no separate signal, and Fraunces needs three axis settings.
3. **Highlighter, Instrument Serif + Manrope + JetBrains Mono.** The boldest and most unusual, and the lime marker is a real signature. It loses on risk: lime on white fails as a graphic so light mode needs two olive accents, the mono meta is harder to read, and Instrument Serif lacks the Rs, rupee and arrow glyphs.
4. **Tidewater, Tinos + Inter.** Keep only as a selectable accent. Its problems are listed in section 1.

## 7. How to apply Grove (not done in this change)

Colours (`docs/design/TOKENS.md` sections 1 to 6b, 11, 12, 16, 19 must be updated with the values above):

1. `packages/tf_ui/lib/src/tokens/colors.dart`: replace the values in `TfColorSet.light` and `.dark` (hexes in section 3A), the `chart` lists, `TfSidebarSet.light` and `.dark`, the `TfStatusTone` and `TfPriorityLevel` enums, and `TfColors`. Add a signal trio to `TfColorSet`: `signalText`, `signalFill`, `signalSoft` (plus `onSignal`).
2. Use the signal trio in exactly two places: `packages/tf_ui/lib/src/components/due_label.dart` (`TfDueKind.today`, currently `accentText`) and `packages/tf_ui/lib/src/components/now_line.dart` (currently `accentFill`). These are the same two edits the previews use. Priority and status already come from the enums.
3. `apps/taskflow/lib/src/core/theme/appearance.dart`: the default accent changes from teal to evergreen; the curated accents stay, each re-checked against the new canvas by `tool/verify_tokens.py` (update that script's pairs, including the new signal and sidebar pairs).
4. The mock Focus block needs a small change in `apps/taskflow/lib/src/features/today/today_screen.dart`; it was only drawn here.
5. Rename `copper*` to `accent*` while in there (already on the not-done list in `PALETTE-AND-UI-SUMMARY.md`).

Fonts:

1. Add `Newsreader[opsz,wght].ttf`, `Figtree[wght].ttf` and `TfSymbols.ttf` (from `assets/TfSymbols-subset.ttf`) to `packages/tf_ui/fonts/`, with their OFL texts and `LICENSES.md`. Remove `Inter.ttf`, `Tinos-Regular.ttf`, `Tinos-Bold.ttf` unless Inter is kept for the symbol subset.
2. `packages/tf_ui/pubspec.yaml`: replace the `Inter` and `Tinos` family entries with the new families (rename them everywhere in `theme.dart`).
3. `packages/tf_ui/lib/src/theme/theme.dart`: change the family names; in the heading style add `fontVariations: [FontVariation.weight(w), FontVariation('opsz', size.clamp(6, 72))]`; add `'TfSymbols'` to the fallback list in `fallback()` ahead of the Naskh and CJK entries. Keep the Naskh and CJK rules in `scripts.dart` as they are.
4. Update the credit string `aboutCredits` in the five ARB files and `scripts.dart` comments that say Inter and Tinos.
5. PDF export: no change (Helvetica plus Naskh, see section 2). The golden and screenshot tests will all need regenerating once.
6. Optional: subset Newsreader and Figtree to Latin with `pyftsubset` to save about 235 KB; keep Latin-1 and punctuation, and keep every layout feature.

What stays unchanged: layout, spacing, radii, motion, components, the user-selectable accents, Noto Naskh Arabic for Arabic and Urdu, the Chinese system fallback, tabular figures, weights 400 and 500, sentence case, the Today two-column layout, and all copy.

Not covered here: the Today right column and the priority and status glyph shapes (items 3 and 5 of the brief). The mocks show a filled Focus block and a Next up row as a direction for the column; making the glyphs 18 px filled shapes is a component change that I have not tried. Colours alone will not fix them.

## 8. Grove with the paper (light) sidebar

Requested follow-up. Light only changes the rail; everything else (colours, Newsreader + Figtree, `TfSymbols` fallback, tangerine budget) is as in Grove, and dark is unchanged (rail `#14271E`, lighter than the canvas `#0F1511`). Previews are in `grove-paper/`:

- `before-after-today-desktop-light.png`, `before-after-today-desktop-dark.png`, `before-after-tasks-android-light.png`, `before-after-tasks-android-dark.png`, `before-after-money-desktop-light.png`, `before-after-appearance-android-light.png`: left is the current Tidewater with Tinos and Inter (rendered fresh from the base commit), right is Grove with the paper sidebar.
- `overall-original-current-grove-paper.png`: three columns, original navy and copper, current Tidewater, Grove paper rail. The navy and copper column is the existing audit render (`docs/screenshots/design-audit/palettes/baseline`), so its layout is the older one and not pixel-identical to the other two.
- `swatches-light.png`, `swatches-dark.png`: every colour with its hex.

| Role (light) | Hex |
|---|---|
| Rail background | `#EAE4D6` |
| Idle text and wordmark (Newsreader) | `#1F3A2D` |
| Muted text (counts) | `#475A50` |
| Active text | `#144A36` |
| Active pill | `#C6DAC6` |
| Divider | `#D9D2C0` |
| Hover pill | midpoint of rail and pill, about `#D8E1D0` |

The rail is `#EAE4D6` against the canvas `#F5F2EA` (1.13:1), a visible but light step, and the active pill is a soft green `#C6DAC6` with the evergreen label `#144A36`. Contrast of every rail pair:

| Pair | Need | Ratio |
|---|---|---|
| Idle text on rail | 4.5:1 | 9.74 |
| Muted text on rail | 4.5:1 | 5.82 |
| Idle text on active pill | 4.5:1 | 8.37 |
| Active text on active pill | 4.5:1 | 6.91 |
| Muted text on active pill | 4.5:1 | 5.00 |
| Icons (idle text colour) on rail | 3:1 | 9.74 |
| Focus ring on rail | 3:1 | 4.71 |
| Focus ring on active pill | 3:1 | 4.05 |
| Rail vs canvas (distinction, not a requirement) | 1:1 | 1.13 |
| Active pill vs rail (distinction) | 1:1 | 1.16 |

All text and icon pairs pass. Dark rail pairs are the Grove ones in section 3A. Apply it by using these six values in `TfSidebarSet.light` instead of the evergreen rail values; no other file changes.
