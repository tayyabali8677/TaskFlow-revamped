# Autonomous run (owner asleep, started 2026-11-15 ~20:15 UTC)

Owner instruction: "Follow this strategy. I'm going to sleep now and I want the work to be finished when I come back." Goal: finish P10 to P15 of `docs/superpowers/plans/2026-11-15-P10-P15-themes-design-and-gaps.md`, put the result on `main`, build and send the final APK, update STATUS. Never ask the owner anything; use the plan's default decisions (D-1 to D-14). Owner-only items (device checks, signing keys, billing, translation review) stay on `OWNER-CHECKLIST.md`.

## Strategy
1. Agents build lanes in worktrees (max 2 at once, `isolation: worktree`, base = tip of branch `ccr-29c55dca-bt1mvo`; each brief tells the agent to verify its base).
2. When a lane reports: `git fetch origin`, merge its branch into the work branch (main tree `/home/user/TaskFlow-revamped`), fix conflicts keeping both sides, regenerate (`flutter gen-l10n` in apps/taskflow, `dart tool/gen_pseudo_l10n.dart`), run `dart tool/l10n_check.dart`, `python3 tool/verify_tokens.py`, `dart format` and `dart analyze --fatal-infos` in tf_ui, tf_domain, tf_data, apps/taskflow, commit, push the work branch. Do NOT wait for a gate before merging the next lane.
3. Full gates run on a SNAPSHOT in a separate worktree so merging never pauses:
   `(tool/gate_snapshot.sh $(git rev-parse HEAD) /tmp/claude-0/gateNN.log &)` then watch `^GATE_RC=`. It pushes the snapshot to `main` only when green and a fast-forward. Only one gate at a time. Gates at: after P10+P11+first four P15 features (batch 1), after batch 2 (P15-T05..T07, P12, P15-T08..T11), after batch 3 (P13, theme pass), final gate after P14.
4. When a gate fails: read `Failing tests`, fix on the work branch, run the failing files, commit, then re-run a snapshot gate. Typical causes: stale `test/support/pseudo_l10n.g.dart` (`dart tool/gen_pseudo_l10n.dart`), tests tapping the Tasks view switch on Android (use `chooseTasksMode` in `test/features/tasks/tasks_mode_support.dart`), a11y scan windows, l10n prefix blocks not contiguous, overflow at 2x text (the fast sweep), stale generated l10n, format after merge.
5. Safety rules: plain commit messages, no AI attribution lines, no model names; never force-push; no PRs; one test process at a time per tree; remove merged clean worktrees (`git worktree unlock` then `git worktree remove`, no force) and build dirs when disk is under 5 GB; the owner allowed deleting `/tmp/dart_test.kernel.*` and `/tmp/flutter_tools.*` dirs older than 180 minutes only.


## Gate watching policy (owner request, 2026-11-15)
Never wait blindly for a gate. Start `tool/gate_watch.sh /tmp/claude-0/gateNN.log` in a Monitor (persistent: false, timeout 3600000) next to every gate: it reports each new failing test within 60 seconds, a progress line every 10 minutes, and DONE. On a `FAIL:` event: (1) note the test, (2) start fixing at once in the MAIN tree (a snapshot gate is unaffected; for a gate running IN the main tree do not edit, wait), (3) check the fix with the failing test files only, (4) if the running gate is under half done, kill it (kill the gate_snapshot.sh chain's PIDs only, never pkill) and restart a snapshot gate on the fixed commit; if it is over half done, let it finish to collect the other failures, then fix them all and re-run once. Prefer verifying fixes with targeted `flutter test <files>` before any full re-run.

## Lane queue (update STATE below as you go)
| Lane | Scope | Plan section |
|---|---|---|
| A | P10 theme engine | P10 (merged) |
| B | P15-T01..T04 Logbook, Daily note, Saved views, Schedule | P15 |
| C | P11 fonts + palettes Ember Moss, Kiln, Alpine Ledger, Velvet Graphite, Etch | P11 |
| D | P15-T05..T07 Year heatmap, Monthly statements, Finance analytics | P15 |
| E | P12 Today v2 (T01..T08: layout, providers, glyphs, finance and analytics restructure, empty states, presets, Level/XP widget, numerals and segmented ring) | P12 |
| F | P15-T08..T11 Guided tour, update check, voice capture, distraction blocker (device-only proof stays on the owner checklist) | P15 |
| G | P13 UX pass (defaults, onboarding progress, honest notices, anchoring, fewer choices, string rewrites) | P13 |
| H | Theme pass: every new P15/P12 screen in all 8 themes (fast overflow and a11y subsets per theme), P15-T12 coverage and docs | P14-T01, P15-T12 |
| I | P14 verification: theme matrix tests, screenshot candidates, docs (README, user guide, DECISIONS, STATUS, OWNER-CHECKLIST) | P14 |
Then: final snapshot gate, final APK (`flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols` with `GRADLE_OPTS="-Dorg.gradle.parallel=false -Dorg.gradle.workers.max=1"`, `ANDROID_HOME=/root/android-sdk`; `dart tool/check_android_permissions.dart <merged manifest>` (new blocker permissions must be added to `tool/android_permissions_allowed.txt` deliberately) and `dart tool/check_gms_free.dart --manifest <merged manifest> --lock apps/taskflow/pubspec.lock`), copy arm64 to `release-apk/` (git-excluded), send with `SendUserFile`, final STATUS update on `main`, delete the hourly trigger, remove the gate worktree (`git worktree remove /home/user/gate-wt`), final summary to the owner.

## STATE (coordinator updates this)
- 20:42 UTC: gate96 (P10) GREEN, on main at 6a0d532. Lane C (P11) merged into the work branch (no gate yet). Lane B (P15-T01..T04, agent af1d2b4853d2b911f) and lane D (P15-T05..T07, agent a8e8aae32cbc7e8c3) running. Next: when B reports, merge it, then run snapshot gate 97 (P11 + B) with tool/gate_snapshot.sh and tool/gate_watch.sh. Then launch lane E (P12) when a slot frees, then F (P15-T08..T11), G (P13), H (theme pass), I (P14). Note for H: Appearance page is long with 8 theme cards: add a 2-column grid on desktop.
- 00:45 UTC 16 Nov: gate97 failed (6 language_settings tests, Appearance page longer; fixed). Lanes B, D and E (P12 Today v2) merged into the work branch (head after E merge 50c45da). Gate98 runs on 0b36fe8 (P10, P11, B, D). Lane F (P15-T08..T11, agent a8a17c2ff9f811d46) running. Next: when gate98 is green it pushes main; then gate99 on the head with E and F; then lanes G (P13), H, I.
- 16 Nov revised plan (fewer gates): gate98 (running) -> merge F+G, launch H right after -> pre-check in the main tree (settings, a11y, router, l10n, hardening -x sweep) -> gate99 on F+G+H -> lane I -> final gate, with the APK build started alongside it (GRADLE_OPTS single worker) -> send arm64 on green. Gate100 dropped. After each merge remove build dirs; keep ~/.gradle. Resume stopped agents with SendMessage at once.
- 02:20 UTC 16 Nov: gate99 GREEN, main at bd93c12 (P10, P11, B, D, P12). Lanes F (P15-T08..T11) and G (P13) merged into the work branch. Lane H (theme pass, P15-T12, docs; agent a90ec0df6a7539763) running. Next: pre-check, gate100 on the F+G head (parallel with H), then merge H, lane I (STATUS, OWNER-CHECKLIST final), final gate with APK build alongside.
