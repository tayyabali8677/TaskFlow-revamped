/// The balance the chosen account would have once the transaction is saved.
///
/// It is computed from the account's derived balance, so it can be unavailable
/// (never shown as zero). A result below zero is a warning, not a block: cash
/// tracking is approximate (decision D-15).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../balance_view.dart';
import '../currency_context.dart';
import 'transaction_draft.dart';

class BalancePreview extends StatelessWidget {
  const BalancePreview({
    super.key,
    required this.current,
    required this.type,
    required this.amount,
    required this.accountId,
    this.original,
  });

  /// The chosen account's balance now.
  final AsyncValue<Money> current;
  final EntryType type;

  /// The valid typed amount, or null.
  final Money? amount;
  final String accountId;
  final TransactionOriginal? original;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);

    final now = current.hasError ? null : current.value;
    final after = now == null
        ? null
        : previewBalance(
            current: now,
            type: type,
            amount: amount,
            original: original,
            accountId: accountId,
          );

    final Widget figure;
    if (current.hasError || now == null) {
      figure = BalanceView(balance: current, compact: false);
    } else {
      figure = MoneyText(
        after ?? now,
        color: (after ?? now).isNegative ? c.dangerText : null,
        style: theme.textTheme.titleMedium,
      );
    }

    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            after == null ? l10n.fformPreviewNow : l10n.fformPreviewAfter,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
          figure,
          if (after != null && after.isNegative)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: TfValidationMessage(
                kind: TfValidationKind.warning,
                message: l10n.fformPreviewBelowZero,
              ),
            ),
        ],
      ),
    );
  }
}
