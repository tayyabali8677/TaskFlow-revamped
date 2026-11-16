/// P14-T01: every colour the app draws comes from the active palette
/// (`TfColors`, TOKENS.md section 21), so a screen looks right in all eight
/// themes. This scan fails on a colour literal in the app's own code: a
/// `Color(0x...)`, `Color.fromARGB`, `Color.fromRGBO` or a Material
/// `Colors.*` constant other than `Colors.transparent`.
library;

import 'package:flutter_test/flutter_test.dart';

import '../support/source_scan.dart';

/// Files that may hold a colour literal, and why.
const _allowed = {
  // The accent choices of Settings, Appearance are data: each is a hue the
  // person picks, applied on top of the palette after a contrast check.
  // The hex parser builds a Color from the person's typed value.
  'lib/src/core/theme/appearance.dart',
  // Project and area colours are the person's own data (a stored hex),
  // parsed into a Color here.
  'lib/src/features/projects/entity_style.dart',
};

void main() {
  test('no colour literal outside the palettes', () {
    final pattern = RegExp(
      r'\bColor\(\s*0x|\bColor\.from(ARGB|RGBO)\(|\bColors\.(?!transparent\b)'
      r'[a-z]\w*',
    );
    final found = <String>[];
    var scanned = 0;
    for (final (path, source) in appSourceFiles()) {
      scanned++;
      if (_allowed.contains(path)) continue;
      final text = stripComments(source);
      for (final m in pattern.allMatches(text)) {
        found.add('$path:${lineOf(text, m.start)}: ${m[0]}');
      }
    }
    expect(scanned, greaterThan(300), reason: 'the scan must see the app');
    expect(found, isEmpty,
        reason: 'use a TfColors token (TOKENS.md section 21):\n'
            '${found.join('\n')}');
  });

  test('the allowed files still exist and still need it', () {
    final files = {for (final (path, source) in appSourceFiles()) path: source};
    for (final path in _allowed) {
      expect(files.containsKey(path), isTrue, reason: '$path is gone');
      expect(files[path], matches(RegExp(r'Color\(')),
          reason: '$path no longer needs its exception');
    }
  });
}
