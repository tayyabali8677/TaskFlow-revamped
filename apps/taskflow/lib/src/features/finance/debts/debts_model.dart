/// Debts as the screens read them: each debt with its derived position. What
/// is still owed is the original minus the live repayments of the ledger
/// (`DebtPosition`, never negative); it is never stored.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// A debt row with its derived position.
final class DebtItem {
  const DebtItem({required this.row, required this.position});

  final DebtRow row;
  final DebtPosition position;

  String get id => row.id;
  DebtDirection get direction => DebtDirection.fromDb(row.direction);
  bool get isLent => direction == DebtDirection.lent;
  Money get original => Money(row.originalMinor, row.currency);
  Currency get currency => row.currency;

  /// Settled by the numbers or by the person's decision.
  bool get settled => position.isSettled;

  /// The person marked it settled while money was still owed (forgiven).
  bool get settledWithBalance =>
      row.settledAt != null && position.remaining.isPositive;
}

/// The domain debt of a stored row.
Debt domainDebt(DebtRow r) => Debt(
      id: r.id,
      direction: DebtDirection.fromDb(r.direction),
      originalAmount: Money(r.originalMinor, r.currency),
      date: r.date,
      person: r.person,
      description: r.description,
      markedSettled: r.settledAt != null,
    );

/// Every debt with its position, in the order given.
List<DebtItem> buildDebtItems({
  required List<DebtRow> debts,
  required Ledger ledger,
}) {
  final repayments = ledger.allRepayments;
  return [
    for (final d in debts)
      DebtItem(
        row: d,
        position: DebtPosition.of(domainDebt(d), repayments),
      ),
  ];
}

/// What is owed to the person and by them, per currency.
Map<Currency, DebtTotals> totalsOf(Iterable<DebtItem> items) =>
    DebtTotals.byCurrency([for (final i in items) i.position]);

/// How the debts are ordered.
enum DebtSort { newest, oldest, largest }

/// How the debts are narrowed.
enum DebtFilter { all, open, settled }

/// [items] narrowed and ordered.
List<DebtItem> arrangeDebts(
  Iterable<DebtItem> items, {
  required DebtFilter filter,
  required DebtSort sort,
}) {
  final out = [
    for (final i in items)
      if (switch (filter) {
        DebtFilter.all => true,
        DebtFilter.open => !i.settled,
        DebtFilter.settled => i.settled,
      })
        i,
  ];
  out.sort((a, b) {
    final c = switch (sort) {
      DebtSort.newest => b.row.date.compareTo(a.row.date),
      DebtSort.oldest => a.row.date.compareTo(b.row.date),
      DebtSort.largest => b.position.remaining.compareTo(a.position.remaining),
    };
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  return out;
}

/// The position of [debt] as if the repayment [excludeId] did not exist (the
/// figure a correction of that repayment starts from). Without an id it is the
/// current position.
DebtPosition positionWithout(DebtRow debt, Ledger ledger,
        {String? excludeId}) =>
    DebtPosition.of(
      domainDebt(debt),
      [
        for (final r in ledger.allRepayments)
          if (r.id != excludeId) r,
      ],
    );

/// The change a repayment makes to the account it names: money comes in when
/// the debt was lent to someone, and goes out when it was borrowed.
Money repaymentAccountChange(DebtDirection direction, Money amount) =>
    direction == DebtDirection.lent ? amount : -amount;

/// What a repayment would do, shown before it is saved.
final class RepaymentPreview {
  const RepaymentPreview({
    required this.amount,
    required this.remainingBefore,
    required this.remainingAfter,
    required this.overpaidBy,
    this.accountChange,
    this.accountAfter,
  });

  final Money amount;
  final Money remainingBefore;

  /// Never negative: an overpayment leaves nothing to pay.
  final Money remainingAfter;

  /// How much of [amount] is more than what was left (zero when it fits).
  final Money overpaidBy;

  /// Null when no account is named.
  final Money? accountChange;
  final Money? accountAfter;

  bool get isOverpayment => overpaidBy.isPositive;
  bool get belowZero => accountAfter?.isNegative ?? false;
}

/// The preview of paying [amount] against [position] (without the repayment
/// being corrected, if any). [accountBalanceBefore] null means no account.
RepaymentPreview previewRepayment({
  required DebtPosition position,
  required Money amount,
  Money? accountBalanceBefore,
}) {
  final check = position.check(amount);
  final change = accountBalanceBefore == null
      ? null
      : repaymentAccountChange(position.debt.direction, amount);
  return RepaymentPreview(
    amount: amount,
    remainingBefore: position.remaining,
    remainingAfter:
        check.fits ? position.remaining - amount : Money.zero(amount.currency),
    overpaidBy: check.overpaidBy,
    accountChange: change,
    accountAfter: change == null ? null : accountBalanceBefore! + change,
  );
}

/// One live repayment of a debt with what the screen shows next to it.
final class RepaymentLine {
  const RepaymentLine({
    required this.row,
    required this.remainingAfter,
    required this.accountName,
    required this.isReversal,
    required this.isReversed,
    required this.isCorrection,
  });

  final DebtRepaymentRow row;

  /// What was still owed after this repayment, counting the ones dated before
  /// it (derived; never stored).
  final Money remainingAfter;
  final String? accountName;
  final bool isReversal;
  final bool isReversed;
  final bool isCorrection;

  Money get amount => Money(row.amountMinor, row.currency);
}

/// The live repayments of [position]'s debt, newest first, each with the
/// remaining amount after it.
List<RepaymentLine> buildRepaymentLines({
  required DebtPosition position,
  required List<DebtRepaymentRow> rows,
  required Map<String, String> accountNames,
}) {
  final after = {
    for (final step in position.timeline)
      step.repayment.id: step.remainingAfter,
  };
  final reversed = {
    for (final r in rows)
      if (r.reversesId != null) r.reversesId!,
  };
  return [
    for (final r in rows)
      RepaymentLine(
        row: r,
        remainingAfter: after[r.id] ?? position.remaining,
        accountName: r.accountId == null ? null : accountNames[r.accountId],
        isReversal: r.reversesId != null,
        isReversed: reversed.contains(r.id),
        isCorrection: r.supersedesId != null,
      ),
  ];
}
