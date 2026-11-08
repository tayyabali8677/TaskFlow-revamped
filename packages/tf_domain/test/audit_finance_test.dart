// ignore_for_file: prefer_const_constructors
/// Adversarial audit of loan schedules, budgets across month and year
/// boundaries, savings progress, debt positions and analytics projections.
/// Deterministic seeds only.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;

LocalDate d(String s) => LocalDate.parse(s);
Money rs(int major) => Money(major * 100, pkr);

BigInt _halfAway(BigInt n, BigInt den) {
  final q = n ~/ den;
  final r = n.remainder(den).abs();
  if (r * BigInt.two >= den)
    return n.isNegative ? q - BigInt.one : q + BigInt.one;
  return q;
}

void main() {
  group('LoanSchedule.level', () {
    test('ends at exactly zero, interest follows the documented rounding', () {
      for (final seed in List.generate(120, (i) => i)) {
        final rng = Random(seed);
        final principal = Money(rng.nextInt(50000000) + 1, pkr);
        final rate = rng.nextInt(4) == 0 ? 0 : rng.nextInt(6000);
        final months = rng.nextInt(120) + 1;
        final first = d(
          '2026-01-${(rng.nextInt(31) + 1).toString().padLeft(2, '0')}',
        );
        final s = LoanSchedule.level(
          principal: principal,
          annualRateBasisPoints: rate,
          months: months,
          firstPaymentDate: first,
        );
        expect(s.instalments.length, months);
        expect(
          s.instalments.last.balanceAfter,
          Money.zero(pkr),
          reason: 'seed $seed',
        );
        var balance = principal;
        var sumPrincipal = Money.zero(pkr);
        for (final i in s.instalments) {
          final expectedInterest = Money(
            _halfAway(
              BigInt.from(balance.minorUnits) * BigInt.from(rate),
              BigInt.from(120000),
            ).toInt(),
            pkr,
          );
          expect(
            i.interest,
            expectedInterest,
            reason: 'seed $seed #${i.number}',
          );
          expect(i.payment, i.principal + i.interest, reason: 'seed $seed');
          expect(i.principal.isNegative, isFalse, reason: 'seed $seed');
          expect(i.balanceAfter, balance - i.principal);
          expect(i.balanceAfter.isNegative, isFalse);
          balance = i.balanceAfter;
          sumPrincipal += i.principal;
          expect(i.date, first.addMonths(i.number - 1));
        }
        expect(sumPrincipal, principal);
        expect(s.totalPaid, principal + s.totalInterest);
        // The last payment differs from the level one only by rounding drift.
        final drift = (s.instalments.last.payment - s.instalments.first.payment)
            .minorUnits
            .abs();
        // Level payment is rounded once (<= 0.5 unit); that error compounds
        // at the period rate, so the final instalment absorbs
        // 0.5 * ((1+r)^n - 1) / r units, plus half a unit per period of
        // interest rounding. Ordinary loans stay within a few units.
        final r = rate / 120000;
        final bound = r == 0
            ? 1
            : 0.5 * (pow(1 + r, months) - 1) / r + months * 0.5 + 2;
        expect(
          drift <= bound,
          isTrue,
          reason:
              'seed $seed drift $drift bound $bound ($rate bp, '
              '$months months)',
        );
        if (rate <= 1500 && months <= 60) {
          expect(drift <= 40, isTrue, reason: 'seed $seed ordinary loan');
        }
      }
    });

    test('31st clamps to month end without drifting, incl. leap February', () {
      final s = LoanSchedule.level(
        principal: rs(1200),
        annualRateBasisPoints: 1200,
        months: 5,
        firstPaymentDate: d('2027-12-31'),
      );
      expect(s.instalments.map((i) => i.date.toString()), [
        '2027-12-31',
        '2028-01-31',
        '2028-02-29',
        '2028-03-31',
        '2028-04-30',
      ]);
    });

    test('one-minor-unit principal at a huge rate still ends at zero', () {
      final s = LoanSchedule.level(
        principal: Money(1, pkr),
        annualRateBasisPoints: LoanSchedule.maxRateBasisPoints,
        months: 36,
        firstPaymentDate: d('2026-01-31'),
      );
      expect(s.instalments.last.balanceAfter, Money.zero(pkr));
      for (final i in s.instalments) {
        expect(i.principal.isNegative, isFalse);
        expect(i.payment.isNegative, isFalse);
      }
    });
  });

  group('LoanSchedule.fixedPayment', () {
    test('clears to zero, never overpays more than the last instalment', () {
      for (final seed in List.generate(80, (i) => i)) {
        final rng = Random(seed);
        final principal = Money(rng.nextInt(20000000) + 100, pkr);
        final rate = rng.nextInt(5000);
        // A payment comfortably above the first month's interest.
        final interest = principal.multiplyRatio(rate, 120000).minorUnits;
        final payment = Money(interest + rng.nextInt(2000000) + 1, pkr);
        final s = LoanSchedule.fixedPayment(
          principal: principal,
          annualRateBasisPoints: rate,
          payment: payment,
          firstPaymentDate: d('2026-01-15'),
        );
        expect(
          s.instalments.last.balanceAfter,
          Money.zero(pkr),
          reason: 'seed $seed',
        );
        for (final i in s.instalments.take(s.months - 1)) {
          expect(i.payment, payment, reason: 'seed $seed');
        }
        expect(s.instalments.last.payment <= payment, isTrue);
        expect(s.totalPaid, principal + s.totalInterest);
      }
    });
  });

  group('budgets across month, year and leap boundaries', () {
    BudgetRow row(String id, String cat, LocalMonth m, int major) =>
        BudgetRow(id: id, categoryId: cat, month: m, limit: rs(major));

    test('December row is inherited into January, never backwards', () {
      final rows = [row('b1', 'food', LocalMonth(2025, 12), 500)];
      final jan = BudgetResolver.effective('food', LocalMonth(2026, 1), rows)!;
      expect(jan.limit, rs(500));
      expect(jan.inheritedFrom, LocalMonth(2025, 12));
      expect(
        BudgetResolver.effective('food', LocalMonth(2025, 11), rows),
        isNull,
      );
    });

    test('a later row does not leak into earlier months', () {
      final rows = [
        row('b1', 'food', LocalMonth(2026, 1), 500),
        row('b2', 'food', LocalMonth(2026, 6), 900),
      ];
      expect(
        BudgetResolver.effective('food', LocalMonth(2026, 5), rows)!.limit,
        rs(500),
      );
      expect(
        BudgetResolver.effective('food', LocalMonth(2026, 6), rows)!.limit,
        rs(900),
      );
      expect(
        BudgetResolver.effective('food', LocalMonth(2027, 2), rows)!.limit,
        rs(900),
      );
    });

    test('LocalMonth arithmetic crosses years both ways and is exact', () {
      var m = LocalMonth(2024, 1);
      for (var i = 0; i < 1200; i++) {
        expect(m.plusMonths(i).monthsUntil(m), -i);
        expect(m.plusMonths(-i).monthsUntil(m), i);
      }
      expect(LocalMonth(2026, 1).previous, LocalMonth(2025, 12));
      expect(LocalMonth(2025, 12).next, LocalMonth(2026, 1));
      expect(LocalMonth(2028, 2).daysInMonth, 29);
      expect(LocalMonth(2100, 2).daysInMonth, 28);
      expect(LocalMonth(2000, 2).daysInMonth, 29);
      m = LocalMonth(0, 1);
      expect(
        () => m.plusMonths(-1),
        throwsArgumentError,
        reason: 'year -1 is outside the type; must not wrap to year 0',
      );
    });

    test('leap day belongs to February only; month edges are exact', () {
      LedgerEntry e(String id, String date) => LedgerEntry(
        id: id,
        amount: rs(100),
        type: EntryType.expense,
        accountId: 'a',
        date: d(date),
        categoryId: 'food',
      );
      final entries = [
        e('1', '2028-01-31'),
        e('2', '2028-02-01'),
        e('3', '2028-02-29'),
        e('4', '2028-03-01'),
        e('5', '2027-02-28'),
        e('6', '2027-03-01'),
      ];
      Money feb(int y) => SpendCalculator.forCategory(
        entries,
        categoryId: 'food',
        currency: pkr,
        month: LocalMonth(y, 2),
      );
      expect(feb(2028), rs(200));
      expect(feb(2027), rs(100));
    });

    test('status thresholds are exact at the boundary', () {
      BudgetStatus s(int spent, {int limit = 1000, int t = 80}) =>
          BudgetStatus.compute(
            spent: Money(spent, pkr),
            limit: Money(limit, pkr),
            thresholdPercent: t,
          );
      expect(s(799).state, BudgetState.under);
      expect(s(800).state, BudgetState.nearLimit);
      expect(s(999).state, BudgetState.nearLimit);
      expect(s(1000).state, BudgetState.atLimit);
      expect(s(1001).state, BudgetState.over);
      expect(s(1001).percentUsed, 100);
      expect(s(1001).overage, Money(1, pkr));
      expect(s(999, t: 100).state, BudgetState.under);
      // 79.9999...% must not round up to 80.
      expect(s(799999, limit: 1000000).state, BudgetState.under);
      expect(s(799999, limit: 1000000).percentUsed, 79);
      // No overflow near 2^53.
      expect(
        BudgetStatus.compute(
          spent: Money(Money.maxMinorUnits, pkr),
          limit: Money(Money.maxMinorUnits - 1, pkr),
        ).state,
        BudgetState.over,
      );
    });

    test('refund after the month nets into the later month only', () {
      final spend = LedgerEntry(
        id: 'e',
        amount: rs(100),
        type: EntryType.expense,
        accountId: 'a',
        date: d('2026-12-31'),
        categoryId: 'food',
      );
      final refund = spend.reverse(newId: 'r', on: d('2027-01-01'));
      Money m(LocalMonth month) => SpendCalculator.forCategory(
        [spend, refund],
        categoryId: 'food',
        currency: pkr,
        month: month,
      );
      expect(m(LocalMonth(2026, 12)), rs(100));
      expect(m(LocalMonth(2027, 1)), -rs(100));
    });
  });

  group('savings and debts', () {
    test('required monthly always reaches the target, never overshoots by a '
        'full month', () {
      for (final seed in List.generate(80, (i) => i)) {
        final rng = Random(seed);
        final goal = SavingsGoal(
          id: 'g',
          name: 'x',
          target: Money(rng.nextInt(10000000) + 1, pkr),
          targetDate: d('2026-01-31').addDays(rng.nextInt(900)),
        );
        final saved = Money(rng.nextInt(goal.target.minorUnits), pkr);
        final c = SavingsContribution(
          id: 'c',
          goalId: 'g',
          amount: saved,
          kind: ContributionKind.contribution,
          date: d('2025-12-01'),
        );
        final p = SavingsProgress.of(goal, [c], d('2026-01-31'));
        if (p.isAchieved) continue;
        final monthly = p.requiredMonthly!;
        if (p.monthsRemaining > 0) {
          expect(
            monthly * p.monthsRemaining >= p.remaining,
            isTrue,
            reason: 'seed $seed',
          );
          expect(
            monthly * p.monthsRemaining - p.remaining <
                Money(p.monthsRemaining, pkr),
            isTrue,
            reason: 'seed $seed overshoot',
          );
        } else {
          expect(monthly, p.remaining);
        }
        expect(p.percent <= 100, isTrue);
      }
    });

    test('percent never reads 100 before the goal is reached', () {
      final goal = SavingsGoal(id: 'g', name: 'x', target: Money(100000, pkr));
      final c = SavingsContribution(
        id: 'c',
        goalId: 'g',
        amount: Money(99999, pkr),
        kind: ContributionKind.contribution,
        date: d('2026-01-01'),
      );
      final p = SavingsProgress.of(goal, [c], d('2026-01-02'));
      expect(p.percent, 99);
      expect(p.isAchieved, isFalse);
    });

    test('debt: overpayment, reversal, void and un-void recompute exactly', () {
      final debt = Debt(
        id: 'd',
        direction: DebtDirection.lent,
        originalAmount: rs(1000),
        date: d('2026-01-01'),
      );
      DebtRepayment pay(String id, int major, String date) =>
          DebtRepayment(id: id, debtId: 'd', amount: rs(major), date: d(date));
      final p1 = pay('p1', 600, '2026-02-01');
      final p2 = pay('p2', 600, '2026-03-01');
      var pos = DebtPosition.of(debt, [p1, p2]);
      expect(pos.paid, rs(1200));
      expect(pos.remaining, Money.zero(pkr));
      expect(pos.overpayment, rs(200));
      expect(pos.percentPaid, 100);
      // Reversing the second payment (bounced) re-opens the debt.
      final back = p2.reverse(newId: 'p2r', on: d('2026-03-05'));
      pos = DebtPosition.of(debt, [p1, p2, back]);
      expect(pos.remaining, rs(400));
      expect(pos.overpayment, Money.zero(pkr));
      expect(pos.percentPaid, 60);
      // Voiding the overpaying payment instead.
      pos = DebtPosition.of(debt, [p1, p2.voidRecord(at: 1)]);
      expect(pos.remaining, rs(400));
      pos = DebtPosition.of(debt, [p1, p2.voidRecord(at: 1).unvoid()]);
      expect(pos.paid, rs(1200));
      // 999.99 of 1000 is 99%, not settled.
      final almost = DebtPosition.of(debt, [
        DebtRepayment(
          id: 'x',
          debtId: 'd',
          amount: Money(99999, pkr),
          date: d('2026-02-01'),
        ),
      ]);
      expect(almost.percentPaid, 99);
      expect(almost.isSettled, isFalse);
    });

    test('lent repayment raises the account, borrowed lowers it; reversal '
        'undoes it', () {
      for (final dir in DebtDirection.values) {
        final debt = Debt(
          id: 'd',
          direction: dir,
          originalAmount: rs(1000),
          date: d('2026-01-01'),
        );
        final r = DebtRepayment(
          id: 'r',
          debtId: 'd',
          amount: rs(100),
          date: d('2026-02-01'),
          accountId: 'a',
        );
        final back = r.reverse(newId: 'rb', on: d('2026-02-02'));
        Ledger l(List<DebtRepayment> rs_) => Ledger(
          accounts: [AccountOpening(accountId: 'a', openingBalance: rs(500))],
          repayments: rs_,
          debts: [debt],
        );
        final sign = dir == DebtDirection.lent ? 1 : -1;
        expect(l([r]).balanceOf('a'), rs(500 + sign * 100));
        expect(l([r, back]).balanceOf('a'), rs(500));
      }
    });
  });

  group('analytics projections', () {
    test('month-end projection uses the real month length', () {
      Money? proj(String today, int spent) =>
          FinanceAnalytics.projectedMonthEndSpend(
            spentSoFar: Money(spent, pkr),
            month: LocalMonth.of(d(today)),
            today: d(today),
          );
      // 29 days in Feb 2028: 1000 spent by day 10 -> 2900.
      expect(proj('2028-02-10', 1000), Money(2900, pkr));
      expect(proj('2027-02-10', 1000), Money(2800, pkr));
      expect(proj('2028-02-01', 1000), isNull);
      expect(proj('2026-12-31', 3100), Money(3100, pkr));
    });
  });
}
