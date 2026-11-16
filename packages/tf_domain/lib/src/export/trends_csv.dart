/// The finance trends (S-69) as CSV rows: every figure the trends screen
/// shows, from the same `FinanceTrends` object, so the file and the charts
/// cannot disagree.
///
/// One table with fixed English headers. `section` says what a row is,
/// `month` is `YYYY-MM` where the figure belongs to a month, `item` names a
/// category, payee or weekday, money is `amount_minor` (integer minor units)
/// with the ISO `currency`, so no spreadsheet has to parse a symbol and the
/// rows add up exactly. `count` is a number of entries or days, and
/// `basis_points` a share or rate in hundredths of a percent. The projection
/// is written exact (`projected`) next to its basis (`spent_so_far`, the days
/// gone and the days in the month); the rounded estimate the screen shows is
/// a display choice and is not written.
library;

import '../finance/finance_analytics.dart';

/// The CSV header of [buildTrendsCsvRows].
const List<String> trendsCsvHeader = [
  'section',
  'month',
  'item',
  'amount_minor',
  'currency',
  'count',
  'basis_points',
];

const List<String> _weekdayNames = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// The rows (header first) for [trends], with category ids written as their
/// names ([categoryNames]; an uncategorised row has no item). [comparison],
/// when given, adds the two months it compares.
List<List<Object?>> buildTrendsCsvRows({
  required FinanceTrends trends,
  required Map<String, String> categoryNames,
  MonthComparison? comparison,
}) {
  final code = trends.currency.code;
  String? category(String id) => id.isEmpty ? null : (categoryNames[id] ?? id);
  List<Object?> row(
    String section, {
    Object? month,
    String? item,
    int? amount,
    int? count,
    int? basisPoints,
  }) =>
      [
        section,
        month?.toString(),
        item,
        amount,
        amount == null ? null : code,
        count,
        basisPoints,
      ];

  final out = <List<Object?>>[trendsCsvHeader];
  for (final p in trends.netWorth) {
    out.add(row('net_worth', month: p.month, amount: p.netWorth.minorUnits));
  }
  for (var i = 0; i < trends.cashFlow.length; i++) {
    final f = trends.cashFlow[i];
    out
      ..add(row('income', month: f.month, amount: f.income.minorUnits))
      ..add(row('expense', month: f.month, amount: f.expense.minorUnits))
      ..add(row(
        'savings_rate',
        month: f.month,
        basisPoints: i < trends.monthlySavingsRate.length
            ? trends.monthlySavingsRate[i]
            : null,
      ));
  }
  out.add(row(
    'savings_rate',
    item: 'window',
    basisPoints: trends.savingsRateBasisPoints,
  ));
  for (final c in trends.categories) {
    for (var i = 0; i < trends.months.length; i++) {
      out.add(row(
        'category',
        month: trends.months[i],
        item: category(c.categoryId),
        amount: c.perMonth[i].minorUnits,
      ));
    }
    out.add(row(
      'category_total',
      item: category(c.categoryId),
      amount: c.total.minorUnits,
      basisPoints: c.shareBasisPoints,
    ));
  }
  for (final p in trends.topPayees) {
    out.add(row(
      'payee',
      item: p.description,
      amount: p.total.minorUnits,
      count: p.count,
    ));
  }
  for (final w in trends.weekdays) {
    out
      ..add(row(
        'weekday_total',
        item: _weekdayNames[w.weekday - 1],
        amount: w.total.minorUnits,
        count: w.days,
      ))
      ..add(row(
        'weekday_average',
        item: _weekdayNames[w.weekday - 1],
        amount: w.average.minorUnits,
        count: w.days,
      ));
  }
  final p = trends.projection;
  if (p != null) {
    out
      ..add(row(
        'projection',
        month: p.month,
        item: 'spent_so_far',
        amount: p.spentSoFar.minorUnits,
        count: p.daysElapsed,
      ))
      ..add(row(
        'projection',
        month: p.month,
        item: 'days_in_month',
        count: p.daysInMonth,
      ))
      ..add(row(
        'projection',
        month: p.month,
        item: 'projected',
        amount: p.projected?.minorUnits,
      ));
  }
  if (comparison != null) {
    for (final c in comparison.categories) {
      out
        ..add(row(
          'compare_before',
          month: comparison.before,
          item: category(c.categoryId),
          amount: c.before.minorUnits,
        ))
        ..add(row(
          'compare_after',
          month: comparison.after,
          item: category(c.categoryId),
          amount: c.after.minorUnits,
        ));
    }
  }
  return out;
}
