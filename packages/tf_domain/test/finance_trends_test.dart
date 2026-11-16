// ignore_for_file: prefer_const_constructors
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
LocalMonth m(String s) => LocalMonth.parse(s);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

LedgerEntry e(
  String id,
  int rupees, {
  EntryType type = EntryType.expense,
  String date = '2026-03-10',
  String account = 'bank',
  String? category,
}) =>
    LedgerEntry(
      id: id,
      amount: rs(rupees),
      type: type,
      accountId: account,
      date: d(date),
      categoryId: category,
    );

void main() {
  group('monthsFor', () {
    final today = d('2026-11-15');

    test('the last 3, 6 and 12 months end this month', () {
      expect(
        FinanceAnalytics.monthsFor(FinanceTrendPeriod.months3, today: today)
            .map((x) => x.toString()),
        ['2026-09', '2026-10', '2026-11'],
      );
      final twelve =
          FinanceAnalytics.monthsFor(FinanceTrendPeriod.months12, today: today);
      expect(twelve.length, 12);
      expect(twelve.first.toString(), '2025-12');
      expect(twelve.last.toString(), '2026-11');
    });

    test('all starts at the earliest month, or this month with none', () {
      final all = FinanceAnalytics.monthsFor(
        FinanceTrendPeriod.all,
        today: today,
        earliest: m('2026-08'),
      );
      expect(all.map((x) => x.toString()),
          ['2026-08', '2026-09', '2026-10', '2026-11']);
      expect(
        FinanceAnalytics.monthsFor(FinanceTrendPeriod.all, today: today)
            .single
            .toString(),
        '2026-11',
      );
      expect(
        FinanceAnalytics.monthsFor(
          FinanceTrendPeriod.all,
          today: today,
          earliest: m('2027-02'),
        ).single.toString(),
        '2026-11',
        reason: 'a record dated in the future does not stretch the window',
      );
    });
  });

  group('netWorthOverTime', () {
    final ledger = Ledger(
      accounts: [
        AccountOpening(accountId: 'bank', openingBalance: rs(1000)),
        AccountOpening(accountId: 'cash', openingBalance: rs(100)),
        AccountOpening(
          accountId: 'usd',
          openingBalance: Money.of(50, 0, Currency.usd),
        ),
      ],
      entries: [
        e('i1', 500, type: EntryType.income, date: '2026-01-31'),
        e('x1', 200, date: '2026-02-01'),
        e('x2', 50, date: '2026-02-20', account: 'cash'),
        e('x3', 999, date: '2026-03-05').voidRecord(at: 1),
      ],
    );
    final months = [m('2026-01'), m('2026-02'), m('2026-03')];

    test('is the balance at each month end, per currency', () {
      final series = FinanceAnalytics.netWorthOverTime(
        ledger,
        currency: pkr,
        months: months,
      );
      expect(series.map((p) => p.netWorth), [rs(1600), rs(1350), rs(1350)]);
      final usd = FinanceAnalytics.netWorthOverTime(
        ledger,
        currency: Currency.usd,
        months: months,
      );
      expect(usd.map((p) => p.netWorth.minorUnits), [5000, 5000, 5000]);
    });

    test('a month before any record is the opening balances', () {
      final series = FinanceAnalytics.netWorthOverTime(
        ledger,
        currency: pkr,
        months: [m('2025-12')],
      );
      expect(series.single.netWorth, rs(1100));
    });

    test('the last point is the ledger net worth now', () {
      final series = FinanceAnalytics.netWorthOverTime(
        ledger,
        currency: pkr,
        months: months,
      );
      expect(series.last.netWorth, ledger.netWorthByCurrency()[pkr]);
    });

    test('every point equals the sum of balanceAsOf (random ledgers)', () {
      for (var seed = 0; seed < 25; seed++) {
        final rng = Random(seed);
        final accounts = [
          for (var i = 0; i < 3; i++)
            AccountOpening(
              accountId: 'a$i',
              openingBalance: Money(rng.nextInt(100000) - 20000, pkr),
            ),
        ];
        final entries = [
          for (var i = 0; i < 60; i++)
            LedgerEntry(
              id: 'e$i',
              amount: Money(rng.nextInt(50000) + 1, pkr),
              type: rng.nextBool() ? EntryType.income : EntryType.expense,
              accountId: 'a${rng.nextInt(3)}',
              date: d('2025-06-01').addDays(rng.nextInt(500)),
            ),
        ];
        final transfers = [
          for (var i = 0; i < 6; i++)
            Transfer(
              id: 't$i',
              amount: Money(rng.nextInt(9000) + 1, pkr),
              fromAccountId: 'a0',
              toAccountId: 'a1',
              date: d('2025-06-01').addDays(rng.nextInt(500)),
            ),
        ];
        final l =
            Ledger(accounts: accounts, entries: entries, transfers: transfers);
        final window = m('2025-05').through(m('2026-11'));
        final series = FinanceAnalytics.netWorthOverTime(
          l,
          currency: pkr,
          months: window,
        );
        for (final p in series) {
          var expected = Money.zero(pkr);
          for (final id in l.accountIds) {
            expected += l.balanceAsOf(id, p.month.end);
          }
          expect(p.netWorth, expected, reason: 'seed $seed ${p.month}');
        }
      }
    });
  });

  group('trends', () {
    final today = d('2026-11-15');
    final ledger = Ledger(
      accounts: [AccountOpening(accountId: 'bank', openingBalance: rs(0))],
      entries: [
        e('s', 9000, type: EntryType.income, date: '2026-09-01'),
        e('f1', 300, date: '2026-09-10', category: 'food'),
        e('f2', 500, date: '2026-10-10', category: 'food'),
        e('r1', 1000, date: '2026-10-12', category: 'rent'),
        e('u1', 40, date: '2026-11-02'),
      ],
    );

    test('cash flow, ranked categories and net worth share one window', () {
      final t = FinanceAnalytics.trends(
        ledger,
        currency: pkr,
        period: FinanceTrendPeriod.months3,
        today: today,
      );
      expect(
          t.months.map((x) => x.toString()), ['2026-09', '2026-10', '2026-11']);
      expect(t.cashFlow.map((f) => f.expense), [rs(300), rs(1500), rs(40)]);
      expect(t.cashFlow.map((f) => f.income), [rs(9000), rs(0), rs(0)]);
      expect(t.netWorth.map((p) => p.netWorth), [rs(8700), rs(7200), rs(7160)]);
      expect(t.categories.map((c) => c.categoryId), ['rent', 'food', '']);
      expect(t.categories.first.perMonth, [rs(0), rs(1000), rs(0)]);
      expect(t.categories[1].total, rs(800));
      expect(
        t.categories.fold<int>(0, (a, c) => a + c.shareBasisPoints),
        lessThanOrEqualTo(10000),
      );
      expect(t.hasRecords, isTrue);
      expect(t.totalExpense, rs(1840));
      expect(t.totalIncome, rs(9000));
    });

    test('all starts at the first record', () {
      final t = FinanceAnalytics.trends(
        ledger,
        currency: pkr,
        period: FinanceTrendPeriod.all,
        today: today,
      );
      expect(t.months.first.toString(), '2026-09');
    });

    test('no records in the currency means no trends to draw', () {
      final t = FinanceAnalytics.trends(
        ledger,
        currency: Currency.usd,
        period: FinanceTrendPeriod.months6,
        today: today,
      );
      expect(t.hasRecords, isFalse);
      expect(t.categories, isEmpty);
      expect(t.cashFlow.every((f) => f.net.isZero), isTrue);
      expect(t.savingsRateBasisPoints, isNull);
      expect(t.projection!.estimate, isNull);
      expect(t.topPayees, isEmpty);
    });
  });

  group('insights (P16)', () {
    final today = d('2026-11-15');
    LedgerEntry pay(String id, int rupees, String date, String? what) =>
        LedgerEntry(
          id: id,
          amount: rs(rupees),
          type: EntryType.expense,
          accountId: 'bank',
          date: d(date),
          description: what,
        );
    final ledger = Ledger(
      accounts: [AccountOpening(accountId: 'bank', openingBalance: rs(0))],
      entries: [
        e('s1', 10000, type: EntryType.income, date: '2026-10-01'),
        e('s2', 10000, type: EntryType.income, date: '2026-11-01'),
        pay('a', 2000, '2026-10-05', 'Imtiaz'),
        pay('b', 1000, '2026-10-06', ' imtiaz  '),
        pay('c', 500, '2026-11-02', 'Daraz'),
        pay('d', 1003, '2026-11-09', null),
        // Monday 2 Nov and Monday 9 Nov; a future-dated row is not "so far".
        pay('f', 99999, '2026-11-20', 'Later'),
      ],
    );
    FinanceTrends t() => FinanceAnalytics.trends(
          ledger,
          currency: pkr,
          period: FinanceTrendPeriod.months3,
          today: today,
        );

    test('savings rate over the window and per month', () {
      final x = FinanceAnalytics.trends(
        ledger,
        currency: pkr,
        period: FinanceTrendPeriod.months3,
        today: d('2026-11-15'),
      );
      // October: 10,000 in, 3,000 out: 70%. September: no income, no rate.
      expect(x.monthlySavingsRate[0], isNull);
      expect(x.monthlySavingsRate[1], 7000);
      expect(
        x.savingsRateBasisPoints,
        FinanceAnalytics.savingsRateBasisPoints(x.totalIncome, x.totalExpense),
      );
    });

    test('projection states its basis and rounds the shown estimate', () {
      final p = t().projection!;
      expect(p.month, m('2026-11'));
      // The row dated the 20th has not happened yet: not "so far".
      expect(p.spentSoFar, rs(500 + 1003));
      expect(p.daysElapsed, 15);
      expect(p.daysInMonth, 30);
      expect(p.projected, rs(1503 * 2));
      expect(p.estimate, rs(3000), reason: 'two significant digits');
    });

    test('top payees fold spelling and leave out rows without one', () {
      final payees = t().topPayees;
      expect(payees.first.description, 'Later');
      final imtiaz = payees.firstWhere((x) => x.count == 2);
      expect(imtiaz.description, 'Imtiaz');
      expect(imtiaz.total, rs(3000));
      expect(payees.map((x) => x.description), isNot(contains('')));
    });

    test('the weekday pattern runs to today, not the month end', () {
      final x = t();
      expect(x.weekdays.length, 7);
      // 1 Sep to 15 Nov is 76 days; the 20th has not come.
      expect(x.patternDays, 76);
      expect(x.weekdays.fold<int>(0, (a, w) => a + w.days), 76);
      final monday = x.weekdays.first;
      expect(monday.weekday, 1);
      expect(monday.total, rs(500 + 2000 + 1003),
          reason: '5 Oct, 2 Nov and 9 Nov are Mondays');
    });

    test('estimates keep two significant digits and never claim paisa', () {
      expect(FinanceAnalytics.roundEstimate(Money(1234567, pkr)),
          Money(1200000, pkr));
      expect(
          FinanceAnalytics.roundEstimate(Money(87321, pkr)), Money(87000, pkr));
      expect(
          FinanceAnalytics.roundEstimate(Money(4510, pkr)), Money(4500, pkr));
      expect(FinanceAnalytics.roundEstimate(Money(40, pkr)), Money(0, pkr));
      expect(FinanceAnalytics.roundEstimate(Money(-87321, pkr)),
          Money(-87000, pkr));
      expect(FinanceAnalytics.roundEstimate(Money(12345, Currency.jpy)),
          Money(12000, Currency.jpy));
      expect(FinanceAnalytics.roundEstimate(Money(12345, Currency.kwd)),
          Money(12000, Currency.kwd),
          reason: '12.345 KWD shows as 12');
    });
  });
}
