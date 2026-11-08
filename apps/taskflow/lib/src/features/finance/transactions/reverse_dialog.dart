/// Reverse (refund) a transaction.
///
/// A reversal is its own dated record: an opposite entry that cancels the
/// original when the money really came back. Both stay in history, linked.
/// It is not an edit and not a delete, so the dialog says what it will do
/// before it does it.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';

/// What the person chose in the reverse dialog.
final class ReverseChoice {
  const ReverseChoice(this.on, this.note);

  final LocalDate on;

  /// The words on the refund row, or null for the default.
  final String? note;
}

/// Asks to reverse a record. The caller words it ([title], [message],
/// [confirmLabel]: a refund of a transaction and a bounced transfer say
/// different things). [withNote] offers a note for the refund row. Resolves
/// with the choice, or null when they cancel.
Future<ReverseChoice?> showReverseDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  required LocalDate today,
  bool withNote = true,
}) =>
    showTfDialog<ReverseChoice>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _ReverseDialog(
        title: title,
        message: message,
        confirmLabel: confirmLabel,
        today: today,
        withNote: withNote,
      ),
    );

class _ReverseDialog extends StatefulWidget {
  const _ReverseDialog({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.today,
    required this.withNote,
  });

  final String title;
  final String message;
  final String confirmLabel;
  final LocalDate today;
  final bool withNote;

  @override
  State<_ReverseDialog> createState() => _ReverseDialogState();
}

class _ReverseDialogState extends State<_ReverseDialog> {
  late LocalDate _date = widget.today;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _confirm() {
    final note = _note.text.trim();
    Navigator.of(context).pop(ReverseChoice(_date, note.isEmpty ? null : note));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: widget.title,
      message: widget.message,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.ftxReverseDate,
            child: TfDateField(
              value: toTfDate(_date),
              displayText: dateText(context, _date),
              semanticLabel: l10n.ftxReverseDate,
              labels: datePickerLabels(context),
              today: tfToday(widget.today),
              reserveErrorSpace: false,
              onChanged: (d) {
                final next = fromTfDate(d);
                if (next != null) setState(() => _date = next);
              },
            ),
          ),
          if (widget.withNote)
            TfFormField(
              label: l10n.ftxReverseNote,
              markerText: l10n.ftxOptional,
              child: TfTextField(
                controller: _note,
                semanticLabel: l10n.ftxReverseNote,
                reserveErrorSpace: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _confirm(),
              ),
            ),
        ],
      ),
      actions: [
        TfButton.secondary(
          label: l10n.ftxCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: widget.confirmLabel,
          autofocus: !widget.withNote,
          onPressed: _confirm,
        ),
      ],
    );
  }
}
