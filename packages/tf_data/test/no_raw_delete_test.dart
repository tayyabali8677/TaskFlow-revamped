/// User-facing deletion is always soft (04 section 5.3): only the tombstone
/// collector may physically delete. This scans every repository source file,
/// so new repositories are covered automatically.
library;

import 'dart:io';

import 'package:test/test.dart';

/// Stores of `SyncClass.localOnly` tables. Nothing in them replicates, so
/// there are no tombstones and physical deletes are correct. Keep this list to
/// files that touch only local-only tables.
const _localOnlyStores = {
  'reminder_registration_store.dart',
  // The persisted focus timer (`focus_timer_state`, a local singleton).
  'focus_timer_state_store.dart',
  // The derived search and backlink indexes over notes (`notes_fts`,
  // `note_link_index`): rebuilt from the notes, never replicated.
  'note_indexer.dart',
};

void main() {
  test('no repository issues a physical DELETE', () {
    final dir = Directory('lib/src/repository');
    final files = dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('tombstones.dart'))
        .where((f) => !_localOnlyStores.any(f.path.endsWith))
        .toList();
    expect(files.length, greaterThan(8));
    for (final f in files) {
      final text = f.readAsStringSync();
      expect(
          text, isNot(contains(RegExp(r'DELETE\s+FROM', caseSensitive: false))),
          reason: f.path);
      expect(text, isNot(contains(RegExp(r'\.delete\(\s*_db\.'))),
          reason: f.path);
    }
  });
}
