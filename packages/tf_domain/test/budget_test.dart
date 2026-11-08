// ignore_for_file: prefer_const_constructors
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
LocalMonth m(String s) => LocalMonth.parse(s);
const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);

BudgetRow row(
  String id,
  String category,
  String month,
  int limit, {
  int threshold = 80,
  Currency currency = pkr,
}) => BudgetRow(
  id: id,
  categoryId: category,
  month: m(month),
  limit: Money.of(limit, 0, currency),
  thresholdPercent: threshold,
);

LedgerEntry spend(
  String id,
  int rupees, {
  String? category = 'food',
  String date = '2026-03-10',
  EntryType type = EntryType.expense,
  Currency currency = pkr,
}) => LedgerEntry(
  id: id,
  amount: Money.of(rupees, 0, currency),
  type: type,
  accountId: 'a',
  date: d(date),
  categoryId: category,
);

BudgetStatus status(int spent, int? limit, {int threshold = 80}) =>
    BudgetStatus.compute(
      spent: rs(spent),
      limit: limit == null ? null : rs(limit),
      thresholdPercent: threshold,
    );

void main() {
  group('BudgetResolver', () {
    final rows = [
      row('r1', 'food', '2026-01', 1000),
      row('r2', 'food', '2026-03', 1500),
      row('r3', 'fuel', '2026-02', 400),
    ];

    test('an exact row for the month wins', () {
      final b = BudgetResolver.effective('food', m('2026-03'), rows)!;
      expect(b.limit, rs(1500));
      expect(b.inheritedFrom, isNull);
      expect(b.isInherited, isFalse);
    });

    test('a month without a row inherits the latest earlier one', () {
      final feb = BudgetResolver.effective('food', m('2026-02'), rows)!;
      expect(feb.limit, rs(1000));
      expect(feb.inheritedFrom, m('2026-01'));
      final june = BudgetResolver.effective('food', m('2026-06'), rows)!;
      expect(june.limit, rs(1500));
      expect(june.inheritedFrom, m('2026-03'));
      expect(june.forMonth, m('2026-06'));
    });

    test('nothing before the first row', () {
      expect(BudgetResolver.effective('food', m('2025-12'), rows), isNull);
      expect(BudgetResolver.effective('fuel', m('2026-01'), rows), isNull);
      expect(BudgetResolver.effective('rent', m('2026-03'), rows), isNull);
    });

    test('inherits across a year boundary', () {
      expect(
        BudgetResolver.effective('fuel', m('2027-01'), rows)!.limit,
        rs(400),
      );
    });

    test('a duplicate row for the same month resolves by greater id', () {
      final dup = [
        row('a', 'food', '2026-03', 100),
        row('b', 'food', '2026-03', 200),
      ];
      expect(
        BudgetResolver.effective('food', m('2026-03'), dup)!.limit,
        rs(200),
      );
      expect(
        BudgetResolver.effective('food', m('2026-03'), dup.reversed)!.limit,
        rs(200),
      );
    });

    test('rows in another currency are ignored when a currency is given', () {
      final mixed = [
        row('a', 'food', '2026-03', 100),
        row('b', 'food', '2026-03', 999, currency: Currency.usd),
      ];
      expect(
        BudgetResolver.effective(
          'food',
          m('2026-03'),
          mixed,
          currency: pkr,
        )!.limit,
        rs(100),
      );
    });

    test('allFor lists each category once, ordered', () {
      final all = BudgetResolver.allFor(m('2026-03'), rows);
      expect(all.map((b) => b.row.categoryId), ['food', 'fuel']);
      expect(all.map((b) => b.isInherited), [false, true]);
      expect(BudgetResolver.allFor(m('2025-01'), rows), isEmpty);
    });

    test('copyForward gives only categories the target month lacks', () {
      final copies = BudgetResolver.copyForward(m('2026-03'), m('2026-04'), [
        ...rows,
        row('r4', 'fuel', '2026-04', 450),
      ]);
      expect(copies.map((c) => c.categoryId), ['food']);
      expect(copies.single.limit, rs(1500));
      expect(copies.single.thresholdPercent, 80);
    });

    test('copyForward carries inherited limits and thresholds', () {
      final copies = BudgetResolver.copyForward(m('2026-02'), m('2026-05'), [
        row('r1', 'food', '2026-01', 1000, threshold: 90),
      ]);
      expect(copies.single.limit, rs(1000));
      expect(copies.single.thresholdPercent, 90);
    });
  });

  group('BudgetStatus states', () {
    test('no limit set', () {
      expect(status(50, null).state, BudgetState.noLimitSet);
      expect(status(50, 0).state, BudgetState.noLimitSet);
      expect(status(50, null).remaining, isNull);
      expect(status(50, null).percentUsed, 0);
    });

    test('no spend yet, including net refunds', () {
      expect(status(0, 100).state, BudgetState.noSpendYet);
      expect(status(-20, 100).state, BudgetState.noSpendYet);
      expect(status(-20, 100).percentUsed, 0);
      expect(status(-20, 100).remaining, rs(120));
    });

    test('under, near limit at the threshold exactly, at limit, over', () {
      expect(status(79, 100).state, BudgetState.under);
      expect(status(80, 100).state, BudgetState.nearLimit);
      expect(status(99, 100).state, BudgetState.nearLimit);
      expect(status(100, 100).state, BudgetState.atLimit);
      expect(status(101, 100).state, BudgetState.over);
    });

    test('threshold compares exactly, not on rounded percent', () {
      // 79.9% of 1000.00 is under an 80% threshold.
      final s = BudgetStatus.compute(
        spent: Money(79999, pkr),
        limit: rs(1000),
        thresholdPercent: 80,
      );
      expect(s.state, BudgetState.under);
      final t = BudgetStatus.compute(
        spent: Money(80000, pkr),
        limit: rs(1000),
        thresholdPercent: 80,
      );
      expect(t.state, BudgetState.nearLimit);
    });

    test('custom thresholds', () {
      expect(status(50, 100, threshold: 50).state, BudgetState.nearLimit);
      expect(status(49, 100, threshold: 50).state, BudgetState.under);
      expect(status(99, 100, threshold: 100).state, BudgetState.under);
      expect(() => status(1, 100, threshold: 0), throwsArgumentError);
      expect(() => status(1, 100, threshold: 101), throwsArgumentError);
    });

    test('figures: remaining, overage, percent', () {
      final under = status(30, 100);
      expect(under.remaining, rs(70));
      expect(under.overage, rs(0));
      expect(under.percentUsed, 30);

      final over = status(150, 100);
      expect(over.remaining, rs(0));
      expect(over.overage, rs(50));
      expect(over.percentUsed, 150);
      expect(over.barPercent, 100);
      expect(over.isOver, isTrue);
      expect(over.needsAttention, isTrue);
    });

    test('percent rounds down so 99.9 percent is not 100', () {
      final s = BudgetStatus.compute(spent: Money(99999, pkr), limit: rs(1000));
      expect(s.percentUsed, 99);
      expect(s.state, BudgetState.nearLimit);
    });

    test('needsAttention only from near limit up', () {
      expect(status(10, 100).needsAttention, isFalse);
      expect(status(0, 100).needsAttention, isFalse);
      expect(status(85, 100).needsAttention, isTrue);
      expect(status(100, 100).needsAttention, isTrue);
    });
  });

  group('spent', () {
    test('sums live expenses in the category and month only', () {
      final entries = [
        spend('a', 100),
        spend('b', 50, date: '2026-03-31'),
        spend('c', 999, date: '2026-04-01'),
        spend('d', 999, date: '2026-02-28'),
        spend('e', 70, category: 'fuel'),
        spend('f', 5, category: null),
        spend('g', 1000, type: EntryType.income),
      ];
      final by = SpendCalculator.byCategory(
        entries,
        currency: pkr,
        month: m('2026-03'),
      );
      expect(by['food'], rs(150));
      expect(by['fuel'], rs(70));
      expect(by[SpendCalculator.uncategorised], rs(5));
      expect(by.containsKey('salary'), isFalse);
      expect(
        SpendCalculator.forCategory(
          entries,
          categoryId: 'food',
          currency: pkr,
          month: m('2026-03'),
        ),
        rs(150),
      );
      expect(
        SpendCalculator.forCategory(
          entries,
          categoryId: 'none',
          currency: pkr,
          month: m('2026-03'),
        ),
        rs(0),
      );
    });

    test('voided and superseded entries count as nothing', () {
      final a = spend('a', 100);
      final (old, fresh) = a.correct(newId: 'a2', amount: rs(120));
      final b = spend('b', 40).voidRecord(at: 1);
      final total = SpendCalculator.forCategory(
        [old, fresh, b],
        categoryId: 'food',
        currency: pkr,
        month: m('2026-03'),
      );
      expect(total, rs(120));
    });

    test('a refund (reversal) lowers the month it is dated in', () {
      final a = spend('a', 100, date: '2026-03-10');
      final refund = a.reverse(newId: 'a-r', on: d('2026-04-02'));
      final entries = [a, refund];
      expect(
        SpendCalculator.forCategory(
          entries,
          categoryId: 'food',
          currency: pkr,
          month: m('2026-03'),
        ),
        rs(100),
      );
      expect(
        SpendCalculator.forCategory(
          entries,
          categoryId: 'food',
          currency: pkr,
          month: m('2026-04'),
        ),
        rs(-100),
      );
      // Over both months, original and reversal net to zero.
      expect(
        SpendCalculator.forCategory(
              entries,
              categoryId: 'food',
              currency: pkr,
              month: m('2026-03'),
            ) +
            SpendCalculator.forCategory(
              entries,
              categoryId: 'food',
              currency: pkr,
              month: m('2026-04'),
            ),
        rs(0),
      );
    });

    test('a reversed income is not spending', () {
      final income = spend('i', 500, type: EntryType.income, category: 'pay');
      final back = income.reverse(newId: 'i-r', on: d('2026-03-12'));
      expect(back.type, EntryType.expense);
      expect(
        SpendCalculator.byCategory(
          [income, back],
          currency: pkr,
          month: m('2026-03'),
        ),
        isEmpty,
      );
    });

    test('a corrected refund stays a refund', () {
      final a = spend('a', 100);
      final refund = a.reverse(newId: 'a-r', on: d('2026-03-12'));
      final (old, fresh) = refund.correct(newId: 'a-r2', amount: rs(60));
      expect(fresh.isReversal, isTrue, reason: 'the link survives correction');
      expect(
        SpendCalculator.forCategory(
          [a, old, fresh],
          categoryId: 'food',
          currency: pkr,
          month: m('2026-03'),
        ),
        rs(40),
      );
    });

    test('other currencies are ignored', () {
      final entries = [
        spend('a', 100),
        spend('u', 999, currency: Currency.usd),
      ];
      expect(
        SpendCalculator.forCategory(
          entries,
          categoryId: 'food',
          currency: pkr,
          month: m('2026-03'),
        ),
        rs(100),
      );
    });
  });

  group('BudgetSummary', () {
    final rows = [
      row('r1', 'food', '2026-01', 1000),
      row('r2', 'fuel', '2026-03', 200),
      row('r3', 'fun', '2026-03', 100, threshold: 50),
    ];
    final entries = [
      spend('a', 850, category: 'food'),
      spend('b', 250, category: 'fuel'),
      spend('c', 60, category: 'fun'),
      spend('d', 40, category: 'rent'),
      spend('e', 10, category: null),
    ];

    test('statuses, totals and alerts for the month', () {
      final s = BudgetSummary.of(
        month: m('2026-03'),
        rows: rows,
        entries: entries,
        currency: pkr,
      );
      expect(s.statuses.map((x) => x.categoryId), ['food', 'fuel', 'fun']);
      expect(s.statuses.map((x) => x.state), [
        BudgetState.nearLimit,
        BudgetState.over,
        BudgetState.nearLimit,
      ]);
      expect(s.statuses.first.inheritedFrom, m('2026-01'));
      expect(s.totalBudgeted, rs(1300));
      expect(s.totalSpent, rs(1160));
      expect(s.unbudgetedSpend, rs(50));
      expect(s.overall.state, BudgetState.nearLimit);
      expect(s.alerts, hasLength(3));
      expect(s.month, m('2026-03'));
    });

    test('a month before any budget has no statuses', () {
      final s = BudgetSummary.of(
        month: m('2025-06'),
        rows: rows,
        entries: entries,
        currency: pkr,
      );
      expect(s.statuses, isEmpty);
      expect(s.totalBudgeted, rs(0));
      expect(s.overall.state, BudgetState.noLimitSet);
    });

    test('a budget with nothing spent is no-spend-yet', () {
      final s = BudgetSummary.of(
        month: m('2026-03'),
        rows: rows,
        entries: const [],
        currency: pkr,
      );
      expect(
        s.statuses.every((x) => x.state == BudgetState.noSpendYet),
        isTrue,
      );
      expect(s.alerts, isEmpty);
    });
  });

  group('invariants (seeded)', () {
    test('status state agrees with plain integer comparisons', () {
      final rng = Random(31);
      for (var i = 0; i < 3000; i++) {
        final limit = 1 + rng.nextInt(100000);
        final spent = rng.nextInt(150000) - 10000;
        final threshold = 1 + rng.nextInt(100);
        final s = BudgetStatus.compute(
          spent: Money(spent, pkr),
          limit: Money(limit, pkr),
          thresholdPercent: threshold,
        );
        final BudgetState expected;
        if (spent <= 0) {
          expected = BudgetState.noSpendYet;
        } else if (spent > limit) {
          expected = BudgetState.over;
        } else if (spent == limit) {
          expected = BudgetState.atLimit;
        } else if (spent * 100 >= limit * threshold) {
          expected = BudgetState.nearLimit;
        } else {
          expected = BudgetState.under;
        }
        expect(s.state, expected, reason: '$spent/$limit @ $threshold');
        expect(s.remaining!.isNegative, isFalse);
        expect(s.overage.isNegative, isFalse);
        expect(
          (s.remaining! + s.overage).minorUnits,
          spent <= limit ? limit - spent : s.overage.minorUnits,
        );
        expect(s.percentUsed, spent > 0 ? spent * 100 ~/ limit : 0);
      }
    });

    test('summary spent equals a plain fold over live expenses', () {
      for (var seed = 0; seed < 20; seed++) {
        final rng = Random(seed);
        var n = 0;
        final entries = <LedgerEntry>[];
        for (var i = 0; i < 40; i++) {
          var e = spend(
            'e${n++}',
            1 + rng.nextInt(500),
            category: ['food', 'fuel', null][rng.nextInt(3)],
            date: '2026-0${3 + rng.nextInt(2)}-${10 + rng.nextInt(10)}',
            type: rng.nextInt(5) == 0 ? EntryType.income : EntryType.expense,
          );
          entries.add(e);
          switch (rng.nextInt(4)) {
            case 0:
              final (o, r) = e.correct(
                newId: 'e${n++}',
                amount: rs(1 + rng.nextInt(500)),
              );
              entries
                ..removeLast()
                ..addAll([o, r]);
            case 1:
              entries.add(e.reverse(newId: 'e${n++}', on: d('2026-04-15')));
            case 2:
              e = e.voidRecord(at: 1);
              entries
                ..removeLast()
                ..add(e);
          }
        }
        for (final month in [m('2026-03'), m('2026-04')]) {
          final by = SpendCalculator.byCategory(
            entries,
            currency: pkr,
            month: month,
          );
          var expected = 0;
          for (final e in entries) {
            if (!e.countsTowardBalance || !month.contains(e.date)) continue;
            if (e.type == EntryType.expense && !e.isReversal) {
              expected += e.amount.minorUnits;
            } else if (e.type == EntryType.income && e.isReversal) {
              expected -= e.amount.minorUnits;
            }
          }
          final total = by.values.fold<int>(0, (a, b) => a + b.minorUnits);
          expect(total, expected, reason: 'seed $seed $month');
        }
      }
    });
  });
}
