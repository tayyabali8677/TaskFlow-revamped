/// What the budgets screen shows for one currency and one month, derived with
/// the tf_domain budget calculators. A limit is a stored row (a person's
/// decision); what was spent, what remains, the percentage and the state are
/// derived from the live records and never stored. A month with no row of its
/// own inherits the most recent earlier one, and says so.
library;

import 'package:tf_domain/tf_domain.dart';

/// How many past months the suggestion and the history look at.
const int budgetLookbackMonths = 3;
const int budgetHistoryMonths = 6;

/// The most suggestions the empty state offers.
const int budgetSuggestionLimit = 8;

/// A category with spending in the month and no limit.
final class UnbudgetedSpend {
  const UnbudgetedSpend({required this.categoryId, required this.spent});

  /// Empty for spending without a category.
  final String categoryId;
  final Money spent;
}

/// A limit worth offering, from what was spent before.
final class BudgetSuggestion {
  const BudgetSuggestion({
    required this.categoryId,
    required this.limit,
    required this.basedOnMonths,
  });

  final String categoryId;
  final Money limit;

  /// How many of the last months had spending the average is made of.
  final int basedOnMonths;
}

/// Everything the screen needs for one month.
final class BudgetsView {
  const BudgetsView({
    required this.month,
    required this.currency,
    required this.summary,
    required this.lines,
    required this.unbudgeted,
    required this.suggestions,
    required this.hasAnyLimit,
  });

  final LocalMonth month;
  final Currency currency;
  final BudgetSummary summary;

  /// One per category with a limit that applies, the ones needing attention
  /// first.
  final List<BudgetStatus> lines;
  final List<UnbudgetedSpend> unbudgeted;
  final List<BudgetSuggestion> suggestions;

  /// Whether any limit exists in this currency in any month.
  final bool hasAnyLimit;

  bool get hasLines => lines.isNotEmpty;
}

int _rank(BudgetState s) => switch (s) {
      BudgetState.over => 0,
      BudgetState.atLimit => 1,
      BudgetState.nearLimit => 2,
      BudgetState.under => 3,
      BudgetState.noSpendYet => 4,
      BudgetState.noLimitSet => 5,
    };

/// Builds the month's view. [expenseCategoryIds] limits suggestions to the
/// categories that still exist as expense categories.
BudgetsView buildBudgetsView({
  required LocalMonth month,
  required Currency currency,
  required List<BudgetRow> rows,
  required Ledger ledger,
  Set<String>? expenseCategoryIds,
}) {
  final entries = ledger.allEntries;
  final summary = BudgetSummary.of(
    month: month,
    rows: rows,
    entries: entries,
    currency: currency,
  );
  final lines = [...summary.statuses]..sort((a, b) {
      final r = _rank(a.state).compareTo(_rank(b.state));
      if (r != 0) return r;
      final s = b.spent.compareTo(a.spent);
      return s != 0 ? s : (a.categoryId ?? '').compareTo(b.categoryId ?? '');
    });
  final budgeted = {for (final s in lines) s.categoryId};
  final spend = SpendCalculator.byCategory(
    entries,
    currency: currency,
    month: month,
  );
  final unbudgeted = [
    for (final e in spend.entries)
      if (!budgeted.contains(e.key) && e.value.isPositive)
        UnbudgetedSpend(categoryId: e.key, spent: e.value),
  ]..sort((a, b) {
      final c = b.spent.compareTo(a.spent);
      return c != 0 ? c : a.categoryId.compareTo(b.categoryId);
    });
  return BudgetsView(
    month: month,
    currency: currency,
    summary: summary,
    lines: List.unmodifiable(lines),
    unbudgeted: List.unmodifiable(unbudgeted),
    suggestions: suggestLimits(
      ledger: ledger,
      currency: currency,
      month: month,
      skip: budgeted.whereType<String>().toSet(),
      onlyCategories: expenseCategoryIds,
    ),
    hasAnyLimit: rows.any((r) => r.limit.currency == currency),
  );
}

/// The average monthly spending per category over the last
/// [budgetLookbackMonths] months before [month], counting only months that
/// had any spending in [currency] (a new user with one month of history is
/// not averaged against two empty ones). Rounded half away from zero.
List<BudgetSuggestion> suggestLimits({
  required Ledger ledger,
  required Currency currency,
  required LocalMonth month,
  Set<String> skip = const {},
  Set<String>? onlyCategories,
}) {
  final entries = ledger.allEntries;
  final totals = <String, Money>{};
  var months = 0;
  for (var back = 1; back <= budgetLookbackMonths; back++) {
    final m = month.plusMonths(-back);
    final spend = SpendCalculator.byCategory(
      entries,
      currency: currency,
      month: m,
    );
    if (!spend.values.any((v) => v.isPositive)) continue;
    months++;
    for (final e in spend.entries) {
      totals[e.key] = (totals[e.key] ?? Money.zero(currency)) + e.value;
    }
  }
  if (months == 0) return const [];
  final out = <BudgetSuggestion>[];
  for (final e in totals.entries) {
    if (e.key.isEmpty || skip.contains(e.key)) continue;
    if (onlyCategories != null && !onlyCategories.contains(e.key)) continue;
    final average =
        e.value.multiplyRatio(1, months, mode: RoundingMode.halfAwayFromZero);
    if (!average.isPositive) continue;
    out.add(BudgetSuggestion(
      categoryId: e.key,
      limit: average,
      basedOnMonths: months,
    ));
  }
  out.sort((a, b) {
    final c = b.limit.compareTo(a.limit);
    return c != 0 ? c : a.categoryId.compareTo(b.categoryId);
  });
  return List.unmodifiable(out.take(budgetSuggestionLimit));
}

/// One month of a category's history.
final class BudgetHistoryMonth {
  const BudgetHistoryMonth({required this.month, required this.status});

  final LocalMonth month;
  final BudgetStatus status;
}

/// The last [budgetHistoryMonths] months ending at [month], newest first: the
/// limit that applied (own or inherited) and what was spent against it.
List<BudgetHistoryMonth> categoryHistory({
  required String categoryId,
  required LocalMonth month,
  required Currency currency,
  required List<BudgetRow> rows,
  required Ledger ledger,
}) {
  final entries = ledger.allEntries;
  return [
    for (var back = 0; back < budgetHistoryMonths; back++)
      () {
        final m = month.plusMonths(-back);
        final effective = BudgetResolver.effective(
          categoryId,
          m,
          rows,
          currency: currency,
        );
        return BudgetHistoryMonth(
          month: m,
          status: BudgetStatus.compute(
            spent: SpendCalculator.forCategory(
              entries,
              categoryId: categoryId,
              currency: currency,
              month: m,
            ),
            limit: effective?.limit,
            thresholdPercent:
                effective?.thresholdPercent ?? defaultBudgetThresholdPercent,
            categoryId: categoryId,
            inheritedFrom: effective?.inheritedFrom,
          ),
        );
      }(),
  ];
}

/// What copying [from] into [to] would write: the limits [from] has of its own
/// for categories [to] has no limit of its own for. (An inherited limit is not
/// a row of [from]; copying never invents one.) The repository copies every
/// limit of the month whatever its currency, so the confirmation passes a null
/// [currency] and lists them all; a currency narrows the list.
List<BudgetRow> copyForwardPreview({
  required List<BudgetRow> rows,
  required LocalMonth from,
  required LocalMonth to,
  required Currency? currency,
}) {
  final taken = {
    for (final r in rows)
      if (r.month == to) r.categoryId,
  };
  return [
    for (final r in rows)
      if (r.month == from &&
          (currency == null || r.limit.currency == currency) &&
          !taken.contains(r.categoryId))
        r,
  ]..sort((a, b) => a.categoryId.compareTo(b.categoryId));
}

/// Parses a typed alert threshold: a whole percent from 1 to 100, Latin or
/// Arabic-Indic digits. Null when it is not one.
int? parseThresholdPercent(String text) {
  final t = text.trim();
  if (t.isEmpty) return null;
  var value = 0;
  for (final unit in t.runes) {
    final digit = switch (unit) {
      >= 0x30 && <= 0x39 => unit - 0x30,
      >= 0x660 && <= 0x669 => unit - 0x660,
      >= 0x6F0 && <= 0x6F9 => unit - 0x6F0,
      _ => -1,
    };
    if (digit < 0) return null;
    value = value * 10 + digit;
    if (value > 1000) return null;
  }
  return value >= 1 && value <= 100 ? value : null;
}
