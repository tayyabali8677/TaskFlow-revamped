/// Guards "no `double` anywhere in finance".
///
/// Money is integer minor units (`Money`). A single `double` in the money
/// path reintroduces the drift this module exists to remove, so this test
/// reads the source of every finance file and fails on anything that can
/// produce a floating point value: the `double` and `num` types, `/` (which
/// yields a double in Dart; integer division is `~/`), `.toDouble()`,
/// `.toStringAsFixed`, `dart:math`, and the rounding methods that only make
/// sense on doubles.
library;

import 'dart:io';

import 'package:test/test.dart';

/// Source with comments and string literals blanked out, so prose that
/// mentions "double" or a "/" inside text does not trip the scan.
String codeOnly(String source) {
  final out = StringBuffer();
  var i = 0;
  while (i < source.length) {
    final c = source[i];
    final next = i + 1 < source.length ? source[i + 1] : '';
    if (c == '/' && next == '/') {
      while (i < source.length && source[i] != '\n') {
        i++;
      }
    } else if (c == '/' && next == '*') {
      i += 2;
      while (i + 1 < source.length &&
          !(source[i] == '*' && source[i + 1] == '/')) {
        if (source[i] == '\n') out.write('\n');
        i++;
      }
      i += 2;
    } else if (c == "'" || c == '"') {
      final triple = source.startsWith(c * 3, i);
      final raw = i > 0 && source[i - 1] == 'r';
      final quote = triple ? c * 3 : c;
      i += quote.length;
      while (i < source.length && !source.startsWith(quote, i)) {
        if (!raw && source[i] == '\\') i++;
        if (source[i] == '\n') out.write('\n');
        i++;
      }
      i += quote.length;
      out.write('""');
    } else {
      out.write(c);
      i++;
    }
  }
  return out.toString();
}

final forbidden = <String, RegExp>{
  'the double type': RegExp(r'\bdouble\b'),
  'the num type': RegExp(r'\bnum\b'),
  'division (use ~/ or multiplyRatio)': RegExp(r'(?<![~/*])/(?![/*])'),
  'toDouble': RegExp(r'\.toDouble\b'),
  'toStringAsFixed': RegExp(r'\.toStringAsFixed\b'),
  'dart:math': RegExp(r'dart:math'),
  'rounding a double': RegExp(r'\.(round|floor|ceil|truncate)\(\)'),
  'a floating point literal': RegExp(r'(?<![\w.])\d+\.\d+(?![\w.])'),
};

List<File> financeFiles() {
  final lib = Directory('lib/src');
  final files = <File>[
    ...Directory('lib/src/finance')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart')),
    File('${lib.path}/value_objects/money.dart'),
  ];
  files.sort((a, b) => a.path.compareTo(b.path));
  return files;
}

void main() {
  test('the scan itself sees the finance files', () {
    final names = financeFiles()
        .map((f) => f.path.replaceAll('\\', '/'))
        .toList();
    expect(names, contains('lib/src/value_objects/money.dart'));
    expect(names, contains('lib/src/finance/ledger.dart'));
    expect(names.length, greaterThanOrEqualTo(7));
  });

  test('the stripper blanks comments and strings but keeps code', () {
    const sample = '''
// a double in a comment
/* num / 2 */
final s = 'a double / 2';
final t = "it's";
final raw = r'\\d / 2';
final x = a ~/ 2; /// double
final y = b / 2;
''';
    final code = codeOnly(sample);
    expect(code, isNot(contains('double')));
    expect(code, contains('a ~/ 2'));
    expect(code, contains('b / 2'));
    expect(
      forbidden['division (use ~/ or multiplyRatio)']!.allMatches(code),
      hasLength(1),
    );
  });

  for (final file in financeFiles()) {
    test('${file.path} has no floating point', () {
      final code = codeOnly(file.readAsStringSync());
      for (final entry in forbidden.entries) {
        final hits = entry.value.allMatches(code).toList();
        if (hits.isEmpty) continue;
        final first = hits.first;
        final line = '\n'.allMatches(code.substring(0, first.start)).length + 1;
        fail(
          '${file.path}:$line uses ${entry.key}: '
          '"${code.split('\n')[line - 1].trim()}"',
        );
      }
    });
  }
}
