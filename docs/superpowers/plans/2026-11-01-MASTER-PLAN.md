# Master build plan, P0 to P9

Adopted 2026-11-01. The owner is away and asked for everything buildable to be built autonomously and merged to `main`. This file is the index and the rules. The detail lives in the phase plans.

| Phase | Plan | Tasks |
|---|---|---|
| P0 Scaffold and import | [`2026-11-01-P0-scaffold-import.md`](2026-11-01-P0-scaffold-import.md) | P0-T00..T33 |
| P1 Daily driver, P3 Time | [`2026-11-01-P1-P3-daily-driver-time.md`](2026-11-01-P1-P3-daily-driver-time.md) | P1-T01..T25, P3-T00..T19 |
| P2 Sync proof | [`2026-11-01-P2-sync.md`](2026-11-01-P2-sync.md) | P2-T01..T18 |
| P4 Habits, P5 Notes, P6 Money | [`2026-11-01-P4-P6-habits-notes-money.md`](2026-11-01-P4-P6-habits-notes-money.md) | P4-T01..T18, P5-T01..T14, P6-T01..T21 |
| P7 Extended, P8 Retirement, P9 Ship-ready | [`2026-11-01-P7-P9-extended-ship.md`](2026-11-01-P7-P9-extended-ship.md) | P7, P8, P9 |

Where a phase plan disagrees with a frozen spec (`docs/specs/00-04`, `docs/design/TOKENS.md`), the spec wins and the deviation is written to `docs/handoff/DEVIATIONS.md`.

## Order

P0 -> P1 -> P2 -> P3 -> P4 -> P5 -> P6 -> P7 -> P8 -> P9, as ROADMAP §2 says. Inside a phase, independent lanes run in parallel (for P0: tf_ui components, importer, app scaffold). A phase's lane may start once the lanes it depends on have merged.

## How a task gets built

1. A coding agent takes one task (or one small group of tasks in the same package) in its own git worktree, on a branch off the latest `main`.
2. It writes the tests first, then the code, then runs the gate:
   - `dart format --set-exit-if-changed` on changed packages
   - `flutter analyze --fatal-infos` / `dart analyze --fatal-infos`
   - every test in every package it touched, plus `python3 tool/verify_tokens.py` if colours changed
   - regenerated code committed (Drift, l10n)
   - run `dart pub get` (or `flutter pub get`) in the package BEFORE `dart format`. The formatter picks its style from the package's language version in `.dart_tool/package_config.json`; without it, it applies the new tall style and rewrites files the project formats in the old style, which fails CI's format check. Never commit format-only churn: if `format --set-exit-if-changed` fails on files you did not touch, you skipped `pub get`.
3. A separate audit agent reviews the diff against the task's acceptance criteria and the specs: correctness, sync columns on new tables, no `double` money, `LocalDate` for dates, no `drift` import in widgets, every string through `context.l10n`, design rules in `docs/design/README.md` ("Do not copy from the images").
4. The coordinator merges to `main` only when the gate is green on the merged result, then pushes. The gate is `tool/gate.sh` (format, analyze and test every package, stops on the first failure, exit code non-zero on any problem); push only as `tool/gate.sh && git push ...`. Two lanes that are each green can still fail together (the recurrence lane's local-only store tripped the organisation lane's new physical-delete scan), so the gate runs on the MERGED tree every time.

Concurrency rule: the build box has 4 cores. When several lanes run at once, each lane runs only analyze, a format check on its changed files and the tests it added or touched (one test process at a time); the coordinator alone runs `tool/gate.sh`, on the merged tree, one merge at a time. Four lanes each running the full suites pushed the load average to 15 and nothing finished. Timing tests take the best of several runs, never a single sample.

Nothing is marked done that was not run. What cannot run in a headless Linux container (Windows, Android devices, notifications with the app closed, real 3-device sync, the 14-day use criteria) goes to `docs/handoff/OWNER-CHECKLIST.md` with exact steps.

## Scope change, 2026-11-02: the old app has no real data

The owner confirmed nobody uses the old web app, including them. See `docs/handoff/DECISIONS.md`. In every phase plan, **skip** these tasks and parts: importer/exporter mappers for new tables, reconciliation against the old app's math, P8 (old-app retirement; keep a plain full-backup check), the localStorage dump script (P7-T44), and anything whose rationale is "so the old app keeps working". **Keep** everything else: the product scope (the specs and design references are the contract), sync, time, habits, notes, money, extended features, translations, accessibility, release. Old-app behaviour is no longer binding; follow the specs and the images.

## Owner decisions taken by default

Each phase plan has its own decision list with defaults. Agents take the default and log it in `docs/handoff/DECISIONS.md`. The ones that change frozen specs and need an explicit owner OK before they ship as final:

- P2: deterministic `task_tags.id`, amends 04-SYNC-READINESS §7 (recorded in a new spec, frozen file untouched).
- P2: P2 sync scope widened from tasks and projects to the whole task domain.
- P2: task number prefix collisions. Measured at about 1 in 64 per device pair; the fix changes the frozen `<2hex>-<n>` format (see `docs/handoff/DECISIONS.md`). It must land before sync ships.
- P6: reconcile against the old app's recomputed balance, not its stored balance field (the stored field is corrupted by `contributeToGoal`).

## Owner-only gates

- Device checks (Windows install, notifications with the app closed, native file pickers, the Android build).
- Fix GitHub Actions billing so CI can run.
- Each phase's exit: the owner uses the new app for that area daily and finds nothing missing.
- Signing keys for MSIX and APK releases (P9).
