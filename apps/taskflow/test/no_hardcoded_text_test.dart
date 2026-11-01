/// Every user-facing string goes through `context.l10n`. This scans source for
/// the common ways English sneaks into a widget tree.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source patterns that put a literal containing a letter in front of a user.
final _patterns = <RegExp>[
  RegExp(r'''\bText\(\s*(?:const\s+)?['"][^'"]*[A-Za-z][^'"]*['"]'''),
  RegExp(r'''\bTooltip\([^)]*message:\s*['"][^'"]*[A-Za-z]'''),
  RegExp(r'''\b(?:tooltip|label|semanticLabel|hintText|labelText|title|'''
      r'''helperText|errorText|message|disabledReason):\s*(?:const\s+)?'''
      r'''(?:Text\(\s*(?:const\s+)?)?['"][^'"]*[A-Za-z][^'"]*['"]'''),
];

/// Lines of [source] that hard-code user-facing text, as `line: text`.
List<String> findHardcodedText(String source) {
  final found = <String>[];
  final lines = source.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final trimmed = line.trimLeft();
    if (trimmed.startsWith('//') || trimmed.startsWith('///')) continue;
    if (trimmed.contains('// l10n-ignore')) continue;
    if (_patterns.any((p) => p.hasMatch(line))) {
      found.add('${i + 1}: ${line.trim()}');
    }
  }
  return found;
}

void main() {
  group('scanner', () {
    test('flags Text with a literal', () {
      expect(findHardcodedText("child: Text('Hello'),"), hasLength(1));
      expect(findHardcodedText('child: const Text("Hello"),'), hasLength(1));
    });

    test('flags tooltip and label parameters', () {
      expect(findHardcodedText("tooltip: 'Open',"), hasLength(1));
      expect(findHardcodedText("label: 'Save',"), hasLength(1));
      expect(findHardcodedText("label: const Text('Save'),"), hasLength(1));
    });

    test('allows l10n lookups, symbols-only literals and comments', () {
      expect(findHardcodedText('child: Text(context.l10n.appName),'), isEmpty);
      expect(findHardcodedText("Text('·')"), isEmpty);
      expect(findHardcodedText("// Text('Hello')"), isEmpty);
      expect(findHardcodedText("Text('Dev') // l10n-ignore"), isEmpty);
    });
  });

  test('lib/ contains no hard-coded user-facing text', () {
    final violations = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final path = entity.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/l10n/gen/') || path.endsWith('.g.dart')) {
        continue;
      }
      for (final hit in findHardcodedText(entity.readAsStringSync())) {
        violations.add('$path:$hit');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
