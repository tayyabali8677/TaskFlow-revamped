import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

LoanSchedule level(
  Money principal,
  int bp,
  int months, {
  String first = '2026-02-15',
}) => LoanSchedule.level(
  principal: principal,
  annualRateBasisPoints: bp,
  months: months,
  firstPaymentDate: d(first),
);

void expectConsistent(LoanSchedule s) {
  final currency = s.principal.currency;
  var balance = s.principal;
  var principalSum = Money.zero(currency);
  var interestSum = Money.zero(currency);
  var paidSum = Money.zero(currency);
  for (final i in s.instalments) {
    expect(
      i.payment,
      i.interest + i.principal,
      reason: 'instalment ${i.number}',
    );
    expect(i.principal.isNegative, isFalse);
    expect(i.interest.isNegative, isFalse);
    balance -= i.principal;
    expect(i.balanceAfter, balance);
    expect(i.balanceAfter.isNegative, isFalse);
    principalSum += i.principal;
    interestSum += i.interest;
    paidSum += i.payment;
  }
  expect(s.instalments.last.balanceAfter.isZero, isTrue);
  expect(principalSum, s.principal);
  expect(interestSum, s.totalInterest);
  expect(paidSum, s.totalPaid);
  expect(s.totalPaid, s.principal + s.totalInterest);
  for (var i = 1; i < s.instalments.length; i++) {
    expect(
      s.instalments[i].balanceAfter <= s.instalments[i - 1].balanceAfter,
      isTrue,
    );
    expect(s.instalments[i].number, s.instalments[i - 1].number + 1);
  }
}

void main() {
  group('level payment', () {
    test('matches the textbook figure for 12 percent over 12 months', () {
      // 1,000,000.00 at 12% a year, 12 months: 88,848.79 a month.
      final s = level(rs(1000000), 1200, 12);
      expect(s.firstPayment, const Money(8884879, pkr));
      expect(s.months, 12);
      expect(s.instalments.first.interest, rs(10000));
      expect(
        s.instalments.first.principal,
        const Money(8884879 - 1000000, pkr),
      );
      expectConsistent(s);
    });

    test('the final payment clears the balance and absorbs the rounding', () {
      final s = level(rs(1000000), 1200, 12);
      final last = s.instalments.last;
      expect(last.balanceAfter, rs(0));
      final diff = (last.payment - s.firstPayment).abs;
      expect(diff.minorUnits, lessThan(12));
    });

    test('zero rate splits the principal evenly with no interest', () {
      final s = level(const Money(100, pkr), 0, 3);
      expect(s.instalments.map((i) => i.payment.minorUnits), [34, 33, 33]);
      expect(s.totalInterest, rs(0));
      expectConsistent(s);
    });

    test('a single instalment is principal plus one month of interest', () {
      final s = level(rs(1200), 1200, 1);
      expect(s.instalments.single.payment, rs(1212));
      expectConsistent(s);
    });

    test('dates step monthly from the first date without drifting', () {
      final s = level(rs(1000), 600, 4, first: '2026-01-31');
      expect(s.instalments.map((i) => i.date.toString()), [
        '2026-01-31',
        '2026-02-28',
        '2026-03-31',
        '2026-04-30',
      ]);
      expect(s.payoffDate, d('2026-04-30'));
    });

    test('interest is rounded half away from zero each period', () {
      // 1.00 at 6% a year: interest 0.005 -> 0.5 paisa -> 1 paisa.
      final s = level(rs(1), 600, 2);
      expect(s.instalments.first.interest.minorUnits, 1);
    });

    test('balanceOn follows the schedule', () {
      final s = level(rs(1000), 1200, 3, first: '2026-02-15');
      expect(s.balanceOn(d('2026-02-14')), rs(1000));
      expect(s.balanceOn(d('2026-02-15')), s.instalments[0].balanceAfter);
      expect(s.balanceOn(d('2026-03-20')), s.instalments[1].balanceAfter);
      expect(s.balanceOn(d('2030-01-01')), rs(0));
    });

    test('tiny principals still end at zero', () {
      for (final units in [1, 2, 3, 5, 11]) {
        for (final months in [1, 2, 7, 36]) {
          for (final bp in [0, 1, 1200, 99999]) {
            expectConsistent(level(Money(units, pkr), bp, months));
          }
        }
      }
    });

    test('works for zero and three decimal currencies', () {
      expectConsistent(level(const Money(1000000, Currency.jpy), 350, 24));
      expectConsistent(level(const Money(5000000, Currency.kwd), 725, 60));
    });

    test('long and large loans stay exact', () {
      final s = level(rs(900000000), 1450, 1200);
      expectConsistent(s);
      expect(s.months, 1200);
    });

    test('rejects bad inputs', () {
      expect(() => level(rs(0), 100, 12), throwsArgumentError);
      expect(() => level(rs(-5), 100, 12), throwsArgumentError);
      expect(() => level(rs(100), -1, 12), throwsArgumentError);
      expect(() => level(rs(100), 100001, 12), throwsArgumentError);
      expect(() => level(rs(100), 100, 0), throwsArgumentError);
      expect(() => level(rs(100), 100, 1201), throwsArgumentError);
    });
  });

  group('fixed payment', () {
    LoanSchedule fixed(Money principal, int bp, Money payment) =>
        LoanSchedule.fixedPayment(
          principal: principal,
          annualRateBasisPoints: bp,
          payment: payment,
          firstPaymentDate: d('2026-02-15'),
        );

    test('pays off with a smaller last payment', () {
      final s = fixed(rs(1000), 1200, rs(300));
      expectConsistent(s);
      expect(s.instalments.first.payment, rs(300));
      expect(s.instalments.last.payment <= rs(300), isTrue);
      expect(s.months, 4);
    });

    test('a payment that covers everything ends in one instalment', () {
      final s = fixed(rs(100), 1200, rs(500));
      expect(s.months, 1);
      expect(s.instalments.single.payment, rs(101));
    });

    test('a payment that does not cover the interest is refused', () {
      expect(() => fixed(rs(100000), 1200, rs(1000)), throwsStateError);
      expect(
        () => fixed(rs(100000), 1200, const Money(99999, pkr)),
        throwsStateError,
      );
    });

    test('a payment equal to the first interest never pays off', () {
      expect(() => fixed(rs(100000), 1200, rs(1000)), throwsStateError);
    });

    test('a barely sufficient payment is refused past the maximum length', () {
      expect(
        () => fixed(rs(1000000), 1200, const Money(1000001, pkr)),
        throwsStateError,
      );
    });

    test('zero rate: straight division', () {
      final s = fixed(rs(1000), 0, rs(250));
      expect(s.months, 4);
      expect(s.totalInterest, rs(0));
      expectConsistent(s);
    });

    test('rejects a non-positive payment', () {
      expect(() => fixed(rs(100), 100, rs(0)), throwsArgumentError);
    });

    test(
      'paying the rounded level payment ends within one tiny extra month',
      () {
        final lvl = level(rs(500000), 900, 24);
        final fx = fixed(rs(500000), 900, lvl.firstPayment);
        expectConsistent(fx);
        // The level payment is rounded, so it can be a hair short of exact and
        // leave a final instalment of a few minor units in month 25.
        expect(fx.months, inInclusiveRange(24, 25));
        if (fx.months == 25) {
          expect(fx.instalments.last.payment.minorUnits, lessThan(100));
        }
        expect((fx.totalPaid - lvl.totalPaid).abs.minorUnits, lessThan(125));
      },
    );
  });

  group('invariants (seeded)', () {
    for (var seed = 0; seed < 40; seed++) {
      test('seed $seed', () {
        final rng = Random(seed);
        final principal = Money(1 + rng.nextInt(2000000000), pkr);
        final bp = rng.nextInt(4000);
        final months = 1 + rng.nextInt(360);
        final s = level(principal, bp, months);
        expectConsistent(s);
        expect(s.months, months);
        // More interest never makes it cheaper.
        final dearer = level(principal, bp + 500, months);
        expect(dearer.totalInterest >= s.totalInterest, isTrue);
        // Level payment is the same for every instalment but the last.
        final first = s.instalments.first.payment;
        for (final i in s.instalments.take(months - 1)) {
          expect(i.payment, first);
        }
      });
    }
  });
}
