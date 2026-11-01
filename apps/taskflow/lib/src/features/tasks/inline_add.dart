/// Inline quick add at the top of the list: one field, Enter creates a task in
/// the context of the current smart view.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// What a task created from [view] needs so that it shows up in that view:
///  * Today: due today; Upcoming: due tomorrow; Anytime: due just past the
///    Upcoming window (the first day Anytime covers);
///  * Someday: parked; Inbox and All: nothing (an undated, unfiled task is an
///    Inbox task).
({LocalDate? dueDate, bool isSomeday}) newTaskContext(
  SmartView view,
  LocalDate today,
) =>
    switch (view) {
      SmartView.today => (dueDate: today, isSomeday: false),
      SmartView.upcoming => (dueDate: today.addDays(1), isSomeday: false),
      SmartView.anytime => (
          dueDate: today.addDays(upcomingDays + 1),
          isSomeday: false
        ),
      SmartView.someday => (dueDate: null, isSomeday: true),
      SmartView.inbox || SmartView.all => (dueDate: null, isSomeday: false),
    };

class InlineAdd extends StatefulWidget {
  const InlineAdd({super.key, required this.onAdd, required this.hint});

  /// Returns true when the task was created (the field then clears).
  final Future<bool> Function(String title) onAdd;
  final String hint;

  @override
  State<InlineAdd> createState() => _InlineAddState();
}

class _InlineAddState extends State<InlineAdd> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await widget.onAdd(title);
    if (!mounted) return;
    if (ok) _controller.clear();
    setState(() => _busy = false);
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: TfTextField(
            controller: _controller,
            focusNode: _focus,
            hintText: widget.hint,
            semanticLabel: l10n.tasklistAddLabel,
            textInputAction: TextInputAction.done,
            reserveErrorSpace: false,
            onSubmitted: (_) => _submit(),
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        TfButton.primary(
          label: l10n.tasklistAddButton,
          onPressed: _busy ? null : _submit,
        ),
      ],
    );
  }
}
