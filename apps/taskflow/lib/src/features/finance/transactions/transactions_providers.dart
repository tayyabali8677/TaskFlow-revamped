/// Live data of the transactions screen and its history views.
///
/// Every read here is derived from the stored facts and re-reads when any of
/// them changes. The list is built from the repository's *live* read (voided,
/// corrected and fork-losing rows are left out); the audit view reads the
/// opposite set, so between them nothing is hidden and nothing is counted
/// twice.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart';
import '../currency_context.dart';
import '../finance_providers.dart';
import 'transactions_model.dart';

/// Every live transaction, newest date first.
final liveTransactionsProvider =
    FutureProvider.autoDispose<List<TransactionRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transactionRepositoryProvider).listLive();
});

/// The ids of the transactions that have a receipt. A failure here only hides
/// the receipt indicator: the list is still right, so it is not an error.
final receiptTransactionIdsProvider =
    FutureProvider.autoDispose<Set<String>>((ref) async {
  try {
    final receipts = await ref.watch(receiptRepositoryProvider.future);
    ref.watch(financeChangesProvider);
    return {for (final e in await receipts.list()) e.transaction.id};
  } on Object {
    return const <String>{};
  }
});

/// What is narrowing the list. In memory: a visit starts unfiltered (or on the
/// account the link named).
class TxFilterNotifier extends Notifier<TxFilter> {
  @override
  TxFilter build() => const TxFilter();

  void set(TxFilter filter) => state = filter;

  /// Limits the list to one account (null shows every account).
  void setAccount(String? accountId) => state = state.withAccount(accountId);
}

final txFilterProvider =
    NotifierProvider.autoDispose<TxFilterNotifier, TxFilter>(
  TxFilterNotifier.new,
);

/// How the list is grouped (the grouped list; the table is flat).
class TxGroupNotifier extends Notifier<TxGroup> {
  @override
  TxGroup build() => TxGroup.day;

  void set(TxGroup group) => state = group;
}

final txGroupProvider =
    NotifierProvider.autoDispose<TxGroupNotifier, TxGroup>(TxGroupNotifier.new);

/// The table's order.
final class TxSort {
  const TxSort(this.column, {required this.ascending});
  final TxSortColumn column;
  final bool ascending;
}

class TxSortNotifier extends Notifier<TxSort> {
  @override
  TxSort build() => const TxSort(TxSortColumn.date, ascending: false);

  /// A click on a header: a new column starts descending for the date and the
  /// amount, ascending for text; the same column flips.
  void click(TxSortColumn column) {
    if (state.column == column) {
      state = TxSort(column, ascending: !state.ascending);
    } else {
      final newestFirst =
          column == TxSortColumn.date || column == TxSortColumn.amount;
      state = TxSort(column, ascending: !newestFirst);
    }
  }
}

final txSortProvider =
    NotifierProvider.autoDispose<TxSortNotifier, TxSort>(TxSortNotifier.new);

/// The currency the list shows: the filter's, else the selected one, else (when
/// no account is in the selected one) the currency of the first account, so a
/// person who only has dollars is not shown an empty rupee list.
final txCurrencyProvider = Provider.autoDispose<Currency>((ref) {
  final chosen = ref.watch(txFilterProvider).currency;
  if (chosen != null) return chosen;
  final selected = ref.watch(selectedCurrencyProvider);
  final accounts = ref.watch(financeAccountsProvider).value;
  if (accounts == null ||
      accounts.isEmpty ||
      accounts.any((a) => a.currency == selected)) {
    return selected;
  }
  return accounts.first.currency;
});

/// The list the screen draws. Loading and error come from the rows; the names
/// and receipts only decorate them.
final txViewProvider = Provider.autoDispose<AsyncValue<TxView>>((ref) {
  final rows = ref.watch(liveTransactionsProvider);
  if (rows.hasError) {
    return AsyncError<TxView>(rows.error!, rows.stackTrace ?? StackTrace.empty);
  }
  final data = rows.value;
  if (data == null) return const AsyncLoading<TxView>();
  final accounts = ref.watch(financeAccountsProvider).value ?? const [];
  final categories = ref.watch(financeCategoriesProvider).value ?? const [];
  final sort = ref.watch(txSortProvider);
  return AsyncData(
    buildTxView(
      rows: data,
      filter: ref.watch(txFilterProvider),
      currency: ref.watch(txCurrencyProvider),
      accountNames: {for (final a in accounts) a.id: a.name},
      categoryNames: {for (final c in categories) c.id: c.name},
      categoryIcons: {
        for (final c in categories)
          if (c.icon != null) c.id: c.icon!,
      },
      withReceipts: ref.watch(receiptTransactionIdsProvider).value ?? const {},
      reversedIds: reversalIndex(data),
      sort: sort.column,
      ascending: sort.ascending,
    ),
  );
});

/// Every version of the record [id] belongs to, original first.
final transactionHistoryProvider = FutureProvider.autoDispose
    .family<List<TransactionRow>, String>((ref, id) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transactionRepositoryProvider).history(id);
});

/// Rows that do not count: corrected, voided, fork losers (the audit trail).
final auditTransactionsProvider =
    FutureProvider.autoDispose<List<TransactionRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transactionRepositoryProvider).audit();
});

/// One row by id, whatever its state.
final transactionByIdProvider =
    FutureProvider.autoDispose.family<TransactionRow?, String>((ref, id) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transactionRepositoryProvider).find(id);
});
