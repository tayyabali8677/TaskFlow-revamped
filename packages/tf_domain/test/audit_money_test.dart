// ignore_for_file: prefer_const_constructors
/// Adversarial audit of Money parsing, rounding, allocation and compact
/// formatting. Deterministic seeds only.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;

BigInt _floorDiv(BigInt a, BigInt b) {
  var q = a ~/ b;
  if (a.remainder(b) != BigInt.zero && a.isNegative != b.isNegative) {
    q -= BigInt.one;
  }
  return q;
}

void main() {
  group('allocate', () {
    test('parts sum to the total for random weights, amounts and signs', () {
      for (final seed in List.generate(60, (i) => i)) {
        final rng = Random(seed);
        final n = rng.nextInt(7) + 1;
        final weights = [
          for (var i = 0; i < n; i++)
            rng.nextInt(3) == 0 ? 0 : rng.nextInt(1000),
        ];
        if (weights.every((w) => w == 0)) weights[0] = 1;
        final amount = rng.nextInt(2000001) - 1000000;
        final parts = Money(amount, pkr).allocate(weights);
        expect(
          parts.fold<int>(0, (a, p) => a + p.minorUnits),
          amount,
          reason: 'seed $seed weights $weights amount $amount',
        );
        final total = weights.fold<int>(0, (a, b) => a + b);
        for (var i = 0; i < n; i++) {
          if (weights[i] == 0) {
            expect(parts[i].minorUnits, 0, reason: 'seed $seed zero weight');
          }
          final exact = amount * weights[i] / total;
          expect(
            (parts[i].minorUnits - exact).abs() < 1.0001,
            isTrue,
            reason: 'seed $seed part $i',
          );
        }
      }
    });

    test('weights whose sum exceeds 63 bits are not silently wrapped', () {
      const w = 1 << 62;
      // Four of them sum to exactly 2^64, which wrapped to zero and threw.
      expect(Money(400, pkr).allocate([w, w, w, w]).map((p) => p.minorUnits), [
        100,
        100,
        100,
        100,
      ]);
      // Uneven weights summing past 2^63 wrapped to a negative total.
      expect(
        Money(
          300,
          pkr,
        ).allocate([3 << 61, 1 << 61, 1 << 62]).map((p) => p.minorUnits),
        [150, 50, 100],
      );
    });

    test('split is exact and even for negative and positive amounts', () {
      for (final amount in [-7, -1, 0, 1, 7, 100, -100]) {
        for (var n = 1; n <= 6; n++) {
          final parts = Money(amount, pkr).split(n);
          expect(parts.fold<int>(0, (a, p) => a + p.minorUnits), amount);
          final mn = parts.map((p) => p.minorUnits).reduce(min);
          final mx = parts.map((p) => p.minorUnits).reduce(max);
          expect(mx - mn <= 1, isTrue);
        }
      }
    });
  });

  group('multiplyRatio matches an exact BigInt oracle', () {
    test('every mode, both signs, both denominator signs', () {
      final rng = Random(7);
      for (var i = 0; i < 4000; i++) {
        final a = rng.nextInt(2000001) - 1000000;
        final n = rng.nextInt(2001) - 1000;
        var d = rng.nextInt(2001) - 1000;
        if (d == 0) d = 3;
        final num = BigInt.from(a) * BigInt.from(n);
        final den = BigInt.from(d);
        final floor = _floorDiv(num, den);
        final exact = num.remainder(den) == BigInt.zero;
        final ceil = exact ? floor : floor + BigInt.one;
        final negative = num.isNegative != den.isNegative;
        final tz = negative ? ceil : floor;
        final az = negative ? floor : ceil;

        final m = Money(a, pkr);
        int run(RoundingMode mode) =>
            m.multiplyRatio(n, d, mode: mode).minorUnits;
        expect(run(RoundingMode.floor), floor.toInt(), reason: '$a*$n/$d');
        expect(run(RoundingMode.ceil), ceil.toInt(), reason: '$a*$n/$d');
        expect(run(RoundingMode.towardZero), tz.toInt(), reason: '$a*$n/$d');
        expect(run(RoundingMode.awayFromZero), az.toInt(), reason: '$a*$n/$d');

        BigInt expected;
        if (floor == ceil) {
          expected = floor;
        } else {
          final toLo = (num - floor * den).abs();
          final toHi = (ceil * den - num).abs();
          expected = toLo < toHi ? floor : (toHi < toLo ? ceil : az);
        }
        expect(
          run(RoundingMode.halfAwayFromZero),
          expected.toInt(),
          reason: '$a*$n/$d half',
        );
      }
    });
  });

  group('parse', () {
    test('rejects ambiguous European-looking groupings', () {
      for (final s in [
        '1,5',
        '1.234,56',
        '12,3456',
        '1,23',
        '1,2345',
        '1,,234',
      ]) {
        expect(Money.tryParse(s, pkr), isNull, reason: s);
      }
    });

    test('a leading-zero group is not a thousands group', () {
      // "0,500" is how a comma-decimal user writes half a rupee. Reading it
      // as five hundred rupees is a factor-of-a-thousand error.
      for (final s in ['0,500', '0 500', '00,123', '0,001', '0٬500']) {
        expect(Money.tryParse(s, pkr), isNull, reason: s);
      }
      expect(Money.parse('0.5', pkr), Money(50, pkr));
      expect(Money.parse('1,000', pkr), Money(100000, pkr));
    });

    test('mixed scripts, signs, negative zero and bidi marks', () {
      expect(Money.parse('١٢٣.4٥', pkr), Money(12345, pkr));
      expect(Money.parse('‎-‏۱٬۲۳۴٫۵۰', pkr), Money(-123450, pkr));
      expect(Money.parse('−٠', pkr), Money.zero(pkr));
      expect(Money.parse('-0.00', pkr).isNegative, isFalse);
      expect(Money.parse('-0.00', pkr).hashCode, Money.zero(pkr).hashCode);
    });

    test('bounds at 2^53 - 1 exactly', () {
      expect(
        Money.parse('90071992547409.91', pkr).minorUnits,
        Money.maxMinorUnits,
      );
      expect(Money.tryParse('90071992547409.92', pkr), isNull);
      expect(Money.tryParse('-90071992547409.92', pkr), isNull);
      expect(Money.tryParse('9' * 40, pkr), isNull);
      expect(Money.tryParse('${'0' * 40}12', pkr), Money(1200, pkr));
    });

    test('currency markers only for its own currency', () {
      expect(Money.parse('PKR 5', pkr), Money(500, pkr));
      expect(Money.parse('5 pkr', pkr), Money(500, pkr));
      expect(Money.tryParse('USD 5', pkr), isNull);
      expect(Money.tryParse(r'$5', pkr), isNull);
      expect(Money.tryParse('5 PKR PKR', pkr), isNull);
      expect(
        Money.tryParse('PKR 5 PKR', pkr),
        isNull,
        reason: 'a marker on both sides is not one amount',
      );
    });

    test('extra fraction digits: only trailing zeros are harmless', () {
      expect(Money.parse('12.500', pkr), Money(1250, pkr));
      expect(Money.tryParse('12.505', pkr), isNull);
      expect(Money.parse('5.000', Currency.jpy), Money(5, Currency.jpy));
      expect(Money.tryParse('5.5', Currency.jpy), isNull);
    });
  });

  group('formatCompact', () {
    test('never prints 1000 of a unit, and agrees with an exact oracle', () {
      final rng = Random(11);
      final cases = <int>[
        99999,
        100000,
        104999,
        105000,
        99994999,
        99995000,
        99999999,
        99999999999,
        99995000000,
        100000000000,
      ];
      for (var i = 0; i < 3000; i++) {
        cases.add(rng.nextInt(1 << 30) * (rng.nextInt(1 << 10) + 1));
      }
      for (final minor in cases) {
        final s = Money(minor, pkr).formatCompact(withSymbol: false);
        expect(RegExp(r'^1000(\.\d)?[KMB]').hasMatch(s), isFalse, reason: s);
        final m = RegExp(r'^(\d+)(?:\.(\d+))?([KMBT])?$').firstMatch(s)!;
        if (m.group(3) == null) continue;
        final unit = {'K': 3, 'M': 6, 'B': 9, 'T': 12}[m.group(3)]!;
        final tenths =
            int.parse(m.group(1)!) * 10 + int.parse(m.group(2) ?? '0');
        // Minor units per tenth of this unit (2 decimals in PKR).
        final div = BigInt.from(10).pow(unit + 2 - 1);
        final value = BigInt.from(minor);
        final q = value ~/ div;
        final r = value.remainder(div);
        final rounded = r * BigInt.two >= div ? q + BigInt.one : q;
        expect(BigInt.from(tenths), rounded, reason: '$minor -> $s');
      }
    });

    test('negative and sub-thousand values', () {
      expect(Money(-99995000, pkr).formatCompact(), '-₨ 1M');
      expect(Money(99999, pkr).formatCompact(withSymbol: false), '999.99');
      expect(Money(100000, pkr).formatCompact(withSymbol: false), '1K');
      expect(Money(5, Currency.kwd).formatCompact(withSymbol: false), '0.005');
    });
  });
}
