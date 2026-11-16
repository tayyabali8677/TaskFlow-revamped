/// The words of the printed statement (S-68), in the person's language, and
/// the number format that writes its figures. The same strings the screen
/// uses, so a PDF reads like the screen.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../../l10n/l10n.dart';

StatementLabels buildStatementLabels(
  AppLocalizations l10n,
  TfLocaleFormat format,
) =>
    StatementLabels(
      format: format,
      title: l10n.stmtPrintTitle,
      account: l10n.stmtAccountLabel,
      period: l10n.stmtPrintPeriod,
      generated: l10n.printLblGenerated,
      opening: l10n.stmtOpening,
      closing: l10n.stmtClosing,
      moneyIn: l10n.stmtMoneyIn,
      moneyOut: l10n.stmtMoneyOut,
      columnDate: l10n.stmtColDate,
      columnDescription: l10n.stmtColDescription,
      columnCategory: l10n.stmtColCategory,
      columnChange: l10n.stmtColChange,
      columnBalance: l10n.stmtColBalance,
      uncategorised: l10n.stmtUncategorised,
      transfer: l10n.stmtKindTransfer,
      contribution: l10n.stmtKindContribution,
      repayment: l10n.stmtKindRepayment,
      edited: l10n.stmtEdited,
      reversal: l10n.stmtReversal,
      noTransactions: l10n.stmtEmptyTitle,
      byCategory: l10n.stmtByCategory,
      leftOut: l10n.stmtLeftOut,
      basisCurrent: l10n.stmtPrintBasisCurrent,
      basisRecorded: l10n.stmtPrintBasisRecorded,
      correctedLater: l10n.stmtCorrectedLater,
      voidedLater: l10n.stmtVoidedLater,
      comparison: l10n.stmtPrintComparison,
      columnDifference: l10n.stmtPrintDifference,
      enteredLater: l10n.stmtEnteredLater,
    );
