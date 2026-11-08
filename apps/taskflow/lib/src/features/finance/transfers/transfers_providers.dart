/// Live data of the transfers screen.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/finance_providers.dart';
import '../../../di/providers.dart' show syncContextProvider;
import '../finance_providers.dart';
import 'transfers_model.dart';

/// Every live transfer (the ones that count), newest first.
final liveTransfersProvider =
    FutureProvider.autoDispose<List<TransferRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transferRepositoryProvider).listLive();
});

/// Transfers that do not count (corrected, voided, fork losers).
final auditTransfersProvider =
    FutureProvider.autoDispose<List<TransferRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(transferRepositoryProvider).audit();
});

class TransferFilterNotifier extends Notifier<TransferFilter> {
  @override
  TransferFilter build() => const TransferFilter();

  void set(TransferFilter filter) => state = filter;
}

final transferFilterProvider =
    NotifierProvider.autoDispose<TransferFilterNotifier, TransferFilter>(
  TransferFilterNotifier.new,
);

/// What the screen draws: all live transfers, and the filtered, decorated list.
final transferListProvider =
    Provider.autoDispose<AsyncValue<({List<TransferItem> items, int total})>>(
        (ref) {
  final rows = ref.watch(liveTransfersProvider);
  if (rows.hasError) {
    return AsyncError(rows.error!, rows.stackTrace ?? StackTrace.empty);
  }
  final data = rows.value;
  if (data == null) return const AsyncLoading();
  final accounts = ref.watch(financeAccountsProvider).value ?? const [];
  return AsyncData((
    items: buildTransferItems(
      rows: data,
      filter: ref.watch(transferFilterProvider),
      accountNames: {for (final a in accounts) a.id: a.name},
    ),
    total: data.length,
  ));
});
