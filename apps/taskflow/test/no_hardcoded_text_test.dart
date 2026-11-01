/// Every user-facing string goes through `context.l10n`. This scans source for
/// the common ways English sneaks into a widget tree.
///
/// It works on the whole file, not line by line, so a literal on the line after
/// `Text(` is found too. A line that must keep a literal (a developer-only
/// screen, a format pattern) carries `// l10n-ignore`.
library;

import 'package:flutter_test/flutter_test.dart';

import 'support/source_scan.dart';

/// A string literal containing at least one letter.
const _literal = r'''(?:'[^'\n]*[A-Za-z][^'\n]*'|"[^"\n]*[A-Za-z][^"\n]*")''';

/// Parameters whose value a user reads. A literal given to any of these is
/// text that bypassed the ARB files.
const _textParameters = 'tooltip|label|semanticLabel|semanticsLabel|hintText|'
    'hint|labelText|title|subtitle|helperText|errorText|message|'
    'disabledReason|actionLabel|dismissLabel|retryLabel|retryingLabel|'
    'secondaryLabel|detailsLabel|confirmLabel|cancelLabel|clearLabel|'
    'closeLabel|resizeLabel|dismissLabel|barrierLabel|handleLabel|'
    'progressLabel|busyLabel|emptyLabel|placeholder|description|summary|'
    'heading|caption|buttonLabel|actionText';

/// Source patterns that put a literal containing a letter in front of a user.
///
/// Each pattern's last group is the literal, so the report points at its line.
final _patterns = <RegExp>[
  // Text('...'), const Text("..."), and the literal on the next line.
  RegExp('\\bText\\(\\s*(?:const\\s+)?($_literal)'),
  // Text.rich(TextSpan(text: '...'))
  RegExp('\\bTextSpan\\(\\s*text:\\s*($_literal)'),
  // Tooltip(message: '...')
  RegExp('\\bTooltip\\([^)]*message:\\s*($_literal)'),
  // label: 'x', title: const Text('x'), tooltip: "x" ...
  RegExp(
    '\\b(?:$_textParameters):\\s*(?:const\\s+)?(?:Text\\(\\s*(?:const\\s+)?)?'
    '($_literal)',
  ),
];

/// Whether [literal] still has a letter once `$name` and `${expr}`
/// interpolations are removed: `'$count'` is a value, `'$count tasks'` is text.
bool _hasWords(String literal) => RegExp(r'[A-Za-z]').hasMatch(
      literal.replaceAll(RegExp(r'\$\{[^}]*\}|\$\w+'), ''),
    );

/// Lines of [source] that hard-code user-facing text, as `line: text`.
List<String> findHardcodedText(String source) {
  final code = stripComments(source);
  final lines = source.split('\n');
  final found = <int>{};
  for (final pattern in _patterns) {
    for (final m in pattern.allMatches(code)) {
      final literal = m.group(1)!;
      if (!_hasWords(literal)) continue;
      // Every pattern ends with its literal.
      final line = lineOf(code, m.end - literal.length);
      if (lines[line - 1].contains('// l10n-ignore')) continue;
      found.add(line);
    }
  }
  final sorted = found.toList()..sort();
  return [for (final line in sorted) '$line: ${lines[line - 1].trim()}'];
}

void main() {
  group('scanner', () {
    test('flags Text with a literal', () {
      expect(findHardcodedText("child: Text('Hello'),"), hasLength(1));
      expect(findHardcodedText('child: const Text("Hello"),'), hasLength(1));
    });

    test('flags a literal on the line after Text(', () {
      expect(findHardcodedText("Text(\n  'Hello',\n)"), ['2: \'Hello\',']);
      expect(
        findHardcodedText('const Text(\n    "Hello world",\n    style: s,\n)'),
        hasLength(1),
      );
    });

    test('flags tooltip and label parameters', () {
      expect(findHardcodedText("tooltip: 'Open',"), hasLength(1));
      expect(findHardcodedText("label: 'Save',"), hasLength(1));
      expect(findHardcodedText("label: const Text('Save'),"), hasLength(1));
    });

    test('flags the toast, dialog and error-state parameters', () {
      for (final line in [
        "dismissLabel: 'Dismiss',",
        "actionLabel: 'Undo',",
        "retryLabel: 'Try again',",
        "secondaryLabel: 'Go back',",
        "semanticsLabel: 'Loading',",
        "disabledReason: 'Not yet',",
        "message: 'Saved',",
        "TextSpan(text: 'Hello')",
      ]) {
        expect(findHardcodedText(line), hasLength(1), reason: line);
      }
    });

    test('flags an interpolated literal', () {
      expect(findHardcodedText(r"Text('Hello $name')"), hasLength(1));
    });

    test('reports each offending line once and in order', () {
      const source = "a: 1,\nlabel: 'One',\nTooltip(message: 'Two'),\n";
      expect(
        findHardcodedText(source),
        ["2: label: 'One',", "3: Tooltip(message: 'Two'),"],
      );
    });

    test('allows l10n lookups, symbols-only literals and comments', () {
      expect(findHardcodedText('child: Text(context.l10n.appName),'), isEmpty);
      expect(findHardcodedText('label: l10n.save,'), isEmpty);
      expect(findHardcodedText("Text('·')"), isEmpty);
      expect(findHardcodedText(r"Text('$count')"), isEmpty);
      expect(findHardcodedText("// Text('Hello')"), isEmpty);
      expect(findHardcodedText("/* label: 'Hello' */"), isEmpty);
      expect(findHardcodedText("Text('Dev') // l10n-ignore"), isEmpty);
    });

    test('does not mistake identifiers and keys for user text', () {
      expect(findHardcodedText("key: const ValueKey('task-list'),"), isEmpty);
      expect(findHardcodedText("name: 'task-detail',"), isEmpty);
      expect(findHardcodedText("path: '/tasks',"), isEmpty);
    });
  });

  test('lib/ contains no hard-coded user-facing text', () {
    final violations = <String>[];
    for (final (path, source) in appSourceFiles()) {
      for (final hit in findHardcodedText(source)) {
        violations.add('$path:$hit');
      }
    }
    expect(violations, isEmpty, reason: violations.join('\n'));
  });
}
