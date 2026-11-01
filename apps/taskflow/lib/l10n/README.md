# Localisation conventions

English only until P9; every string still goes through `lib/l10n/app_en.arb`
and `context.l10n` from the first widget. Regenerate with `flutter gen-l10n`
(runs on `flutter pub get` and `flutter test`; the output in `gen/` is
committed).

## Keys

* `lowerCamelCase`, starting with the feature prefix and a capital:
  `tasksDetailTitle`, `undoFailed`. The allowed prefixes are listed in
  `test/l10n_conventions_test.dart`; add one there when a feature needs strings.
* **One block per feature.** Append your block at the end of the file, keep its
  keys together, and put a blank line before it. When two branches both append,
  resolve the merge by taking both blocks (union). The test fails if a prefix
  reappears after another began.
* Shared words (Close, Loading) live under `common`. Do not reuse another
  feature's key for a similar sentence: copy changes per screen.
* Name by role, not by wording: `tasksEmptyFirstUseTitle`, not `tasksNoTasksYet`.
* A key with a placeholder or a non-obvious use gets an `@key` entry with a
  `description` for translators. Date placeholders must say what they look like
  (`"format": "MMMd"` and a description with an example).
* Every key must be read somewhere in `lib/` (the test fails on dead keys), and
  every key a widget reads must exist.

## Plurals and placeholders

Never build a plural with "(s)" or by branching in Dart. Use ICU:

```json
"todayTaskCount": "{count, plural, one{{count} task} other{{count} tasks}}",
"@todayTaskCount": {
  "description": "Quiet count beside a section heading on Today.",
  "placeholders": {"count": {"type": "int"}}
}
```

* Use the CLDR category (`one{{count} task}`), not `=1{1 task}`: other languages
  have more than one singular form. `=0{...}` is fine for an explicit zero.
* Always provide `other`. Add `=0{...}` only when "no tasks" reads differently
  from "0 tasks".
* Declare every placeholder in `@key.placeholders`, and use every declared one.
* For a sentence with a name or title inside, use a `String` placeholder; do
  not concatenate in Dart.
* Dates and numbers: use the placeholder `format` (`DateTime`, `MMMd`) so the
  locale decides the shape.

## What is not a user-facing string

Route paths, `ValueKey`s, JSON keys, log text and `debugLabel`s need no ARB key.
A literal that must stay (a developer-only screen, a platform channel name that
is localised elsewhere) carries `// l10n-ignore` with the reason.

## Checks

* `test/no_hardcoded_text_test.dart`: no `Text('...')`, `label: '...'`,
  `tooltip: '...'` (and the other text parameters) in `lib/`.
* `test/l10n_conventions_test.dart`: prefixes and blocks, placeholders, plurals,
  used and unused keys, generated code current.
