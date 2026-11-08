/// Live data of the debts screens.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart' show syncContextProvider;
import '../finance_providers.dart';
import '../planning_providers.dart';
import 'debts_model.dart';

class DebtFilterNotifier extends Notifier<DebtFilter> {
  @override
  DebtFilter build() => DebtFilter.open;

  void set(DebtFilter filter) => state = filter;
}

/// Which debts are listed. In memory: a visit starts on the open ones.
final debtFilterProvider =
    NotifierProvider.autoDispose<DebtFilterNotifier, DebtFilter>(
  DebtFilterNotifier.new,
);

class DebtSortNotifier extends Notifier<DebtSort> {
  @override
  DebtSort build() => DebtSort.newest;

  void set(DebtSort sort) => state = sort;
}

final debtSortProvider =
    NotifierProvider.autoDispose<DebtSortNotifier, DebtSort>(
  DebtSortNotifier.new,
);

/// One debt with its position; null data when there is no such debt (it was
/// deleted, or the id is wrong).
final debtItemProvider =
    Provider.autoDispose.family<AsyncValue<DebtItem?>, String>((ref, id) {
  final items = ref.watch(debtItemsProvider);
  if (items.hasError) {
    return AsyncError(items.error!, items.stackTrace ?? StackTrace.empty);
  }
  final list = items.value;
  if (list == null) return const AsyncLoading();
  return AsyncData(list.where((i) => i.id == id).firstOrNull);
});

final _repaymentRowsProvider = FutureProvider.autoDispose
    .family<List<DebtRepaymentRow>, String>((ref, debtId) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(debtRepositoryProvider).repayments(debtId);
});

final _auditRowsProvider = FutureProvider.autoDispose
    .family<List<DebtRepaymentRow>, String>((ref, debtId) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(debtRepositoryProvider).audit(debtId);
});

/// The repayments of a debt that count, newest first, with the remaining
/// amount after each (derived from the ledger).
final repaymentLinesProvider = Provider.autoDispose
    .family<AsyncValue<List<RepaymentLine>>, String>((ref, debtId) {
  final accounts = ref.watch(financeAccountsProvider).value ?? const [];
  final item = ref.watch(debtItemProvider(debtId));
  final rows = ref.watch(_repaymentRowsProvider(debtId));
  if (item.hasError) {
    return AsyncError(item.error!, item.stackTrace ?? StackTrace.empty);
  }
  if (rows.hasError) {
    return AsyncError(rows.error!, rows.stackTrace ?? StackTrace.empty);
  }
  if (!item.hasValue || !rows.hasValue) return const AsyncLoading();
  final debt = item.value;
  if (debt == null) return const AsyncData(<RepaymentLine>[]);
  return AsyncData(
    buildRepaymentLines(
      position: debt.position,
      rows: rows.value!,
      accountNames: {for (final a in accounts) a.id: a.name},
    ),
  );
});

/// The repayments that do not count (corrected, voided).
final repaymentAuditProvider =
    Provider.autoDispose.family<AsyncValue<List<DebtRepaymentRow>>, String>(
  (ref, debtId) => ref.watch(_auditRowsProvider(debtId)),
);
