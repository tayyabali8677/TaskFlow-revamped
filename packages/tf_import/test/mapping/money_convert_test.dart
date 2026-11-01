import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_import/src/mapping/finance/money_convert.dart';

int? conv(num v,
        {Currency c = Currency.pkr,
        SubMinorPolicy p = SubMinorPolicy.reject}) =>
    legacyNumberToMinor(v, currency: c, policy: p).minor;

MoneyRejection? rej(num v,
        {Currency c = Currency.pkr,
        SubMinorPolicy p = SubMinorPolicy.reject}) =>
    legacyNumberToMinor(v, currency: c, policy: p).rejection;

void main() {
  group('float artefacts convert exactly', () {
    test('0.1 + 0.2 is 30 minor', () {
      expect(0.1 + 0.2, isNot(0.3)); // the artefact is real
      expect(conv(0.1 + 0.2), 30);
    });
    test('19.99 is 1999', () => expect(conv(19.99), 1999));
    test('whole numbers, ints and doubles', () {
      expect(conv(0), 0);
      expect(conv(-0.0), 0);
      expect(conv(500), 50000);
      expect(conv(500.0), 50000);
      expect(conv(1000.5), 100050);
    });
    test('negatives keep their sign', () {
      expect(conv(-19.99), -1999);
      expect(conv(-(0.1 + 0.2)), -30);
    });
    test('residual of 1e-7 of a minor unit is accepted', () {
      // 12.5 + 1e-9 major = 1250.0000001 minor.
      final r = legacyNumberToMinor(12.5 + 1e-9);
      expect(r.minor, 1250);
      expect(r.rounded, isFalse);
    });
    test('many small doubles summed one by one', () {
      var s = 0.0;
      for (var i = 0; i < 10; i++) {
        s += 0.1;
      }
      expect(s, isNot(1.0));
      expect(conv(s), 100);
    });
  });

  group('sub-minor precision', () {
    test('10.005 is rejected by default', () {
      expect(rej(10.005), MoneyRejection.subMinorPrecision);
    });
    test('1.005 and 2.675 rejected (they are not 2-dp values)', () {
      expect(rej(1.005), MoneyRejection.subMinorPrecision);
      expect(rej(2.675), MoneyRejection.subMinorPrecision);
    });
    test('lenient policy follows the exact value, like toFixed(2)', () {
      const p = SubMinorPolicy.roundHalfAwayFromZero;
      expect(conv(1.005, p: p), 100); // 1.00499999999999989...
      expect(conv(2.675, p: p), 267); // 2.67499999999999982...
      expect(conv(10.005, p: p), 1001); // 10.00500000000000078...
      expect(conv(0.125, p: p), 13); // exact tie: away from zero
      expect(conv(-0.125, p: p), -13);
      expect(conv(0.124, p: p), 12);
      expect(legacyNumberToMinor(0.125, policy: p).rounded, isTrue);
    });
    test('zero-decimal and three-decimal currencies', () {
      expect(conv(1500, c: Currency.jpy), 1500);
      expect(rej(1500.5, c: Currency.jpy), MoneyRejection.subMinorPrecision);
      expect(conv(1.234, c: Currency.kwd), 1234);
      expect(conv(0.1 + 0.2, c: Currency.kwd), 300);
    });
  });

  group('rejections are reported, not thrown', () {
    test('NaN and Infinity', () {
      expect(rej(double.nan), MoneyRejection.notANumber);
      expect(rej(double.infinity), MoneyRejection.infinite);
      expect(rej(double.negativeInfinity), MoneyRejection.infinite);
    });
    test('out of range', () {
      expect(rej(1e21), MoneyRejection.outOfRange);
      expect(rej(-1e21), MoneyRejection.outOfRange);
      expect(rej(1e300), MoneyRejection.outOfRange);
      expect(rej(9007199254740993 ~/ 1), MoneyRejection.outOfRange); // int
      // 2^53 minor units is the limit (int major units keep this exact).
      expect(conv(90071992547409), 9007199254740900);
      expect(rej(90071992547410), MoneyRejection.outOfRange);
      expect(rej(90071992547410.0), MoneyRejection.outOfRange);
    });
    test('lenient policy still rejects non-finite and out of range', () {
      const p = SubMinorPolicy.roundHalfAwayFromZero;
      expect(rej(double.nan, p: p), MoneyRejection.notANumber);
      expect(rej(1e21, p: p), MoneyRejection.outOfRange);
    });
    test('subnormal and tiny values are sub-minor, not zero', () {
      expect(rej(5e-324), isNull); // residual far below 1e-6 -> artefact of 0
      expect(conv(5e-324), 0);
      expect(rej(0.001), MoneyRejection.subMinorPrecision);
    });
  });

  group('property: every 2-decimal value converts exactly', () {
    test('10,000 random trials, zero conversion errors', () {
      final rnd = Random(2026);
      for (var i = 0; i < 10000; i++) {
        final magnitude = pow(10, rnd.nextInt(10)).toInt(); // up to 1e9 paisa
        final minor = (rnd.nextInt(1 << 30) % (magnitude * 100)) *
            (rnd.nextBool() ? 1 : -1);
        // How the old app would hold it: a double of major units.
        final asDouble = minor / 100.0;
        expect(conv(asDouble), minor, reason: '$asDouble');
      }
    });
    test('values computed by float arithmetic still land on the paisa', () {
      final rnd = Random(7);
      for (var i = 0; i < 2000; i++) {
        final a = rnd.nextInt(100000) / 100.0;
        final b = rnd.nextInt(100000) / 100.0;
        final expected = (a * 100).round() + (b * 100).round();
        expect(conv(a + b), expected, reason: '$a + $b');
      }
    });
  });

  group('large magnitudes: clean 2-dp values are not rejected', () {
    test('known cases', () {
      expect(conv(123456789.01), 12345678901);
      expect(conv(1e9 + 0.07), 100000000007);
      expect(conv(9007199254740.99), 900719925474099);
      expect(conv(200000000.07), 20000000007);
      expect(rej(1e9 + 0.005), MoneyRejection.subMinorPrecision);
      expect(rej(10.005), MoneyRejection.subMinorPrecision);
    });
    test('random clean 2-dp values up to 9e12 all convert exactly', () {
      final rnd = Random(99);
      for (var i = 0; i < 20000; i++) {
        final minor = rnd.nextInt(1 << 30) * (1 + rnd.nextInt(2000));
        expect(conv(minor / 100.0), minor, reason: '${minor / 100.0}');
      }
    });
    test('sums of noisy doubles at 1e9 scale', () {
      var s = 1e9;
      for (var i = 0; i < 3; i++) {
        s += 0.1;
      }
      expect(conv(s), 100000000030);
    });
  });
}
