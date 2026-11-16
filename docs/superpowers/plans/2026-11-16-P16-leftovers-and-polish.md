# P16: leftovers and polish

Date: 2026-11-16. Everything the P10 to P15 run left out on purpose. Owner decision: "Do all this in p16". Rules as in docs/handoff/AUTONOMOUS-RUN.md (snapshot gates, live watcher, main only on a green gate, owner is not asked anything).

## Lanes

| Lane | Scope |
|---|---|
| J Finance and Calendar depth | Heatmap: focus-minutes metric and a period picker (S-23). Finance trends: savings rate, projected month-end spend, top merchants, daily pattern, month comparison UI, category drill-down, trends export (S-69). Statements: as-recorded basis, month comparison, print layout (S-68). A first-day-of-week setting (Settings, Language and region) used by Calendar, the heatmap and the week views, so they never disagree. |
| K Today, capture, settings, blocker, voice | Today: now-line ticker (per minute, off under reduced motion), tappable mini-calendar days, planned focus sessions on the schedule (smallest data model that works; schema change only if needed, with migration and tests). Quick capture opened from Today defaults to due today. Starter templates for first projects. Settings: fewer choices up front (progressive disclosure, nothing removed). Blocker: schedule-linked blocking. Voice: models for zh, es, ar, ur where sherpa_onnx has a streaming model (on demand, pinned SHA-256, same consent flow); say plainly where none exists. |
| L Polish and Hero | Hero theme (ninth palette, stretch D-10, from docs/design/references-2026-11-15/, light and dark, contrast verified, TOKENS.md, verify_tokens.py). FAB hides on scroll, predictive back, strike-through sweep on completed titles. Screenshot sets for all themes. |
| M Rename | `copper*` to `accent*` across the code (mechanical, alone, last, after J, K, L are merged). |

## Order
J and K in parallel, then L, then M. Gate after J and K are merged (gate A), final gate after L and M. Then the APK. The full overflow sweep (tag `sweep`) is run once on the final head and its failures are fixed.

## Not in P16
Owner-only items stay on docs/handoff/OWNER-CHECKLIST.md (real-device voice and blocker checks, translation review, signing keys, GitHub Actions billing, golden approval, publishing version.json).
