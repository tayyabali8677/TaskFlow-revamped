/// User-facing deletion is always soft (04 section 5.3): only the tombstone
/// collector may physically delete. This scans every repository source file,
/// so new repositories are covered automatically.
library;

import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('no repository issues a physical DELETE', () {
    final dir = Directory('lib/src/repository');
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where((f) => !f.path.endsWith('tombstones.dart'))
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
