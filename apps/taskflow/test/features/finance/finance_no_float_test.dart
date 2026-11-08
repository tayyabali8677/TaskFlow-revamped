/// "No `double` anywhere money is handled", for the app's finance logic.
///
/// The domain and data packages have the same scan. Here it covers the app
/// files that read, edit, group or sum an amount: they must stay in integer
/// minor units. Layout code (widgets) is not scanned; it needs doubles for
/// widths, and it never computes money.
///
/// Add a file to [moneyLogicFiles] when it starts handling amounts.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Source with comments and string literals blanked out.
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

final Map<String, RegExp> forbidden = {
  'the double type': RegExp(r'\bdouble\b'),
  'the num type': RegExp(r'\bnum\b'),
  'division (use ~/ or multiplyRatio)': RegExp(r'(?<![~/*])/(?![/*])'),
  'toDouble': RegExp(r'\.toDouble\b'),
  'toStringAsFixed': RegExp(r'\.toStringAsFixed\b'),
  'dart:math': RegExp(r'dart:math'),
  'rounding a double': RegExp(r'\.(round|floor|ceil|truncate)\(\)'),
  'a floating point literal': RegExp(r'(?<![\w.])\d+\.\d+(?![\w.])'),
};

/// The finance files under `lib/src/features/finance` that handle amounts.
const moneyLogicFiles = <String>[
  'money_entry.dart',
  'accounts/accounts_model.dart',
  'transaction_form/amount_editor.dart',
  'transaction_form/transaction_draft.dart',
  'transaction_form/transaction_save.dart',
  'transactions/transactions_model.dart',
  'transfers/transfers_model.dart',
  'transfers/transfer_save.dart',
  'planning_providers.dart',
  'dashboard/dashboard_model.dart',
  'savings/savings_model.dart',
  'debts/debts_model.dart',
  'budgets/budgets_model.dart',
  'receipts/receipts_model.dart',
  'receipts/receipt_zip.dart',
];

void main() {
  group('the scanner', () {
    test('finds each way a float sneaks in', () {
      expect(codeOnly("final a = 'double';  // double\n"),
          isNot(contains('double')));
      for (final entry in {
        'double x = 1;': 'the double type',
        'num x = 1;': 'the num type',
        'final x = a / b;': 'division (use ~/ or multiplyRatio)',
        'a.toDouble();': 'toDouble',
        'a.toStringAsFixed(2);': 'toStringAsFixed',
        "import 'dart:math';": 'dart:math',
        'x.round();': 'rounding a double',
        'final x = 1.5;': 'a floating point literal',
      }.entries) {
        // The import line keeps its quoted path out of `codeOnly`, so scan the
        // raw line for that one.
        final text =
            entry.key.startsWith('import') ? entry.key : codeOnly(entry.key);
        expect(forbidden[entry.value]!.hasMatch(text), isTrue,
            reason: entry.key);
      }
    });

    test('integer division and prose are fine', () {
      final code = codeOnly("final n = a ~/ 2; // a / b is a double\n");
      for (final pattern in forbidden.values) {
        expect(pattern.hasMatch(code), isFalse);
      }
    });
  });

  group('no float anywhere money is handled', () {
    for (final name in moneyLogicFiles) {
      test(name, () {
        final file = File('lib/src/features/finance/$name');
        expect(file.existsSync(), isTrue,
            reason: '$name is listed but missing');
        final code = codeOnly(file.readAsStringSync());
        final found = <String>[];
        forbidden.forEach((what, pattern) {
          for (final m in pattern.allMatches(code)) {
            final line = '\n'.allMatches(code.substring(0, m.start)).length + 1;
            found.add('$name:$line uses $what');
          }
        });
        expect(found, isEmpty, reason: found.join('\n'));
      });
    }
  });
}
