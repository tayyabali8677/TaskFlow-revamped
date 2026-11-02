/// Reconciling an account's computed balance with a stated real balance
/// (S-61 "reconcile").
///
/// The computed balance is derived from the ledger. The stated balance is what
/// the bank or wallet says. The two are compared, and any difference is
/// **reported, never absorbed**: the user decides whether a missing
/// transaction, a typo or a correction explains it. Nothing here writes a
/// record.
library;

import '../value_objects/money.dart';
import 'ledger_record.dart';

final class ReconciliationResult {
  const ReconciliationResult({
    required this.computed,
    required this.stated,
    required this.difference,
  });

  /// The balance the ledger derives.
  final Money computed;

  /// The balance the user says the account really holds.
  final Money stated;

  /// `stated - computed`. Positive: the real account holds more than the
  /// ledger says (income or a deposit is missing, or an expense was
  /// overstated). Negative: it holds less.
  final Money difference;

  bool get isReconciled => difference.isZero;

  /// The single transaction that would close the gap: an income when the real
  /// balance is higher, an expense when it is lower. Null when reconciled.
  /// This is a suggestion for the user to review, not something to write
  /// automatically.
  ({EntryType type, Money amount})? get suggestedAdjustment {
    if (isReconciled) return null;
    return (
      type: difference.isPositive ? EntryType.income : EntryType.expense,
      amount: difference.abs,
    );
  }
}

abstract final class AccountReconciliation {
  /// Compares [computed] with [stated]. Both must be in the same currency.
  static ReconciliationResult compare(Money computed, Money stated) =>
      ReconciliationResult(
        computed: computed,
        stated: stated,
        difference: stated - computed,
      );
}
