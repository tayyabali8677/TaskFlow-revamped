/// The overflow menu of a debt, shared by the list and the detail screen.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'debt_actions.dart';
import 'debts_model.dart';

List<TfMenuEntry> debtMenu(
  BuildContext context,
  DebtActions actions,
  DebtItem item,
) {
  final l10n = context.l10n;
  final hasRepayments = item.position.repaymentCount > 0;
  return [
    TfMenuItem(
      label: l10n.fdebtMenuEdit,
      icon: TfIcons.edit,
      onSelected: () => actions.edit(item.row),
    ),
    TfMenuItem(
      label: item.row.settledAt != null
          ? l10n.fdebtMenuReopen
          : l10n.fdebtMenuSettle,
      icon: TfIcons.check,
      onSelected: () =>
          actions.setSettled(item, settled: item.row.settledAt == null),
    ),
    if (item.isLent && !item.settled)
      TfMenuItem(
        label: l10n.fdebtMenuReminder,
        icon: TfIcons.reminder,
        onSelected: () => actions.copyReminder(item),
      ),
    const TfMenuDivider(),
    TfMenuItem(
      label: l10n.fdebtMenuDelete,
      icon: TfIcons.delete,
      destructive: true,
      disabledReason: hasRepayments ? l10n.fdebtDeleteBlocked : null,
      onSelected: hasRepayments ? null : () => actions.delete(item),
    ),
  ];
}
