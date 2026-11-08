/// The history of one category's budget: for each of the last months, the limit
/// that applied (and where it came from) against what was spent.
///
/// Every figure is derived; the same numbers are the text of each row, so
/// nothing depends on a picture.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'budget_labels.dart';
import 'budgets_providers.dart';

Future<void> showBudgetHistory(
  BuildContext context, {
  required String categoryId,
  required String categoryName,
}) =>
    showTfDialog<void>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _HistoryDialog(
        categoryId: categoryId,
        categoryName: categoryName,
      ),
    );

class _HistoryDialog extends ConsumerWidget {
  const _HistoryDialog({required this.categoryId, required this.categoryName});

  final String categoryId;
  final String categoryName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final history = ref.watch(categoryHistoryProvider(categoryId));
    Widget body;
    if (history.hasError) {
      body = Text(
        l10n.fbudHistoryError,
        style: theme.textTheme.bodyMedium?.copyWith(color: c.dangerText),
      );
    } else if (history.value == null) {
      body = TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: const TfSkeletonBlock(width: 200, height: 18),
      );
    } else {
      body = SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final h in history.value!)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: Semantics(
                  container: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.fcomMonthName(
                          DateTime(h.month.year, h.month.month),
                        ),
                        style: theme.textTheme.titleSmall,
                      ),
                      Text(
                        '${budgetStateLabel(l10n, h.status.state)}. '
                        '${budgetAmountsLine(l10n, h.status)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      if (h.status.inheritedFrom != null)
                        Text(
                          l10n.fbudInheritedFrom(
                            DateTime(
                              h.status.inheritedFrom!.year,
                              h.status.inheritedFrom!.month,
                            ),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }
    return TfDialog(
      title: l10n.fbudHistoryTitle(categoryName),
      body: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 360),
        child: body,
      ),
      actions: [
        TfButton.primary(
          label: l10n.fbudHistoryClose,
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
