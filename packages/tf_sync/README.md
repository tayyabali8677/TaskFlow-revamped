# tf_sync

TaskFlow's sync core. Pure Dart: depends on `tf_domain` only.

- `lib/src/core`: wire model (`FieldValue`, `RowState`), table descriptors, `Merger`. No IO.
- `lib/src/codec`: segment codec (canonical JSON lines, gzip, optional cipher, SHA-256 name).
- `lib/testing.dart`: simulation harness (added in P2-T04).

Design: `docs/superpowers/specs/2026-11-02-p2-sync-design.md`.
Plan: `docs/superpowers/plans/2026-11-01-P2-sync.md`.

```
dart pub get
dart test
dart analyze --fatal-infos
```
