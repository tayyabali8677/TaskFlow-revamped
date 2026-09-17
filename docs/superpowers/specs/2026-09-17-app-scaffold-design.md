# App scaffold: `apps/taskflow` + `tf_ui`

Date: 2026-09-17
Status: **Approved, ready for implementation planning**

> **Amendment, 2026-09-17 (from `docs/ROADMAP.md`, P0):** this scaffold also sets up localisation. Every user-facing string goes through ARB files and `context.l10n` from the first widget, English only; the other four languages are translated in P9. Add `flutter_localizations` and `intl` to `apps/taskflow`, `l10n.yaml`, and `lib/l10n/app_en.arb`. The shell's destination labels and Today's strings are the first entries. This spec is one of three making up P0 — the importer with backup, and the notification spikes, are separate specs.

## 1. Why this spec exists, and what it deliberately excludes

"Finish Phase 0" is four largely independent pieces: finishing the data layer (remaining ~35 tables and their repositories, migration testing), this app scaffold, the Windows notification spike, and the distraction-blocker/voice-capture spike. Cramming all four into one spec would hide the seams between them, so this spec covers **only the app scaffold** — the other three get their own spec → plan → build cycle later, each starting fresh from `superpowers:brainstorming`.

Explicitly **not** in scope here, even though some of it was discussed while shaping this spec:

- The remaining ~35 tables, their repositories, or migration testing (`tf_data` continues to grow independently of this spec).
- Real Windows notifications or MSIX code signing/store publishing — this spec only proves the MSIX *build* pipeline works, per §7.
- The distraction blocker or voice capture (`ST-12`).
- `S-01` Today's full polished design (widgets, stats, the customizable dashboard from `EX-01`) — this spec wires Today to **real data**, not the finished visual design. See §6.
- Golden tests against reference images — the chain of authority in `docs/design/README.md` is explicit that golden tests run against an *approved* Flutter build, and nothing built here is visually locked in yet.
- Live Android device/emulator verification in this session — build + analyze only, per §8.

## 2. Package layout

```
apps/taskflow/
  lib/
    main.dart                    — bootstrap: open DB, ensure device row, runApp
    src/
      app.dart                   — MaterialApp.router, wires tf_ui's theme
      router/
        app_router.dart          — GoRouter, one StatefulShellRoute.indexedStack
      shell/
        app_shell.dart           — picks desktop vs Android chrome by platform
        desktop_shell.dart       — expanded/collapsed sidebar (SH-01 / SH-02)
        android_shell.dart       — bottom nav + FAB + "More" sheet (SH-03)
      di/
        providers.dart           — Riverpod providers, see §5
      features/
        today/
          today_screen.dart      — real data, plain layout, see §6
        inbox/ tasks/ calendar/ projects/ habits/ focus/ notes/ finance/
        analytics/ automations/ settings/
          <feature>_screen.dart  — placeholder content, chrome/nav proven only
  test/
    shell/app_shell_test.dart
    features/today/today_screen_test.dart
  windows/                       — flutter create scaffold
  android/                       — flutter create scaffold
  pubspec.yaml                   — path deps on tf_domain, tf_data, tf_ui;
                                    go_router, flutter_riverpod, riverpod_annotation,
                                    path_provider, sqlite3_flutter_libs, msix (dev)

packages/tf_ui/
  lib/
    src/
      theme/
        color_scheme.dart        — TOKENS.md §1–§6
        text_theme.dart          — TOKENS.md §7, google_fonts Tinos + Inter
        spacing.dart             — §8
        radius.dart              — §9
        elevation.dart           — §10
        focus_ring.dart          — §11
      components/                — all 22 from F-02-core-components.png, see §4
    tf_ui.dart                   — barrel export
  test/
    theme/
    components/                  — one test file per component
```

## 3. Shell and routing architecture

**One `GoRouter` route tree, `StatefulShellRoute.indexedStack`, with all 12 destinations as branches regardless of platform:** Today, Inbox, Tasks, Calendar, Projects, Habits, Focus, Notes, Finance, Analytics, Automations, Settings. This matches the resolved IA (`00-STAGE-A-DECISIONS.md` §2.2, revision 4) exactly: one set of destinations, two presentations — never two independent navigation structures that can drift apart.

`AppShell` is the single entry widget. It branches on **platform**, not window width — the IA resolution deliberately differentiates by platform (Android promotes Focus; desktop doesn't need to, it has room for everything), so branching on width instead would contradict a decision already made.

- **`DesktopShell`** — full sidebar with all 12 items, expanded (labels) or collapsed (icon-only with hover tooltip) per `SH-01`/`SH-02`. Collapse state is local UI state for this pass, not persisted.
- **`AndroidShell`** — bottom nav with Today, Tasks, Calendar, Focus, plus a "More" item per `SH-03`. "More" is not a content screen with its own data — it opens a sheet listing the other 8 destinations (Inbox, Projects, Habits, Notes, Finance, Analytics, Automations, Settings) as menu items, each navigating to the same routes the desktop sidebar reaches directly.

Every destination except Today (§6) renders a plain placeholder screen for this pass — the point is proving the shell and routing work end-to-end, not building nine more screens' worth of content.

## 4. `tf_ui` scope

All 22 components from `foundations/F-02-core-components.png` are built in this pass, per your explicit choice over the narrower "just what the shells need" option:

1. Primary / Secondary / Tertiary buttons
2. Destructive button
3. Icon button
4. Text field
5. Search field
6. Text area
7. Checkbox
8. Radio button
9. Toggle
10. Select / dropdown
11. Tabs
12. Segmented control
13. Chip / tag
14. Navigation item (top / sidebar / bottom variants, since the shells need all three)
15. Tooltip
16. Badge
17. Validation message
18. Status indicator

(18 named items above cover the 22 states/variants F-02 documents — several, like buttons and nav items, have multiple sub-variants counted separately on the board itself.)

Theme (`ThemeData`/`ColorScheme`/`TextTheme`) is generated directly from `TOKENS.md` §1–§11, using `google_fonts`' `GoogleFonts.tinos()` and `GoogleFonts.inter()` per §7's note that both need an exact version pinned.

## 5. Data wiring and dependency injection

**New in `tf_data`, needed before any provider can work:** `DeviceProvisioning`, a small helper that on first launch generates a `DeviceId` and writes the `device` row (`label`, `platform`, `createdAt`), and on later launches reads the existing row back. Nothing today does this outside tests — `Fixture.installDevice()` is test-only. This is sync-layer logic, not app logic, so it belongs in `tf_data` alongside `SyncContext` and `TombstoneService`, not duplicated into the app.

**Riverpod providers** (`apps/taskflow/lib/src/di/providers.dart`, code-generated per Stage A's "Riverpod 3, code generation, `AsyncNotifier`"):

| Provider | Produces |
|---|---|
| `databaseProvider` | `TaskFlowDatabase`, opened against a real platform connection |
| `deviceProvider` | This install's `DeviceId`, via `DeviceProvisioning` |
| `syncContextProvider` | `SyncContext`, built from `deviceProvider` |
| `tombstoneServiceProvider` | `TombstoneService` |
| `taskRepositoryProvider` | `TaskRepository` |
| `areaRepositoryProvider` | `AreaRepository` |
| `projectRepositoryProvider` | `ProjectRepository` |
| `subtaskRepositoryProvider` | `SubtaskRepository` |
| `tagRepositoryProvider` | `TagRepository` |
| `taskTagRepositoryProvider` | `TaskTagRepository` |

`databaseProvider` needs two dependencies new to `apps/taskflow` specifically (not `tf_data`, which stays deliberately connection-agnostic — see its own `database.dart` doc comment): `path_provider`, to resolve the app-managed storage path (Stage A: working data is never user-chosen), and `sqlite3_flutter_libs`, for Android's native SQLite binary.

## 6. Today screen: real data, plain layout

Scope is deliberately split:

- **New query on `TaskRepository`:** `listDueOrOverdue(LocalDate today)`. Does not exist yet — today the repository only offers `listForProject`.
- **`today_screen.dart`** renders that query's result as a simple live list. Real database, real tasks, correctly filtered by due date — but plainly styled, not `S-01`'s full multi-widget layout (stats tiles, schedule, quick add, habits strip).
- Matching `S-01`'s actual visual design, and building `EX-01`'s customizable dashboard, are separate future work building on this data layer.

## 7. MSIX packaging and CI

`msix` as a dev dependency of `apps/taskflow`, with `msix_config` in `pubspec.yaml` (identity name, publisher, display name "TaskFlow", placeholder logo and version). A new CI job runs `dart run msix:build` to prove the packaging pipeline works structurally. No code signing, no store submission. Real Windows notification code stays out of this spec entirely — MSIX here only proves the build succeeds, since package identity is a prerequisite the notification spike will need later, not something that spike should have to set up itself from scratch.

## 8. Testing strategy

- **`tf_ui`**: one widget-test file per component, asserting every documented state (default/hover/focus/pressed/disabled, plus error where relevant) renders without throwing. No golden tests.
- **`AppShell`**: widget tests — navigating between destinations updates route and content; on Android, "More" reveals the other 8 destinations; on desktop, toggling collapse switches chrome correctly.
- **`today_screen`**: a provider-level test seeding an in-memory `TaskFlowDatabase` (the same `Fixture` pattern already used throughout `tf_data`'s test suite) and asserting the rendered list matches what's actually due or overdue.
- **Android**: `flutter analyze` + `flutter test` + `flutter build apk --debug` only in this session. No live device or emulator connected here — verification on a real device happens after, the same review pattern already used for the reference-image batches.
- **Windows**: `flutter analyze` + `flutter test` + `flutter build windows` + the new `dart run msix:build` CI job.

## 9. Error handling — explicitly scoped down

Two gaps are accepted for this pass on purpose, not silently skipped:

- **Database-open failure at bootstrap fails loudly** — a plain error screen showing the raw message. The real recovery experience (`ST-05`, `boards/BD-01-system-states.png`) is its own future screen, not built here.
- **`today_screen`'s loading/error states are a plain spinner and plain error text**, not `F-03`'s polished empty/error/loading patterns. Those get applied when Today's visual design pass happens, alongside the rest of `S-01`.

## 10. Summary of what "done" looks like

- `flutter run -d windows` opens the app: desktop shell, sidebar (expanded and collapsed both work, with hover tooltips), Today shows real live tasks due or overdue, every other destination is reachable and shows a placeholder.
- `flutter build apk --debug` succeeds; `flutter analyze` and `flutter test` are clean for the Android target; the Android shell's bottom nav, FAB and "More" sheet are implemented and unit/widget-tested even though nobody in this session has tapped them on a real device yet.
- `dart run msix:build` succeeds in CI.
- All 22 `tf_ui` components exist, themed from `TOKENS.md`, each with a passing widget test.
- Nothing here claims to be `S-01`'s finished design, real notifications, or a finished data layer — each stays explicitly flagged as future work in §1.
