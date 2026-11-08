/// The only builder of the domain `Ledger`.
///
/// Every balance, statement, budget and analytic in the app derives from the
/// `Ledger` this builds, so there is exactly one reading of the stored rows.
/// A balance is never a column; it is `opening + sum(live records)`, computed
/// here from the facts (04-SR section 6, Class 3).
///
/// **No false zero.** Reads return a [BalanceResult]: either the number or an
/// explicit [BalanceUnavailable]. A screen that cannot compute a balance must
/// say so; rendering "0" for "I could not tell" is the bug this type exists to
/// make unrepresentable.
///
/// What the snapshot includes: every ledger row that is not deleted, voided and
/// superseded ones too (they are the audit trail, and the domain `Ledger`
/// filters them from every total with its one `countsTowardBalance`), with the
/// fork rule applied (see `ledger_rows.dart`). What it reports instead of
/// hiding: rows that name an account, goal or debt this database does not (yet)
/// hold are left out of the totals and listed in [LedgerSnapshot.anomalies], so
/// a sync that is mid-flight shows as a visible warning instead of a silently
/// different number.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';
import 'ledger_rows.dart';

/// A balance, or the reason there is none.
sealed class BalanceResult {
  const BalanceResult();
}

final class Balance extends BalanceResult {
  const Balance(this.money);
  final Money money;

  @override
  String toString() => 'Balance(${money.format()})';
}

final class BalanceUnavailable extends BalanceResult {
  const BalanceUnavailable(this.error);
  final Object error;

  @override
  String toString() => 'BalanceUnavailable($error)';
}

/// Something the snapshot could not place. Not an error: the rest of the ledger
/// is still correct, and the app should say the rest is incomplete.
final class LedgerAnomaly {
  const LedgerAnomaly(this.table, this.recordId, this.reason);

  final String table;
  final String recordId;
  final String reason;

  @override
  String toString() => 'LedgerAnomaly($table $recordId: $reason)';
}

/// The ledger as it stands, plus what could not be placed.
final class LedgerSnapshot {
  const LedgerSnapshot(this.ledger, this.anomalies, this.forkLosers);

  final Ledger ledger;
  final List<LedgerAnomaly> anomalies;

  /// Record ids that lost a concurrent correction (they are retained in
  /// history and do not count).
  final Set<String> forkLosers;

  bool get isComplete => anomalies.isEmpty;

  /// Balance per account id.
  Map<String, Money> balances() => {
        for (final id in ledger.accountIds) id: ledger.balanceOf(id),
      };
}

const _ledgerTables = [
  'transactions',
  'transfers',
  'savings_contributions',
  'debt_repayments',
];

final class LedgerReadModel {
  LedgerReadModel(this._db);

  final TaskFlowDatabase _db;

  /// Builds the ledger. Reads inside one transaction so every table comes from
  /// the same snapshot even while a sync applies.
  Future<LedgerSnapshot> snapshot() => _db.transaction(_build);

  /// The balance of [accountId], or why there is none.
  Future<BalanceResult> balanceOf(String accountId) async {
    try {
      final s = await snapshot();
      return Balance(s.ledger.balanceOf(accountId));
    } on Object catch (e) {
      return BalanceUnavailable(e);
    }
  }

  /// Every account's balance, or why there are none.
  Future<({Map<String, Money>? balances, Object? error})> allBalances() async {
    try {
      final s = await snapshot();
      return (balances: s.balances(), error: null);
    } on Object catch (e) {
      return (balances: null, error: e);
    }
  }

  /// The balance [accountId] would have after a further [delta] (negative to
  /// spend). Used for the overdraw warning; never throws for a low balance.
  Future<Money> projected(String accountId, Money delta) async {
    final s = await snapshot();
    return s.ledger.balanceOf(accountId) + delta;
  }

  Future<LedgerSnapshot> _build() async {
    final accounts = await _db.select(_db.accounts).get();
    final entries = await _live(_db.transactions, _db.transactions.deletedAt);
    final transfers = await _live(_db.transfers, _db.transfers.deletedAt);
    final contributions = await _live(
        _db.savingsContributions, _db.savingsContributions.deletedAt);
    final repayments =
        await _live(_db.debtRepayments, _db.debtRepayments.deletedAt);
    final debtRows = await _db.select(_db.debts).get();

    final deadEntries = await effectiveSuperseders(_db, 'transactions');
    final deadTransfers = await effectiveSuperseders(_db, 'transfers');
    final deadContributions =
        await effectiveSuperseders(_db, 'savings_contributions');
    final deadRepayments = await effectiveSuperseders(_db, 'debt_repayments');

    // Accounts: the live ones, plus any deleted one that a ledger row still
    // names (the money is real even if the account was removed elsewhere).
    final named = <String>{
      for (final e in entries) e.accountId,
      for (final t in transfers) ...[
        t.fromAccountId,
        t.toAccountId,
        if (t.feeAccountId != null) t.feeAccountId!,
      ],
      for (final c in contributions)
        if (c.accountId != null) c.accountId!,
      for (final r in repayments)
        if (r.accountId != null) r.accountId!,
    };
    final openings = {
      for (final a in accounts)
        if (a.deletedAt == null || named.contains(a.id)) a.id: openingOf(a),
    };

    final anomalies = <LedgerAnomaly>[
      for (final a in accounts)
        if (a.deletedAt != null && named.contains(a.id))
          LedgerAnomaly('accounts', a.id, 'deleted but still named by records'),
      // A ledger row is voided, never deleted: no repository writes such a
      // tombstone, so one that is here arrived from another device (a bug or
      // an older build). It is left out of the totals like any deleted row,
      // but the person must be told that money is missing from them.
      for (final t in _ledgerTables)
        for (final r in await _db
            .customSelect('SELECT id FROM $t WHERE deleted_at IS NOT NULL '
                'ORDER BY id')
            .get())
          LedgerAnomaly(t, r.read<String>('id'),
              'deleted, but a ledger row is voided and never deleted'),
    ];

    bool placed(String table, String id, Iterable<String?> accountIds) {
      for (final a in accountIds) {
        if (a != null && !openings.containsKey(a)) {
          anomalies.add(LedgerAnomaly(table, id, 'unknown account $a'));
          return false;
        }
      }
      return true;
    }

    final okEntries = [
      for (final e in entries)
        if (placed('transactions', e.id, [e.accountId]))
          entryOf(e, supersededBy: deadEntries[e.id]),
    ];
    final okTransfers = [
      for (final t in transfers)
        if (placed('transfers', t.id,
            [t.fromAccountId, t.toAccountId, t.feeAccountId]))
          transferOf(t, supersededBy: deadTransfers[t.id]),
    ];
    final okContributions = [
      for (final c in contributions)
        if (placed('savings_contributions', c.id, [c.accountId]))
          contributionOf(c, supersededBy: deadContributions[c.id]),
    ];

    final debts = {for (final d in debtRows) d.id: debtOf(d)};
    final okRepayments = <DebtRepayment>[];
    for (final r in repayments) {
      if (!placed('debt_repayments', r.id, [r.accountId])) continue;
      if (r.accountId != null && !debts.containsKey(r.debtId)) {
        // The direction of the money is unknown until the debt arrives.
        anomalies.add(
            LedgerAnomaly('debt_repayments', r.id, 'unknown debt ${r.debtId}'));
        continue;
      }
      okRepayments.add(repaymentOf(r, supersededBy: deadRepayments[r.id]));
    }

    return LedgerSnapshot(
      Ledger(
        accounts: openings.values,
        entries: okEntries,
        transfers: okTransfers,
        contributions: okContributions,
        repayments: okRepayments,
        debts: debts.values,
      ),
      List.unmodifiable(anomalies),
      {
        ...deadEntries.keys,
        ...deadTransfers.keys,
        ...deadContributions.keys,
        ...deadRepayments.keys,
      },
    );
  }

  Future<List<R>> _live<T extends Table, R>(
    TableInfo<T, R> table,
    GeneratedColumn<int> deletedAt,
  ) =>
      (_db.select(table)..where((_) => deletedAt.isNull())).get();
}
