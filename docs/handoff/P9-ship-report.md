# P9 ship report

Written 2026-11-10. For each P9 gate: what it checks, the evidence, and whether it was verified headless (in the build container, no device) or still needs a device or the owner. Nothing here has run in CI: GitHub Actions billing blocks runners, so every result is from the local gate (`tool/gate.sh`) or a local command.

**Verdict:** the app is not ship-ready until the owner items in `OWNER-CHECKLIST.md`, section "Before v1", are done. Headless gates pass; device behaviour, native-speaker translation quality, signing and CI are unproven.

| # | Gate | State | Verified |
|---|---|---|---|
| 1 | Localisation checker | Done, in `tool/gate.sh` | headless |
| 2 | Accessibility sweep | On branch, see audit.md | headless; manual passes need devices |
| 3 | RTL tests | Done | headless; look and feel needs a reader |
| 4 | Performance budgets | Done | headless; device frame timing not measured |
| 5 | GMS-free and permission gates | Done | local build and checks |
| 6 | Release workflows | Written, never run | not verified |
| 7 | Release APK | Built and checked locally | build and static checks; not installed |
| 8 | Golden tests | NOT built | n/a |
| 9 | Text-scale sweep | Pending (another agent) | n/a |

## 1. Localisation checker

`tool/l10n_check.dart` (logic in `packages/tf_domain/lib/src/l10n/`) compares every `app_<locale>.arb` with `app_en.arb`: same keys, placeholders and types, plural and select variables, per-language plural categories (Arabic needs one, two, few, many, other), `@@locale`, ICU syntax, unused keys. Five locales: en, ur, zh, ar, es, 5,986 keys each. It runs inside `tool/gate.sh` ("l10n translations" step) and exits 1 on any error. Evidence: the gate step, plus per-language tests `l10n_{test,ur_plural,zh,ar,es}_test.dart`, `l10n_conventions_test.dart` and `no_hardcoded_text_test.dart`.

Limits: the checker proves structure, not translation quality. All four non-English languages are **machine translated and unreviewed** (`docs/i18n/review-*.md`). The hard-coded-text scan matches Latin letters only. Pseudo-locale ARBs can be generated (`--write-pseudo`) but no test renders every screen with them.

## 2. Accessibility sweep

Done on a separate branch: audit of every screen, fixes (decisions P9-A1 to P9-A7 in `DECISIONS.md`), an a11y test suite with `apps/taskflow/test/a11y/allowlist.txt` (empty), and `docs/a11y/manual-checklist.md`. **On branch, see `docs/a11y/audit.md`** (the file is not on this branch until merged).

Known gap: whiteboard has no text alternative (P9-A7). Needs devices: Narrator on Windows and TalkBack on Android passes by a person (owner checklist).

## 3. RTL tests

`apps/taskflow/test/rtl/` renders screens in Arabic and Urdu; `rtl_directional_test.dart` fails on physical left/right geometry not in `rtl_allowlist.txt`. Decisions P9-R1 to P9-R5. Verified headless: no overflow or exceptions, mirrored order, bidi isolates. Not verified: whether the result reads naturally to an Arabic or Urdu reader. Known exception: the Gantt time axis is not mirrored (P9-R2). PDFs: Arabic and Urdu join and run right to left but are not shaped to print standard (P9-F4).

## 4. Performance budgets

`docs/handoff/P9-perf-budgets.md`. A 10,000-task, 20,000-ledger-row, 2,000-note database is generated from a fixed seed; query budgets and lazy-list tests (only a screenful of rows built, also after scrolling) are failing tests in the gate. Reference run: every query between 6 ms and 270 ms against ceilings of 3 to 20 s; Tasks screen first frames 2.7 s on 10k tasks. This closes census gap ST-11 / T45-h.

Finding, not fixed: migrating a large schema v1 database takes 53 s (two backfill steps). A v9 database upgrades in well under a second. The test for it is tagged `large` (run `tool/gate.sh --large`). Not measured: low-end Android frame timing, memory, cold start on a device.

## 5. GMS-free and permission gates

- `tool/check_no_gms.sh` (Dart lock file and, when the SDK exists, the Gradle graph), `tool/check_gms_free.dart` (a built APK or manifest), `tool/check_android_permissions.dart` against `tool/android_permissions_allowed.txt`, `tool/check_msix_identity.dart` (identity, version, capabilities, publisher).
- Result on the locally built APK: no Google Play Services or Firebase artifacts, 10 permissions, all on the allow-list.
- The MSIX check is covered by tests (`apps/taskflow/test/release_tools/`); no MSIX was built or signed for this report.

## 6. Release workflows

`.github/workflows/release-android.yml` and `release-windows.yml` (tag `vX.Y.Z`), `tool/release.dart` (bump, tag), pre-update backup in the app, `docs/release/{CHECKLIST,ROLLBACK,PRIVACY}.md`. **They have never run**, because GitHub Actions billing blocks runners, so signing, the checksum step, the appinstaller and the emulator smoke job are unexercised. Without the owner's secrets they would only produce unsigned artifacts that are not published. Verified headless: the tool and workflow-adjacent scripts through unit tests.

## 7. APK

A debug-signed release APK of `main` at e3c42d4 was built locally: arm64 36 MB, armeabi-v7a 35 MB, x86_64 38 MB (STATUS, 2026-11-09). GMS-free and permission checks passed on it. It has not been installed or run on a device or emulator in this work. The build predates the language selector commit (7a88e66); rebuild before any device test.

## 8. Golden tests: NOT built

Golden (screenshot) tests need an owner approval flow (who approves, how a changed image is accepted) that has not been decided. Candidate images have not been generated. `docs/release/CHECKLIST.md` mentions goldens "approved by the owner and enforced"; that cannot be true yet.

## 9. Text-scale sweep: pending

The 2x text and pseudo-locale sweep (P9-T06) is with another agent. Earlier hardening covered 360 px at 2x text for P1 screens only. Result will be added when it lands.

## Other open items

- Notification text uses the device language, not the chosen one (P9-N1). Some title sorts still use `toLowerCase`.
- Census gaps T45-a to T45-g are not built (`P7-census.md`).
- Device-only, never run: Windows toast with the app closed, Android exact alarms, foreground service, 3-device sync, Android IME in the notes editor, FTS5 search on both platforms, Chinese fonts, Arabic and Urdu mark clipping (OWNER-CHECKLIST sections J to U).
- Line heights per script (P9-F3) and the Chinese font fallback (P9-F2) are starting values that need a look on real screens.
