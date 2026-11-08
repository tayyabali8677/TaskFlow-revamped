/// Budget status: spent against a limit, in one place for every screen.
///
/// `spent` is **derived** (class 3) from the live expense entries of the
/// category in the month, with refunds netting (see [CategoryFlow]). It is
/// never stored. Voided and superseded entries count as nothing, so the figure
/// on the budgets screen, the dashboard and the statement cannot disagree.
library;

import '../value_objects/local_month.dart';
import '../value_objects/money.dart';
import 'budget_resolver.dart';
import 'category_flow.dart';
import 'ledger_record.dart';

/// The states a budget bar can be in. They match the Budget bar component's
/// states (C-60).
enum BudgetState {
  /// No budget exists for this category and month.
  noLimitSet,

  /// A budget exists and nothing (or less than nothing, after refunds) has
  /// been spent.
  noSpendYet,

  /// Spending is below the alert threshold.
  under,

  /// At or past the alert threshold, still below the limit.
  nearLimit,

  /// Spent exactly the limit.
  atLimit,

  /// Spent more than the limit.
  over,
}

final class BudgetStatus {
  const BudgetStatus._({
    required this.state,
    required this.spent,
    required this.limit,
    required this.remaining,
    required this.overage,
    required this.percentUsed,
    required this.thresholdPercent,
    this.categoryId,
    this.inheritedFrom,
  });

  /// Works out the state of [spent] against [limit].
  ///
  /// - `limit` null, zero or negative: [BudgetState.noLimitSet].
  /// - `spent` zero or negative: [BudgetState.noSpendYet].
  /// - `spent > limit`: [BudgetState.over], with the excess in [overage].
  /// - `spent == limit`: [BudgetState.atLimit].
  /// - `spent * 100 >= limit * thresholdPercent`: [BudgetState.nearLimit].
  ///   Compared in exact integers, so 80.00 percent exactly is near limit.
  /// - otherwise [BudgetState.under].
  ///
  /// [percentUsed] rounds down and is at least 0, not capped at 100 (120
  /// means 20 percent over); [barPercent] is the capped form for a bar.
  factory BudgetStatus.compute({
    required Money spent,
    Money? limit,
    int thresholdPercent = defaultBudgetThresholdPercent,
    String? categoryId,
    LocalMonth? inheritedFrom,
  }) {
    if (thresholdPercent < 1 || thresholdPercent > 100) {
      throw ArgumentError.value(
        thresholdPercent,
        'thresholdPercent',
        'must be 1..100',
      );
    }
    final currency = spent.currency;
    final zero = Money.zero(currency);

    if (limit == null || !limit.isPositive) {
      return BudgetStatus._(
        state: BudgetState.noLimitSet,
        spent: spent,
        limit: null,
        remaining: null,
        overage: zero,
        percentUsed: 0,
        thresholdPercent: thresholdPercent,
        categoryId: categoryId,
        inheritedFrom: inheritedFrom,
      );
    }

    final BudgetState state;
    if (!spent.isPositive) {
      state = BudgetState.noSpendYet;
    } else if (spent > limit) {
      state = BudgetState.over;
    } else if (spent == limit) {
      state = BudgetState.atLimit;
    } else if (BigInt.from(spent.minorUnits) * BigInt.from(100) >=
        BigInt.from(limit.minorUnits) * BigInt.from(thresholdPercent)) {
      state = BudgetState.nearLimit;
    } else {
      state = BudgetState.under;
    }

    return BudgetStatus._(
      state: state,
      spent: spent,
      limit: limit,
      remaining: spent >= limit ? zero : limit - spent,
      overage: spent > limit ? spent - limit : zero,
      percentUsed: spent.isPositive
          ? spent.percentOf(limit, mode: RoundingMode.towardZero)
          : 0,
      thresholdPercent: thresholdPercent,
      categoryId: categoryId,
      inheritedFrom: inheritedFrom,
    );
  }

  final BudgetState state;
  final String? categoryId;

  /// Net spending in the month; negative when refunds exceed spending.
  final Money spent;

  /// Null when no limit is set.
  final Money? limit;

  /// What is left, never below zero; null when no limit is set.
  final Money? remaining;

  /// How far past the limit, zero when not over.
  final Money overage;

  /// Whole percent of the limit used, rounded down, at least 0.
  final int percentUsed;
  final int thresholdPercent;

  /// Set when the limit comes from an earlier month's row.
  final LocalMonth? inheritedFrom;

  int get barPercent => percentUsed > 100 ? 100 : percentUsed;

  bool get isOver => state == BudgetState.over;

  bool get needsAttention =>
      state == BudgetState.nearLimit ||
      state == BudgetState.atLimit ||
      state == BudgetState.over;
}

/// Net spending per category.
abstract final class SpendCalculator {
  /// The key used for entries with no category.
  static const String uncategorised = '';

  /// Net spending per category in [month], in [currency].
  /// Entries with no category are keyed [uncategorised]. Categories with no
  /// activity are absent.
  static Map<String, Money> byCategory(
    Iterable<LedgerEntry> entries, {
    required Currency currency,
    required LocalMonth month,
  }) {
    final totals = <String, Money>{};
    for (final entry in entries) {
      if (entry.amount.currency != currency || !month.contains(entry.date)) {
        continue;
      }
      final spend = CategoryFlow.spending(entry);
      if (spend.isZero) continue;
      final key = entry.categoryId ?? uncategorised;
      totals[key] = (totals[key] ?? Money.zero(currency)) + spend;
    }
    return Map.unmodifiable(totals);
  }

  /// Net spending in one category and month.
  static Money forCategory(
    Iterable<LedgerEntry> entries, {
    required String categoryId,
    required Currency currency,
    required LocalMonth month,
  }) =>
      byCategory(entries, currency: currency, month: month)[categoryId] ??
      Money.zero(currency);
}

/// All budgets for one month, with the overall picture.
final class BudgetSummary {
  const BudgetSummary._({
    required this.month,
    required this.statuses,
    required this.totalBudgeted,
    required this.totalSpent,
    required this.overall,
    required this.unbudgetedSpend,
  });

  /// Resolves the budgets in effect for [month] (inheriting earlier rows) and
  /// measures each against the month's spending.
  factory BudgetSummary.of({
    required LocalMonth month,
    required Iterable<BudgetRow> rows,
    required Iterable<LedgerEntry> entries,
    required Currency currency,
  }) {
    final spend = SpendCalculator.byCategory(
      entries,
      currency: currency,
      month: month,
    );
    final budgets = BudgetResolver.allFor(month, rows, currency: currency);

    var budgeted = Money.zero(currency);
    var spentInBudgeted = Money.zero(currency);
    final statuses = <BudgetStatus>[];
    final budgetedIds = <String>{};
    for (final b in budgets) {
      final spent = spend[b.row.categoryId] ?? Money.zero(currency);
      statuses.add(
        BudgetStatus.compute(
          spent: spent,
          limit: b.limit,
          thresholdPercent: b.thresholdPercent,
          categoryId: b.row.categoryId,
          inheritedFrom: b.inheritedFrom,
        ),
      );
      budgeted += b.limit;
      spentInBudgeted += spent;
      budgetedIds.add(b.row.categoryId);
    }

    var unbudgeted = Money.zero(currency);
    for (final e in spend.entries) {
      if (!budgetedIds.contains(e.key)) unbudgeted += e.value;
    }

    return BudgetSummary._(
      month: month,
      statuses: List.unmodifiable(statuses),
      totalBudgeted: budgeted,
      totalSpent: spentInBudgeted,
      overall: BudgetStatus.compute(spent: spentInBudgeted, limit: budgeted),
      unbudgetedSpend: unbudgeted,
    );
  }

  final LocalMonth month;
  final List<BudgetStatus> statuses;
  final Money totalBudgeted;

  /// Net spending in the budgeted categories only.
  final Money totalSpent;
  final BudgetStatus overall;

  /// Net spending in categories with no budget, uncategorised included.
  final Money unbudgetedSpend;

  /// Categories at the threshold or beyond, for the over-limit alerts.
  List<BudgetStatus> get alerts =>
      statuses.where((s) => s.needsAttention).toList(growable: false);
}
