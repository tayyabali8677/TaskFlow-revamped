/// The amount editor behind the keypad: what each key does to the text, and
/// that whatever it builds reads back as the exact amount.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/money_entry.dart';
import 'package:taskflow/src/features/finance/transaction_form/amount_editor.dart';
import 'package:tf_domain/tf_domain.dart';

String _type(AmountEditor e, List<Object> keys, [String start = '']) {
  var t = start;
  for (final k in keys) {
    t = switch (k) {
      final int d => e.digit(t, d),
      '.' => e.decimalPoint(t),
      '<' => e.backspace(t),
      _ => throw ArgumentError(k),
    };
  }
  return t;
}

void main() {
  const pkr = AmountEditor(decimals: 2);

  group('digits and the point', () {
    test('build an amount key by key', () {
      expect(_type(pkr, [1, 2, '.', 5, 0]), '12.50');
    });

    test('a leading zero is replaced, a lone zero stays', () {
      expect(_type(pkr, [0, 0, 0]), '0');
      expect(_type(pkr, [0, 5]), '5');
      expect(_type(pkr, [0, '.', 0, 5]), '0.05');
    });

    test('the point on an empty field writes 0. and a second is ignored', () {
      expect(_type(pkr, ['.']), '0.');
      expect(_type(pkr, [1, '.', 5, '.']), '1.5');
    });

    test('digits past the currency decimals are ignored', () {
      expect(_type(pkr, [1, '.', 2, 3, 4]), '1.23');
      expect(_type(const AmountEditor(decimals: 3), [1, '.', 2, 3, 4, 5]),
          '1.234');
    });

    test('a currency without decimals has no point', () {
      const jpy = AmountEditor(decimals: 0);
      expect(_type(jpy, [5, '.', 0]), '50');
    });

    test('the integer part stops at 12 digits', () {
      final t = _type(pkr, [for (var i = 0; i < 20; i++) 9]);
      expect(t, '9' * maxIntegerDigits);
    });

    test('backspace removes one character; clear removes all', () {
      expect(_type(pkr, ['<'], '12.5'), '12.');
      expect(_type(pkr, ['<'], ''), '');
      expect(pkr.clear(), '');
    });

    test('typed digits of another script are kept and extended', () {
      // An Urdu "12" typed on a hardware keyboard, then a keypad 5.
      expect(pkr.digit('۱۲', 5), '۱۲5');
      // The Arabic decimal mark counts as the point.
      expect(pkr.decimalPoint('1٫5'), '1٫5');
    });
  });

  group('what the keys build is read exactly', () {
    test('the largest keypad amount is within what the ledger holds', () {
      for (final c in [Currency.pkr, Currency.jpy, Currency.kwd]) {
        final editor = AmountEditor(decimals: c.decimals);
        var t = '';
        for (var i = 0; i < maxIntegerDigits; i++) {
          t = editor.digit(t, 9);
        }
        if (c.decimals > 0) {
          t = editor.decimalPoint(t);
          for (var i = 0; i < c.decimals; i++) {
            t = editor.digit(t, 9);
          }
        }
        final entry = parseAmountEntry(t, c);
        expect(entry, isA<AmountOk>(), reason: '${c.code} $t');
      }
    });

    test('12.50 is 1250 minor units, never a float', () {
      final entry = parseAmountEntry('12.50', Currency.pkr);
      expect((entry as AmountOk).money.minorUnits, 1250);
    });
  });

  group('parseAmountEntry', () {
    test('every problem is named', () {
      AmountProblem? p(String text, [AmountRule rule = AmountRule.positive]) {
        final e = parseAmountEntry(text, Currency.pkr, rule: rule);
        return e is AmountBad ? e.problem : null;
      }

      expect(p(''), AmountProblem.empty);
      expect(p('   '), AmountProblem.empty);
      expect(p('abc'), AmountProblem.notANumber);
      expect(p('1.2.3'), AmountProblem.notANumber);
      expect(p('12.345'), AmountProblem.tooManyDecimals);
      expect(p('1,23'), AmountProblem.badGrouping);
      expect(p('99999999999999999999'), AmountProblem.tooLarge);
      expect(p(r'$5'), AmountProblem.wrongCurrency);
      expect(p('0'), AmountProblem.zero);
      expect(p('0.00'), AmountProblem.zero);
      expect(p('-5'), AmountProblem.negative);
      expect(p('0', AmountRule.nonNegative), isNull);
      expect(p('-5', AmountRule.nonNegative), AmountProblem.negative);
      expect(p('-5', AmountRule.any), isNull);
    });

    test('Latin, Arabic-Indic and Urdu digits all read the same', () {
      for (final text in ['1,250.50', '١٬٢٥٠٫٥٠', '۱۲۵۰٫۵۰']) {
        final e = parseAmountEntry(text, Currency.pkr);
        expect(e, isA<AmountOk>(), reason: text);
        expect((e as AmountOk).money.minorUnits, 125050, reason: text);
      }
    });

    test('amountFieldText is what a form puts back in a field', () {
      expect(amountFieldText(const Money(125050, Currency.pkr)), '1250.50');
      expect(amountFieldText(const Money(500, Currency.jpy)), '500');
      expect(amountFieldText(const Money(-1234, Currency.kwd)), '-1.234');
      expect(
        (parseAmountEntry(
                    amountFieldText(const Money(7, Currency.pkr)), Currency.pkr)
                as AmountOk)
            .money,
        const Money(7, Currency.pkr),
      );
    });
  });
}
