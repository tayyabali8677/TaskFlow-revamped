# TaskFlow

A local-first personal operating system for **Windows** and **Android**, built in Flutter. Tasks, calendar, habits, focus, notes, money and goals in one app that keeps your data on your devices, works offline, and can sync between your own devices without a server or account.

TaskFlow is a ground-up rebuild of the original [TaskFlow](https://github.com/tayyabali8677/taskflow) (Next.js / React / Capacitor). The original repository is read-only reference material and stays untouched; in this repo "the old app" means that one.

Where things stand today is in [`docs/handoff/STATUS.md`](docs/handoff/STATUS.md). Ship-readiness evidence is in [`docs/handoff/P9-ship-report.md`](docs/handoff/P9-ship-report.md). The plan is [`docs/ROADMAP.md`](docs/ROADMAP.md).

**Not yet released.** There is no published version. A debug-signed APK has been built locally, nothing has been signed for release, and several things have never run on a real device (see "What is not verified" below).

---

## For users

A short guide to using the app is in [`docs/user-guide.md`](docs/user-guide.md).

### What it does, by phase

| Phase | What you get |
|---|---|
| P0 | App shell for desktop (sidebar) and Android (bottom bar), Today on real data, import from the old app's export, backup and restore |
| P1 | Tasks (smart views, filters, grouping, sorting, bulk actions, undo), task form and quick capture, task detail, Inbox triage, Projects, Areas, Tags, recurrence, reminders, search and command palette |
| P2 | Sync between your own devices: shared folder (Windows), same Wi-Fi, encrypted with a pairing code. Field-level merge, no data loss by design |
| P3 | Calendar (week and month), Daily plan, Energy zones, Tasks as list, board and table, natural-language capture, focus timer with history and a floating bar, Android foreground service for a running session |
| P4 | Habits (streaks, challenges, skip, backfill), Routine, Wellness (mood, sleep, gratitude, water, steps), Goals with key results, Milestones, Daily ritual, Weekly review |
| P5 | Notes (rich editor, folders, tags, versions, links, full-text search), Reading list, Templates |
| P6 | Money: accounts, transactions, transfers, budgets, savings goals, debts, receipts, dashboard. Money is stored as integer minor units and the ledger is append-only (correct, reverse, void) |
| P7 | Custom fields, people and votes, Eisenhower matrix, sprints, Gantt timeline, mind map, dependencies, whiteboard, knowledge graph, analytics, automations, RPG progression, configurable Today dashboard, Student mode, onboarding, distraction blocker, voice capture, PDF and other print outputs |
| P9 | Five languages, language and number-format selector, right-to-left layout, accessibility pass, large-data budgets, release pipelines |
| P10, P11 | Eight colour themes, each with its own light and dark set and fonts: Grove (default), Alpine Ledger, Velvet Graphite, Ember Moss, Kiln, Etch, Tidewater and Classic. Pick one in Settings, Appearance or during setup; light, dark or system and an accent colour apply on top |
| P12 | Today v2: one lead card with a segmented ring, schedule, focus timer, mini calendar, habits, projects and money panels, and three layouts (Simple, Balanced, Full dashboard) plus Custom |
| P13 | Smart defaults in the forms, setup that counts real choices, an honest backup-age notice, streaks from Day 1, amounts shown against budgets, fewer choices up front |
| P14 | Theme pass: every new screen checked in all eight themes, light and dark (layout at 360 px and 2x text, contrast, labelled controls) |
| P15 | The old app's missing features: Logbook, Today's note, Saved views, Schedule, year heatmap, monthly statements (PDF and CSV), finance trends, a guided tour, an update check, offline voice input (Android, English, model downloaded on request) and app blocking during focus (Android) |

P8 (old app retirement) was dropped: the old app holds no real data.

### Languages

English, Urdu (اردو), Simplified Chinese (简体中文), Arabic (العربية) and Spanish (Español). Choose one under Settings, Language and number format, or follow the system language. **Urdu, Chinese, Arabic and Spanish are machine translations that no native speaker has reviewed yet.** Arabic and Urdu lay out right to left. See [`docs/i18n/`](docs/i18n/).

### What is not built

Every item of the census in [`docs/handoff/P7-census.md`](docs/handoff/P7-census.md) is built (the T45 items in P15). Still missing:

- Parts of the newer screens (no Logbook date range or export, today's note only, no reordering or syncing of saved views, a fixed 30-day Schedule, no period comparison in finance trends); see the end of [`docs/user-guide.md`](docs/user-guide.md).
- Voice input in languages other than English, and on Windows. Website blocking, and app blocking on Windows.
- The optional game-style Hero theme (later).
- Web is not a target, and golden (screenshot) tests are not built (candidates for approval are in `docs/screenshots/p12/` and `docs/screenshots/p14/`).

### What is not verified

Headless tests pass for everything above. These have **never run on a real device**: Windows toast with the app closed, Android exact alarms, the Android focus foreground service, sync across three devices, Android IME in the notes editor, FTS5 search on both platforms, Chinese fonts on device, TalkBack and Narrator, voice recognition and app blocking on an Android phone, the update check against a real release, and the eight themes on a real screen. The list is in [`docs/handoff/OWNER-CHECKLIST.md`](docs/handoff/OWNER-CHECKLIST.md).

---

## For contributors

### Requirements

- Flutter **3.47.9** stable (Dart 3.13.7). Pinned in [`docs/TOOLCHAIN.md`](docs/TOOLCHAIN.md) and in the CI and release workflows.
- Android: the Android SDK and a JDK, to build an APK (`ANDROID_HOME` set).
- Windows: Windows 10 or later with Visual Studio's C++ desktop workload to build the app and MSIX.
- Python 3 (token contrast check in the gate).

### Build and run

```bash
cd apps/taskflow
flutter pub get
flutter run -d windows        # or an Android device or emulator
flutter build apk --release   # Android; debug-signed unless the release keystore is configured
```

Generated code (Riverpod, Drift, `gen-l10n`) is committed. After changing an ARB file run `flutter gen-l10n` in `apps/taskflow`.

### Test: the merge gate

```bash
tool/gate.sh            # design tokens, format, analyze and test every package, l10n checker, app
tool/gate.sh --large    # also the tests tagged "large" (large-database migration, about a minute)
```

It runs with the `Asia/Karachi` time zone by default (`--tz ZONE` to change). Run it before every push to `main`. Flutter must be on `PATH`. GitHub Actions has never run for this repo (billing blocks runners), so the local gate is the only check.

Other checks:

```bash
dart tool/l10n_check.dart                 # all five ARB files against English
tool/check_no_gms.sh apps/taskflow        # no Google Play Services or Firebase
dart tool/check_gms_free.dart             # same, against a built APK
dart tool/check_android_permissions.dart  # permissions against tool/android_permissions_allowed.txt
dart tool/check_msix_identity.dart        # MSIX identity and manifest
```

### Release

Releases are tagged `vX.Y.Z` and built by `.github/workflows/release-android.yml` and `release-windows.yml`. Nothing has been released or run in CI.

- [`docs/release/CHECKLIST.md`](docs/release/CHECKLIST.md): the step list, including one-time owner setup (keystore, certificate, secrets).
- [`docs/release/ROLLBACK.md`](docs/release/ROLLBACK.md): rolling back a bad release.
- [`docs/release/PRIVACY.md`](docs/release/PRIVACY.md): privacy statement (needs contact and date filled in).
- `dart tool/release.dart bump|tag` keeps the pubspec version, MSIX version and changelog together.

### Repository layout

```
apps/
  taskflow/       The Flutter app: features, routing, DI, shells, platform code, l10n ARBs.
packages/
  tf_domain/      Pure Dart rules: money, dates, HLC, recurrence, parsing, search folding, collation, formatters, export layouts.
  tf_sync/        Pure Dart sync engine: field-level merge, simulator, crypto, transports' protocol.
  tf_data/        Drift schema (v10), repositories, sync enforcement, backup and restore, exporters, large-data generator.
  tf_import/      Reader, mappers and pipeline for the old app's export, with reconciliation.
  tf_ui/          Design system: tokens, theme, components, fonts, overlays, task row.
docs/
  ROADMAP.md      The plan.     specs/  The frozen specification.     design/  Reference images and TOKENS.md.
  handoff/        STATUS, DECISIONS, DEVIATIONS, OWNER-CHECKLIST, per-phase progress, ship report.
  release/        Release checklist, rollback, privacy.     i18n/  Glossaries and review notes per language.
  superpowers/    Master plan and per-phase plans.
tool/             gate.sh, l10n_check.dart, release.dart, check_* gates, large-database generator.
```

### Architecture

| Layer | Choice |
|---|---|
| Framework | Flutter |
| State | Riverpod 3, code generation, `AsyncNotifier` |
| Database | Drift over SQLite |
| Routing | GoRouter, `StatefulShellRoute.indexedStack` |
| Domain | `tf_domain`, pure Dart, no Flutter imports |
| Data | `tf_data`, the only thing features call for persistence |
| Design system | `tf_ui`, no business logic |

Widgets never touch Drift, and a feature never imports another feature (enforced by tests and lint). Non-negotiables: money is integer minor units; `LocalDate` is a distinct type from `DateTime`; derived values (balances, streaks, XP) are computed, not stored; money records are immutable; deletion is soft.

### Specification

Frozen; changed only by explicit owner decision. Read in order: [`00-STAGE-A-DECISIONS`](docs/specs/00-STAGE-A-DECISIONS.md) (targets, architecture), [`01-SCREEN-INVENTORY`](docs/specs/01-SCREEN-INVENTORY.md) (96 screens), [`02-COMPONENT-INVENTORY`](docs/specs/02-COMPONENT-INVENTORY.md), [`03-OVERLAYS-RESPONSIVE-PLATFORM`](docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md), [`04-SYNC-READINESS`](docs/specs/04-SYNC-READINESS.md). Decisions made during the build are in [`docs/handoff/DECISIONS.md`](docs/handoff/DECISIONS.md), deviations from the spec in `DEVIATIONS.md`.

### Platform decisions

Windows and Android are both first-class. Windows ships as MSIX with real native notifications. Working data lives in app-managed storage; user-chosen paths are for export and backup only. Reminders are local notifications (no Google Play Services, so the app works where those are unavailable).
