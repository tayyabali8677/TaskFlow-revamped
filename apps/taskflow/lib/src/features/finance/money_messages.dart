/// Plain-language messages for what the finance logic refuses, and the one way
/// a ledger write reports its outcome.
///
/// A repository refuses a write that would store an invalid ledger state (a
/// second refund of the same record, a correction of a voided one, an amount in
/// the wrong currency). The refusal is typed (`LedgerRuleViolation`); here it
/// becomes a sentence a person can act on. Nothing else is ever shown from an
/// exception: an unexpected failure is reported to the error log and the person
/// sees the generic "could not be saved" line.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../l10n/l10n.dart';
import 'money_entry.dart';

/// The sentence for a typed amount that is not acceptable.
String amountProblemText(
  AppLocalizations l10n,
  AmountProblem problem,
  Currency currency,
) =>
    switch (problem) {
      AmountProblem.empty => l10n.finAmountEmpty,
      AmountProblem.notANumber => l10n.finAmountNotANumber,
      AmountProblem.tooManyDecimals =>
        l10n.finAmountTooManyDecimals(currency.code, currency.decimals),
      AmountProblem.badGrouping => l10n.finAmountBadGrouping,
      AmountProblem.tooLarge => l10n.finAmountTooLarge,
      AmountProblem.wrongCurrency => l10n.finAmountWrongCurrency,
      AmountProblem.zero => l10n.finAmountZero,
      AmountProblem.negative => l10n.finAmountNegative,
    };

/// The sentence for a rule a repository refused to break.
String ledgerRuleMessage(AppLocalizations l10n, LedgerRule rule) =>
    switch (rule) {
      LedgerRule.notFound => l10n.finRuleNotFound,
      LedgerRule.voided => l10n.finRuleVoided,
      LedgerRule.superseded => l10n.finRuleSuperseded,
      LedgerRule.reversalOfReversal => l10n.finRuleReversalOfReversal,
      LedgerRule.alreadyReversed => l10n.finRuleAlreadyReversed,
      LedgerRule.hasLiveReversal => l10n.finRuleHasLiveReversal,
      LedgerRule.reversalOrphan => l10n.finRuleReversalOrphan,
      LedgerRule.unknownAccount => l10n.finRuleUnknownAccount,
      LedgerRule.unknownGoal => l10n.finRuleUnknownGoal,
      LedgerRule.unknownDebt => l10n.finRuleUnknownDebt,
      LedgerRule.unknownCategory => l10n.finRuleUnknownCategory,
      LedgerRule.invalid => l10n.finRuleInvalid,
      LedgerRule.currencyMismatch => l10n.finRuleCurrencyMismatch,
      LedgerRule.noChange => l10n.finRuleNoChange,
      LedgerRule.overpayment => l10n.finRuleOverpayment,
      LedgerRule.accountInUse => l10n.finRuleAccountInUse,
      LedgerRule.notCurrent => l10n.finRuleNotCurrent,
    };

/// How a ledger write ended.
sealed class WriteOutcome<T> {
  const WriteOutcome();
}

/// The write happened; [value] is what the repository returned.
final class WriteDone<T> extends WriteOutcome<T> {
  const WriteDone(this.value);
  final T value;
}

/// A repository refused the write (a rule). [message] says why in plain
/// words. Nothing was written.
final class WriteRefused<T> extends WriteOutcome<T> {
  const WriteRefused(this.rule, this.message);
  final LedgerRule rule;
  final String message;
}

/// The write failed for another reason (reported to the error log). Nothing
/// was written as far as the caller can tell.
final class WriteFailed<T> extends WriteOutcome<T> {
  const WriteFailed();
}

/// Runs [write], turning a rule refusal into a message and anything else into
/// a reported failure. Never rethrows, so a screen can keep a typed amount on
/// screen whatever happens.
Future<WriteOutcome<T>> attemptWrite<T>(
  WidgetRef ref,
  AppLocalizations l10n,
  Future<T> Function() write, {
  String where = 'finance.write',
}) async {
  final reporter = ref.read(errorReporterProvider);
  try {
    return WriteDone(await write());
  } on LedgerRuleViolation catch (e) {
    return WriteRefused(e.rule, ledgerRuleMessage(l10n, e.rule));
  } on DeleteRestrictedException {
    return WriteRefused(
      LedgerRule.accountInUse,
      l10n.finRuleDeleteRestricted,
    );
  } catch (error, stack) {
    reporter.report(error, stack, where: where);
    return const WriteFailed();
  }
}

/// Shows the plain message of a refused or failed [outcome] as an error toast
/// and returns whether the write [outcome] is a success.
bool toastIfNotDone<T>(BuildContext context, WriteOutcome<T> outcome) {
  if (outcome is WriteDone<T>) return true;
  final l10n = context.l10n;
  final message = switch (outcome) {
    WriteRefused<T>(:final message) => message,
    _ => l10n.errorWriteFailed,
  };
  TfOverlayScope.maybeOf(context)?.showToast(
    TfToastData(
      message: message,
      dismissLabel: l10n.commonDismiss,
      kind: TfToastKind.error,
    ),
  );
  return false;
}
