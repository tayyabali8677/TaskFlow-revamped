/// Confirm copying last month's limits into the month on screen (O-20).
///
/// It says exactly which limits will be written, and that a category that has
/// its own limit this month is left alone.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// Most limits the dialog lists before "and N more".
const int copyForwardListed = 6;

/// Asks to write [preview] into [to]. Resolves true to go ahead. [nameOf]
/// turns a category id into the name shown.
Future<bool> confirmCopyForward(
  BuildContext context, {
  required List<BudgetRow> preview,
  required LocalMonth from,
  required LocalMonth to,
  required String Function(String categoryId) nameOf,
}) async {
  final result = await showTfDialog<bool>(
    context,
    barrierDismissible: true,
    barrierLabel: context.l10n.commonClose,
    builder: (_) => _CopyForwardDialog(
      preview: preview,
      from: from,
      to: to,
      nameOf: nameOf,
    ),
  );
  return result ?? false;
}

class _CopyForwardDialog extends StatelessWidget {
  const _CopyForwardDialog({
    required this.preview,
    required this.from,
    required this.to,
    required this.nameOf,
  });

  final List<BudgetRow> preview;
  final LocalMonth from;
  final LocalMonth to;
  final String Function(String) nameOf;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fromName = l10n.fcomMonthName(DateTime(from.year, from.month));
    final toName = l10n.fcomMonthName(DateTime(to.year, to.month));
    final theme = Theme.of(context);
    if (preview.isEmpty) {
      return TfDialog(
        title: l10n.fbudCopyTitle(toName),
        message: l10n.fbudCopyNothing(fromName, toName),
        actions: [
          TfButton.primary(
            label: l10n.fbudCopyClose,
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      );
    }
    final shown = preview.take(copyForwardListed).toList();
    return TfDialog(
      title: l10n.fbudCopyTitle(toName),
      message: l10n.fbudCopyBody(preview.length, fromName, toName),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in shown)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s2),
              child: Text(
                l10n.fbudCopyLine(nameOf(r.categoryId), r.limit.format()),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          if (preview.length > shown.length)
            Text(
              l10n.fbudCopyMore(preview.length - shown.length),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
      actions: [
        TfButton.secondary(
          label: l10n.fbudCancel,
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        TfButton.primary(
          label: l10n.fbudCopyConfirm,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
  }
}
