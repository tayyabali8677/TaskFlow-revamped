/// How a transaction counts toward spending and income totals.
///
/// Budgets, statements and analytics must all give the same answer for "how
/// much was spent", so the rule lives here once.
///
/// - A live **expense** counts as spending by its amount.
/// - A live **reversal of an expense** (a refund: an income-typed entry whose
///   `reversesId` is set) counts as negative spending in the month it is
///   dated, so a refund lowers that month's spending and the original and its
///   reversal net to zero over time.
/// - A live **income** counts as income, and a live **reversal of an income**
///   (an expense-typed entry with `reversesId`) as negative income.
/// - Superseded and voided entries count as nothing.
///
/// Because a reversal flips the type of what it reverses, "income with
/// `reversesId`" can only be the reversal of an expense.
library;

import '../value_objects/money.dart';
import 'ledger_record.dart';

abstract final class CategoryFlow {
  /// This entry's contribution to spending: positive for an expense,
  /// negative for the reversal of one, zero otherwise, and zero for an entry
  /// that is voided or superseded.
  static Money spending(LedgerEntry entry) => entry.countsTowardBalance
      ? spendingIgnoringLifecycle(entry)
      : Money.zero(entry.amount.currency);

  /// This entry's contribution to income: positive for an income, negative
  /// for the reversal of one, zero otherwise, and zero for an entry that is
  /// voided or superseded.
  static Money income(LedgerEntry entry) => entry.countsTowardBalance
      ? incomeIgnoringLifecycle(entry)
      : Money.zero(entry.amount.currency);

  /// As [spending] but without looking at voided or superseded state. For
  /// the as-recorded statement, which decides for itself what counted at the
  /// time.
  static Money spendingIgnoringLifecycle(LedgerEntry entry) {
    if (entry.type == EntryType.expense && !entry.isReversal) {
      return entry.amount;
    }
    if (entry.type == EntryType.income && entry.isReversal) {
      return -entry.amount;
    }
    return Money.zero(entry.amount.currency);
  }

  /// As [income] but ignoring voided or superseded state.
  static Money incomeIgnoringLifecycle(LedgerEntry entry) {
    if (entry.type == EntryType.income && !entry.isReversal) {
      return entry.amount;
    }
    if (entry.type == EntryType.expense && entry.isReversal) {
      return -entry.amount;
    }
    return Money.zero(entry.amount.currency);
  }
}
