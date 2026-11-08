/// The small marks on a transaction row: edited, refund, refunded, receipt.
///
/// Each mark that stands for a link (history, the other side of a refund) is a
/// button that opens the history, and every mark is spoken, so a row never
/// relies on colour or an icon alone.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'transactions_model.dart';

class TxIndicators extends StatelessWidget {
  const TxIndicators({super.key, required this.item, required this.onHistory});

  final TxItem item;

  /// Opens the history of the row.
  final VoidCallback onHistory;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final marks = <Widget>[
      if (item.edited)
        TxMark(
          key: ValueKey('edited-${item.id}'),
          label: l10n.ftxTagEdited,
          hint: l10n.ftxTagEditedHint,
          onTap: onHistory,
        ),
      if (item.isReversal)
        TxMark(
          key: ValueKey('refund-${item.id}'),
          label: l10n.ftxTagRefund,
          hint: l10n.ftxTagRefundHint,
          onTap: onHistory,
        ),
      if (item.isReversed)
        TxMark(
          key: ValueKey('refunded-${item.id}'),
          label: l10n.ftxTagRefunded,
          hint: l10n.ftxTagRefundedHint,
          onTap: onHistory,
        ),
      if (item.hasReceipt)
        Semantics(
          label: l10n.ftxTagReceipt,
          child: ExcludeSemantics(
            child: Icon(
              Icons.attach_file,
              size: 16,
              color: TfColorSet.of(context).textSecondary,
            ),
          ),
        ),
    ];
    if (marks.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: marks,
    );
  }
}

/// One mark of a row; a button when it links somewhere.
class TxMark extends StatelessWidget {
  const TxMark({
    super.key,
    required this.label,
    required this.hint,
    required this.onTap,
  });

  final String label;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final touch = tfIsTouchPlatform(context);
    return Semantics(
      button: true,
      label: label,
      hint: hint,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TfRadius.sm),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: touch ? 40 : 24),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s2),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: c.infoText,
                      decoration: TextDecoration.underline,
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
