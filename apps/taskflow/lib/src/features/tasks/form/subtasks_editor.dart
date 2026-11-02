/// Inline subtasks of the task form: add, rename, toggle, reorder, delete.
/// Reordering uses up/down buttons, which is also the tap alternative to
/// dragging (03 section 7.1).
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'form_labels.dart';
import 'task_form_controller.dart';
import 'task_form_values.dart';

class SubtasksEditor extends StatefulWidget {
  const SubtasksEditor({super.key, required this.controller});

  final TaskFormController controller;

  @override
  State<SubtasksEditor> createState() => _SubtasksEditorState();
}

class _SubtasksEditorState extends State<SubtasksEditor> {
  final _add = TextEditingController();
  final _addFocus = FocusNode();

  @override
  void dispose() {
    _add.dispose();
    _addFocus.dispose();
    super.dispose();
  }

  void _commitAdd() {
    final text = _add.text.trim();
    if (text.isEmpty) return;
    widget.controller.addSubtask(text);
    _add.clear();
    _addFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = widget.controller;
    final items = c.values.subtasks;
    final errors = c.errors.subtasks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++)
          _SubtaskRow(
            key: ValueKey('subtask-${items[i].key}'),
            item: items[i],
            error: errors[items[i].key] == null
                ? null
                : l10n.taskFormErrSubtaskTooLong(subtaskTitleMaxLength),
            onTitle: (t) => c.renameSubtask(items[i].key, t),
            onDone: (d) => c.toggleSubtask(items[i].key, d),
            onRemove: () => c.removeSubtask(items[i].key),
            onUp: i == 0 ? null : () => c.moveSubtask(items[i].key, -1),
            onDown: i == items.length - 1
                ? null
                : () => c.moveSubtask(items[i].key, 1),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TfTextField(
                key: const ValueKey('subtask-add-field'),
                controller: _add,
                focusNode: _addFocus,
                hintText: l10n.taskFormSubtaskHint,
                semanticLabel: l10n.taskFormSubtaskHint,
                reserveErrorSpace: false,
                textInputAction: TextInputAction.done,
                inputFormatters: titleFormatters,
                contentDirection: true,
                foldPastedLineBreaks: true,
                onSubmitted: (_) => _commitAdd(),
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            TfButton.secondary(
              key: const ValueKey('subtask-add-button'),
              label: l10n.taskFormSubtaskAdd,
              onPressed: _commitAdd,
            ),
          ],
        ),
      ],
    );
  }
}

class _SubtaskRow extends StatefulWidget {
  const _SubtaskRow({
    super.key,
    required this.item,
    required this.error,
    required this.onTitle,
    required this.onDone,
    required this.onRemove,
    required this.onUp,
    required this.onDown,
  });

  final SubtaskItem item;
  final String? error;
  final ValueChanged<String> onTitle;
  final ValueChanged<bool> onDone;
  final VoidCallback onRemove;
  final VoidCallback? onUp;
  final VoidCallback? onDown;

  @override
  State<_SubtaskRow> createState() => _SubtaskRowState();
}

class _SubtaskRowState extends State<_SubtaskRow> {
  late final TextEditingController _text =
      TextEditingController(text: widget.item.title);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TfCheckboxBare(
            value: widget.item.done,
            onChanged: widget.onDone,
            semanticLabel: l10n.taskFormSubtaskDone,
          ),
          Expanded(
            child: TfTextField(
              controller: _text,
              semanticLabel: l10n.taskFormSubtaskTitle,
              errorText: widget.error,
              reserveErrorSpace: false,
              inputFormatters: titleFormatters,
              contentDirection: true,
              foldPastedLineBreaks: true,
              onChanged: widget.onTitle,
            ),
          ),
          TfIconButton(
            icon: TfIcons.moveUp,
            semanticLabel: l10n.taskFormSubtaskUp,
            tooltip: l10n.taskFormSubtaskUp,
            onPressed: widget.onUp,
          ),
          TfIconButton(
            icon: TfIcons.moveDown,
            semanticLabel: l10n.taskFormSubtaskDown,
            tooltip: l10n.taskFormSubtaskDown,
            onPressed: widget.onDown,
          ),
          TfIconButton(
            icon: TfIcons.close,
            semanticLabel: l10n.taskFormSubtaskRemove,
            tooltip: l10n.taskFormSubtaskRemove,
            onPressed: widget.onRemove,
          ),
        ],
      ),
    );
  }
}
