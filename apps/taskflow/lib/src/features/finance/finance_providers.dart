/// Live finance data every finance screen reads.
///
/// Everything here is derived: the ledger is rebuilt from the stored facts
/// whenever one of them changes, and a balance, a total or a net worth is read
/// from that ledger, never from a column (there is none). A failure to build
/// the ledger is an `AsyncError`, which a [BalanceView] renders as an explicit
/// "unavailable", never as zero.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/finance_providers.dart';
import '../../di/providers.dart' show syncContextProvider;

/// Every live account, archived ones included, by position.
final financeAccountsProvider =
    FutureProvider.autoDispose<List<AccountRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(accountRepositoryProvider).list();
});

/// Every live category (income and expense).
final financeCategoriesProvider =
    FutureProvider.autoDispose<List<FinanceCategoryRow>>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(financeCategoryRepositoryProvider).list();
});

/// The ledger as it stands, with what could not be placed.
final ledgerSnapshotProvider =
    FutureProvider.autoDispose<LedgerSnapshot>((ref) async {
  await ref.watch(syncContextProvider.future);
  ref.watch(financeChangesProvider);
  return ref.watch(ledgerReadModelProvider).snapshot();
});

/// The ledger's value while it recomputes: the last good snapshot stays on
/// screen (no skeleton flash after every write), but a rebuild that failed is
/// an error, never the stale value.
AsyncValue<R> fromLedgerSnapshot<R>(
  AsyncValue<LedgerSnapshot> snapshot,
  R Function(LedgerSnapshot s) read,
) {
  if (snapshot.hasError) {
    return AsyncError<R>(
        snapshot.error!, snapshot.stackTrace ?? StackTrace.empty);
  }
  final value = snapshot.value;
  if (value == null) return AsyncLoading<R>();
  try {
    return AsyncData(read(value));
  } catch (error, stack) {
    return AsyncError<R>(error, stack);
  }
}

/// The balance of every account, by account id.
final accountBalancesProvider =
    Provider.autoDispose<AsyncValue<Map<String, Money>>>(
  (ref) => fromLedgerSnapshot(
      ref.watch(ledgerSnapshotProvider), (s) => s.balances()),
);

/// One account's balance. An account the ledger does not hold yet (created a
/// moment ago) reads as loading, never as zero.
final accountBalanceProvider =
    Provider.autoDispose.family<AsyncValue<Money>, String>((ref, id) {
  final all = ref.watch(accountBalancesProvider);
  // A failed rebuild keeps the previous value in the async state; a balance
  // that could not be recomputed is unavailable, not the last good figure.
  if (all.hasError) {
    return AsyncError(all.error!, all.stackTrace ?? StackTrace.empty);
  }
  final balance = all.value?[id];
  if (balance == null) return const AsyncLoading<Money>();
  return AsyncData(balance);
});

/// Net worth per currency. Never mixes currencies: `Ledger.netWorth` throws on
/// a mix, so the totals are grouped first (D-17).
final netWorthByCurrencyProvider =
    Provider.autoDispose<AsyncValue<Map<Currency, Money>>>(
  (ref) => fromLedgerSnapshot(
    ref.watch(ledgerSnapshotProvider),
    (s) => s.ledger.netWorthByCurrency(),
  ),
);

/// The accounts of [currency], archived ones left out (the ones a new record
/// can be written against).
List<AccountRow> activeAccountsIn(List<AccountRow> all, Currency currency) => [
      for (final a in all)
        if (!a.archived && a.currency == currency) a,
    ];

/// The currencies the person has accounts in, in the order of first use.
List<Currency> currenciesOf(Iterable<AccountRow> accounts) {
  final seen = <Currency>[];
  for (final a in accounts) {
    if (!seen.contains(a.currency)) seen.add(a.currency);
  }
  return seen;
}
