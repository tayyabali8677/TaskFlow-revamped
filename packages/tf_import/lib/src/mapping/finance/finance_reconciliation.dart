/// Per-account reconciliation of the old app's balances against the imported
/// ledger (plan 2.F, with the P4-P6 addendum 7.1 items 7 and 8 overriding).
///
/// Three numbers per account, all in minor units, never doubles:
///
/// * **stored**: the legacy `balance` field, a cache the old app overwrote on
///   every change and corrupted in `contributeToGoal`;
/// * **recomputed**: [LegacyBalanceOracle] over the export (what the old app
///   shows after any recompute), rounded once at the end;
/// * **tf**: the balance the new ledger derives from the imported rows.
///
/// The gate compares tf with RECOMPUTED, because stored is known to be
/// unreliable. Status:
///
/// | status      | meaning                                                  | blocks |
/// |-------------|----------------------------------------------------------|--------|
/// | match       | tf == recomputed, and stored agrees (or is absent)       | no     |
/// | drift       | tf == recomputed, stored differs: a legacy bug           | no     |
/// | floatDrift  | tf != recomputed with nothing skipped: the old double    | yes    |
/// |             | sum and the integer sum of per-row amounts differ        |        |
/// | mismatch    | tf != recomputed and a money record was not imported, or |        |
/// |             | the oracle itself is NaN/Infinity/out of range           | yes    |
///
/// Blocking statuses must never be waved through silently: the owner decides.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_models.dart';
import 'finance_mapper.dart';
import 'legacy_balance_oracle.dart';
import 'money_convert.dart';

enum AccountReconciliationStatus {
  match(blocking: false),
  drift(blocking: false),
  floatDrift(blocking: true),
  mismatch(blocking: true);

  const AccountReconciliationStatus({required this.blocking});
  final bool blocking;
}

/// One account's line in the reconciliation report.
final class AccountReconciliation {
  const AccountReconciliation({
    required this.legacyAccountId,
    required this.newAccountId,
    required this.storedMinor,
    required this.recomputedMinor,
    required this.tfMinor,
    required this.status,
    required this.skippedRecordIds,
  });

  final String legacyAccountId;
  final String newAccountId;

  /// Legacy `balance`, rounded; null when absent or not representable.
  final int? storedMinor;

  /// The oracle's balance, rounded once; null when NaN/Infinity/out of range.
  final int? recomputedMinor;

  /// The new ledger's derived balance.
  final int tfMinor;
  final AccountReconciliationStatus status;

  /// Legacy ids of money records that touch this account but were not
  /// imported, as `collection/id`.
  final List<String> skippedRecordIds;

  int? get deltaStoredVsTf =>
      storedMinor == null ? null : tfMinor - storedMinor!;
  int? get deltaRecomputedVsTf =>
      recomputedMinor == null ? null : tfMinor - recomputedMinor!;

  bool get blocking => status.blocking;

  Map<String, Object?> toJson() => {
        'legacyAccountId': legacyAccountId,
        'newAccountId': newAccountId,
        'legacyStoredBalanceMinor': storedMinor,
        'legacyRecomputedBalanceMinor': recomputedMinor,
        'tfBalanceMinor': tfMinor,
        'deltaStoredVsTf': deltaStoredVsTf,
        'deltaRecomputedVsTf': deltaRecomputedVsTf,
        'status': status.name,
        'blocking': blocking,
        'skippedRecordIds': skippedRecordIds,
      };
}

/// The whole finance reconciliation.
final class FinanceReconciliation {
  const FinanceReconciliation(this.accounts);

  final List<AccountReconciliation> accounts;

  /// True when no account is blocking.
  bool get clean => accounts.every((a) => !a.blocking);

  Map<String, Object?> toJson() => {
        'clean': clean,
        'accounts': [for (final a in accounts) a.toJson()],
      };
}

/// Builds the tf_domain [Ledger] a planned finance import describes. Used for
/// the plan-level check; the runner uses the same domain `Ledger` over the rows
/// actually stored.
Ledger ledgerFromPlan(FinanceMappingResult plan) {
  final currency = plan.currency;
  return Ledger(
    accounts: [
      for (final r in plan.accounts)
        AccountOpening(
          accountId: r.id,
          openingBalance:
              Money(r.values['openingBalanceMinor']! as int, currency),
        ),
    ],
    entries: [
      for (final r in plan.transactions)
        LedgerEntry(
          id: r.id,
          amount: Money(r.values['amountMinor']! as int, currency),
          type: EntryType.fromDb(r.values['entryType']! as String),
          accountId: r.values['accountId']! as String,
          date: LocalDate.parse(r.values['date']! as String),
        ),
    ],
    transfers: [
      for (final r in plan.transfers)
        Transfer(
          id: r.id,
          amount: Money(r.values['amountMinor']! as int, currency),
          fromAccountId: r.values['fromAccountId']! as String,
          toAccountId: r.values['toAccountId']! as String,
          date: LocalDate.parse(r.values['date']! as String),
          charges: (r.values['feeMinor']! as int) > 0
              ? Money(r.values['feeMinor']! as int, currency)
              : null,
          chargesAccountId: r.values['feeAccountId'] as String?,
        ),
    ],
  );
}

/// Reconciles every mapped account.
///
/// [tfBalanceMinorByAccountId] maps NEW account ids to the ledger-derived
/// balance. Omit it to derive the balances from [plan] with [ledgerFromPlan];
/// the pipeline passes the balances of the rows it stored.
FinanceReconciliation reconcileFinance({
  required List<LegacyFinanceAccount> accounts,
  required List<LegacyFinanceTransaction> transactions,
  required List<LegacyFinanceTransfer> transfers,
  required FinanceMappingResult plan,
  Map<String, int>? tfBalanceMinorByAccountId,
}) {
  final oracle = LegacyBalanceOracle.recalcAll(
    accounts: accounts,
    transactions: transactions,
    transfers: transfers,
    currency: plan.currency,
  );
  final tf = tfBalanceMinorByAccountId ?? _planBalances(plan);

  final lines = <AccountReconciliation>[];
  for (final account in accounts) {
    final newId = plan.accountIdByLegacyId[account.id];
    if (newId == null) continue; // not imported; counted as skippedInvalid
    final o = oracle[account.id]!;
    final recomputed = o.minor;
    final stored = account.balance == null
        ? null
        : legacyNumberToMinorRounded(account.balance!, currency: plan.currency)
            .minor;
    final tfMinor = tf[newId] ?? 0;
    final skipped = [
      for (final s in plan.skippedMoney)
        if (s.affectedLegacyAccountIds.contains(account.id))
          '${s.collection}/${s.legacyId}',
    ];

    final AccountReconciliationStatus status;
    if (recomputed == null) {
      status = AccountReconciliationStatus.mismatch;
    } else if (tfMinor == recomputed) {
      status = (stored != null && stored != recomputed)
          ? AccountReconciliationStatus.drift
          : AccountReconciliationStatus.match;
    } else if (skipped.isNotEmpty) {
      status = AccountReconciliationStatus.mismatch;
    } else {
      status = AccountReconciliationStatus.floatDrift;
    }

    lines.add(AccountReconciliation(
      legacyAccountId: account.id,
      newAccountId: newId,
      storedMinor: stored,
      recomputedMinor: recomputed,
      tfMinor: tfMinor,
      status: status,
      skippedRecordIds: skipped,
    ));
  }
  return FinanceReconciliation(List.unmodifiable(lines));
}

Map<String, int> _planBalances(FinanceMappingResult plan) {
  final ledger = ledgerFromPlan(plan);
  return {
    for (final r in plan.accounts) r.id: ledger.balanceOf(r.id).minorUnits,
  };
}
