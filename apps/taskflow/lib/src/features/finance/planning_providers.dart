/// Live data of the planning side of finance: budgets, savings goals and
/// debts, and the month figures of the dashboard.
///
/// Stored rows (a limit, a goal, a debt) are read from their repositories;
/// every figure that depends on records (spent, saved, remaining, progress,
/// totals) is derived from the one ledger snapshot with the tf_domain
/// calculators, so all screens agree and none stores a derived value. A
/// ledger that failed is an `AsyncError` that flows through to the widget,
/// which says "unavailable" and never draws a zero.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/finance_providers.dart';
import '../../di/providers.dart' show syncContextProvider, todayProvider;
import 'currency_context.dart';
import 'dashboard/dashboard_model.dart';
import 'debts/debts_model.dart';
import 'finance_providers.dart';
import 'savings/savings_model.dart';

/// One currency and one month: the key of the month figures.
typedef MonthKey = ({Currency currency, LocalMonth month});

/// Joins two async values: an error in either is the error, loading in either
/// is loading, and only two values make a value.
AsyncValue<R> combineAsync<A, B, R>(
  AsyncValue<A> a,
  AsyncValue<B> b,
  R Function(A a, B b) join,
) {
  if (a.hasError) {
    return AsyncError<R>(a.error!, a.stackTrace ?? StackTrace.empty);
  }
  if (b.hasError) {
    return AsyncError<R>(b.error!, b.stackTrace ?? StackTrace.empty);
  }
  final x = a.value;
  final y = b.value;
  if (x == null || y == null) return AsyncLoading<R>();
  try {
    return AsyncData(join(x, y));
  } catch (error, stack) {
    return AsyncError<R>(error, stack);
  }
}

/// The currency a finance screen should show: the selected one when the person
/// has an account in it, else the first currency they have accounts in, else
/// the selected one (nothing to show yet).
Currency effectiveCurrency(Currency selected, Iterable<AccountRow> accounts) {
  final held = currenciesOf(accounts);
  if (held.isEmpty || held.contains(selected)) return selected;
  return held.first;
}

/// The currency the finance planning screens show right now: the selected one
/// when the person has an account in it, else the first they have.
final financeCurrencyProvider = Provider.autoDispose<Currency>((ref) {
  final accounts = ref.watch(financeAccountsProvider).value ?? const [];
  return effectiveCurrency(ref.watch(selectedCurrencyProvider), accounts);
});

/// The month the finance screens look at.
final financeMonthProvider = Provider.autoDispose<LocalMonth>(
  (ref) => LocalMonth.of(ref.watch(selectedMonthProvider)),
);

/// Every live budget row (all months), as the domain resolver reads them.
final budgetRowsProvider =
    FutureProvider.autoDispose<List<BudgetRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(budgetRepositoryProvider).all();
});

/// Every live savings goal, archived ones included, by position.
final savingsGoalRowsProvider =
    FutureProvider.autoDispose<List<SavingsGoalRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(savingsRepositoryProvider).goals();
});

/// Every live debt, newest first.
final debtRowsProvider = FutureProvider.autoDispose<List<DebtRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(debtRepositoryProvider).list();
});

/// Goals with their derived progress.
final goalItemsProvider = Provider.autoDispose<AsyncValue<List<GoalItem>>>(
  (ref) => combineAsync(
    ref.watch(savingsGoalRowsProvider),
    ref.watch(ledgerSnapshotProvider),
    (goals, snapshot) => buildGoalItems(
      goals: goals,
      ledger: snapshot.ledger,
      today: ref.watch(todayProvider),
    ),
  ),
);

/// Debts with their derived position.
final debtItemsProvider = Provider.autoDispose<AsyncValue<List<DebtItem>>>(
  (ref) => combineAsync(
    ref.watch(debtRowsProvider),
    ref.watch(ledgerSnapshotProvider),
    (debts, snapshot) => buildDebtItems(debts: debts, ledger: snapshot.ledger),
  ),
);

/// The month's income, spending and breakdown in one currency.
final monthStatsProvider =
    Provider.autoDispose.family<AsyncValue<MonthStats>, MonthKey>(
  (ref, key) => fromLedgerSnapshot(
    ref.watch(ledgerSnapshotProvider),
    (s) => buildMonthStats(s.ledger, key.currency, key.month),
  ),
);

/// Budget status of every category with a limit in the month, plus totals.
final budgetSummaryProvider =
    Provider.autoDispose.family<AsyncValue<BudgetSummary>, MonthKey>(
  (ref, key) => combineAsync(
    ref.watch(budgetRowsProvider),
    ref.watch(ledgerSnapshotProvider),
    (rows, snapshot) => BudgetSummary.of(
      month: key.month,
      rows: rows,
      entries: snapshot.ledger.allEntries,
      currency: key.currency,
    ),
  ),
);
