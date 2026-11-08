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
