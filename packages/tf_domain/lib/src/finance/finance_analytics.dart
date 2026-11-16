/// Finance analytics (S-69). Every figure is derived from live transactions
/// and nothing is stored.
///
/// ### Rules shared by every function
///
/// - Only live entries count (not voided, not superseded) and only those in
///   the requested currency, since there is no conversion between currencies.
/// - Spending and income net refunds, through [CategoryFlow]: a refund lowers
///   the month it is dated in.
/// - Money is integer minor units. Where a figure is a ratio it is an integer:
///   basis points (hundredths of a percent) for shares and rates, a whole
///   percent for changes, and rounding is stated at each function.
/// - Ties in any ranking break by name or id ascending, so the order is the
///   same on every device.
library;

import '../value_objects/local_date.dart';
import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'category_flow.dart';
import 'ledger.dart';
import 'ledger_record.dart';
import 'payee_name.dart';

final class MonthFlow {
  const MonthFlow({
    required this.month,
    required this.income,
    required this.expense,
  });

  final LocalMonth month;
  final Money income;
  final Money expense;

  Money get net => income - expense;
}

final class CategoryTotal {
  const CategoryTotal({
    required this.categoryId,
    required this.total,
    required this.shareBasisPoints,
  });

  /// The category id, or the empty string for uncategorised.
  final String categoryId;
  final Money total;

  /// This category's share of all positive category spending, in basis
  /// points, rounded down.
  final int shareBasisPoints;
}

final class DescriptionTotal {
  const DescriptionTotal({
    required this.description,
    required this.total,
    required this.count,
  });

  final String description;
  final Money total;
  final int count;
}

final class WeekdaySpend {
  const WeekdaySpend({
    required this.weekday,
    required this.total,
    required this.days,
    required this.average,
  });

  /// ISO weekday, Monday 1 to Sunday 7.
  final int weekday;
  final Money total;

  /// How many such weekdays fall in the window.
  final int days;

  /// `total / days`, rounded half away from zero; zero if there are no days.
  final Money average;
}

final class CategoryChange {
  const CategoryChange({
    required this.categoryId,
    required this.before,
    required this.after,
  });

  final String categoryId;
  final Money before;
  final Money after;

  Money get delta => after - before;
}

final class MonthComparison {
  const MonthComparison({
    required this.before,
    required this.after,
    required this.spendBefore,
    required this.spendAfter,
    required this.categories,
  });

  final LocalMonth before;
  final LocalMonth after;
  final Money spendBefore;
  final Money spendAfter;

  /// Every category with spending in either month, largest absolute change
  /// first.
  final List<CategoryChange> categories;

  Money get delta => spendAfter - spendBefore;

  /// Whole percent change in total spending, rounded toward zero; null when
  /// the earlier month had no net spending to compare against.
  int? get percentChange => spendBefore.isPositive
      ? delta
          .multiplyRatio(100, spendBefore.minorUnits,
              mode: RoundingMode.towardZero)
          .minorUnits
      : null;
}

/// How much there is to say, so a screen can show "not enough data" instead
/// of empty charts.
final class AnalyticsReadiness {
  const AnalyticsReadiness({
    required this.entryCount,
    required this.distinctDays,
    required this.distinctMonths,
    required this.canSummarise,
    required this.canShowTrend,
    required this.canProject,
  });

  final int entryCount;
  final int distinctDays;
  final int distinctMonths;

  /// At least [FinanceAnalytics.minEntriesToSummarise] entries over at least
  /// [FinanceAnalytics.minDaysToSummarise] days.
  final bool canSummarise;

  /// Entries in at least two different months.
  final bool canShowTrend;

  /// Spending this month and at least
  /// [FinanceAnalytics.minDaysElapsedToProject] days of it gone.
  final bool canProject;
}

/// How far back the trends screen looks (S-69).
enum FinanceTrendPeriod {
  months3(3),
  months6(6),
  months12(12),

  /// From the first month with any record to this month.
  all(null);

  const FinanceTrendPeriod(this.months);

  /// The number of months ending this month, or null for [all].
  final int? months;
}

/// This month's spending so far and where it is heading at the same pace
/// (S-69 "projected month-end spend").
///
/// The method is stated with the figure: [spentSoFar] over [daysElapsed]
/// days (today counted as a whole day), times [daysInMonth]. [projected] is
/// that exact product; [estimate] is the same figure rounded to two
/// significant digits of the major unit ([FinanceAnalytics.roundEstimate]),
/// which is what a screen shows, because a straight line through a few days
/// of spending is not accurate to the rupee. Both are null when the month is
/// too young to say anything ([FinanceAnalytics.minDaysElapsedToProject]) or
/// nothing was spent yet.
final class MonthEndProjection {
  const MonthEndProjection({
    required this.month,
    required this.spentSoFar,
    required this.daysElapsed,
    required this.daysInMonth,
    required this.projected,
    required this.estimate,
  });

  final LocalMonth month;
  final Money spentSoFar;
  final int daysElapsed;
  final int daysInMonth;
  final Money? projected;
  final Money? estimate;
}

/// Net worth at the end of one month.
final class NetWorthPoint {
  const NetWorthPoint({required this.month, required this.netWorth});

  final LocalMonth month;
  final Money netWorth;
}

/// One category's spending in each month of a [FinanceTrends] window.
final class CategoryTrend {
  const CategoryTrend({
    required this.categoryId,
    required this.perMonth,
    required this.total,
    required this.shareBasisPoints,
  });

  /// The category id, or the empty string for uncategorised.
  final String categoryId;

  /// Aligned with [FinanceTrends.months].
  final List<Money> perMonth;
  final Money total;

  /// This category's share of all positive category spending in the window.
  final int shareBasisPoints;
}

/// Everything the trends screen draws, computed once from one ledger so the
/// charts and the numbers beside them cannot disagree.
final class FinanceTrends {
  const FinanceTrends({
    required this.currency,
    required this.months,
    required this.netWorth,
    required this.cashFlow,
    required this.categories,
    required this.hasRecords,
    this.savingsRateBasisPoints,
    this.monthlySavingsRate = const [],
    this.projection,
    this.topPayees = const [],
    this.weekdays = const [],
    this.patternDays = 0,
  });

  final Currency currency;

  /// Oldest first, ending this month.
  final List<LocalMonth> months;

  /// Net worth at each month end, aligned with [months].
  final List<NetWorthPoint> netWorth;

  /// Income and expense of each month, aligned with [months].
  final List<MonthFlow> cashFlow;

  /// The categories with the most spending in the window, largest first.
  final List<CategoryTrend> categories;

  /// Whether the ledger has any live record in [currency] at all.
  final bool hasRecords;

  /// `(income - expense) / income` over the whole window, in basis points
  /// rounded toward zero; null when the window had no income
  /// ([FinanceAnalytics.savingsRateBasisPoints]).
  final int? savingsRateBasisPoints;

  /// The same rate for each month, aligned with [months].
  final List<int?> monthlySavingsRate;

  /// This month's spending so far and its projection to the month end.
  final MonthEndProjection? projection;

  /// The descriptions (payees) with the most spending in the window, largest
  /// first ([FinanceAnalytics.topDescriptions]); the same window as
  /// [categories].
  final List<DescriptionTotal> topPayees;

  /// Spending by weekday, Monday first, over the window up to today (days
  /// still to come do not dilute the averages).
  final List<WeekdaySpend> weekdays;

  /// How many days [weekdays] covers.
  final int patternDays;

  Money get totalIncome => cashFlow.fold(
      Money.zero(currency), (Money a, MonthFlow f) => a + f.income);
  Money get totalExpense => cashFlow.fold(
      Money.zero(currency), (Money a, MonthFlow f) => a + f.expense);
}

abstract final class FinanceAnalytics {
  /// The months a trends window covers: the last [period] months ending at
  /// [today]'s month, or for [FinanceTrendPeriod.all] from [earliest] (this
  /// month when there is no record) to [today]'s month.
  static List<LocalMonth> monthsFor(
    FinanceTrendPeriod period, {
    required LocalDate today,
    LocalMonth? earliest,
  }) {
    final last = LocalMonth.of(today);
    final count = period.months;
    final first = count != null
        ? last.plusMonths(1 - count)
        : (earliest == null || earliest > last ? last : earliest);
    return first.through(last);
  }

  /// Net worth in [currency] at the end of each of [months]: the sum over the
  /// accounts of that currency of `opening + every live movement dated on or
  /// before the month's last day`. Archived accounts count, as they do in
  /// `Ledger.netWorthByCurrency`. Each account's movements are read once.
  static List<NetWorthPoint> netWorthOverTime(
    Ledger ledger, {
    required Currency currency,
    required List<LocalMonth> months,
  }) {
    final ends = [for (final m in months) m.end];
    final totals = List<Money>.filled(months.length, Money.zero(currency));
    for (final id in ledger.accountIds) {
      final opening = ledger.openingOf(id)!;
      if (opening.currency != currency) continue;
      final moves = ledger.movementsOf(id)
        ..sort((a, b) => a.date.compareTo(b.date));
      var running = opening.openingBalance;
      var i = 0;
      for (var k = 0; k < ends.length; k++) {
        while (i < moves.length && moves[i].date <= ends[k]) {
          running += moves[i].change;
          i++;
        }
        totals[k] += running;
      }
    }
    return [
      for (var k = 0; k < months.length; k++)
        NetWorthPoint(month: months[k], netWorth: totals[k]),
    ];
  }

  /// The trends screen's data for [period]: net worth, cash flow and the
  /// [categoryLimit] biggest spending categories, all in [currency].
  static FinanceTrends trends(
    Ledger ledger, {
    required Currency currency,
    required FinanceTrendPeriod period,
    required LocalDate today,
    int categoryLimit = 5,
  }) {
    LocalDate? first;
    void seen(LocalDate d, Currency c) {
      if (c == currency && (first == null || d < first!)) first = d;
    }

    for (final e in ledger.liveEntries) {
      seen(e.date, e.amount.currency);
    }
    for (final t in ledger.liveTransfers) {
      seen(t.date, t.amount.currency);
    }
    final months = monthsFor(
      period,
      today: today,
      earliest: first == null ? null : LocalMonth.of(first!),
    );
    final entries = ledger.liveEntries;
    final flow = incomeVsExpense(entries, currency: currency, months: months);
    final top = topCategories(
      entries,
      currency: currency,
      from: months.first.start,
      to: months.last.end,
      limit: categoryLimit,
    );
    final series = spendByCategoryOverTime(
      entries,
      currency: currency,
      months: months,
    );
    final windowEnd = months.last.end < today ? months.last.end : today;
    final current = LocalMonth.of(today);
    // Spending dated from the 1st to today: a row dated later this month has
    // not happened yet and is not "so far".
    var soFar = Money.zero(currency);
    for (final e in _scoped(entries, currency)) {
      if (e.date >= current.start && e.date <= today) {
        soFar += CategoryFlow.spending(e);
      }
    }
    final projected = projectedMonthEndSpend(
      spentSoFar: soFar,
      month: current,
      today: today,
    );
    final income =
        flow.fold(Money.zero(currency), (Money a, MonthFlow f) => a + f.income);
    final expense = flow.fold(
        Money.zero(currency), (Money a, MonthFlow f) => a + f.expense);
    return FinanceTrends(
      currency: currency,
      months: months,
      netWorth: netWorthOverTime(ledger, currency: currency, months: months),
      cashFlow: flow,
      categories: [
        for (final t in top)
          CategoryTrend(
            categoryId: t.categoryId,
            perMonth: series[t.categoryId]!,
            total: t.total,
            shareBasisPoints: t.shareBasisPoints,
          ),
      ],
      hasRecords: first != null,
      savingsRateBasisPoints: savingsRateBasisPoints(income, expense),
      monthlySavingsRate: [
        for (final f in flow) savingsRateBasisPoints(f.income, f.expense),
      ],
      projection: MonthEndProjection(
        month: current,
        spentSoFar: soFar,
        daysElapsed: today.day,
        daysInMonth: current.daysInMonth,
        projected: soFar.isPositive ? projected : null,
        estimate: soFar.isPositive && projected != null
            ? roundEstimate(projected)
            : null,
      ),
      topPayees: topDescriptions(
        entries,
        currency: currency,
        from: months.first.start,
        to: months.last.end,
      ),
      weekdays: dailyPattern(
        entries,
        currency: currency,
        from: months.first.start,
        to: windowEnd,
      ),
      patternDays: months.first.start.daysUntil(windowEnd) + 1,
    );
  }

  /// [amount] rounded half away from zero to two significant digits of the
  /// major unit, and never finer than one major unit: 12,345.67 becomes
  /// 12,000, 873.21 becomes 870, 45.10 becomes 45, 0.40 becomes 0. For an
  /// estimate, so it does not claim a precision it does not have.
  static Money roundEstimate(Money amount) {
    final perMajor = amount.currency.minorPerMajor;
    final major = amount.minorUnits.abs() ~/ perMajor;
    var step = perMajor;
    var digits = major.toString().length;
    while (digits > 2) {
      step *= 10;
      digits--;
    }
    final minor = amount.minorUnits;
    final rounded = (minor.abs() + step ~/ 2) ~/ step * step;
    return Money(minor.isNegative ? -rounded : rounded, amount.currency);
  }

  static const int minEntriesToSummarise = 3;
  static const int minDaysToSummarise = 2;
  static const int minDaysElapsedToProject = 2;

  /// Income, expense and net for each of [months], in the order given.
  static List<MonthFlow> incomeVsExpense(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required Iterable<LocalMonth> months,
  }) {
    final list = _scoped(entries, currency).toList();
    return [
      for (final month in months)
        () {
          var income = Money.zero(currency);
          var expense = Money.zero(currency);
          for (final e in list) {
            if (!month.contains(e.date)) continue;
            income += CategoryFlow.income(e);
            expense += CategoryFlow.spending(e);
          }
          return MonthFlow(month: month, income: income, expense: expense);
        }(),
    ];
  }

  /// Spending per category for each of [months]: a map from category id (empty
  /// string for uncategorised) to a list aligned with [months]. Categories
  /// with no activity in any of the months are absent.
  static Map<String, List<Money>> spendByCategoryOverTime(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required List<LocalMonth> months,
  }) {
    final out = <String, List<Money>>{};
    final index = {for (var i = 0; i < months.length; i++) months[i]: i};
    for (final e in _scoped(entries, currency)) {
      final i = index[LocalMonth.of(e.date)];
      if (i == null) continue;
      final spend = CategoryFlow.spending(e);
      if (spend.isZero) continue;
      final list = out.putIfAbsent(
        e.categoryId ?? '',
        () => List.filled(months.length, Money.zero(currency)),
      );
      list[i] += spend;
    }
    return {
      for (final key in out.keys.toList()..sort())
        key: List.unmodifiable(out[key]!),
    };
  }

  /// The [limit] categories with the most spending in [from]..[to], largest
  /// first. Categories whose net spending is not positive are left out.
  static List<CategoryTotal> topCategories(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalDate from,
    required LocalDate to,
    int limit = 5,
  }) {
    final totals = <String, Money>{};
    for (final e in _scoped(entries, currency)) {
      if (e.date < from || e.date > to) continue;
      final spend = CategoryFlow.spending(e);
      if (spend.isZero) continue;
      final key = e.categoryId ?? '';
      totals[key] = (totals[key] ?? Money.zero(currency)) + spend;
    }
    final positive = totals.entries.where((t) => t.value.isPositive).toList()
      ..sort((a, b) {
        final byAmount = b.value.compareTo(a.value);
        return byAmount != 0 ? byAmount : a.key.compareTo(b.key);
      });
    var all = Money.zero(currency);
    for (final t in positive) {
      all += t.value;
    }
    return [
      for (final t in positive.take(limit))
        CategoryTotal(
          categoryId: t.key,
          total: t.value,
          shareBasisPoints: t.value
              .multiplyRatio(10000, all.minorUnits,
                  mode: RoundingMode.towardZero)
              .minorUnits,
        ),
    ];
  }

  /// The [limit] descriptions with the most spending in [from]..[to].
  ///
  /// Descriptions are grouped as [PayeeName] reads them (case, whitespace,
  /// invisible marks, edge punctuation, Arabic and Urdu letter variants and
  /// numerals, Latin vowel accents); the spelling shown is the alphabetically
  /// first tidied one seen. Entries with no description, and refunds, are
  /// left out.
  static List<DescriptionTotal> topDescriptions(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalDate from,
    required LocalDate to,
    int limit = 5,
  }) {
    final totals = <String, Money>{};
    final counts = <String, int>{};
    final display = <String, String>{};
    for (final e in _scoped(entries, currency)) {
      if (e.date < from || e.date > to) continue;
      final spend = CategoryFlow.spending(e);
      if (!spend.isPositive) continue;
      final text = PayeeName.tidy(e.description);
      if (text.isEmpty) continue;
      final key = PayeeName.key(text);
      totals[key] = (totals[key] ?? Money.zero(currency)) + spend;
      counts[key] = (counts[key] ?? 0) + 1;
      final shown = display[key];
      if (shown == null || text.compareTo(shown) < 0) display[key] = text;
    }
    final keys = totals.keys.toList()
      ..sort((a, b) {
        final byAmount = totals[b]!.compareTo(totals[a]!);
        if (byAmount != 0) return byAmount;
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : a.compareTo(b);
      });
    return [
      for (final k in keys.take(limit))
        DescriptionTotal(
            description: display[k]!, total: totals[k]!, count: counts[k]!),
    ];
  }

  /// Spending by weekday over [from]..[to]: seven entries, Monday first.
  static List<WeekdaySpend> dailyPattern(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalDate from,
    required LocalDate to,
  }) {
    final totals = List.filled(8, Money.zero(currency));
    for (final e in _scoped(entries, currency)) {
      if (e.date < from || e.date > to) continue;
      totals[e.date.weekday] += CategoryFlow.spending(e);
    }
    final days = List.filled(8, 0);
    for (var d = from; d <= to; d = d.addDays(1)) {
      days[d.weekday]++;
    }
    return [
      for (var w = 1; w <= 7; w++)
        WeekdaySpend(
          weekday: w,
          total: totals[w],
          days: days[w],
          average: days[w] == 0
              ? Money.zero(currency)
              : totals[w].multiplyRatio(1, days[w]),
        ),
    ];
  }

  /// Compares spending in [before] and [after].
  static MonthComparison compareMonths(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalMonth before,
    required LocalMonth after,
  }) {
    final a = _spendByCategory(entries, currency, before);
    final b = _spendByCategory(entries, currency, after);
    final ids = {...a.keys, ...b.keys}.toList();
    final changes = [
      for (final id in ids)
        CategoryChange(
          categoryId: id,
          before: a[id] ?? Money.zero(currency),
          after: b[id] ?? Money.zero(currency),
        ),
    ]..sort((x, y) {
        final byDelta = y.delta.abs.compareTo(x.delta.abs);
        return byDelta != 0 ? byDelta : x.categoryId.compareTo(y.categoryId);
      });
    return MonthComparison(
      before: before,
      after: after,
      spendBefore: a.values.sum(currency),
      spendAfter: b.values.sum(currency),
      categories: List.unmodifiable(changes),
    );
  }

  /// `(income - expense) / income` in basis points, rounded toward zero, or
  /// null when [income] is not positive (a rate against no income is
  /// meaningless, not zero). Negative when spending exceeds income.
  static int? savingsRateBasisPoints(Money income, Money expense) {
    if (!income.isPositive) return null;
    return (income - expense)
        .multiplyRatio(10000, income.minorUnits, mode: RoundingMode.towardZero)
        .minorUnits;
  }

  /// A linear projection of [month]'s total spending from [spentSoFar].
  ///
  /// - The current month: `spentSoFar * daysInMonth / dayOfMonth(today)`,
  ///   rounded half away from zero, counting today as a full day (so early in
  ///   the day it reads slightly low). Null before
  ///   [minDaysElapsedToProject] days have passed, since one day says
  ///   nothing, and null when spending is negative.
  /// - A past month: the spending itself, the month being complete.
  /// - A future month: null.
  static Money? projectedMonthEndSpend({
    required Money spentSoFar,
    required LocalMonth month,
    required LocalDate today,
    int minDaysElapsed = minDaysElapsedToProject,
  }) {
    final current = LocalMonth.of(today);
    if (month < current) return spentSoFar;
    if (month > current) return null;
    if (spentSoFar.isNegative) return null;
    final elapsed = today.day;
    if (elapsed < minDaysElapsed) return null;
    return spentSoFar.multiplyRatio(month.daysInMonth, elapsed);
  }

  /// Whether there is enough history for each kind of chart.
  static AnalyticsReadiness readiness(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalDate today,
  }) {
    final live = _scoped(entries, currency).toList();
    final days = {for (final e in live) e.date};
    final months = {for (final e in live) LocalMonth.of(e.date)};
    var spentThisMonth = Money.zero(currency);
    final current = LocalMonth.of(today);
    for (final e in live) {
      if (current.contains(e.date)) spentThisMonth += CategoryFlow.spending(e);
    }
    return AnalyticsReadiness(
      entryCount: live.length,
      distinctDays: days.length,
      distinctMonths: months.length,
      canSummarise: live.length >= minEntriesToSummarise &&
          days.length >= minDaysToSummarise,
      canShowTrend: months.length >= 2,
      canProject:
          spentThisMonth.isPositive && today.day >= minDaysElapsedToProject,
    );
  }

  static Iterable<LedgerEntry> _scoped(
    Iterable<LedgerEntry> entries,
    Currency currency,
  ) =>
      entries
          .where((e) => e.countsTowardBalance && e.amount.currency == currency);

  static Map<String, Money> _spendByCategory(
    Iterable<LedgerEntry> entries,
    Currency currency,
    LocalMonth month,
  ) {
    final out = <String, Money>{};
    for (final e in _scoped(entries, currency)) {
      if (!month.contains(e.date)) continue;
      final spend = CategoryFlow.spending(e);
      if (spend.isZero) continue;
      final key = e.categoryId ?? '';
      out[key] = (out[key] ?? Money.zero(currency)) + spend;
    }
    return out;
  }
}
