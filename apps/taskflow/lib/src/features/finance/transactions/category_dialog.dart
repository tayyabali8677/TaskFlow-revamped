/// Choose the category to give a set of selected transactions (bulk
/// recategorise). Changing a category is an annotation: it writes no
/// supersession row and no history entry.
library;

import 'package:flutter/material.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// Asks which of [categories] to give [count] transactions. Resolves with the
/// category id, or null when they cancel.
Future<String?> showCategoryDialog(
  BuildContext context, {
  required int count,
  required List<FinanceCategoryRow> categories,
}) =>
    showTfDialog<String>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _CategoryDialog(count: count, categories: categories),
    );

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({required this.count, required this.categories});

  final int count;
  final List<FinanceCategoryRow> categories;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: l10n.ftxRecategoriseTitle(widget.count),
      message: l10n.ftxRecategoriseBody,
      body: TfSelect<String>(
        options: [
          for (final c in widget.categories)
            TfSelectOption(value: c.id, label: c.name),
        ],
        value: _chosen,
        semanticLabel: l10n.ftxFilterCategory,
        sheetTitle: l10n.ftxFilterCategory,
        hintText: l10n.ftxRecategoriseHint,
        emptyMessage: l10n.ftxRecategoriseEmpty,
        reserveErrorSpace: false,
        onChanged: (v) => setState(() => _chosen = v),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.ftxCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.ftxRecategoriseConfirm,
          disabledReason: l10n.ftxRecategoriseHint,
          onPressed:
              _chosen == null ? null : () => Navigator.of(context).pop(_chosen),
        ),
      ],
    );
  }
}
