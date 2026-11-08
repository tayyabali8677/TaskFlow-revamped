/// Delete (void) one transaction, or several.
///
/// A ledger fact is never erased. "Delete" voids it: it stops counting toward
/// every balance and total, and it stays in history where it can be restored.
/// The copy says exactly that, so the person is not told a lie in either
/// direction (nothing is destroyed, and it is not still counted).
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// What the person chose in the void dialog: [reason] is null when left blank.
final class VoidChoice {
  const VoidChoice(this.reason);
  final String? reason;
}

/// Asks to void [count] transactions. For one, [summary] names it. Resolves
/// with the choice, or null when they cancel.
Future<VoidChoice?> showVoidDialog(
  BuildContext context, {
  required int count,
  String? summary,
  bool transfer = false,
}) =>
    showTfDialog<VoidChoice>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _VoidDialog(
        count: count,
        summary: summary,
        transfer: transfer,
      ),
    );

class _VoidDialog extends StatefulWidget {
  const _VoidDialog({
    required this.count,
    required this.summary,
    required this.transfer,
  });

  final int count;
  final String? summary;
  final bool transfer;

  @override
  State<_VoidDialog> createState() => _VoidDialogState();
}

class _VoidDialogState extends State<_VoidDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _reason.text.trim();
    Navigator.of(context).pop(VoidChoice(text.isEmpty ? null : text));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final single = widget.count == 1;
    return TfDialog(
      title: widget.transfer
          ? l10n.fxferVoidTitle
          : single
              ? l10n.ftxVoidTitle
              : l10n.ftxVoidTitleMany(widget.count),
      message: widget.transfer
          ? l10n.fxferVoidBody(widget.summary ?? '')
          : single
              ? l10n.ftxVoidBody(widget.summary ?? '')
              : l10n.ftxVoidBodyMany(widget.count),
      body: TfFormField(
        label: l10n.ftxVoidReason,
        markerText: l10n.ftxOptional,
        child: TfTextField(
          controller: _reason,
          semanticLabel: l10n.ftxVoidReason,
          reserveErrorSpace: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _confirm(),
        ),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.ftxCancel,
          autofocus: true,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.destructive(
          label: l10n.ftxVoidConfirm,
          onPressed: _confirm,
        ),
      ],
    );
  }
}
