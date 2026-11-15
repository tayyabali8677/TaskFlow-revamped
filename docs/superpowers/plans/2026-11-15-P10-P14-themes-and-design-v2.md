# TaskFlow plan: P10 to P14, multiple themes and design v2

Date: 2026-11-15. Status: PLANNED, nothing started. Owner said: start tomorrow.

## 1. What the owner asked for

1. Several theme options the user can pick (each a full light set and a full dark set, with its own fonts), not one fixed look.
2. Better colours, fonts, screens and animations, attractive and "unslopped".
3. The richer Today dashboard (from the owner's three dashboard mockups, without the slop).
4. A small UX-psychology pass (smart defaults, real progress, honest loss notices, anchoring, fewer choices).
5. From friends: Grove/evergreen is the favourite; a black and white minimal option; a simpler, less cluttered Today; "just give different theme options in settings"; an optional game-style Hero look (later).

Everything below builds on what is already on `main` (P0 to P9, the Tidewater palette, the motion work, five languages).

## 2. Themes that ship

| Theme | Role | Fonts (headings + body) | Notes |
|---|---|---|---|
| **Grove** | Default | Newsreader + Figtree | Evergreen on warm paper, one tangerine signal. Paper sidebar in light, deep green rail in dark. |
| **Ember Moss** | Warm, earthy | Fraunces + Inter | Moss primary, copper ember as the only signal, faded clay for soft tints. |
| **Kiln** | Warm clay | Fraunces + Instrument Sans | Clay on sand. Danger red must be a clearly different cool red. |
| **Alpine Ledger** | Cool, calm | Newsreader + Figtree | Slate and glacier blue, saffron for today. Safest, most proven pattern. |
| **Velvet Graphite** | Quiet, premium | Newsreader + Figtree | Graphite and plum-grey, coral as a fill only. |
| **Classic** (legacy) | Optional | Tinos + Inter | The first navy and copper look, kept for anyone who liked it. Decision D-2. |
| **Tidewater (current)** | Calm teal | Tinos + Inter | The look built today (teal on mint, light mint sidebar). Kept as is. Decision D-3. |
| **Mono** (new, from a friend's suggestion) | Least clutter | Newsreader + Figtree | Black and white minimalist: ink on paper in light, near-black with off-white in dark, pure neutrals, no accent hue. The signal colour is the only colour, kept tiny. Highest contrast, easiest on the eyes. |
| **Hero** (stretch, P15 only) | Game feel | Inter + a display face | Dark navy, cyan and gold, from a friend's "Hero Command" mockup. Only as an optional theme plus the existing XP, level and badge widgets. No hero art, no "Commander" greeting, no mission wording by default. Primary must be cyan, not red (a red primary collides with danger, overdue and critical); gold only for XP and streaks. |

**Tidewater** (teal on mint, Tinos + Inter) is the current built look and STAYS as a selectable theme, named "Tidewater (current)" (decision D-3, owner request 2026-11-15). **Classic** (the original navy and copper) stays too: both cost almost nothing because they are only palette data and the fonts already ship.

Every theme has: light and dark sets designed separately, a sidebar set for each, semantic colours, priority and status colours, chart lead plus neutral steps, a signal colour with a written budget, a focus ring, and verified WCAG contrast (4.5:1 text, 3:1 large text, icons, borders).

Users can still set a custom accent on top of any theme (existing contrast-checked picker).

## 3. Phases

### P10 Theme engine (foundation, must land first)

| Task | What | Acceptance |
|---|---|---|
| P10-T01 | `TfPalette` model in `tf_ui`: id, name, light `TfColorSet`, dark `TfColorSet`, sidebar sets, chart tokens, font set, signal rule. Registry of palettes. | One const file per palette; registry lists them; no hard-coded colours outside palettes. |
| P10-T02 | Persisted theme preference `appearance.theme` (id), separate from light/dark/system and from Language. Live switch, no restart. Reset-to-defaults on Appearance does not change the theme. | Provider test (persist, failed write, live change); widget test in the real app. |
| P10-T03 | Appearance screen: theme picker grouped as Recommended (Grove), Calm, Warm, Minimal (Mono), Previous looks (Tidewater current, Classic), with live preview cards (mini Today in light and dark), names, a one-line character each, accessible labels. Accent picker keeps working per theme. | Layout tests at 360 px and 2x text; RTL; a11y sweep; new strings in all 5 locales. |
| P10-T04 | Port the current Tidewater values into the registry as the first palette (proves the engine); then add Grove and Classic. | Existing tests green with Grove as default. |
| P10-T05 | `tool/verify_tokens.py` and a Dart test verify EVERY palette in light and dark (all text, accent, status, priority, chart, sidebar, focus pairs). | Exit 0 for all palettes; failing fixture proves it can fail. |
| P10-T06 | TOKENS.md restructure: one section per palette with the full light and dark tables. | Doc matches the code (a test reads the values). |

### P11 Typography and the other four themes

| Task | What | Acceptance |
|---|---|---|
| P11-T01 | Bundle fonts: Newsreader, Figtree, Fraunces, Instrument Sans (Inter and Tinos already exist). Latin subsets, weights 400, 500, 600, tabular figures kept. Remove unused Tinos only if Classic is dropped. Licences in `fonts/LICENSES.md`. | Added size under about 1.5 MB (prototype: Newsreader + Figtree 502 KB, 267 KB subset). Font load test. |
| P11-T02 | Rupee-sign and symbol fallback: a small Inter subset (`TfSymbols`, 6 KB) placed first in `fontFamilyFallback` for every theme, so the Pakistani rupee sign never shows an empty box. | Glyph test for the currency signs on every font. |
| P11-T03 | Type scale per theme, locale line heights kept (Arabic, Urdu, Chinese rules from P9). Arabic and Urdu stay on Noto Naskh, Chinese on system fonts. | Locale typography tests; overflow sweep. |
| P11-T04 | Add Ember Moss, Kiln, Alpine Ledger, Velvet Graphite palettes (light and dark, sidebars, semantics, chart, signal). Use the values in `docs/design/options-2026-11-15/README.md` and the GPT boards as the starting point; fix every pair that fails. | verify_tokens passes for all; swatch sheets rendered. |
| P11-T05 | Signal colour system: a `signal` token and a written list of where it may appear (today label, now line, in-progress, high priority, one bright moment per screen). Signal as TEXT uses a darker text variant; fills use the fill value. | Source scan test: signal only referenced from the allowed widgets. |
| P11-T06 | Sidebar treatments: light paper rail (Grove), deep rail, dark rail lighter than canvas. Wordmark in the heading font. | Contrast tests; render check. |

### P12 Today dashboard v2 and screen polish

| Task | What | Acceptance |
|---|---|---|
| P12-T01 | Today layout from the owner's mockups: one lead card plus compact stat chips (not four identical icon-in-circle cards), schedule timeline, mini calendar, focus timer ring card, habits dots, projects with progress bars, money overview (only with the Money module). Desktop grid, phone single column, edit mode keeps working. | Dashboard model tests; 360 px and 2x text; RTL; module hidden cases. |
| P12-T02 | Data providers for the missing panels: today's schedule (timed tasks and calendar blocks), mini calendar markers, money summary. Read-only, lazy, with loading, empty and error states. | Provider tests; no drift import in widgets (architecture test). |
| P12-T03 | Priority and status glyphs bigger and clearer (icon plus label, not colour alone); chips and pills restyled per theme. | Colour-not-only tests; a11y sweep. |
| P12-T04 | Finance dashboard and Analytics restructure: one lead card and ranked lists instead of repeated tiles (audit finding). | Existing finance and analytics tests updated deliberately. |
| P12-T05 | Empty states and onboarding visuals use the signal colour as the one bright moment, per theme. | Render check. |
| P12-T06 | **Today layout presets** (friend: "least clutter, simplified"): Simple (tasks only, quick add, one lead number), Balanced (tasks plus a few side panels), Full dashboard (everything). One switch in Settings, Appearance and on the Today Customise menu; the choice is remembered. Default: Balanced. | Preset tests; 360 px and 2x text; RTL; module hidden cases. |
| P12-T07 | Optional **Level and XP** Today widget (compact, off by default unless the game module is on). Reuses the existing game data; never a headline tile. | Widget test; hidden when the game is off. |
| Not included | Greeting headlines, sparkles, trophies, XP as a headline tile, rainbow dots, glows, decorative blobs, leaf or mountain art (all slop per the README). | Review checklist. |

### P13 UX psychology pass (honest versions only)

| Task | What | Acceptance |
|---|---|---|
| P13-T01 | Smart defaults: task form remembers last project and priority; money form remembers last account and category; quick add defaults to due today; focus timer default; templates for first projects. | Tests per form; defaults never overwrite an explicit choice. |
| P13-T02 | Onboarding progress counts real choices already made (language, theme, modules), with a theme choice step that shows the palettes live (ownership). Streaks start at "Day 1". No fake progress. | Onboarding tests; copy review. |
| P13-T03 | Honest loss notices: "last backup N days ago, your data lives only on this device" (with a backup button) and "streak at risk" nudges. Dismissible, never a countdown or guilt wording. | Tests with a fake clock; a11y announce. |
| P13-T04 | Anchoring: amounts shown against budgets and goals ("Rs 5,000 of Rs 40,000"); Overdue and top 3 first on Today. | Display tests with locale digits. |
| P13-T05 | Fewer choices at once: Settings and the task form use progressive disclosure; keep the single Filters sheet pattern. | Layout tests. |
| P13-T06 | Reword the audit's awkward strings (list in `P9-design-audit.md` section f) in all 5 locales. | l10n check; native review flagged. |
| Skip | Fake progress, countdowns, threats, shame buttons, blurred results behind a login. | Written in DECISIONS.md. |

### P14 Verification and ship

| Task | What | Acceptance |
|---|---|---|
| P14-T01 | Theme matrix tests: for each palette, a fast subset of the a11y guideline sweep (contrast, tap targets, labels), the overflow sweep (font metrics differ, Fraunces is wide) and RTL; the full matrix behind the `sweep` tag. | Fast subset adds under about 3 minutes to the gate. |
| P14-T02 | Screenshot candidates: 5 themes x light and dark x 6 screens contact sheets for the owner to approve (goldens stay unbuilt until approved). | PNG set plus index. |
| P14-T03 | Docs: README, user guide (themes), DECISIONS (P10 to P14), STATUS, OWNER-CHECKLIST (device checks per theme). | Doc review. |
| P14-T04 | Final APK, permission and GMS-free checks, size report, before and after images. | Checks pass; APK sent. |

## 4. Order, lanes and gates

1. **Housekeeping (first hour):** merge the options docs (`worktree-agent-ac7e8dd645347d590`) and the summary doc to `main`; remove merged worktrees.
2. **Lane A:** P10 (theme engine). Gate 1.
3. **Lane B (in parallel with A, separate worktree):** P12-T01/T02 data providers and layout using existing tokens only. Merge after Gate 1.
4. **Lane C:** P11 fonts and the four palettes. Gate 2.
5. **Lane D:** P12-T03 to T05 plus P13. Gate 3 and 4.
6. **Lane E:** P14. Final gate and APK.

Rules kept from earlier: at most 2 agents at once, one gate at a time (about 50 minutes each), the coordinator merges and runs the gate, read before write, keep ARB blocks contiguous, regenerate gen files and pseudo-locales after ARB changes.

Estimate: about 6 to 8 gates, roughly one long working day, plus fixes for whatever the gates find.

## 5. Risks

- **Font metrics:** Fraunces and Newsreader are wider than Inter; the overflow sweep per theme is mandatory.
- **Missing glyphs:** the rupee sign is missing from most of the new fonts; the symbol fallback is part of P11-T02.
- **Contrast:** signal colours (tangerine, copper, coral, saffron) fail as text on light; text variants are required.
- **Test churn:** many widget tests pin colours or layout; update deliberately, never loosen.
- **Disk:** about 6 to 9 GB free; remove merged worktrees and build dirs between gates.
- **GitHub Actions** still cannot run (billing), so the local gate is the only check.

## 6. Decisions needed from the owner (defaults in bold)

| ID | Question | Default |
|---|---|---|
| D-1 | Default theme (the most beautiful and liked: Grove, picked by the owner, GPT and a friend) | **Grove** |
| D-2 | Keep the Classic navy and copper theme as an option | **Yes** |
| D-3 | Keep Tidewater teal (the current built look) as an option | **Yes** |
| D-4 | Grove light sidebar | **Paper rail** (green rail stays for dark) |
| D-5 | Money totals animate | **No** (existing rule) |
| D-6 | Theme names shown to users | **Grove, Ember Moss, Kiln, Alpine, Velvet** (translated or kept in English) |
| D-7 | Include a Today schedule panel | **Yes** |
| D-8 | Add the Mono (black and white, least clutter) theme | **Yes** |
| D-9 | Today default layout | **Balanced** (Simple and Full one tap away) |
| D-10 | Hero (game skin) theme | **Later, P15 stretch** |

## 7. Not in this plan

The 7 small census features (Logbook, Daily note, Saved views, Schedule, Heatmap, Statements, Finance analytics), golden screenshot approval, signing keys, real-device checks, native review of translations. They stay in the owner checklist.
