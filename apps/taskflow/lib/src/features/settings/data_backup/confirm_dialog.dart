/// Confirmation dialogs (OVR O-01 confirm, O-02 destructive, O-03 typed).
///
/// One widget with three strengths:
///
/// * plain: question, Cancel, confirm;
/// * [ConfirmDialog.requiredPhrase]: the confirm button stays disabled, with a
///   stated reason, until the owner types the phrase (restore);
/// * [ConfirmDialog.acknowledgement]: the confirm button stays disabled until a
///   box is ticked (the reconciliation override).
///
/// Cancel is always the first, never-destructive action. Content scrolls, so a
/// 360x640 window at 2x text never overflows.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

/// Shows a [ConfirmDialog]; true only when the owner confirmed.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  bool destructive = false,
  List<String> extraParagraphs = const [],
  String? requiredPhrase,
  String? phrasePrompt,
  String? acknowledgement,
  String? disabledReason,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => ConfirmDialog(
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      destructive: destructive,
      extraParagraphs: extraParagraphs,
      requiredPhrase: requiredPhrase,
      phrasePrompt: phrasePrompt,
      acknowledgement: acknowledgement,
      disabledReason: disabledReason,
    ),
  );
  return result ?? false;
}

class ConfirmDialog extends StatefulWidget {
  const ConfirmDialog({
    super.key,
    required this.title,
    required this.body,
    required this.confirmLabel,
    this.destructive = false,
    this.extraParagraphs = const [],
    this.requiredPhrase,
    this.phrasePrompt,
    this.acknowledgement,
    this.disabledReason,
  });

  final String title;
  final String body;
  final String confirmLabel;
  final bool destructive;
  final List<String> extraParagraphs;

  /// Compared trimmed and case-insensitively.
  final String? requiredPhrase;
  final String? phrasePrompt;
  final String? acknowledgement;
  final String? disabledReason;

  @override
  State<ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<ConfirmDialog> {
  final TextEditingController _typed = TextEditingController();
  bool _acknowledged = false;

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  bool get _ready {
    final phrase = widget.requiredPhrase;
    if (phrase != null &&
        _typed.text.trim().toLowerCase() != phrase.toLowerCase()) {
      return false;
    }
    if (widget.acknowledgement != null && !_acknowledged) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final confirm = _ready ? () => Navigator.of(context).pop(true) : null;
    final reason = confirm == null ? widget.disabledReason : null;
    return AlertDialog(
      backgroundColor: c.surface,
      scrollable: true,
      title: Text(widget.title, style: theme.textTheme.titleLarge),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.body, style: theme.textTheme.bodyLarge),
            for (final p in widget.extraParagraphs) ...[
              const SizedBox(height: TfSpacing.s4),
              Text(p, style: theme.textTheme.bodyMedium),
            ],
            if (widget.requiredPhrase != null) ...[
              const SizedBox(height: TfSpacing.s5),
              Text(widget.phrasePrompt ?? '',
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: TfSpacing.s3),
              TfTextField(
                controller: _typed,
                semanticLabel: widget.phrasePrompt,
                autofocus: true,
                reserveErrorSpace: false,
                onChanged: (_) => setState(() {}),
              ),
            ],
            if (widget.acknowledgement != null) ...[
              const SizedBox(height: TfSpacing.s5),
              TfCheckbox(
                value: _acknowledged,
                label: widget.acknowledgement!,
                onChanged: (v) => setState(() => _acknowledged = v ?? false),
              ),
            ],
          ],
        ),
      ),
      actionsOverflowButtonSpacing: TfSpacing.s3,
      actions: [
        TfButton.tertiary(
          label: l10n.dialogCancel,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        if (widget.destructive)
          TfButton.destructive(
            label: widget.confirmLabel,
            onPressed: confirm,
            disabledReason: reason,
          )
        else
          TfButton.primary(
            label: widget.confirmLabel,
            onPressed: confirm,
            disabledReason: reason,
          ),
      ],
    );
  }
}
