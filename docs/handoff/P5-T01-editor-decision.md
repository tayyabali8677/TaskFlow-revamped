# P5-T01: rich text editor decision record

Date 2026-11-02. Status: decided, editor widget NOT added (data lane only). Owns decision D-1 and D-2 of `docs/superpowers/plans/2026-11-01-P4-P6-habits-notes-money.md`.

## Decision

1. **Stored format stays Delta JSON (`body_format = 'delta_v1'`).** Already implemented and tested in `packages/tf_domain/lib/src/notes/` (`delta_text.dart` parses it, `NoteDocument` derives plain text, word count, excerpt, headings, checklist progress and `taskflow://` links). Nothing in the data layer depends on an editor package.
2. **Editor package: `flutter_quill`, pinned exactly at `11.5.0`**, used only behind a `NoteEditorController` interface in `apps/taskflow/lib/src/features/notes/editor/` so that a swap touches one folder. A custom Delta editor on `EditableText` is rejected. `fleather`, `super_editor` and `appflowy_editor` are rejected.
3. **The old app's Markdown is not a stored format.** The importer for notes is out of scope (master plan, scope change 2026-11-02: nobody has data in the old app), so the Markdown <-> Delta round trip that plan section 7.3 wanted the spike to prove is not needed. `body_format` stays a column so a later format can be added without a migration; any value other than `delta_v1` is read as plain text by `NoteDocument` (never fails).

## Why Delta + flutter_quill

The deciding fact is that Quill's document model IS Delta. `flutter_quill` serialises with `document.toDelta().toJson()` to a JSON list of `{insert, attributes}` ops, which is exactly what `parseDeltaBlocks` reads. The attribute set the domain reader understands (`header`, `list` = bullet/ordered/checked/unchecked, `indent`, `blockquote`, `code-block`, inline `link`, the `divider` embed, and our `note`/`task` link-card embeds) is the standard Quill set, and `flutter_quill` has toolbar buttons and shortcuts for all of them. Attributes the editor can also write (`bold`, `italic`, `color`, `size`, `align`) are ignored by the reader on purpose, so they cost nothing in word count, excerpt, search and link extraction.

| Criterion | flutter_quill 11.5.0 | Custom Delta editor | fleather 1.28 | super_editor 0.2.7 | appflowy_editor 6.2 |
|---|---|---|---|---|---|
| Matches stored Delta without a mapping layer | yes (same model) | yes (we write it) | no, Notus/Parchment attributes (`block: ul`, `heading`, embeds `_type`) need a converter both ways | no, own node model | no, own JSON |
| Android IME, selection handles, composing, toolbar above keyboard | mature, most used Flutter rich editor (2157 likes, 150 pub points) | we would own the `TextInputClient` and handle quirks (Samsung keyboards, Gboard composing, predictive text) | same engine family as Quill | weaker mobile story, last pub release June 2024 | desktop-first |
| Windows desktop keyboard (Ctrl+B/I/K/Z, selection, IME) | built in; pub platform tags list windows | we would own all of it | built in | built in | built in |
| Undo/redo | built in, and operates on deltas | we would own it | built in | built in | built in |
| Embeds for link cards and divider | `EmbedBuilder`, `divider` embed type matches `{"divider":"hr"}` | we would own it | embed API differs | n/a | n/a |
| Licence | MIT | n/a | MIT / BSD-3 | MIT | MPL-2.0 or AGPL-3.0, rejected on licence |
| Effort | wiring + toolbar + controller adapter | weeks, high risk on Android | wiring + converter + converter tests | wiring + converter + a weak mobile editor | rejected |

**Why not a custom Delta editor.** It is the only option with zero format risk, and the one with the worst Android risk: the plan itself flags Android IME and selection handles in the editor as "needs the most attention" and as owner-hardware verification. A hand-written text input client multiplies that. The reader we already have is what makes the custom route tempting; it is also what makes `flutter_quill` safe, because the stored format does not depend on which editor wrote it.

**What this protects.** Because the reader and the data layer know only Delta, the choice is reversible: replacing `flutter_quill` later means a new adapter behind `NoteEditorController`, not a data migration.

## Dependency pin proposal (for the P5-T06 lane; nothing is added by this task)

```yaml
# apps/taskflow/pubspec.yaml
dependencies:
  flutter_quill: 11.5.0   # exact, no caret. MIT. Dart >=3.0, Flutter >=3.0.
```

- **Why 11.5.0 and not 11.6.0.** 11.5.0 (2025-10-18) keeps `sdk: >=3.0.0 <4.0.0`; 11.5.1 (2026-05-20) and 11.6.0 (2026-09-16) raise the floor to Dart ^3.12 / Flutter >=3.44, which would force the app's declared `flutter: ">=3.35.0"` up for no feature we need. This box has Flutter 3.47.9, so 11.6.0 resolves here too; take it only if a bug fix in it is needed, and then raise the app constraint in the same commit.
- **Resolution check done.** `flutter pub add flutter_quill:11.5.0 --dry-run` in `apps/taskflow` resolves against the current constraints with no conflict (no change to `tf_*` packages).
- **Transitive packages it brings** (from its pubspec): `dart_quill_delta ^10`, `flutter_localizations`, `intl`, `flutter_colorpicker`, `flutter_quill_delta_from_html`, `markdown`, `html`, `url_launcher` (already planned for the reading list, P5-T09), `flutter_keyboard_visibility_temp_fork`, `quill_native_bridge ^11` (pub platform tags: android, ios, windows, linux, macos, web), `quiver`, `charcode`, `collection`, `meta`.
- **Licences.** `flutter_quill` and `quill_native_bridge`: MIT (pub.dev licence tags `license:mit`, `osi-approved`). Record the licence text found in the pub cache after the first `pub get` of the T06 lane, next to `docs/` third-party notes.
- **Localisation.** `flutter_quill` ships its own toolbar strings through `FlutterQuillLocalizations.delegates`; the five-language product (DEC 2.1) must add that delegate and check the toolbar strings, or build the toolbar from `context.l10n` with `QuillSimpleToolbar` buttons replaced by our own. Decide in T06.
- **Keep the package out of `tf_domain` and `tf_data`.** Both stay Flutter-free; only the app feature imports `flutter_quill`.

## What was and was not verified here

Verified in this lane (headless):
- The stored format and every derived value work on Delta with no editor package (`tf_domain` notes tests).
- `flutter_quill` 11.5.0 resolves with the app; licence, platform tags and dependency list read from pub.dev.
- The data layer (schema v7) stores the body as opaque text with `body_format`, so none of it changes with the editor decision.

NOT verified (needs the editor widget, P5-T06, and the owner's devices; add to `OWNER-CHECKLIST.md` when T06 lands):
- Android: typing with Gboard and Samsung keyboard, autocorrect/predictive text, selection handles, paste, rotate, toolbar docked above the keyboard, a 10k-word note.
- Windows: keyboard shortcuts feel, IME composition (Chinese/Japanese input), high-DPI.
- That the Quill checklist and divider attribute names in 11.5.0 are exactly `list: checked|unchecked` and `{"divider":"hr"}` as the reader expects. The T06 spike must start with the round-trip fixture test: build a document of every block type through the controller, serialise, run `NoteDocument.parse`, compare plain text and headings. If a name differs, fix it in the adapter (not in the reader or the stored data).

## Fallback

If the T06 spike fails the checklist on Android, the order of fallback is: pin a different `flutter_quill` version; then `fleather` behind the same controller with a converter (stored data unchanged); a custom editor is last because of its cost.
