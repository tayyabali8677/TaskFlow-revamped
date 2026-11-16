/// Data the transaction form offers besides the pickers: the categories the
/// person uses most and the transactions they entered last.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart' show syncContextProvider;

/// The account and the category (one per kind) of the last transaction
/// entered with the form (P13-T01). In memory for the session. A new entry
/// starts from them unless it was opened for an account or as a copy, and a
/// remembered account or category that is gone is not used.
final class MoneyFormMemory {
  String? accountId;
  final Map<EntryType, String> categoryByType = {};
}

final moneyFormMemoryProvider = Provider<MoneyFormMemory>(
  (ref) => MoneyFormMemory(),
);

/// Most shortcuts the form shows.
const int frequentCategoryCount = 5;

/// How many of the latest transactions are counted for "frequent".
const int frequentLookback = 200;

/// The ids of the categories most used by transactions of [type], most used
/// first (ties: the one used last). Derived from the ledger on every change.
final frequentCategoryIdsProvider = FutureProvider.autoDispose
    .family<List<String>, EntryType>((ref, type) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  final rows = await ref
      .watch(transactionRepositoryProvider)
      .listLive(TransactionFilter(type: type, limit: frequentLookback));
  return mostUsedCategories(rows, frequentCategoryCount);
});

/// The ids of the [count] most used categories among [rows] (newest first).
List<String> mostUsedCategories(Iterable<TransactionRow> rows, int count) {
  final uses = <String, int>{};
  final order = <String>[];
  for (final r in rows) {
    final id = r.categoryId;
    if (id == null) continue;
    if (!uses.containsKey(id)) order.add(id);
    uses[id] = (uses[id] ?? 0) + 1;
  }
  // `order` is newest first, and the sort is stable: ties keep the newest.
  final ranked = [...order]..sort((a, b) => uses[b]!.compareTo(uses[a]!));
  return ranked.take(count).toList();
}

/// The transactions entered last, newest first (the "duplicate a recent one"
/// shortcut).
final recentTransactionsProvider =
    FutureProvider.autoDispose<List<TransactionRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref
      .watch(transactionRepositoryProvider)
      .listLive(const TransactionFilter(limit: 6));
});

/// How many receipts the transaction row [id] has.
final receiptCountProvider =
    FutureProvider.autoDispose.family<int, String>((ref, id) async {
  final receipts = await ref.watch(receiptRepositoryProvider.future);
  ref.watch(financeChangesProvider);
  return (await receipts.receiptsOf(id)).length;
});
