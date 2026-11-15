# TaskFlow plan: P10 to P15, themes, design v2 and the old-version gaps

Date: 2026-11-15. Status: PLANNED, nothing started. Owner said: start tomorrow.

## 1. What the owner asked for

1. Several theme options the user can pick (each a full light set and a full dark set, with its own fonts), not one fixed look.
2. Better colours, fonts, screens and animations, attractive and "unslopped".
3. The richer Today dashboard (from the owner's three dashboard mockups, without the slop).
4. A small UX-psychology pass (smart defaults, real progress, honest loss notices, anchoring, fewer choices).
5. Finish every feature from the old versions that is still missing (the 7 census gaps plus the smaller ones): phase P15.
6. From friends: Grove/evergreen is the favourite; a black and white minimal option; a simpler, less cluttered Today; "just give different theme options in settings"; an optional game-style Hero look (later).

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
| **Etch** (new, from the owner's Etch app; also serves as the black and white minimal option a friend asked for) | Minimal, gritty, warm | Sora + Big Shoulders Display (numerals) | Warm graphite neutrals, ink buttons, ONE ember accent (`#C2410C` light, `#FF7A3D` dark). All pairs already pass WCAG. Tokens in `docs/design/references-2026-11-15/etch/ETCH-THEME.md`. |
| **Hero** (stretch, P16 only) | Game feel | Inter + a display face | Dark navy, cyan and gold, from a friend's "Hero Command" mockup. Only as an optional theme plus the existing XP, level and badge widgets. No hero art, no "Commander" greeting, no mission wording by default. Primary must be teal, cyan or navy, not red (a red primary collides with danger, overdue and critical); gold only for XP and streaks. The mockup's mask resembles a Marvel character: use an original emblem or none (trademark risk). Lavender-grey light background from the owner's light-mode mockup is a good base. |

**Tidewater** (teal on mint, Tinos + Inter) is the current built look and STAYS as a selectable theme, named "Tidewater (current)" (decision D-3, owner request 2026-11-15). **Classic** (the original navy and copper) stays too: both cost almost nothing because they are only palette data and the fonts already ship.

Every theme has: light and dark sets designed separately, a sidebar set for each, semantic colours, priority and status colours, chart lead plus neutral steps, a signal colour with a written budget, a focus ring, and verified WCAG contrast (4.5:1 text, 3:1 large text, icons, borders).

Users can still set a custom accent on top of any theme (existing contrast-checked picker).

## 3. Phases

### P10 Theme engine (foundation, must land first)

| Task | What | Acceptance |
|---|---|---|
| P10-T01 | `TfPalette` model in `tf_ui`: id, name, light `TfColorSet`, dark `TfColorSet`, sidebar sets, chart tokens, font set (three roles: heading, body, numerals), signal rule. Registry of palettes. | One const file per palette; registry lists them; no hard-coded colours outside palettes. |
| P10-T02 | Persisted theme preference `appearance.theme` (id), separate from light/dark/system and from Language. Live switch, no restart. Reset-to-defaults on Appearance does not change the theme. | Provider test (persist, failed write, live change); widget test in the real app. |
| P10-T03 | Appearance screen: theme picker grouped as Recommended (Grove), Calm, Warm, Minimal (Mono), Previous looks (Tidewater current, Classic), with live preview cards (mini Today in light and dark), names, a one-line character each, accessible labels. Accent picker keeps working per theme. | Layout tests at 360 px and 2x text; RTL; a11y sweep; new strings in all 5 locales. |
| P10-T04 | Port the current Tidewater values into the registry as the first palette (proves the engine); then add Grove and Classic. | Existing tests green with Grove as default. |
| P10-T05 | `tool/verify_tokens.py` and a Dart test verify EVERY palette in light and dark (all text, accent, status, priority, chart, sidebar, focus pairs). | Exit 0 for all palettes; failing fixture proves it can fail. |
| P10-T06 | TOKENS.md restructure: one section per palette with the full light and dark tables. | Doc matches the code (a test reads the values). |

### P11 Typography and the other four themes

| Task | What | Acceptance |
|---|---|---|
| P11-T01 | Bundle fonts: Newsreader, Figtree, Fraunces, Instrument Sans, Sora, Big Shoulders Display (TTFs from the Google Fonts repo; Etch ships woff2 which Flutter cannot load) (Inter and Tinos already exist). Latin subsets, weights 400, 500, 600, tabular figures kept. Remove unused Tinos only if Classic is dropped. Licences in `fonts/LICENSES.md`. | Added size under about 1.5 MB (prototype: Newsreader + Figtree 502 KB, 267 KB subset). Font load test. |
| P11-T02 | Rupee-sign and symbol fallback: a small Inter subset (`TfSymbols`, 6 KB) placed first in `fontFamilyFallback` for every theme, so the Pakistani rupee sign never shows an empty box. | Glyph test for the currency signs on every font. |
| P11-T03 | Type scale per theme, locale line heights kept (Arabic, Urdu, Chinese rules from P9). Arabic and Urdu stay on Noto Naskh, Chinese on system fonts. | Locale typography tests; overflow sweep. |
| P11-T04 | Add Ember Moss, Kiln, Alpine Ledger, Velvet Graphite and Etch palettes (light and dark, sidebars, semantics, chart, signal). Use the values in `docs/design/options-2026-11-15/README.md` and the GPT boards as the starting point; fix every pair that fails. | verify_tokens passes for all; swatch sheets rendered. |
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
| P12-T08 | **Scoreboard numerals and segmented ring** (Etch signature): the numerals font role for big figures on Today, money and the focus timer; a segmented progress ring for Today (one segment per item). Used by every theme that defines a numerals font; others fall back to the body font. | Tabular figures test; RTL numerals stay left to right; reduced motion. |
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

### P15 Old-version gaps (owner: "I want all those in")

All screens follow the same rules: a route plus an entry point (the reachability test requires one), a palette command, module enablement (hidden with its module), loading, empty and error states, 360 px and 2x text, RTL, dark theme, a11y labels, new strings in all 5 locales, and the active theme.

| Task | Feature (spec id) | Do | Acceptance |
|---|---|---|---|
| P15-T01 | **Logbook** (S-14, small) | `/logbook` under Tasks: completed tasks, newest first, grouped by local completion day, lazy list. Link from Tasks and a palette command. Read-only query on `tasks.completed_at`; no schema. | Grouped by local day in any `TZ`; archived and deleted rows excluded; 10,000-task budget holds. |
| P15-T02 | **Daily note** (S-04, small) | "Today's note": find or create the note titled with the local date in a "Daily" folder and open the editor. Entry points: Today and the palette. | Creating twice opens the same note; hidden with the Notes module; guarded undo. |
| P15-T03 | **Saved views** (S-12, medium) | Store a named filter (view, project, tag, priority, text) as a device preference list; save, rename, delete, apply from the Filters sheet and the sidebar; decide sync scope (D-11). | A view naming a deleted project falls back to no filter and says so; max count; persistence tests. |
| P15-T04 | **Schedule** (S-20, medium) | A screen of upcoming occurrences of repeating tasks for the next 30 days from the existing occurrence projector, grouped by day, with skip and complete actions that reuse the guarded writes. | Agrees with the projector tests; empty state for no rules; time zone cases. |
| P15-T05 | **Year heatmap** (S-23, medium) | A year heatmap of completions across habits and tasks on Calendar, reusing `year_heatmap.dart`; full year on desktop, horizontal scroll on Android; colours from the theme ramp, counts in a text table fallback. | Counts equal the sum of completions per day; colour-not-only; RTL month order. |
| P15-T06 | **Monthly statements** (S-68, medium) | Monthly statement per account from `StatementBuilder`, as a screen and as PDF and CSV through the export framework (money in minor units, locale digits, Naskh embedded for ar and ur). | Closing balance equals the ledger; export cancel writes nothing; property test across locales. |
| P15-T07 | **Finance analytics** (S-69, large) | Trend screen: net worth over time, category trends, cash flow, from `finance_analytics` in tf_domain. One lead chart, ranked lists, numbers table beside every chart. | Chart numbers equal the table; large-data budget (5 years of transactions); reduced motion. |
| P15-T08 | **Guided tour replay** (S-93, C-53) | A replayable tour with spotlight and step bubbles that handles targets not on screen or hidden by a module; start from Help and from the first run. | Tour never traps focus; Escape exits; works at 2x text and in RTL. |
| P15-T09 | **In-app update check** (S-96) | Replace the disabled button with a real check against a `version.json` (hosting decision D-12); show the result, never download silently; verify SHA256 and hand off to the system installer on Android. | Offline, bad JSON, same version and newer version cases; no network call without the user pressing the button. |
| P15-T10 | **Voice capture** (ST-12) | Real offline speech-to-text capture on Android (decision D-13: sherpa_onnx, model downloaded on demand, not bundled), parsed by the existing capture parser; clear permission and model states. | Engine behind an interface with a fake; permission denied and no model cases; needs a real phone to prove. |
| P15-T11 | **Distraction blocker** (S-50) | Android app blocking while a focus session runs (usage access plus overlay), with an allow-list, an override, and a visible state; Windows stays honest-unavailable. New permissions go through the permission audit (`tool/android_permissions_allowed.txt`). | Capability model tests; permission audit updated deliberately; needs a real phone to prove. |
| P15-T12 | **Coverage and docs** | Update `docs/specs/coverage.txt` and the census manifest to mark these done; user guide; OWNER-CHECKLIST items for T09 to T11 device checks. | `spec_coverage_test` green; no "not built" left for these ids. |

Skipped on purpose: the old-app import conflict screen (S-91; nobody uses the old app).

## 4. Order, lanes and gates

P15 features are independent of the theme work, so two lanes can run side by side from the start. At most 2 agents at once, one gate at a time (about 50 minutes each), the coordinator merges and runs the gate.

1. **Housekeeping (first hour):** merge the options docs (`worktree-agent-ac7e8dd645347d590`) and the summary docs to `main`; remove merged worktrees.
2. **Round 1:** Lane A = P10 (theme engine) and Lane B = P15-T01 to T04 (Logbook, Daily note, Saved views, Schedule). Gate 1 after A, Gate 2 after B.
3. **Round 2:** Lane C = P11 (fonts and the other themes) and Lane D = P15-T05 to T07 (Heatmap, Statements, Finance analytics). Gates 3 and 4.
4. **Round 3:** Lane E = P12 (Today v2 and screen polish) and Lane F = P15-T08 to T11 (tour, update check, voice, blocker). Gates 5 and 6.
5. **Round 4:** Lane G = P13 (UX pass) and Lane H = P15-T12 plus the theme pass over the new P15 screens (each screen in every theme). Gates 7 and 8.
6. **Round 5:** P14 verification (theme matrix, screenshot candidates, docs, final APK). Gates 9 and 10.

Rules kept from earlier: read before write, keep ARB blocks contiguous, regenerate gen files and pseudo-locales after ARB changes, check `git status` for conflicts before a gate, update widget tests deliberately and never loosen them, remove merged worktrees and build dirs between gates.

Estimate: about 10 gates, roughly one and a half to two long working days, plus fixes for whatever the gates find. P15-T09 to T11 are only fully proven on a real phone, so they stay on the owner checklist.

## 5. Risks

- **Font metrics:** Fraunces and Newsreader are wider than Inter; the overflow sweep per theme is mandatory.
- **Missing glyphs:** the rupee sign is missing from most of the new fonts; the symbol fallback is part of P11-T02.
- **Contrast:** signal colours (tangerine, copper, coral, saffron) fail as text on light; text variants are required.
- **Test churn:** many widget tests pin colours or layout; update deliberately, never loosen.
- **Disk:** about 6 to 9 GB free; remove merged worktrees and build dirs between gates.
- **Voice and blocker (P15-T10, T11)** can only be proven on a real Android phone. The speech engine adds native libraries (about 10 to 20 MB per ABI) and a downloadable model; the blocker adds permissions that must pass the permission audit and the GMS-free gate.
- **Update check (P15-T09)** needs a hosted `version.json`; until the owner provides a host, it checks GitHub Releases and shows an honest error offline.
- **Scope:** 12 new P15 tasks plus 5 theme phases is a lot of surface; every new screen must be checked in every theme, so the theme matrix in P14 is mandatory, not optional.
- **GitHub Actions** still cannot run (billing), so the local gate is the only check.

## 6. Decisions needed from the owner (defaults in bold)

| ID | Question | Default |
|---|---|---|
| D-1 | Default theme (the most beautiful and liked: Grove, picked by the owner, GPT and a friend; Etch is the alternative if the owner prefers it) | **Grove** |
| D-2 | Keep the Classic navy and copper theme as an option | **Yes** |
| D-3 | Keep Tidewater teal (the current built look) as an option | **Yes** |
| D-4 | Grove light sidebar | **Paper rail** (green rail stays for dark) |
| D-5 | Money totals animate | **No** (existing rule) |
| D-6 | Theme names shown to users | **Grove, Ember Moss, Kiln, Alpine, Velvet** (translated or kept in English) |
| D-7 | Include a Today schedule panel | **Yes** |
| D-8 | Black and white minimal option | **Etch** (replaces a separate Mono theme) |
| D-9 | Today default layout | **Balanced** (Simple and Full one tap away) |
| D-10 | Hero (game skin) theme | **Later (P16 stretch, after P15)** |
| D-11 | Saved views sync to other devices | **Device only first**, synced later if wanted |
| D-12 | Where `version.json` for the update check is hosted | **GitHub Releases** (a mirror reachable from China can replace it) |
| D-13 | Voice engine | **sherpa_onnx, model downloaded on demand, off by default** |
| D-14 | Distraction blocker on Android | **Build it (usage access plus overlay), sideload only** |

## 7. Not in this plan

Golden screenshot approval (candidates are produced in P14), signing keys and certificates, GitHub Actions billing, real-device checks (sync across 3 devices, notifications with the app closed, foreground service, voice, blocker), native-speaker review of the translations. They stay in `docs/handoff/OWNER-CHECKLIST.md`.
