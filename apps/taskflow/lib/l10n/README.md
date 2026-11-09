# Localisation conventions

English is the template; every string goes through `lib/l10n/app_en.arb`
and `context.l10n` from the first widget. Urdu (`app_ur.arb`, P9-T03a) is
complete and is machine-translated and unreviewed until the owner signs it off
(`docs/i18n/review-ur.md`); `zh-Hans`, `ar` and `es` are not added yet.
Regenerate with `flutter gen-l10n`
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
* **Right-to-left ARBs isolate every `String` placeholder** (P9-T04): in
  `app_ur.arb` and `app_ar.arb` write `⁨{title}⁩` (first-strong
  isolate, pop), so a Latin task title cannot reorder the Urdu or Arabic words
  around it. English, Spanish and Chinese ARBs carry no control characters.
  `test/rtl/arb_isolates_test.dart` fails on a bare `{name}`.

## What is not a user-facing string

Route paths, `ValueKey`s, JSON keys, log text and `debugLabel`s need no ARB key.
A literal that must stay (a developer-only screen, a platform channel name that
is localised elsewhere) carries `// l10n-ignore` with the reason.

## Checks

* `test/no_hardcoded_text_test.dart`: no `Text('...')`, `label: '...'`,
  `tooltip: '...'` (and the other text parameters) in `lib/`.
* `test/l10n_conventions_test.dart`: prefixes and blocks, placeholders, plurals,
  used and unused keys, generated code current.

## Checking translations (P9-T01)

`dart tool/l10n_check.dart` (from the repository root) compares every `app_<locale>.arb` with `app_en.arb`: same keys, placeholders, plural and select structure, plural branches the language actually has, and no unused keys. It exits 1 on errors; `--allow-missing <locale>` makes missing keys a warning while a language is in progress. `--write-pseudo <dir>` writes the pseudo-locales `app_en_XA.arb` (accents, +40% length, brackets) and `app_ar_XB.arb` (right-to-left). A language shows in the language selector only once its ARB exists (`lib/src/l10n/locale_support.dart`). Formatters for numbers, money, dates and week start are in `tf_domain` (`TfLocaleFormat`).
