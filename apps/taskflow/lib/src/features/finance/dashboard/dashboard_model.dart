/// What the finance dashboard shows for one currency and one month, derived
/// from the ledger with the tf_domain calculators. Nothing here is stored and
/// no figure is invented: a month with no records has zero totals because it
/// has no records, which is a fact; a ledger that could not be built never
/// reaches this code (the provider carries the error).
library;

import 'package:tf_domain/tf_domain.dart';

/// How many categories the donut names before the rest is grouped.
const int dashboardTopCategories = 5;

/// One slice of the spending breakdown.
final class SpendSlice {
  const SpendSlice({
    required this.categoryId,
    required this.total,
    required this.shareBasisPoints,
    this.isOther = false,
  });

  /// The category id; empty for spending without a category.
  final String categoryId;
  final Money total;
  final int shareBasisPoints;

  /// The grouped tail ("Other").
  final bool isOther;

  bool get isUncategorised => !isOther && categoryId.isEmpty;

  /// A whole percent, rounded down.
  int get percent => shareBasisPoints ~/ 100;
}

/// One month of one currency.
final class MonthStats {
  const MonthStats({
    required this.currency,
    required this.month,
    required this.income,
    required this.expense,
    required this.previousExpense,
    required this.slices,
    required this.entryCount,
  });

  final Currency currency;
  final LocalMonth month;
  final Money income;
  final Money expense;

  /// Spending in the month before.
  final Money previousExpense;
  final List<SpendSlice> slices;

  /// Live income and expense records dated in the month.
  final int entryCount;

  Money get net => income - expense;

  /// The change of spending against the month before, in whole percent
  /// (negative: less). Null when the month before had no spending to compare.
  int? get spendChangePercent => previousExpense.isPositive
      ? (expense - previousExpense)
          .multiplyRatio(100, previousExpense.minorUnits,
              mode: RoundingMode.towardZero)
          .minorUnits
      : null;

  /// Savings rate in whole percent (null without income).
  int? get savingsRatePercent {
    final bp = FinanceAnalytics.savingsRateBasisPoints(income, expense);
    return bp == null ? null : bp ~/ 100;
  }

  bool get hasSpending => slices.isNotEmpty;
}

/// Builds the month's figures. Only live records count (the calculators skip
/// voided and corrected ones), and refunds net against the month they are
/// dated in.
MonthStats buildMonthStats(Ledger ledger, Currency currency, LocalMonth month) {
  final entries = ledger.allEntries;
  final flow = FinanceAnalytics.incomeVsExpense(
    entries,
    currency: currency,
    months: [month],
  ).first;
  final comparison = FinanceAnalytics.compareMonths(
    entries,
    currency: currency,
    before: month.previous,
    after: month,
  );
  final top = FinanceAnalytics.topCategories(
    entries,
    currency: currency,
    from: month.start,
    to: month.end,
    limit: 1000,
  );
  final slices = <SpendSlice>[];
  var tail = Money.zero(currency);
  for (var i = 0; i < top.length; i++) {
    final t = top[i];
    if (i < dashboardTopCategories) {
      slices.add(SpendSlice(
        categoryId: t.categoryId,
        total: t.total,
        shareBasisPoints: t.shareBasisPoints,
      ));
    } else {
      tail += t.total;
    }
  }
  if (tail.isPositive) {
    var all = Money.zero(currency);
    for (final t in top) {
      all += t.total;
    }
    slices.add(SpendSlice(
      categoryId: '',
      total: tail,
      shareBasisPoints: tail
          .multiplyRatio(10000, all.minorUnits, mode: RoundingMode.towardZero)
          .minorUnits,
      isOther: true,
    ));
  }
  var count = 0;
  for (final e in entries) {
    if (e.countsTowardBalance &&
        e.amount.currency == currency &&
        month.contains(e.date)) {
      count++;
    }
  }
  return MonthStats(
    currency: currency,
    month: month,
    income: flow.income,
    expense: flow.expense,
    previousExpense: comparison.spendBefore,
    slices: List.unmodifiable(slices),
    entryCount: count,
  );
}

/// Length of the income and expense bars as whole percent of the longer one.
({int income, int expense}) flowBarPercents(Money income, Money expense) {
  final longest = income.minorUnits > expense.minorUnits
      ? income.minorUnits
      : expense.minorUnits;
  if (longest <= 0) return (income: 0, expense: 0);
  int part(Money m) => m.isPositive
      ? m.multiplyRatio(100, longest, mode: RoundingMode.towardZero).minorUnits
      : 0;
  return (income: part(income), expense: part(expense));
}
