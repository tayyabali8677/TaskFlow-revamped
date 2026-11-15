// P12-T02: the Today money card's figures come from the same calculators as
// the finance screens.
import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

const pkr = Currency.pkr;
Money rs(int rupees) => Money.of(rupees, 0, pkr);
LocalMonth m(String s) => LocalMonth.parse(s);

LedgerEntry entry(
  String id,
  int rupees, {
  EntryType type = EntryType.expense,
  String date = '2026-11-10',
  String? category = 'food',
  Currency currency = pkr,
}) =>
    LedgerEntry(
      id: id,
      amount: Money.of(rupees, 0, currency),
      type: type,
      accountId: 'a',
      date: LocalDate.parse(date),
      categoryId: category,
    );

BudgetRow budget(String category, int limit) => BudgetRow(
      id: 'b-$category',
      categoryId: category,
      month: m('2026-11'),
      limit: rs(limit),
      thresholdPercent: 80,
    );

void main() {
  final nov = m('2026-11');

  test('income, spending and net of the month only', () {
    final g = MoneyGlance.of(
      entries: [
        entry('i', 5000, type: EntryType.income, category: null),
        entry('a', 1200),
        entry('b', 300, category: 'fuel'),
        entry('old', 999, date: '2026-10-31'),
      ],
      rows: const [],
      currency: pkr,
      month: nov,
    );
    expect(g.income, rs(5000));
    expect(g.spent, rs(1500));
    expect(g.net, rs(3500));
    expect(g.entryCount, 3);
    expect(g.hasBudget, isFalse);
    expect(g.budgetUsedPercent, isNull);
    expect(g.isEmpty, isFalse);
  });

  test('budget used counts only the budgeted categories, not capped', () {
    final g = MoneyGlance.of(
      entries: [entry('a', 900), entry('b', 500, category: 'fuel')],
      rows: [budget('food', 600)],
      currency: pkr,
      month: nov,
    );
    expect(g.budgeted, rs(600));
    expect(g.budgetSpent, rs(900));
    expect(g.budgetUsedPercent, 150);
  });

  test('a budget with no spending is 0 percent, not empty', () {
    final g = MoneyGlance.of(
      entries: const [],
      rows: [budget('food', 600)],
      currency: pkr,
      month: nov,
    );
    expect(g.budgetUsedPercent, 0);
    expect(g.isEmpty, isFalse);
  });

  test('another currency and nothing this month is empty', () {
    final g = MoneyGlance.of(
      entries: [entry('usd', 10, currency: Currency.usd)],
      rows: const [],
      currency: pkr,
      month: nov,
    );
    expect(g.isEmpty, isTrue);
    expect(g.net, rs(0));
  });

  test('more out than in gives a negative net', () {
    final g = MoneyGlance.of(
      entries: [
        entry('i', 100, type: EntryType.income, category: null),
        entry('a', 250),
      ],
      rows: const [],
      currency: pkr,
      month: nov,
    );
    expect(g.net, rs(-150));
  });
}
