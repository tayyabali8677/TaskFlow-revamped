/// Repositories and change signals of the finance features (P6).
///
/// Kept apart from `providers.dart` so parallel lanes do not edit the same
/// file. Like it, this is a place that may read the database provider (and
/// import drift for the change signal): widgets receive repositories and plain
/// values, never the database.
library;

import 'dart:io';

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:tf_data/tf_data.dart';

import 'database_connection.dart';
import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Accounts (S-61).
final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => AccountRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Income and expense categories.
final financeCategoryRepositoryProvider = Provider<FinanceCategoryRepository>(
  (ref) => FinanceCategoryRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Transactions (S-59, S-60): the immutable ledger rows.
final transactionRepositoryProvider = Provider<TransactionRepository>(
  (ref) => TransactionRepository(_db(ref), _sync(ref)),
);

/// Transfers (S-62).
final transferRepositoryProvider = Provider<TransferRepository>(
  (ref) => TransferRepository(_db(ref), _sync(ref)),
);

/// Monthly spending limits per category (S-63).
final budgetRepositoryProvider = Provider<BudgetRepository>(
  (ref) => BudgetRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Savings goals and their contributions (S-64).
final savingsRepositoryProvider = Provider<SavingsRepository>(
  (ref) => SavingsRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Debts and their repayments (S-65, S-66).
final debtRepositoryProvider = Provider<DebtRepository>(
  (ref) => DebtRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// The one builder of the domain `Ledger`: every balance derives from it.
final ledgerReadModelProvider = Provider<LedgerReadModel>(
  (ref) => LedgerReadModel(_db(ref)),
);

/// Where receipt bytes live: content-addressed files under the app-support
/// directory. Tests override it with a `MemoryFileStore`.
final fileStoreProvider = FutureProvider<FileStore>((ref) async {
  final dir = await ref.watch(appSupportDirectoryProvider)();
  return DirectoryFileStore(Directory(p.join(dir.path, 'files')));
});

/// The stored files behind the receipts: status, bytes, repair, totals.
final fileRepositoryProvider = FutureProvider<FileRepository>((ref) async {
  final store = await ref.watch(fileStoreProvider.future);
  return FileRepository(
    _db(ref),
    _sync(ref),
    store,
    ref.watch(tombstoneServiceProvider),
  );
});

/// Receipts attached to transactions.
final receiptRepositoryProvider =
    FutureProvider<ReceiptRepository>((ref) async {
  final store = await ref.watch(fileStoreProvider.future);
  final db = _db(ref);
  final sync = _sync(ref);
  final tombstones = ref.watch(tombstoneServiceProvider);
  return ReceiptRepository(
    db,
    sync,
    FileRepository(db, sync, store, tombstones),
    tombstones,
  );
});

/// Emits once at start and again whenever any table a finance screen reads
/// changes (also when sync or a restore writes one). Balances and lists are
/// derived, so they recompute from this and never from a stored figure.
final financeChangesProvider = StreamProvider.autoDispose<int>((ref) async* {
  final db = _db(ref);
  var n = 0;
  yield n;
  await for (final _ in db.tableUpdates(
    TableUpdateQuery.onAllTables([
      db.accounts,
      db.financeCategories,
      db.transactions,
      db.transfers,
      db.savingsContributions,
      db.debtRepayments,
      db.debts,
      db.transactionReceipts,
      db.budgets,
      db.savingsGoals,
      db.files,
    ]),
  )) {
    yield ++n;
  }
});
