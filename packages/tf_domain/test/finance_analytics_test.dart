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
  String? category,
  String? note,
  Currency currency = pkr,
}) => LedgerEntry(
  id: id,
  amount: Money.of(rupees, 0, currency),
  type: type,
  accountId: 'a',
  date: d(date),
  categoryId: category,
  description: note,
);

void main() {
  group('incomeVsExpense', () {
    final entries = [
      e('i1', 5000, type: EntryType.income, date: '2026-01-05'),
      e('x1', 1200, date: '2026-01-20'),
      e('i2', 5000, type: EntryType.income, date: '2026-02-05'),
      e('x2', 5500, date: '2026-02-09'),
      e('x3', 100, date: '2026-04-01'),
    ];

    test('per month, in the order given, with empty months present', () {
      final flows = FinanceAnalytics.incomeVsExpense(
        entries,
        currency: pkr,
        months: m('2026-01').through(m('2026-03')),
      );
      expect(flows.map((f) => f.month.toString()), [
        '2026-01',
        '2026-02',
        '2026-03',
      ]);
      expect(flows.map((f) => f.income), [rs(5000), rs(5000), rs(0)]);
      expect(flows.map((f) => f.expense), [rs(1200), rs(5500), rs(0)]);
      expect(flows.map((f) => f.net), [rs(3800), rs(-500), rs(0)]);
    });

    test('refunds lower the month they are dated in; voids vanish', () {
      final spent = e('s', 300, date: '2026-01-10');
      final refund = spent.reverse(newId: 'r', on: d('2026-02-03'));
      final voided = e('v', 999, date: '2026-01-11').voidRecord(at: 1);
      final flows = FinanceAnalytics.incomeVsExpense(
        [spent, refund, voided],
        currency: pkr,
        months: [m('2026-01'), m('2026-02')],
      );
      expect(flows[0].expense, rs(300));
      expect(flows[1].expense, rs(-300));
      expect(flows[1].income, rs(0), reason: 'a refund is not income');
    });

    test('other currencies are left out', () {
      final flows = FinanceAnalytics.incomeVsExpense(
        [e('u', 77, currency: Currency.usd), e('p', 5)],
        currency: pkr,
        months: [m('2026-03')],
      );
      expect(flows.single.expense, rs(5));
    });
  });

  group('spendByCategoryOverTime', () {
    test('aligned lists, sorted keys, empty categories absent', () {
      final out = FinanceAnalytics.spendByCategoryOverTime(
        [
          e('1', 10, category: 'b', date: '2026-01-01'),
          e('2', 20, category: 'a', date: '2026-02-01'),
          e('3', 5, category: 'a', date: '2026-02-15'),
          e('4', 7, date: '2026-01-31'),
          e('5', 99, category: 'z', date: '2025-12-31'),
        ],
        currency: pkr,
        months: [m('2026-01'), m('2026-02')],
      );
      expect(out.keys, ['', 'a', 'b']);
      expect(out['a'], [rs(0), rs(25)]);
      expect(out['b'], [rs(10), rs(0)]);
      expect(out[''], [rs(7), rs(0)]);
    });
  });

  group('topCategories', () {
    final entries = [
      e('1', 500, category: 'rent'),
      e('2', 300, category: 'food'),
      e('3', 100, category: 'food'),
      e('4', 100, category: 'fun'),
      e('5', 100, category: 'bus'),
      e('6', 100, category: null),
      e('7', 9999, category: 'out', date: '2026-04-01'),
    ];

    test('ranked by spend, ties by id, with shares in basis points', () {
      final top = FinanceAnalytics.topCategories(
        entries,
        currency: pkr,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
        limit: 3,
      );
      expect(top.map((t) => t.categoryId), ['rent', 'food', '']);
      expect(top.map((t) => t.total), [rs(500), rs(400), rs(100)]);
      // total = 500+400+100*3 = 1200; rent 4166.66 -> 4166
      expect(top[0].shareBasisPoints, 4166);
      expect(top[1].shareBasisPoints, 3333);
      expect(top[2].shareBasisPoints, 833);
    });

    test(
      'all categories when the limit is large; shares never exceed 100%',
      () {
        final top = FinanceAnalytics.topCategories(
          entries,
          currency: pkr,
          from: d('2026-03-01'),
          to: d('2026-03-31'),
          limit: 99,
        );
        expect(top, hasLength(5));
        expect(
          top.fold<int>(0, (a, t) => a + t.shareBasisPoints),
          lessThanOrEqualTo(10000),
        );
      },
    );

    test('categories with net refunds are not ranked', () {
      final spent = e('s', 100, category: 'c');
      final refund = spent.reverse(newId: 'r', on: d('2026-03-12'));
      final top = FinanceAnalytics.topCategories(
        [spent, refund],
        currency: pkr,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );
      expect(top, isEmpty);
    });

    test('empty window', () {
      expect(
        FinanceAnalytics.topCategories(
          const [],
          currency: pkr,
          from: d('2026-03-01'),
          to: d('2026-03-31'),
        ),
        isEmpty,
      );
    });
  });

  group('topDescriptions', () {
    test('groups ignoring case and spacing, ranks by total', () {
      final top = FinanceAnalytics.topDescriptions(
        [
          e('1', 100, note: 'Cafe  Latte'),
          e('2', 50, note: 'cafe latte '),
          e('3', 120, note: 'Bus'),
          e('4', 10, note: ''),
          e('5', 10, note: null),
          e('6', 60, note: 'Taxi'),
          e('7', 60, note: 'Atm'),
        ],
        currency: pkr,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
        limit: 4,
      );
      expect(top.map((t) => t.description), [
        'Cafe Latte',
        'Bus',
        'Atm',
        'Taxi',
      ]);
      expect(top.first.total, rs(150));
      expect(top.first.count, 2);
    });

    test('refunds and voids are not descriptions of spending', () {
      final spent = e('s', 100, note: 'Shoes');
      final refund = spent.reverse(newId: 'r', on: d('2026-03-12'));
      final top = FinanceAnalytics.topDescriptions(
        [spent.voidRecord(at: 1), refund],
        currency: pkr,
        from: d('2026-03-01'),
        to: d('2026-03-31'),
      );
      expect(top, isEmpty);
    });
  });

  group('dailyPattern', () {
    test('totals, day counts and averages per weekday', () {
      // 2026-03-02 is a Monday.
      final pattern = FinanceAnalytics.dailyPattern(
        [
          e('1', 100, date: '2026-03-02'),
          e('2', 50, date: '2026-03-09'),
          e('3', 30, date: '2026-03-04'),
          e('4', 7, date: '2026-04-01'),
        ],
        currency: pkr,
        from: d('2026-03-02'),
        to: d('2026-03-15'),
      );
      expect(pattern.map((p) => p.weekday), [1, 2, 3, 4, 5, 6, 7]);
      expect(pattern[0].total, rs(150));
      expect(pattern[0].days, 2);
      expect(pattern[0].average, rs(75));
      expect(pattern[2].total, rs(30));
      expect(pattern[2].average, rs(15));
      expect(pattern[1].total, rs(0));
    });

    test('the average rounds half away from zero', () {
      final pattern = FinanceAnalytics.dailyPattern(
        [
          LedgerEntry(
            id: 'x',
            amount: const Money(5, pkr),
            type: EntryType.expense,
            accountId: 'a',
            date: d('2026-03-02'),
          ),
        ],
        currency: pkr,
        from: d('2026-03-02'),
        to: d('2026-03-09'),
      );
      expect(pattern[0].average.minorUnits, 3); // 2.5 paisa
    });

    test('a weekday absent from a short window has zero days and average', () {
      final pattern = FinanceAnalytics.dailyPattern(
        const [],
        currency: pkr,
        from: d('2026-03-02'),
        to: d('2026-03-03'),
      );
      expect(pattern[4].days, 0);
      expect(pattern[4].average, rs(0));
    });
  });

  group('compareMonths', () {
    final entries = [
      e('1', 100, category: 'food', date: '2026-02-10'),
      e('2', 50, category: 'fun', date: '2026-02-11'),
      e('3', 160, category: 'food', date: '2026-03-10'),
      e('4', 20, category: 'bus', date: '2026-03-11'),
    ];

    test('totals, deltas and ordering by size of change', () {
      final c = FinanceAnalytics.compareMonths(
        entries,
        currency: pkr,
        before: m('2026-02'),
        after: m('2026-03'),
      );
      expect(c.spendBefore, rs(150));
      expect(c.spendAfter, rs(180));
      expect(c.delta, rs(30));
      expect(c.percentChange, 20);
      expect(c.categories.map((x) => x.categoryId), ['food', 'fun', 'bus']);
      expect(c.categories.first.delta, rs(60));
      expect(c.categories[1].delta, rs(-50));
    });

    test('percent change rounds toward zero and is null without a base', () {
      final c = FinanceAnalytics.compareMonths(
        [e('1', 3, date: '2026-02-01'), e('2', 4, date: '2026-03-01')],
        currency: pkr,
        before: m('2026-02'),
        after: m('2026-03'),
      );
      expect(c.percentChange, 33);
      final none = FinanceAnalytics.compareMonths(
        [e('2', 4, date: '2026-03-01')],
        currency: pkr,
        before: m('2026-02'),
        after: m('2026-03'),
      );
      expect(none.percentChange, isNull);
      final down = FinanceAnalytics.compareMonths(
        [e('1', 3, date: '2026-02-01'), e('2', 2, date: '2026-03-01')],
        currency: pkr,
        before: m('2026-02'),
        after: m('2026-03'),
      );
      expect(down.percentChange, -33);
    });
  });

  group('savingsRate', () {
    test('basis points, toward zero', () {
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(1000), rs(750)), 2500);
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(3), rs(2)), 3333);
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(1000), rs(1000)), 0);
    });

    test('negative when overspending', () {
      expect(
        FinanceAnalytics.savingsRateBasisPoints(rs(1000), rs(1500)),
        -5000,
      );
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(3), rs(5)), -6666);
    });

    test('guarded for no income', () {
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(0), rs(100)), isNull);
      expect(FinanceAnalytics.savingsRateBasisPoints(rs(-5), rs(1)), isNull);
    });
  });

  group('projectedMonthEndSpend', () {
    Money? project(int spent, String month, String today, {int? min}) =>
        FinanceAnalytics.projectedMonthEndSpend(
          spentSoFar: rs(spent),
          month: m(month),
          today: d(today),
          minDaysElapsed: min ?? FinanceAnalytics.minDaysElapsedToProject,
        );

    test('linear on days elapsed', () {
      expect(project(1000, '2026-03', '2026-03-10'), rs(3100));
      expect(project(1000, '2026-04', '2026-04-10'), rs(3000));
      expect(project(1000, '2026-03', '2026-03-31'), rs(1000));
    });

    test('rounds half away from zero to the minor unit', () {
      // 1 paisa over 3 days of 31: 31/3 = 10.33 -> 10
      expect(
        FinanceAnalytics.projectedMonthEndSpend(
          spentSoFar: const Money(1, pkr),
          month: m('2026-03'),
          today: d('2026-03-03'),
        )!.minorUnits,
        10,
      );
      // 1 paisa over 2 days of 31: 15.5 -> 16
      expect(
        FinanceAnalytics.projectedMonthEndSpend(
          spentSoFar: const Money(1, pkr),
          month: m('2026-03'),
          today: d('2026-03-02'),
        )!.minorUnits,
        16,
      );
    });

    test('guarded for day 1', () {
      expect(project(1000, '2026-03', '2026-03-01'), isNull);
      expect(project(1000, '2026-03', '2026-03-01', min: 1), rs(31000));
    });

    test('leap February', () {
      expect(project(100, '2028-02', '2028-02-10'), rs(290));
    });

    test('past months are complete, future months unknown', () {
      expect(project(1000, '2026-02', '2026-03-10'), rs(1000));
      expect(project(0, '2026-04', '2026-03-10'), isNull);
    });

    test('net refunds do not project', () {
      expect(project(-50, '2026-03', '2026-03-10'), isNull);
      expect(project(0, '2026-03', '2026-03-10'), rs(0));
    });
  });

  group('readiness', () {
    final today = d('2026-03-10');

    test('nothing yet', () {
      final r = FinanceAnalytics.readiness(
        const [],
        currency: pkr,
        today: today,
      );
      expect(
        (r.canSummarise, r.canShowTrend, r.canProject),
        (false, false, false),
      );
      expect(r.entryCount, 0);
    });

    test('enough entries over enough days, one month', () {
      final r = FinanceAnalytics.readiness(
        [
          e('1', 10, date: '2026-03-01'),
          e('2', 10, date: '2026-03-02'),
          e('3', 10, date: '2026-03-02'),
        ],
        currency: pkr,
        today: today,
      );
      expect(r.canSummarise, isTrue);
      expect(r.canShowTrend, isFalse);
      expect(r.canProject, isTrue);
      expect((r.entryCount, r.distinctDays, r.distinctMonths), (3, 2, 1));
    });

    test('three entries on one day are not enough to summarise', () {
      final r = FinanceAnalytics.readiness(
        [e('1', 10), e('2', 10), e('3', 10)],
        currency: pkr,
        today: today,
      );
      expect(r.canSummarise, isFalse);
    });

    test('two months make a trend; voided entries do not count', () {
      final r = FinanceAnalytics.readiness(
        [
          e('1', 10, date: '2026-02-01'),
          e('2', 10, date: '2026-03-01').voidRecord(at: 1),
        ],
        currency: pkr,
        today: today,
      );
      expect(r.canShowTrend, isFalse);
      final ok = FinanceAnalytics.readiness(
        [e('1', 10, date: '2026-02-01'), e('2', 10, date: '2026-03-01')],
        currency: pkr,
        today: today,
      );
      expect(ok.canShowTrend, isTrue);
    });

    test('no projection on day 1 or without spending this month', () {
      final first = FinanceAnalytics.readiness(
        [e('1', 10, date: '2026-03-01')],
        currency: pkr,
        today: d('2026-03-01'),
      );
      expect(first.canProject, isFalse);
      final none = FinanceAnalytics.readiness(
        [e('1', 10, date: '2026-02-01')],
        currency: pkr,
        today: today,
      );
      expect(none.canProject, isFalse);
    });
  });

  group('invariants (seeded)', () {
    test('category shares, month flows and comparison add up', () {
      for (var seed = 0; seed < 25; seed++) {
        final rng = Random(seed);
        var n = 0;
        final entries = <LedgerEntry>[];
        for (var i = 0; i < 60; i++) {
          final x = e(
            'e${n++}',
            1 + rng.nextInt(400),
            type: rng.nextInt(4) == 0 ? EntryType.income : EntryType.expense,
            category: ['a', 'b', 'c', null][rng.nextInt(4)],
            date: LocalDate(2026, 1, 1).addDays(rng.nextInt(90)).toString(),
            note: ['x', 'y', 'Z', null][rng.nextInt(4)],
          );
          switch (rng.nextInt(6)) {
            case 0:
              entries.add(x.voidRecord(at: 1));
            case 1:
              entries
                ..add(x)
                ..add(x.reverse(newId: 'e${n++}', on: d('2026-03-05')));
            default:
              entries.add(x);
          }
        }
        final months = m('2026-01').through(m('2026-03'));

        final flows = FinanceAnalytics.incomeVsExpense(
          entries,
          currency: pkr,
          months: months,
        );
        var expense = 0;
        var income = 0;
        for (final x in entries) {
          if (!x.countsTowardBalance) continue;
          if (x.type == EntryType.expense && !x.isReversal) {
            expense += x.amount.minorUnits;
          }
          if (x.type == EntryType.income && x.isReversal) {
            expense -= x.amount.minorUnits;
          }
          if (x.type == EntryType.income && !x.isReversal) {
            income += x.amount.minorUnits;
          }
          if (x.type == EntryType.expense && x.isReversal) {
            income -= x.amount.minorUnits;
          }
        }
        expect(flows.fold<int>(0, (a, f) => a + f.expense.minorUnits), expense);
        expect(flows.fold<int>(0, (a, f) => a + f.income.minorUnits), income);

        // Category trend sums to the expense total.
        final trend = FinanceAnalytics.spendByCategoryOverTime(
          entries,
          currency: pkr,
          months: months,
        );
        var trendTotal = 0;
        for (final list in trend.values) {
          for (final v in list) {
            trendTotal += v.minorUnits;
          }
        }
        expect(trendTotal, expense);

        // Daily pattern sums to the same total over the same window.
        final pattern = FinanceAnalytics.dailyPattern(
          entries,
          currency: pkr,
          from: d('2026-01-01'),
          to: d('2026-03-31'),
        );
        expect(pattern.fold<int>(0, (a, p) => a + p.total.minorUnits), expense);

        // Shares are bounded and ordered.
        final top = FinanceAnalytics.topCategories(
          entries,
          currency: pkr,
          from: d('2026-01-01'),
          to: d('2026-03-31'),
          limit: 99,
        );
        expect(
          top.fold<int>(0, (a, t) => a + t.shareBasisPoints),
          lessThanOrEqualTo(10000),
        );
        for (var i = 1; i < top.length; i++) {
          expect(top[i - 1].total >= top[i].total, isTrue);
        }

        // Comparison totals match monthly flows.
        final cmp = FinanceAnalytics.compareMonths(
          entries,
          currency: pkr,
          before: m('2026-01'),
          after: m('2026-02'),
        );
        expect(cmp.spendBefore, flows[0].expense);
        expect(cmp.spendAfter, flows[1].expense);
        expect(
          cmp.categories.fold<int>(0, (a, c) => a + c.delta.minorUnits),
          cmp.delta.minorUnits,
        );
      }
    });
  });
}
