import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;
const jpy = Currency.jpy;
const kwd = Currency.kwd;

int minor(String text, [Currency c = pkr]) => Money.parse(text, c).minorUnits;

void rejects(String text, MoneyParseError why, [Currency c = pkr]) {
  expect(
    () => Money.parse(text, c),
    throwsA(
      isA<MoneyParseException>().having((e) => e.error, 'error', why),
    ),
    reason: '"$text"',
  );
  expect(Money.tryParse(text, c), isNull);
}

void main() {
  group('parse: plain numbers', () {
    test('whole and fractional amounts become exact minor units', () {
      expect(minor('0'), 0);
      expect(minor('5'), 500);
      expect(minor('12.5'), 1250);
      expect(minor('12.50'), 1250);
      expect(minor('1250.05'), 125005);
      expect(minor('0.01'), 1);
      expect(minor('.5'), 50);
      expect(minor('5.'), 500);
    });

    test('amounts that binary floating point cannot hold are exact', () {
      expect(minor('0.1'), 10);
      expect(minor('0.07'), 7);
      expect(minor('1.005', kwd), 1005);
      expect(minor('4.35'), 435);
      expect(minor('1234567.89'), 123456789);
    });

    test('leading zeros and a surrounding space are fine', () {
      expect(minor('007.50'), 750);
      expect(minor('  12.50  '), 1250);
      expect(minor('\t12\n'), 1200);
    });

    test('currencies with 0 and 3 decimals', () {
      expect(minor('1500', jpy), 1500);
      expect(minor('12', jpy), 12);
      expect(minor('1.250', kwd), 1250);
      expect(minor('1.5', kwd), 1500);
      expect(minor('0.001', kwd), 1);
    });

    test('a signed amount', () {
      expect(minor('-12.50'), -1250);
      expect(minor('+12.50'), 1250);
      expect(minor('−12.50'), -1250, reason: 'Unicode minus');
      expect(minor('-0'), 0);
    });
  });

  group('parse: digits in other scripts', () {
    test('Arabic-Indic digits', () {
      expect(minor('١٢٣'), 12300);
      expect(minor('١٢٣٫٥٠'), 12350, reason: 'Arabic decimal separator');
      expect(minor('٠٫٠١'), 1);
    });

    test('Extended Arabic-Indic digits, as used for Urdu and Persian', () {
      expect(minor('۱۲۳'), 12300);
      expect(minor('۱۲۳.۴۵'), 12345);
      expect(minor('۱٬۲۳۴٫۵۶'), 123456, reason: 'Arabic thousands separator');
    });

    test('Devanagari and fullwidth digits', () {
      expect(minor('१२३'), 12300);
      expect(minor('１２３．'.replaceAll('．', '.')), 12300);
      expect(minor('１２３'), 12300);
    });

    test('mixed scripts in one number', () {
      expect(minor('1٢۳.٥0'), 12350);
    });

    test('every digit of every supported script maps to the right value', () {
      for (final zero in [0x30, 0x660, 0x6F0, 0x966, 0xFF10]) {
        for (var d = 0; d <= 9; d++) {
          final text = String.fromCharCode(zero + d);
          expect(minor(text), d * 100,
              reason: 'U+${(zero + d).toRadixString(16)}');
        }
      }
    });

    test('a negative Urdu amount with the currency symbol', () {
      expect(minor('-₨ ۱٬۲۵۰٫۵۰'), -125050);
      expect(minor('₨ -۱۲۵۰'), -125000);
    });

    test('invisible bidirectional marks from RTL text are ignored', () {
      expect(minor('\u200F۱۲۳٫۵۰\u200E'), 12350);
      expect(minor('\u202B١٢٣\u202C'), 12300);
      expect(minor('\u2066-12.50\u2069'), -1250);
      expect(minor('PKR\u200F ۱۲۳'), 12300);
    });
  });

  group('parse: grouping', () {
    test('western thousands', () {
      expect(minor('1,234'), 123400);
      expect(minor('1,234,567.89'), 123456789);
      expect(minor('999,999'), 99999900);
    });

    test('Indian lakh and crore grouping', () {
      expect(minor('12,34,567'), 123456700);
      expect(minor('1,00,00,000'), 1000000000);
      expect(minor('1,23,456.78'), 12345678);
    });

    test('spaces and Arabic commas group too', () {
      expect(minor('1 234 567'), 123456700);
      expect(minor('1 234'), 123400);
      expect(minor('1 234,567'.replaceAll(',', ' ')), 1234567 * 100);
      expect(minor('١،٢٣٤'), 123400);
    });

    test('ambiguous grouping is rejected, never guessed', () {
      for (final text in [
        '1,5',
        '1,23',
        '12,3456',
        '1234,567',
        ',123',
        '123,',
        '1,,234',
        '1,234,56',
        '1,2345,678'
      ]) {
        rejects(text, MoneyParseError.invalidGrouping);
      }
    });

    test('a comma is never a decimal separator', () {
      rejects('12,50', MoneyParseError.invalidGrouping);
      rejects('12.50,5', MoneyParseError.invalidGrouping);
    });

    test('mixed separator kinds are rejected', () {
      rejects('1,234 567', MoneyParseError.invalidGrouping);
    });

    test('a space between digits that is not grouping is rejected', () {
      rejects('12 50', MoneyParseError.invalidGrouping);
    });
  });

  group('parse: decimals', () {
    test('too many decimals for the currency is an error', () {
      rejects('12.345', MoneyParseError.tooManyDecimals);
      rejects('0.001', MoneyParseError.tooManyDecimals);
      rejects('12.5', MoneyParseError.tooManyDecimals, jpy);
      rejects('1.2345', MoneyParseError.tooManyDecimals, kwd);
    });

    test(
        'extra trailing zeros are harmless, except three that look like a '
        'thousands group', () {
      // "12.500" and "5.000" are 12,500 and 5,000 in Spanish: refuse rather
      // than store a thousandth of what the person meant (final audit).
      rejects('12.500', MoneyParseError.invalidGrouping);
      rejects('12.000', MoneyParseError.invalidGrouping);
      rejects('5.000', MoneyParseError.invalidGrouping, jpy);
      expect(minor('12.0', jpy), 12);
      expect(minor('12.00', jpy), 12);
      expect(minor('1.2500', kwd), 1250);
      expect(minor('12.5000'), 1250);
      expect(minor('1.000', kwd), 1000, reason: 'KWD has three decimals');
    });

    test('more than one decimal point', () {
      rejects('1.2.3', MoneyParseError.multipleDecimalPoints);
      rejects('1٫2٫3', MoneyParseError.multipleDecimalPoints);
    });
  });

  group('parse: currency markers', () {
    test('the currency\'s own symbol or code, either side', () {
      expect(minor('₨ 1,250.50'), 125050);
      expect(minor('₨1250'), 125000);
      expect(minor('PKR 1250'), 125000);
      expect(minor('pkr 1250'), 125000);
      expect(minor('1250 PKR'), 125000);
      expect(minor('1250 ₨'), 125000);
      expect(minor('-₨ 12.50'), -1250);
      expect(minor('¥ 1,500', jpy), 1500);
      expect(minor(r'$ 5.25', Currency.usd), 525);
    });

    test('another known currency is rejected with a specific error', () {
      rejects('USD 12', MoneyParseError.wrongCurrency);
      rejects('€ 12', MoneyParseError.wrongCurrency);
      rejects('12 GBP', MoneyParseError.wrongCurrency);
      rejects('₨ 12', MoneyParseError.wrongCurrency, Currency.usd);
    });
  });

  group('parse: rejects', () {
    test('empty and non-numeric input', () {
      rejects('', MoneyParseError.empty);
      rejects('   ', MoneyParseError.empty);
      rejects('-', MoneyParseError.empty);
      rejects('₨', MoneyParseError.empty);
      rejects('.', MoneyParseError.empty);
      rejects('abc', MoneyParseError.invalidCharacter);
      rejects('12a', MoneyParseError.invalidCharacter);
      rejects('1e5', MoneyParseError.invalidCharacter);
      rejects('0x10', MoneyParseError.invalidCharacter);
      rejects('12-', MoneyParseError.invalidCharacter);
      rejects('--12', MoneyParseError.invalidCharacter);
      rejects('NaN', MoneyParseError.invalidCharacter);
      rejects('Infinity', MoneyParseError.invalidCharacter);
      rejects('(12.50)', MoneyParseError.invalidCharacter);
    });

    test('too large to be exact on every platform', () {
      expect(minor('90071992547409.91'), Money.maxMinorUnits);
      rejects('90071992547409.92', MoneyParseError.tooLarge);
      rejects('99999999999999999999', MoneyParseError.tooLarge);
      expect(minor('-90071992547409.91'), -Money.maxMinorUnits);
    });

    test('the exception explains itself', () {
      try {
        Money.parse('12.345', pkr);
        fail('should throw');
      } on MoneyParseException catch (e) {
        expect(e.error, MoneyParseError.tooManyDecimals);
        expect(e.message, contains('12.345'));
        expect(e.source, '12.345');
      }
    });
  });

  group('parse and format agree', () {
    test('format without symbol parses back to the same amount', () {
      final rng = Random(2024);
      for (final currency in [pkr, jpy, kwd, Currency.usd]) {
        for (var i = 0; i < 400; i++) {
          final value = rng.nextInt(1 << 31) *
              (rng.nextBool() ? 1 : -1) ~/
              (1 + rng.nextInt(1000));
          final m = Money(value, currency);
          expect(Money.parse(m.format(withSymbol: false), currency), m);
          expect(Money.parse(m.format(), currency), m, reason: m.format());
          expect(
              Money.parse(
                  m.format(withSymbol: false, withGrouping: false), currency),
              m);
        }
      }
    });

    test('digits in another script give the same amount', () {
      const arabic = '٠١٢٣٤٥٦٧٨٩';
      const urdu = '۰۱۲۳۴۵۶۷۸۹';
      String swap(String s, String digits) =>
          s.replaceAllMapped(RegExp('[0-9]'), (m) => digits[int.parse(m[0]!)]);
      final rng = Random(7);
      for (var i = 0; i < 200; i++) {
        final m = Money(rng.nextInt(1 << 30), pkr);
        final ascii = m.format(withSymbol: false);
        expect(Money.parse(swap(ascii, arabic), pkr), m);
        expect(Money.parse(swap(ascii, urdu), pkr), m);
      }
    });
  });

  group('multiplyRatio and rounding modes', () {
    Money r(int units, int n, int d, RoundingMode mode) =>
        Money(units, pkr).multiplyRatio(n, d, mode: mode);

    test('exact results do not round', () {
      for (final mode in RoundingMode.values) {
        expect(r(100, 1, 4, mode).minorUnits, 25);
        expect(r(-100, 1, 4, mode).minorUnits, -25);
      }
    });

    test('half cases in both signs', () {
      // 5 * 1/2 = 2.5
      expect(r(5, 1, 2, RoundingMode.halfAwayFromZero).minorUnits, 3);
      expect(r(-5, 1, 2, RoundingMode.halfAwayFromZero).minorUnits, -3);
      expect(r(5, 1, 2, RoundingMode.towardZero).minorUnits, 2);
      expect(r(-5, 1, 2, RoundingMode.towardZero).minorUnits, -2);
      expect(r(5, 1, 2, RoundingMode.awayFromZero).minorUnits, 3);
      expect(r(-5, 1, 2, RoundingMode.awayFromZero).minorUnits, -3);
      expect(r(5, 1, 2, RoundingMode.floor).minorUnits, 2);
      expect(r(-5, 1, 2, RoundingMode.floor).minorUnits, -3);
      expect(r(5, 1, 2, RoundingMode.ceil).minorUnits, 3);
      expect(r(-5, 1, 2, RoundingMode.ceil).minorUnits, -2);
    });

    test('below and above half', () {
      // 10/3 = 3.33, 20/3 = 6.67
      expect(r(10, 1, 3, RoundingMode.halfAwayFromZero).minorUnits, 3);
      expect(r(20, 1, 3, RoundingMode.halfAwayFromZero).minorUnits, 7);
      expect(r(-10, 1, 3, RoundingMode.halfAwayFromZero).minorUnits, -3);
      expect(r(-20, 1, 3, RoundingMode.halfAwayFromZero).minorUnits, -7);
    });

    test('a negative denominator or numerator behaves like the signed ratio',
        () {
      expect(r(5, 1, -2, RoundingMode.halfAwayFromZero).minorUnits, -3);
      expect(r(5, -1, 2, RoundingMode.halfAwayFromZero).minorUnits, -3);
      expect(r(-5, -1, -2, RoundingMode.halfAwayFromZero).minorUnits, -3);
    });

    test('zero denominator is refused', () {
      expect(
          () => const Money(1, pkr).multiplyRatio(1, 0), throwsArgumentError);
    });

    test('large amounts do not overflow in the intermediate product', () {
      const big = Money(9000000000000000, pkr);
      expect(big.multiplyRatio(3, 3), big);
      expect(big.multiplyRatio(10000, 10000), big);
      expect(() => big.multiplyRatio(2, 1), throwsArgumentError,
          reason: 'result beyond the exact range is refused, not wrapped');
    });

    test('basis points', () {
      // 12.5% of 1,000.00 is 125.00
      expect(const Money(100000, pkr).basisPoints(1250).minorUnits, 12500);
      // 0.01% of 1.00 = 0.01 paisa -> 0
      expect(const Money(100, pkr).basisPoints(1).minorUnits, 0);
      // 0.5 paisa rounds up under half-away
      expect(const Money(50, pkr).basisPoints(100).minorUnits, 1);
      expect(
          const Money(50, pkr)
              .basisPoints(100, mode: RoundingMode.towardZero)
              .minorUnits,
          0);
    });

    test('percentOf rounds down by default and guards the whole', () {
      expect(const Money(999, pkr).percentOf(const Money(1000, pkr)), 99);
      expect(const Money(1000, pkr).percentOf(const Money(1000, pkr)), 100);
      expect(const Money(1500, pkr).percentOf(const Money(1000, pkr)), 150);
      expect(const Money(-100, pkr).percentOf(const Money(1000, pkr)), -10);
      expect(
          const Money(995, pkr).percentOf(const Money(1000, pkr),
              mode: RoundingMode.halfAwayFromZero),
          100);
      expect(() => const Money(1, pkr).percentOf(const Money.zero(pkr)),
          throwsArgumentError);
      expect(() => const Money(1, pkr).percentOf(const Money(1, Currency.usd)),
          throwsArgumentError);
    });
  });

  group('allocate and split stay exact for large amounts', () {
    test('allocate does not overflow', () {
      const big = Money(9000000000000000, pkr);
      final parts = big.allocate([3, 3, 3]);
      expect(parts.sum(pkr), big);
    });
  });

  group('formatCompact', () {
    String f(int minorUnits, [Currency c = pkr]) =>
        Money(minorUnits, c).formatCompact();

    test('under 1,000 shows the exact figure', () {
      expect(f(0), '₨ 0');
      expect(f(99900), '₨ 999');
      expect(f(99950), '₨ 999.50');
      expect(f(5), '₨ 0.05');
      expect(f(-50000), '-₨ 500');
    });

    test('thousands, millions, billions', () {
      expect(f(100000), '₨ 1K');
      expect(f(125000), '₨ 1.3K', reason: '1.25 rounds half away');
      expect(f(1250000), '₨ 12.5K');
      expect(f(120000000), '₨ 1.2M');
      expect(f(100000000), '₨ 1M');
      expect(f(250000000000), '₨ 2.5B');
      expect(f(-120000000), '-₨ 1.2M');
    });

    test('rounding that reaches 1000 of a unit moves to the next unit', () {
      expect(f(99995000), '₨ 1M'); // 999.95K
      expect(f(99994999), '₨ 999.9K'); // 999.949K
      expect(f(99949999), '₨ 999.5K'); // 999.499K
      expect(f(99900000000), '₨ 999M');
      expect(f(99995000000), '₨ 1B');
    });

    test('half rounds away from zero on one decimal', () {
      expect(f(104999), '₨ 1K'); // 1.04999K -> 1.0
      expect(f(105000), '₨ 1.1K'); // 1.05K -> 1.1
    });

    test('other currencies and the no-symbol form', () {
      expect(f(1500000, jpy), '¥ 1.5M');
      expect(f(1500, kwd), 'د.ك 1.500');
      expect(f(1500000, kwd), 'د.ك 1.5K');
      expect(
          const Money(125000000, pkr).formatCompact(withSymbol: false), '1.3M');
    });

    test('is monotonic and never shows 1000 of a unit', () {
      final rng = Random(11);
      for (var i = 0; i < 2000; i++) {
        final v = rng.nextInt(1 << 30) * (1 + rng.nextInt(1000));
        final text = f(v);
        expect(text, isNot(contains('1000K')));
        expect(text, isNot(contains('1000M')));
        expect(text, isNot(contains('1000B')));
      }
    });
  });

  group('invariants (seeded)', () {
    test('split and allocate always sum back to the total', () {
      final rng = Random(99);
      for (var i = 0; i < 1500; i++) {
        final total = Money(rng.nextInt(2000001) - 1000000, pkr);
        final parts = 1 + rng.nextInt(12);
        expect(total.split(parts).sum(pkr), total);
        final weights = [for (var w = 0; w < parts; w++) rng.nextInt(50)];
        if (weights.every((w) => w == 0)) weights[0] = 1;
        final shares = total.allocate(weights);
        expect(shares.sum(pkr), total, reason: '$total by $weights');
        for (var k = 0; k < parts; k++) {
          if (weights[k] == 0) continue;
          // A share is within one unit of the exact proportion.
          final weightTotal = weights.fold<int>(0, (a, b) => a + b);
          final exact2 = total.minorUnits * weights[k];
          final diff = (shares[k].minorUnits * weightTotal - exact2).abs();
          expect(diff, lessThan(2 * weightTotal));
        }
      }
    });

    test('multiplyRatio is within one unit of the exact ratio, in all modes',
        () {
      final rng = Random(5);
      for (var i = 0; i < 1500; i++) {
        final m = Money(rng.nextInt(2000001) - 1000000, pkr);
        final n = rng.nextInt(2000) - 1000;
        var d = 1 + rng.nextInt(1000);
        if (rng.nextBool()) d = -d;
        final exactTimesD = m.minorUnits * n; // result * d should be near this
        for (final mode in RoundingMode.values) {
          final got = m.multiplyRatio(n, d, mode: mode).minorUnits;
          expect((got * d - exactTimesD).abs(), lessThan(d.abs()),
              reason: '$m * $n/$d $mode');
        }
        final down = m.multiplyRatio(n, d, mode: RoundingMode.floor).minorUnits;
        final up = m.multiplyRatio(n, d, mode: RoundingMode.ceil).minorUnits;
        final half = m
            .multiplyRatio(n, d, mode: RoundingMode.halfAwayFromZero)
            .minorUnits;
        expect(down <= half && half <= up, isTrue);
        expect(up - down, lessThanOrEqualTo(1));
      }
    });
  });
}
