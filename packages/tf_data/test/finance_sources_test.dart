/// Source scans over the finance data layer (P6).
///
/// * No floating point anywhere money is handled: not the `double` or `num`
///   type, not `/` (which yields a double in Dart; integer division is `~/`),
///   not `toDouble`, `toStringAsFixed`, `dart:math`, a float literal. Same rule
///   and same scanner as `tf_domain/test/finance_no_float_test.dart`, applied
///   to the repositories, the file store and the P6 table definitions.
/// * No repository writes a money-bearing column of a ledger table in place:
///   every non-insert write companion of a ledger table is checked against
///   `ledgerImmutableColumns`, and no raw `UPDATE` of a ledger table exists.
/// * No ledger row is deleted: no tombstone call, no `deleted_at` write.
library;

import 'dart:io';

import 'package:tf_data/tf_data.dart';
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

List<File> dartFiles(String dir) => [
      for (final f in Directory(dir).listSync(recursive: true))
        if (f is File && f.path.endsWith('.dart')) f,
    ]..sort((a, b) => a.path.compareTo(b.path));

String camel(String snake) {
  final parts = snake.split('_');
  return parts.first +
      parts.skip(1).map((p) => p[0].toUpperCase() + p.substring(1)).join();
}

const _companions = {
  'transactions': 'TransactionsCompanion',
  'transfers': 'TransfersCompanion',
  'savings_contributions': 'SavingsContributionsCompanion',
  'debt_repayments': 'DebtRepaymentsCompanion',
};

/// The text of every `Name(` call (not `Name.insert(`), up to the matching
/// parenthesis.
Iterable<String> nonInsertCalls(String code, String name) sync* {
  var from = 0;
  while (true) {
    final at = code.indexOf('$name(', from);
    if (at < 0) return;
    var depth = 0;
    var i = at + name.length;
    final start = i;
    for (; i < code.length; i++) {
      if (code[i] == '(') depth++;
      if (code[i] == ')') {
        depth--;
        if (depth == 0) break;
      }
    }
    yield code.substring(start, i + 1);
    from = i;
  }
}

void main() {
  final financeSources = [
    ...dartFiles('lib/src/repository/finance'),
    File('lib/src/tables/tables_p6.dart'),
    if (Directory('lib/src/files').existsSync()) ...dartFiles('lib/src/files'),
  ];

  test('the scan covers the finance sources', () {
    final names = financeSources.map((f) => f.uri.pathSegments.last).toSet();
    expect(
        names,
        containsAll([
          'transaction_repository.dart',
          'transfer_repository.dart',
          'ledger_read_model.dart',
          'tables_p6.dart',
        ]));
  });

  group('no float anywhere money is handled', () {
    for (final entry in forbidden.entries) {
      test('no ${entry.key}', () {
        for (final f in financeSources) {
          final code = codeOnly(f.readAsStringSync());
          expect(entry.value.hasMatch(code), isFalse,
              reason: '${f.path} contains ${entry.key}');
        }
      });
    }

    test('the scanner itself catches what it is for', () {
      expect(forbidden['the double type']!.hasMatch(codeOnly('double x;')),
          isTrue);
      expect(
          forbidden['division (use ~/ or multiplyRatio)']!
              .hasMatch(codeOnly('final y = a / b;')),
          isTrue);
      expect(
          forbidden['division (use ~/ or multiplyRatio)']!
              .hasMatch(codeOnly("final y = a ~/ b; // a / b 'x/y'")),
          isFalse);
      expect(codeOnly("final s = 'a / double';"), isNot(contains('double')));
    });
  });

  group('no write changes a money fact in place', () {
    test('no non-insert write companion names an immutable column', () {
      for (final f in dartFiles('lib/src/repository')) {
        final code = codeOnly(f.readAsStringSync());
        for (final e in _companions.entries) {
          final immutable = {
            for (final c in ledgerImmutableColumns[e.key]!) camel(c),
          };
          for (final call in nonInsertCalls(code, e.value)) {
            for (final column in immutable) {
              expect(RegExp('\\b$column\\s*:').hasMatch(call), isFalse,
                  reason: '${f.path}: ${e.value}(...) writes $column');
            }
            expect(RegExp(r'\bdeletedAt\s*:').hasMatch(call), isFalse,
                reason: '${f.path}: ${e.value}(...) writes deletedAt: a '
                    'ledger row is voided, never deleted');
          }
        }
      }
    });

    test(
        'the companions of the ledger tables are only built in the finance '
        'repositories', () {
      // (Importer code inserts through its own writer; a repository outside the
      // finance directory must not touch the ledger.)
      for (final f in dartFiles('lib/src/repository')) {
        if (f.path.contains('/finance/')) continue;
        final code = codeOnly(f.readAsStringSync());
        for (final name in _companions.values) {
          expect(code.contains(name), isFalse,
              reason: '${f.path} builds $name outside the finance layer');
        }
      }
    });

    test('no raw UPDATE of a ledger table, and no tombstone of one', () {
      for (final f in dartFiles('lib/src/repository')) {
        final text = f.readAsStringSync();
        for (final table in _companions.keys) {
          expect(
              RegExp('UPDATE\\s+$table\\s+SET', caseSensitive: false)
                  .hasMatch(text),
              isFalse,
              reason: '${f.path} updates $table with raw SQL');
          expect(RegExp('softDelete\\(\\s*\'$table\'').hasMatch(text), isFalse,
              reason: '${f.path} tombstones a $table row');
        }
      }
    });
  });
}
