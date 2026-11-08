/// What a finance repository refuses, and what it warns about.
///
/// Every write to a ledger table goes through the domain's `Ledger` records
/// (`LedgerEntry`, `Transfer`, `SavingsContribution`, `DebtRepayment`), which
/// own the lifecycle rules, and then through the guards in this package for the
/// rules only a repository can check (it can see the other rows). A rule that is
/// broken throws a [LedgerRuleViolation] BEFORE anything is written, so an
/// invalid state cannot be stored.
///
/// Warnings are data, never exceptions (decision D-15): spending more than an
/// account holds is allowed and flagged, because refusing a real purchase would
/// make the app disagree with the world.
library;

import 'package:tf_domain/tf_domain.dart';

/// Which rule a write broke.
enum LedgerRule {
  /// The record (or its parent) does not exist or is deleted.
  notFound,

  /// The record is voided: it cannot be corrected or reversed. Un-void it
  /// first.
  voided,

  /// The record was already corrected (or lost a concurrent correction): the
  /// current version is the one to correct, reverse or void.
  superseded,

  /// The record is itself a reversal: reversing it would flip the type back
  /// and be read the wrong way round. Record a new entry instead.
  reversalOfReversal,

  /// The record already has a live reversal. A second live reversal would
  /// double-count a refund.
  alreadyReversed,

  /// The record has a live reversal: voiding or correcting it would leave the
  /// reversal counting against nothing. Void the reversal first.
  hasLiveReversal,

  /// Un-voiding this reversal would count it against an original that is
  /// voided, or beside another live reversal of the same original.
  reversalOrphan,

  /// The account does not exist (or is deleted).
  unknownAccount,

  /// The savings goal does not exist (or is deleted).
  unknownGoal,

  /// The debt does not exist (or is deleted). A repayment without its debt has
  /// no direction, so it could not be counted.
  unknownDebt,

  /// The category does not exist (or is deleted).
  unknownCategory,

  /// An amount, currency or date is not allowed by the record's rules.
  invalid,

  /// The currency of the record is not the currency of the account, goal or
  /// debt it names. Amounts are never converted implicitly.
  currencyMismatch,

  /// A correction that changes nothing money-bearing.
  noChange,

  /// A repayment larger than what is left, without the explicit allowance.
  overpayment,

  /// The change is not allowed once the account has ledger rows.
  accountInUse,

  /// An annotation edit on a row that is no longer current.
  notCurrent,
}

/// A write was refused because it would store an invalid ledger state.
class LedgerRuleViolation implements Exception {
  const LedgerRuleViolation(this.rule, this.message);

  final LedgerRule rule;
  final String message;

  @override
  String toString() => 'LedgerRuleViolation(${rule.name}): $message';
}

/// A repayment that is larger than what is still owed.
final class OverpaymentException extends LedgerRuleViolation {
  const OverpaymentException({
    required this.debtId,
    required this.remaining,
    required this.overpaidBy,
  }) : super(
          LedgerRule.overpayment,
          'the repayment exceeds what is left of the debt',
        );

  final String debtId;
  final Money remaining;
  final Money overpaidBy;
}

/// The balance an account would be left with is below zero.
final class OverdrawWarning {
  const OverdrawWarning({required this.accountId, required this.balanceAfter});

  final String accountId;
  final Money balanceAfter;

  @override
  String toString() =>
      'OverdrawWarning($accountId -> ${balanceAfter.format()})';
}

/// Refuses an amount whose magnitude is beyond [Money.maxMinorUnits] (2^53-1).
///
/// A balance is a sum of many amounts. Money itself does not check its
/// arithmetic, so a few amounts near the 64-bit limit wrap to a negative
/// balance, and on the web every integer above 2^53 is already rounded.
/// Typed input is capped at the same bound by `Money.parse`; this makes the
/// repository API agree, so no stored amount can make a sum unsafe.
void requireSafeAmount(Money amount, [String what = 'the amount']) {
  if (amount.minorUnits > Money.maxMinorUnits ||
      amount.minorUnits < -Money.maxMinorUnits) {
    throw LedgerRuleViolation(LedgerRule.invalid,
        '$what is beyond ${Money.maxMinorUnits} minor units');
  }
}

/// A written row together with the warnings the write raised.
final class Written<T> {
  const Written(this.row, [this.warnings = const []]);

  final T row;
  final List<OverdrawWarning> warnings;
}
