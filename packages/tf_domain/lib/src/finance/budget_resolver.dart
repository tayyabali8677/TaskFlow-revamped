/// Month-aware budgets (S-63, decision D-13).
///
/// A budget row says "category X may spend L in month M". The old app had no
/// month at all. A month with no row for a category **inherits** the most
/// recent earlier row, so setting a limit once keeps it going until it is
/// changed, and the UI can say "inherited from 2026-01". Nothing is copied or
/// stored for the inheriting months: inheritance is resolved on read.
library;

import '../value_objects/local_month.dart';
import '../value_objects/money.dart';

/// Default alert threshold: warn at 80 percent of the limit.
const int defaultBudgetThresholdPercent = 80;

/// One stored budget: a limit for a category in a month.
final class BudgetRow {
  const BudgetRow({
    required this.id,
    required this.categoryId,
    required this.month,
    required this.limit,
    this.thresholdPercent = defaultBudgetThresholdPercent,
  });

  final String id;
  final String categoryId;
  final LocalMonth month;
  final Money limit;

  /// The percentage of the limit at which the budget turns "near limit".
  /// 1..100.
  final int thresholdPercent;
}

/// The budget that applies to a category in a month.
final class EffectiveBudget {
  const EffectiveBudget({required this.row, required this.forMonth});

  /// The stored row that supplies the limit.
  final BudgetRow row;

  /// The month asked about.
  final LocalMonth forMonth;

  Money get limit => row.limit;
  int get thresholdPercent => row.thresholdPercent;

  /// The month the row is from when it is not [forMonth], else null.
  LocalMonth? get inheritedFrom => row.month == forMonth ? null : row.month;

  bool get isInherited => inheritedFrom != null;
}

abstract final class BudgetResolver {
  /// The budget for [categoryId] in [month]: the row for exactly that month,
  /// else the row for the most recent earlier month, else null.
  ///
  /// Rows in a currency other than [currency] (when given) are ignored. Two
  /// rows for the same category and month (only possible through a sync
  /// accident, the natural key being unique) resolve to the one with the
  /// greater id, so every device picks the same one.
  static EffectiveBudget? effective(
    String categoryId,
    LocalMonth month,
    Iterable<BudgetRow> rows, {
    Currency? currency,
  }) {
    BudgetRow? best;
    for (final row in rows) {
      if (row.categoryId != categoryId) continue;
      if (row.month > month) continue;
      if (currency != null && row.limit.currency != currency) continue;
      if (best == null ||
          row.month > best.month ||
          (row.month == best.month && row.id.compareTo(best.id) > 0)) {
        best = row;
      }
    }
    return best == null ? null : EffectiveBudget(row: best, forMonth: month);
  }

  /// The effective budget of every category that has one in [month],
  /// ordered by category id.
  static List<EffectiveBudget> allFor(
    LocalMonth month,
    Iterable<BudgetRow> rows, {
    Currency? currency,
  }) {
    final categories = {for (final r in rows) r.categoryId}.toList()..sort();
    return [
      for (final id in categories)
        if (effective(id, month, rows, currency: currency) case final budget?)
          budget,
    ];
  }

  /// The rows to write to give [to] its own copy of the budgets in effect in
  /// [from], for categories that have no row of their own in [to] (S-63 "copy
  /// last month forward"). Existing rows in [to] are never overwritten.
  static List<({String categoryId, Money limit, int thresholdPercent})>
      copyForward(
    LocalMonth from,
    LocalMonth to,
    Iterable<BudgetRow> rows, {
    Currency? currency,
  }) {
    final own = {
      for (final r in rows)
        if (r.month == to) r.categoryId,
    };
    return [
      for (final b in allFor(from, rows, currency: currency))
        if (!own.contains(b.row.categoryId))
          (
            categoryId: b.row.categoryId,
            limit: b.limit,
            thresholdPercent: b.thresholdPercent,
          ),
    ];
  }
}
