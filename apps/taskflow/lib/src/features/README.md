# Feature folders

One folder per feature under `lib/src/features/`. P1 adds `tasks`, `inbox`,
`projects`, `areas`, `tags`, `recurrence`, `reminders`, `search` and `capture`
next to the existing `today` and `settings`. Layering is `widgets -> providers
-> repositories -> Drift` (00 section 1.2): a feature never imports Drift or
`tf_data/src`, never stamps a clock, never filters `deleted_at`. The architecture
test enforces the import rules.

## Layout

```
features/<feature>/
  <feature>_providers.dart   Riverpod providers (+ generated .g.dart, committed)
  <feature>_screen.dart      the routed screen, a thin shell over widgets/
  widgets/                   pieces only this feature uses
  <other>.dart               controllers, pure helpers (no widgets)
```

Shared pieces belong elsewhere: design-system widgets in `packages/tf_ui`,
pure logic in `packages/tf_domain`, data access in `packages/tf_data`, and app
infrastructure (undo, error handling) in `lib/src/core/`.

## Providers

* Repositories and services are `keepAlive` and live in `di/providers.dart`
  only. A feature reads them; it does not construct them.
* Stream providers are auto-disposed (the default `@riverpod`): a screen that
  leaves the tree closes its query. Make one `keepAlive` only when always
  mounted chrome reads it (`smartViewCountsProvider`).
* `todayProvider` is the only source of "today". It rolls over at local
  midnight; family providers that watch it re-query. Never call
  `DateTime.now()` in a feature.
* Pass `coalesce: taskStreamCoalesce` (50 ms) for the All view and for counts,
  where a bulk write would otherwise re-run the query per row.
* Family arguments need `==` (value types like `TaskFilter` have it).
* Show a provider's state through `ErrorBoundary` (`core/errors`): skeleton
  while loading, a localised error with retry, never raw exception text.

## Screens

* A screen is a `ConsumerWidget` that reads providers and renders. Writes go
  through repositories, then `showUndoToast` (`core/undo`) when the action can
  be reversed.
* Routes are typed: build and parse locations with `router/app_routes.dart`
  (`TaskDetailRoute(id).go(context)`), never with string concatenation.
  Detail screens use `goBackOr(context, fallback)` for a back button on
  desktop; Android back is handled by the shell.
* Capture and the command palette are overlays, not routes. Open them with
  `launchCapture` / `launchCommandPalette`; the real implementations replace
  the placeholder launchers by overriding one provider each.
* Dialogs, sheets, menus and toasts come from `tf_ui` (`showTfDialog`,
  `showTfSheet`, `showTfPanel`, `showTfMenu`, `TfOverlayScope`): they own focus
  return, Escape, Android back and the one-modal-at-a-time queue.

## Strings

Every user-facing string is an ARB key (`lib/l10n/README.md`). Two tests guard
it: `no_hardcoded_text_test.dart` and `l10n_conventions_test.dart`.

## Tests

Use `test/support/`: `pumpApp` (providers, in-memory database, fixed clock,
theme, l10n, overlay scope), `Seeder` (areas, projects, tags, tasks through the
real repositories) and `overlay_helpers.dart`. Mirror the folder:
`test/features/<feature>/`. Run once more with `TZ=Asia/Karachi`.
