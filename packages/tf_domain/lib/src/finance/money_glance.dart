/// The month's money at a glance, for the Today money card (P12-T02): income,
/// spending, the net of the two and how much of the month's budgets is used.
///
/// Pure: built from ledger entries and budget rows with the same calculators
/// the finance screens use ([FinanceAnalytics.incomeVsExpense] and
/// [BudgetSummary]), so Today and Finance never disagree. Nothing here is
/// stored.
library;

import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'budget_resolver.dart';
import 'budget_status.dart';
import 'finance_analytics.dart';
import 'ledger_record.dart';

final class MoneyGlance {
  const MoneyGlance({
    required this.month,
    required this.currency,
    required this.income,
    required this.spent,
    required this.budgeted,
    required this.budgetSpent,
    required this.entryCount,
  });

  /// Folds [entries] of [currency] dated in [month], and the budgets of
  /// [rows] in effect that month.
  factory MoneyGlance.of({
    required Iterable<LedgerEntry> entries,
    required Iterable<BudgetRow> rows,
    required Currency currency,
    required LocalMonth month,
  }) {
    final list = entries.toList(growable: false);
    final flow = FinanceAnalytics.incomeVsExpense(
      list,
      currency: currency,
      months: [month],
    ).single;
    final budgets = BudgetSummary.of(
      month: month,
      rows: rows,
      entries: list,
      currency: currency,
    );
    var count = 0;
    for (final e in list) {
      if (!e.countsTowardBalance) continue;
      if (e.amount.currency != currency || !month.contains(e.date)) continue;
      count++;
    }
    return MoneyGlance(
      month: month,
      currency: currency,
      income: flow.income,
      spent: flow.expense,
      budgeted: budgets.totalBudgeted,
      budgetSpent: budgets.totalSpent,
      entryCount: count,
    );
  }

  final LocalMonth month;
  final Currency currency;

  /// Income dated in the month.
  final Money income;

  /// Net spending dated in the month (refunds net against it).
  final Money spent;

  /// The sum of the limits in effect; zero when no budget is set.
  final Money budgeted;

  /// Net spending in the budgeted categories only.
  final Money budgetSpent;

  /// Income and expense records dated in the month.
  final int entryCount;

  /// Income less spending; negative when more went out than came in.
  Money get net => income - spent;

  /// Whether any budget applies this month.
  bool get hasBudget => budgeted.isPositive;

  /// Whole percent of the budgets used, rounded down and at least 0; null
  /// without a budget. Not capped: 120 means 20 percent over.
  int? get budgetUsedPercent {
    if (!hasBudget) return null;
    if (!budgetSpent.isPositive) return 0;
    return budgetSpent.percentOf(budgeted, mode: RoundingMode.towardZero);
  }

  /// Nothing recorded this month and no budget: the card shows its empty
  /// state instead of a row of zeros.
  bool get isEmpty => entryCount == 0 && !hasBudget;
}
