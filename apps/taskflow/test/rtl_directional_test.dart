/// Layout code must follow reading direction (P9-T04, decision D-12): a widget
/// that says "left" or "right" does not mirror in Urdu and Arabic. This scans
/// the app and `tf_ui` for the non-directional forms and asks for the
/// directional ones:
///
/// * `EdgeInsets.only(left/right)` and an asymmetric `EdgeInsets.fromLTRB`
///   -> `EdgeInsetsDirectional.only(start/end)` / `.fromSTEB`
/// * `Alignment.centerLeft`, `topRight`, ... and `Alignment(x, y)` with x != 0
///   -> `AlignmentDirectional.centerStart`, ...
/// * `Positioned(left/right)` -> `PositionedDirectional(start/end)`
/// * `Border(left/right)` -> `BorderDirectional(start/end)`
/// * `BorderRadius.only(topLeft ...)` -> `BorderRadiusDirectional.only`
/// * `TextAlign.left/right` -> `TextAlign.start/end`
///
/// A place that really is physical (a canvas, a chart, an anchor that must
/// follow the screen) is listed with its reason in `test/rtl_allowlist.txt`.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'support/source_scan.dart';

/// One non-directional use.
class RtlFinding {
  const RtlFinding(this.rule, this.line, this.text);

  /// `edge-insets`, `alignment`, `positioned`, `border`, `border-radius` or
  /// `text-align`.
  final String rule;
  final int line;
  final String text;

  @override
  String toString() => '$line [$rule] $text';
}

/// The text between the parenthesis that opens at [open] and its partner, or
/// null when the source ends first. Strings are skipped so a `)` inside one
/// does not end the call.
String? _arguments(String code, int open) {
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    final ch = code[i];
    if (ch == "'" || ch == '"') {
      final end = code.indexOf(ch, i + 1);
      if (end < 0) return null;
      i = end;
    } else if (ch == '(') {
      depth++;
    } else if (ch == ')') {
      depth--;
      if (depth == 0) return code.substring(open + 1, i);
    }
  }
  return null;
}

/// [args] split at top-level commas.
List<String> _topLevelArguments(String args) {
  final parts = <String>[];
  var depth = 0;
  var start = 0;
  for (var i = 0; i < args.length; i++) {
    final ch = args[i];
    if (ch == '(' || ch == '[' || ch == '{') depth++;
    if (ch == ')' || ch == ']' || ch == '}') depth--;
    if (ch == ',' && depth == 0) {
      parts.add(args.substring(start, i).trim());
      start = i + 1;
    }
  }
  final last = args.substring(start).trim();
  if (last.isNotEmpty) parts.add(last);
  return parts;
}

bool _hasNamed(String args, RegExp name) =>
    _topLevelArguments(args).any((a) => name.matchAsPrefix(a) != null);

final _leftRight = RegExp(r'(?:left|right)\s*:');
final _cornerLeftRight = RegExp(r'(?:top|bottom)(?:Left|Right)\s*:');
bool _sideArgument(String args) => _hasNamed(args, _leftRight);

final _call = <(String, RegExp, bool Function(String))>[
  (
    'edge-insets',
    RegExp(r'(?<![\w.])EdgeInsets\.only\('),
    _sideArgument,
  ),
  (
    'edge-insets',
    RegExp(r'(?<![\w.])EdgeInsets\.fromLTRB\('),
    (a) {
      final p = _topLevelArguments(a);
      return p.length == 4 && p[0] != p[2];
    },
  ),
  (
    'alignment',
    RegExp(r'(?<![\w.])Alignment\('),
    (a) {
      final p = _topLevelArguments(a);
      return p.isNotEmpty &&
          !RegExp(r'^(?:x:\s*)?-?0(?:\.0+)?$').hasMatch(p[0]);
    },
  ),
  (
    'positioned',
    RegExp(r'(?<![\w.])(?:Animated)?Positioned(?:\.fill)?\('),
    _sideArgument,
  ),
  (
    'border',
    RegExp(r'(?<![\w.])Border\('),
    _sideArgument,
  ),
  (
    'border-radius',
    RegExp(r'(?<![\w.])BorderRadius\.only\('),
    (a) => _hasNamed(a, _cornerLeftRight),
  ),
];

final _plain = <(String, RegExp)>[
  (
    'alignment',
    RegExp(
      r'(?<![\w.])Alignment\.'
      r'(?:centerLeft|centerRight|topLeft|topRight|bottomLeft|bottomRight)\b',
    ),
  ),
  ('text-align', RegExp(r'\bTextAlign\.(?:left|right)\b')),
];

/// Non-directional uses in [source].
List<RtlFinding> findRtlViolations(String source) {
  final code = stripComments(source);
  final found = <RtlFinding>[];
  for (final (rule, pattern, bad) in _call) {
    for (final m in pattern.allMatches(code)) {
      final args = _arguments(code, m.end - 1);
      if (args == null || !bad(args)) continue;
      final flat = args.replaceAll(RegExp(r'\s+'), ' ');
      found.add(
        RtlFinding(
          rule,
          lineOf(code, m.start),
          '${m[0]}${flat.length > 60 ? '${flat.substring(0, 60)}...' : flat})',
        ),
      );
    }
  }
  for (final (rule, pattern) in _plain) {
    for (final m in pattern.allMatches(code)) {
      found.add(RtlFinding(rule, lineOf(code, m.start), m[0]!));
    }
  }
  found.sort((a, b) => a.line.compareTo(b.line));
  return found;
}

/// An allow-list entry: files matching [glob] may use [rule] (`*` for all).
class AllowEntry {
  const AllowEntry(this.glob, this.rule, this.reason);
  final String glob;
  final String rule;
  final String reason;

  bool allows(String path, String ruleId) {
    if (rule != '*' && rule != ruleId) return false;
    return glob.endsWith('/**')
        ? path.startsWith(glob.substring(0, glob.length - 2))
        : path == glob;
  }
}

/// Lines are `<path or dir/**> <rule or *> <reason>`; `#` starts a comment.
List<AllowEntry> parseAllowList(String text) {
  final entries = <AllowEntry>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final parts = line.split(RegExp(r'\s+'));
    if (parts.length < 3) {
      throw FormatException('allow-list line needs path, rule, reason: $line');
    }
    entries.add(AllowEntry(parts[0], parts[1], parts.sublist(2).join(' ')));
  }
  return entries;
}

/// Hand-written sources of `tf_ui`, as `(path, source)` with the path as
/// `packages/tf_ui/lib/...`.
Iterable<(String, String)> _tfUiSources() sync* {
  final dir = Directory('../../packages/tf_ui/lib');
  for (final e in dir.listSync(recursive: true)) {
    if (e is File && e.path.endsWith('.dart')) {
      final rel = e.path.replaceAll(r'\', '/').split('packages/tf_ui/').last;
      yield ('packages/tf_ui/$rel', e.readAsStringSync());
    }
  }
}

void main() {
  group('scanner', () {
    test('flags physical left and right', () {
      const src = '''
Padding(padding: const EdgeInsets.only(left: 8, top: 2))
Padding(padding: EdgeInsets.fromLTRB(a, b, c, d))
Align(alignment: Alignment.centerLeft)
Align(alignment: Alignment(0.5, 0))
Positioned(top: 1, right: 2, child: x)
Container(decoration: BoxDecoration(border: Border(left: BorderSide())))
BorderRadius.only(topLeft: Radius.circular(4))
Text('a', textAlign: TextAlign.right)
''';
      expect(findRtlViolations(src).map((f) => f.rule), [
        'edge-insets',
        'edge-insets',
        'alignment',
        'alignment',
        'positioned',
        'border',
        'border-radius',
        'text-align',
      ]);
    });

    test('accepts directional and symmetric forms', () {
      const src = '''
EdgeInsetsDirectional.only(start: 8)
EdgeInsets.only(top: 1, bottom: 2)
EdgeInsets.fromLTRB(g, g, g, 0)
EdgeInsets.symmetric(horizontal: 4)
AlignmentDirectional.centerStart
Alignment.center
Alignment(0, -1)
PositionedDirectional(start: 1, child: x)
Positioned.fill(child: x)
Positioned(top: 1, bottom: 2, child: x)
Border(top: BorderSide(), bottom: BorderSide())
BorderDirectional(start: BorderSide())
TextAlign.start
// EdgeInsets.only(left: 1)
''';
      expect(findRtlViolations(src), isEmpty);
    });

    test('a call spanning lines and a string with a paren', () {
      const src = '''
EdgeInsets.only(
  top: 1,
  right: foo(')'),
)
''';
      expect(findRtlViolations(src), hasLength(1));
    });

    test('allow-list entries match a file or a directory', () {
      final list = parseAllowList('''
# comment
lib/a/b.dart positioned canvas
lib/c/** * whole directory
''');
      expect(list[0].allows('lib/a/b.dart', 'positioned'), isTrue);
      expect(list[0].allows('lib/a/b.dart', 'border'), isFalse);
      expect(list[1].allows('lib/c/x/y.dart', 'border'), isTrue);
      expect(list[1].allows('lib/cc/y.dart', 'border'), isFalse);
      expect(() => parseAllowList('only-two fields'), throwsFormatException);
    });
  });

  test('app and tf_ui layout code is direction-aware', () {
    final allow = parseAllowList(
      File('test/rtl_allowlist.txt').readAsStringSync(),
    );
    final used = <AllowEntry>{};
    final violations = <String>[];
    for (final (path, source) in [
      for (final (p, s) in appSourceFiles()) ('apps/taskflow/$p', s),
      ..._tfUiSources(),
    ]) {
      for (final f in findRtlViolations(source)) {
        final entry = allow.where((e) => e.allows(path, f.rule)).firstOrNull;
        if (entry != null) {
          used.add(entry);
        } else {
          violations.add('$path:$f');
        }
      }
    }
    // RTL_REPORT=<file> writes the full list (the matcher shortens it).
    final report = Platform.environment['RTL_REPORT'];
    if (report != null) File(report).writeAsStringSync(violations.join('\n'));
    expect(
      violations.join('\n'),
      isEmpty,
      reason: 'use the Directional forms, or list the file in '
          'test/rtl_allowlist.txt with the reason it is physical',
    );
    final stale =
        allow.where((e) => !used.contains(e)).map((e) => '${e.glob} ${e.rule}');
    expect(stale, isEmpty, reason: 'allow-list entries that match nothing');
  });
}
