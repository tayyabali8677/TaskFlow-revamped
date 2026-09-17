# tf_ui

TaskFlow's design system. Tokens, theme and components, transcribed from
`../../docs/design/TOKENS.md`.

## Rules for this package

1. **No business logic.** A component takes data and callbacks; it never
   reasons about what a task or a habit is. That belongs in feature code.
2. **No `tf_data` import.** This package must build and test without a
   database existing anywhere.
3. **Every token traces to a `TOKENS.md` section number.** If a value here
   does not match the spec, the spec is authoritative — fix the code, and if
   the spec itself looks wrong, say so rather than silently diverging (see
   `docs/design/README.md`'s chain of authority).
4. **Every component ships every documented state**, and a widget test that
   renders each one. See `lib/src/components/button.dart` for the pattern.

## Fonts

Tinos and Inter are bundled as files in `fonts/`, not fetched via
`google_fonts`, because `fonts.gstatic.com` is not reliably reachable from
China (`docs/ROADMAP.md` section 4). See `fonts/LICENSES.md` for their
licence.

## Not here yet

Only the Button family is built. The other 21 components from
`docs/design/foundations/F-02-core-components.png` land in a later plan —
see `docs/ROADMAP.md` P0 and the app-scaffold spec.
