/// Budget figures on hand-built ledgers: the states of the status calculator,
/// inheritance of a limit into later months, the suggestions from past
/// spending, the per-category history and the copy-forward preview.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/finance/budgets/budgets_model.dart';
import 'package:tf_domain/tf_domain.dart';

const _pkr = Currency.pkr;
Money _m(int minor) => Money(minor, _pkr);

int _n = 0;
LedgerEntry _spend(
  int minor,
  LocalDate date,
  String? category, {
  EntryType type = EntryType.expense,
  String? reverses,
  int? voidedAt,
}) =>
    LedgerEntry(
      id: 'e${_n++}',
      amount: _m(minor),
      type: type,
      accountId: 'a',
      date: date,
      categoryId: category,
      reversesId: reverses,
      voidedAt: voidedAt,
    );

Ledger _ledger(List<LedgerEntry> entries) => Ledger(
      accounts: [AccountOpening(accountId: 'a', openingBalance: _m(0))],
      entries: entries,
    );

BudgetRow _row(String category, LocalMonth month, int limit, {int pct = 80}) =>
    BudgetRow(
      id: '$category|$month',
      categoryId: category,
      month: month,
      limit: _m(limit),
      thresholdPercent: pct,
    );

void main() {
  final nov = LocalMonth(2026, 11);
  final oct = LocalMonth(2026, 10);
  final sep = LocalMonth(2026, 9);
  final aug = LocalMonth(2026, 8);
  LocalDate d(LocalMonth m, [int day = 10]) => LocalDate(m.year, m.month, day);

  group('the state of a limit', () {
    BudgetState stateOf(int spent, {int limit = 10000, int pct = 80}) {
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [_row('food', nov, limit, pct: pct)],
        ledger: _ledger([if (spent > 0) _spend(spent, d(nov), 'food')]),
      );
      return view.lines.single.state;
    }

    test('no spending, under, near, at and over', () {
      expect(stateOf(0), BudgetState.noSpendYet);
      expect(stateOf(7999), BudgetState.under);
      expect(stateOf(8000), BudgetState.nearLimit);
      expect(stateOf(9999), BudgetState.nearLimit);
      expect(stateOf(10000), BudgetState.atLimit);
      expect(stateOf(10001), BudgetState.over);
    });

    test('the threshold moves the line between under and near', () {
      expect(stateOf(5000, pct: 50), BudgetState.nearLimit);
      expect(stateOf(4999, pct: 50), BudgetState.under);
    });

    test('over reports the overage, remaining stops at zero', () {
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [_row('food', nov, 10000)],
        ledger: _ledger([_spend(12500, d(nov), 'food')]),
      );
      final s = view.lines.single;
      expect(s.overage, _m(2500));
      expect(s.remaining, _m(0));
      expect(s.percentUsed, 125);
      expect(s.barPercent, 100);
    });

    test('voided spending and refunds do not count against the limit', () {
      final bought = _spend(9000, d(nov), 'food');
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [_row('food', nov, 10000)],
        ledger: _ledger([
          bought,
          _spend(5000, d(nov), 'food', voidedAt: 1),
          _spend(4000, d(nov), 'food',
              type: EntryType.income, reverses: bought.id),
        ]),
      );
      expect(view.lines.single.spent, _m(5000));
    });
  });

  group('inheritance', () {
    test('a month without a row of its own uses the latest earlier one', () {
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [_row('food', sep, 10000), _row('food', aug, 5000)],
        ledger: _ledger(const []),
      );
      final s = view.lines.single;
      expect(s.limit, _m(10000));
      expect(s.inheritedFrom, sep);
    });

    test('its own row wins and is not marked inherited', () {
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [_row('food', sep, 10000), _row('food', nov, 12000)],
        ledger: _ledger(const []),
      );
      expect(view.lines.single.limit, _m(12000));
      expect(view.lines.single.inheritedFrom, isNull);
    });

    test('a month before the first row has no limit', () {
      final view = buildBudgetsView(
        month: aug,
        currency: _pkr,
        rows: [_row('food', sep, 10000)],
        ledger: _ledger([_spend(3000, d(aug), 'food')]),
      );
      expect(view.lines, isEmpty);
      expect(view.hasAnyLimit, isTrue);
      expect(view.unbudgeted.single.spent, _m(3000));
    });
  });

  group('the screen order and totals', () {
    test('needing attention comes first, totals count budgeted spend only', () {
      final view = buildBudgetsView(
        month: nov,
        currency: _pkr,
        rows: [
          _row('a', nov, 10000),
          _row('b', nov, 10000),
          _row('c', nov, 10000),
        ],
        ledger: _ledger([
          _spend(2000, d(nov), 'a'),
          _spend(15000, d(nov), 'b'),
          _spend(8500, d(nov), 'c'),
          _spend(700, d(nov), 'other'),
        ]),
      );
      expect([for (final l in view.lines) l.categoryId], ['b', 'c', 'a']);
      expect(view.summary.totalBudgeted, _m(30000));
      expect(view.summary.totalSpent, _m(25500));
      expect(view.summary.unbudgetedSpend, _m(700));
      expect(view.unbudgeted.single.categoryId, 'other');
      expect(view.summary.overall.state, BudgetState.nearLimit);
    });
  });

  group('suggestions', () {
    test('the average of the months that had spending, rounded', () {
      final s = suggestLimits(
        ledger: _ledger([
          _spend(10000, d(oct), 'food'),
          _spend(20000, d(sep), 'food'),
          _spend(5001, d(sep), 'fuel'),
        ]),
        currency: _pkr,
        month: nov,
      );
      // Two of the three months had spending: food (10000 + 20000) / 2.
      expect(s.first.categoryId, 'food');
      expect(s.first.limit, _m(15000));
      expect(s.first.basedOnMonths, 2);
      // fuel: 5001 / 2 = 2500.5, rounded half away from zero.
      expect(s.last.limit, _m(2501));
    });

    test('nothing before the month, nothing to suggest', () {
      expect(
        suggestLimits(
          ledger: _ledger([_spend(10000, d(nov), 'food')]),
          currency: _pkr,
          month: nov,
        ),
        isEmpty,
      );
    });

    test('a category that has a limit, or none, is not suggested', () {
      final s = suggestLimits(
        ledger: _ledger([
          _spend(10000, d(oct), 'food'),
          _spend(4000, d(oct), null),
          _spend(3000, d(oct), 'fuel'),
        ]),
        currency: _pkr,
        month: nov,
        skip: {'food'},
        onlyCategories: {'food', 'fuel'},
      );
      expect([for (final x in s) x.categoryId], ['fuel']);
    });

    test('no more than the limit are offered', () {
      final s = suggestLimits(
        ledger: _ledger([
          for (var i = 0; i < 12; i++) _spend(1000 + i, d(oct), 'c$i'),
        ]),
        currency: _pkr,
        month: nov,
      );
      expect(s, hasLength(budgetSuggestionLimit));
    });
  });

  group('history', () {
    test('six months, newest first, each against the limit that applied', () {
      final history = categoryHistory(
        categoryId: 'food',
        month: nov,
        currency: _pkr,
        rows: [_row('food', sep, 10000), _row('food', nov, 20000)],
        ledger: _ledger([
          _spend(4000, d(oct), 'food'),
          _spend(11000, d(sep), 'food'),
          _spend(9000, d(aug), 'food'),
        ]),
      );
      expect(history, hasLength(budgetHistoryMonths));
      expect(history.first.month, nov);
      expect(history.first.status.limit, _m(20000));
      expect(history[1].month, oct);
      expect(history[1].status.limit, _m(10000));
      expect(history[1].status.inheritedFrom, sep);
      expect(history[1].status.state, BudgetState.under);
      expect(history[2].status.state, BudgetState.over);
      // Before the first limit there is nothing to measure against.
      expect(history[3].status.state, BudgetState.noLimitSet);
      expect(history[3].status.spent, _m(9000));
    });
  });

  group('copy forward preview', () {
    test('own limits of the month before, where this month has none', () {
      final rows = [
        _row('a', oct, 100),
        _row('b', oct, 200),
        _row('b', nov, 250),
        _row('c', sep, 300),
      ];
      final preview = copyForwardPreview(
        rows: rows,
        from: oct,
        to: nov,
        currency: _pkr,
      );
      expect([for (final r in preview) r.categoryId], ['a']);
    });
  });

  group('typed threshold', () {
    test('whole percent from 1 to 100, Latin and Arabic-Indic digits', () {
      expect(parseThresholdPercent('80'), 80);
      expect(parseThresholdPercent(' 100 '), 100);
      expect(parseThresholdPercent('٧٥'), 75);
      expect(parseThresholdPercent('۹۰'), 90);
      expect(parseThresholdPercent('0'), isNull);
      expect(parseThresholdPercent('101'), isNull);
      expect(parseThresholdPercent('7.5'), isNull);
      expect(parseThresholdPercent('-5'), isNull);
      expect(parseThresholdPercent(''), isNull);
      expect(parseThresholdPercent('99999999999'), isNull);
    });
  });
}
