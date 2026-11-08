/// A void dialog for a ledger record that is not a transaction or a transfer (a
/// savings contribution, a debt repayment). The caller words it, so the copy
/// says exactly what happens to that kind of record: it stops counting, and
/// stays in history where it can be restored. Reverse uses the shared reverse
/// dialog of the transactions screen.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../transactions/void_dialog.dart' show VoidChoice;

/// Asks to void one record. Resolves with the choice (reason may be null) or
/// null when they cancel.
Future<VoidChoice?> showRecordVoidDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  required String reasonLabel,
  required String optionalLabel,
}) =>
    showTfDialog<VoidChoice>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _RecordVoidDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        cancelLabel: cancelLabel,
        reasonLabel: reasonLabel,
        optionalLabel: optionalLabel,
      ),
    );

class _RecordVoidDialog extends StatefulWidget {
  const _RecordVoidDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.reasonLabel,
    required this.optionalLabel,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final String cancelLabel;
  final String reasonLabel;
  final String optionalLabel;

  @override
  State<_RecordVoidDialog> createState() => _RecordVoidDialogState();
}

class _RecordVoidDialogState extends State<_RecordVoidDialog> {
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
  Widget build(BuildContext context) => TfDialog(
        title: widget.title,
        message: widget.message,
        body: TfFormField(
          label: widget.reasonLabel,
          markerText: widget.optionalLabel,
          child: TfTextField(
            controller: _reason,
            semanticLabel: widget.reasonLabel,
            reserveErrorSpace: false,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _confirm(),
          ),
        ),
        actions: [
          TfButton.secondary(
            label: widget.cancelLabel,
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
          TfButton.destructive(
            label: widget.confirmLabel,
            onPressed: _confirm,
          ),
        ],
      );
}

/// A plain yes/no confirmation. Resolves true on the confirm button.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required String cancelLabel,
  bool destructive = false,
}) async {
  final result = await showTfDialog<bool>(
    context,
    barrierDismissible: true,
    barrierLabel: context.l10n.commonClose,
    builder: (ctx) => TfDialog(
      title: title,
      message: message,
      actions: [
        TfButton.secondary(
          label: cancelLabel,
          autofocus: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        destructive
            ? TfButton.destructive(
                label: confirmLabel,
                onPressed: () => Navigator.of(ctx).pop(true),
              )
            : TfButton.primary(
                label: confirmLabel,
                onPressed: () => Navigator.of(ctx).pop(true),
              ),
      ],
    ),
  );
  return result ?? false;
}
