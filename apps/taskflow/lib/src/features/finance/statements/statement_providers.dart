/// What the Statements screen (S-68) and the export rows read: which account
/// and month are chosen, and the statement of that choice.
///
/// The statement is `StatementBuilder.build` over the one ledger snapshot every
/// finance screen shares, so its closing balance is the ledger balance at the
/// month end (a test pins it). A ledger that failed is an `AsyncError` the
/// screen shows as "unavailable", never a zero; an account the ledger does not
/// hold yet (created a moment ago) is loading.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/providers.dart' show todayProvider;
import '../finance_providers.dart';

/// The account and month on show. A null account means "the first one".
final class StatementSelection {
  const StatementSelection({this.accountId, required this.month});

  final String? accountId;
  final LocalMonth month;

  StatementSelection copyWith({String? accountId, LocalMonth? month}) =>
      StatementSelection(
        accountId: accountId ?? this.accountId,
        month: month ?? this.month,
      );
}

class StatementSelectionNotifier extends Notifier<StatementSelection> {
  @override
  StatementSelection build() =>
      StatementSelection(month: LocalMonth.of(ref.read(todayProvider)));

  void setAccount(String id) => state = state.copyWith(accountId: id);
  void setMonth(LocalMonth month) => state = state.copyWith(month: month);

  /// A deep link: either part may be absent and then stays as it was.
  void open({String? accountId, LocalMonth? month}) =>
      state = state.copyWith(accountId: accountId, month: month);
}

final statementSelectionProvider =
    NotifierProvider<StatementSelectionNotifier, StatementSelection>(
  StatementSelectionNotifier.new,
);

/// Which balances a statement shows (P16): as corrected now, or as recorded
/// at the end of its month.
enum StatementBasis { current, asRecorded }

/// The basis on show. Starts as corrected on every launch; shared with the
/// Export screen's statement rows.
class StatementBasisNotifier extends Notifier<StatementBasis> {
  @override
  StatementBasis build() => StatementBasis.current;

  void set(StatementBasis basis) => state = basis;
}

final statementBasisProvider =
    NotifierProvider<StatementBasisNotifier, StatementBasis>(
  StatementBasisNotifier.new,
);

/// When each ledger record was entered (its v7 id's time), for the
/// as-recorded basis. Empty until the ledger is read.
final statementRecordedAtProvider =
    Provider.autoDispose<Map<String, int>>((ref) {
  final ledger = ref.watch(ledgerSnapshotProvider).value?.ledger;
  return ledger == null ? const {} : StatementBuilder.recordedAtFromIds(ledger);
});

/// The instant a month is read at on the as-recorded basis: its last
/// millisecond on the device's clock. Overridable so a test pins the zone.
final statementMonthEndProvider = Provider<int Function(LocalMonth month)>(
  (ref) => StatementBuilder.monthEndMillis,
);

/// The month that is "this month" now, for the shortcut back to it.
final statementCurrentMonthProvider = Provider.autoDispose<LocalMonth>(
  (ref) => LocalMonth.of(ref.watch(todayProvider)),
);

/// The account whose statement shows: the chosen one if it still exists, else
/// the first active account, else the first of any. Null with no account.
String? effectiveStatementAccount(
  List<AccountRow> accounts,
  String? chosen,
) {
  if (chosen != null && accounts.any((a) => a.id == chosen)) return chosen;
  for (final a in accounts) {
    if (!a.archived) return a.id;
  }
  return accounts.isEmpty ? null : accounts.first.id;
}

/// The chosen account id once the account list has loaded.
final statementAccountIdProvider = Provider.autoDispose<String?>((ref) {
  final accounts = ref.watch(financeAccountsProvider).value;
  if (accounts == null) return null;
  return effectiveStatementAccount(
    accounts,
    ref.watch(statementSelectionProvider).accountId,
  );
});

/// A statement with what a screen needs next to it.
final class StatementView {
  const StatementView({
    required this.statement,
    required this.account,
    required this.categoryNames,
    required this.comparison,
  });

  final Statement statement;

  /// The month set against the month before, on the same basis.
  final StatementComparison comparison;
  final AccountRow account;

  /// Category id to name (empty id and unknown ids are uncategorised).
  final Map<String, String> categoryNames;

  Currency get currency => statement.opening.currency;
}

/// The statement of the chosen account and month.
final statementProvider =
    Provider.autoDispose<AsyncValue<StatementView>>((ref) {
  final accountsValue = ref.watch(financeAccountsProvider);
  final snapshot = ref.watch(ledgerSnapshotProvider);
  final categories = ref.watch(financeCategoriesProvider).value ?? const [];
  final selection = ref.watch(statementSelectionProvider);
  final asRecorded =
      ref.watch(statementBasisProvider) == StatementBasis.asRecorded;
  final recordedAt = asRecorded
      ? ref.watch(statementRecordedAtProvider)
      : const <String, int>{};
  final monthEnd = ref.watch(statementMonthEndProvider);
  if (accountsValue.hasError && !accountsValue.hasValue) {
    return AsyncError(
      accountsValue.error!,
      accountsValue.stackTrace ?? StackTrace.empty,
    );
  }
  final accounts = accountsValue.value;
  if (accounts == null) return const AsyncLoading();
  final id = effectiveStatementAccount(accounts, selection.accountId);
  if (id == null) return const AsyncLoading();
  final account = accounts.firstWhere((a) => a.id == id);
  if (snapshot.hasError) {
    return AsyncError(snapshot.error!, snapshot.stackTrace ?? StackTrace.empty);
  }
  final ledger = snapshot.value?.ledger;
  if (ledger == null || ledger.openingOf(id) == null) {
    return const AsyncLoading();
  }
  try {
    final comparison = StatementBuilder.compareWithPrevious(
      ledger,
      accountId: id,
      month: selection.month,
      asOfRecorded: asRecorded ? monthEnd : null,
      recordedAt: recordedAt,
    );
    return AsyncData(
      StatementView(
        statement: comparison.after,
        account: account,
        categoryNames: {for (final c in categories) c.id: c.name},
        comparison: comparison,
      ),
    );
  } catch (error, stack) {
    return AsyncError(error, stack);
  }
});
