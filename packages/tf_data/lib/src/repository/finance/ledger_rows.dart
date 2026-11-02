/// Rows to domain records, and the fork rule.
///
/// The domain owns what a ledger record IS (`LedgerEntry`, `Transfer`,
/// `SavingsContribution`, `DebtRepayment`, `Debt`); the database owns how it is
/// stored. This file is the only bridge, so a row is never interpreted two
/// ways.
///
/// **The fork rule (04-SR 6.1).** Two devices that correct the same record
/// offline each write a replacement that names it, and the original's
/// `superseded_by_id` ends up pointing at ONE of them (the later `hlc` wins the
/// field merge). The other replacement is still a stored fact, so it is
/// retained and visible in history, but it must not count, or the record would
/// be counted twice. [effectiveSuperseders] finds those losers (and anything
/// corrected from a loser) deterministically from the rows alone, so every
/// device reaches the same answer once the rows have converged. It is derived
/// and never stored.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../database.dart';

/// [r] as a domain entry. [supersededBy] overrides the stored
/// `superseded_by_id` (the fork rule); null keeps the stored one.
LedgerEntry entryOf(TransactionRow r, {String? supersededBy}) => LedgerEntry(
      id: r.id,
      amount: Money(r.amountMinor, r.currency),
      type: EntryType.fromDb(r.entryType),
      accountId: r.accountId,
      date: r.date,
      categoryId: r.categoryId,
      description: r.description,
      supersedesId: r.supersedesId,
      supersededById: supersededBy ?? r.supersededById,
      reversesId: r.reversesId,
      voidedAt: r.voidedAt,
      voidReason: r.voidReason,
    );

Transfer transferOf(TransferRow r, {String? supersededBy}) => Transfer(
      id: r.id,
      amount: Money(r.amountMinor, r.currency),
      fromAccountId: r.fromAccountId,
      toAccountId: r.toAccountId,
      date: r.date,
      charges: r.feeMinor > 0 ? Money(r.feeMinor, r.currency) : null,
      chargesAccountId: r.feeMinor > 0 ? r.feeAccountId : null,
      description: r.description,
      supersedesId: r.supersedesId,
      supersededById: supersededBy ?? r.supersededById,
      reversesId: r.reversesId,
      voidedAt: r.voidedAt,
      voidReason: r.voidReason,
    );

SavingsContribution contributionOf(
  SavingsContributionRow r, {
  String? supersededBy,
}) =>
    SavingsContribution(
      id: r.id,
      goalId: r.goalId,
      amount: Money(r.amountMinor, r.currency),
      kind: ContributionKind.fromDb(r.kind),
      date: r.date,
      accountId: r.accountId,
      note: r.note,
      supersedesId: r.supersedesId,
      supersededById: supersededBy ?? r.supersededById,
      reversesId: r.reversesId,
      voidedAt: r.voidedAt,
      voidReason: r.voidReason,
    );

DebtRepayment repaymentOf(DebtRepaymentRow r, {String? supersededBy}) =>
    DebtRepayment(
      id: r.id,
      debtId: r.debtId,
      amount: Money(r.amountMinor, r.currency),
      date: r.date,
      kind: RepaymentKind.fromDb(r.kind),
      accountId: r.accountId,
      note: r.note,
      supersedesId: r.supersedesId,
      supersededById: supersededBy ?? r.supersededById,
      reversesId: r.reversesId,
      voidedAt: r.voidedAt,
      voidReason: r.voidReason,
    );

Debt debtOf(DebtRow r) => Debt(
      id: r.id,
      direction: DebtDirection.fromDb(r.direction),
      originalAmount: Money(r.originalMinor, r.currency),
      date: r.date,
      person: r.person,
      description: r.description,
      markedSettled: r.settledAt != null,
    );

AccountOpening openingOf(AccountRow r) => AccountOpening(
      accountId: r.id,
      openingBalance: Money(r.openingBalanceMinor, r.currency),
    );

/// The rows of [table] that take part in a correction chain, with the id that
/// effectively supersedes each row that is DEAD under the fork rule.
///
/// A row is dead when its parent (the record it corrects) names a different
/// replacement, or when its parent is itself dead. The value is the id that
/// stands in its place (the parent's `superseded_by_id`, or the parent for a
/// descendant of a loser). Rows that are alive do not appear.
///
/// Only rows that link to something are read, so the cost is the number of
/// corrections, not the size of the ledger.
Future<Map<String, String>> effectiveSuperseders(
  TaskFlowDatabase db,
  String table,
) async {
  final rows = await db
      .customSelect(
        'SELECT id, supersedes_id, superseded_by_id FROM $table '
        'WHERE deleted_at IS NULL '
        'AND (supersedes_id IS NOT NULL OR superseded_by_id IS NOT NULL)',
      )
      .get();
  return deadRows([
    for (final r in rows)
      (
        id: r.read<String>('id'),
        supersedesId: r.read<String?>('supersedes_id'),
        supersededById: r.read<String?>('superseded_by_id'),
      ),
  ]);
}

/// The pure form of [effectiveSuperseders], over (id, supersedes, superseded by)
/// triples. Exposed for tests.
Map<String, String> deadRows(
  Iterable<({String id, String? supersedesId, String? supersededById})> links,
) {
  final byId = {for (final l in links) l.id: l};
  final memo = <String, String?>{};

  String? deadBy(String id, Set<String> path) {
    if (memo.containsKey(id)) return memo[id];
    final row = byId[id];
    if (row == null || row.supersedesId == null) return memo[id] = null;
    // A loop in the stored links is a corrupt chain; treat the row as alive
    // rather than recursing forever (the audit view still shows it).
    if (!path.add(id)) return null;
    final parent = byId[row.supersedesId];
    String? result;
    if (parent == null) {
      result = null;
    } else if (parent.supersededById != null && parent.supersededById != id) {
      result = parent.supersededById;
    } else if (deadBy(parent.id, path) != null) {
      result = parent.id;
    }
    path.remove(id);
    return memo[id] = result;
  }

  return {
    for (final id in byId.keys)
      if (deadBy(id, <String>{}) case final by?) id: by,
  };
}
