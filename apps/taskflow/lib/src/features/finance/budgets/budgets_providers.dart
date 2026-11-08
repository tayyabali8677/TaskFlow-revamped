/// Live data of the budgets screen.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../finance_providers.dart';
import '../planning_providers.dart';
import 'budgets_model.dart';

/// The month's budgets for the currency on screen. An error in the ledger, the
/// limits or the categories is the error: the screen says so and shows no
/// figure.
final budgetsViewProvider = Provider.autoDispose<AsyncValue<BudgetsView>>((
  ref,
) {
  final month = ref.watch(financeMonthProvider);
  final currency = ref.watch(financeCurrencyProvider);
  final rowsAndLedger = combineAsync(
    ref.watch(budgetRowsProvider),
    ref.watch(ledgerSnapshotProvider),
    (rows, snapshot) => (rows: rows, ledger: snapshot.ledger),
  );
  return combineAsync(
    rowsAndLedger,
    ref.watch(financeCategoriesProvider),
    (data, categories) => buildBudgetsView(
      month: month,
      currency: currency,
      rows: data.rows,
      ledger: data.ledger,
      expenseCategoryIds: {
        for (final c in categories)
          if (c.kind == EntryType.expense.dbValue) c.id,
      },
    ),
  );
});

/// The history of one category for the month on screen.
final categoryHistoryProvider = Provider.autoDispose
    .family<AsyncValue<List<BudgetHistoryMonth>>, String>((ref, categoryId) {
  final month = ref.watch(financeMonthProvider);
  final currency = ref.watch(financeCurrencyProvider);
  return combineAsync(
    ref.watch(budgetRowsProvider),
    ref.watch(ledgerSnapshotProvider),
    (rows, snapshot) => categoryHistory(
      categoryId: categoryId,
      month: month,
      currency: currency,
      rows: rows,
      ledger: snapshot.ledger,
    ),
  );
});
