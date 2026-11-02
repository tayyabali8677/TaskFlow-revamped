/// Edits one reminder from the reminders list (S-24): at the due time, a while
/// before it, or at a set date and time. "Remove" clears it. The same choices
/// as the task form's reminder rows, in a dialog for a single reminder.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../tasks/form/form_labels.dart';
import '../../tasks/form/task_form_values.dart';

/// What the dialog resolved to.
sealed class ReminderEdit {
  const ReminderEdit();
}

final class ReminderEditSave extends ReminderEdit {
  const ReminderEditSave(this.spec);
  final ReminderSpec spec;
}

final class ReminderEditRemove extends ReminderEdit {
  const ReminderEditRemove();
}

/// Opens the editor for [spec]. [hasDueDate] says whether the task has a due
/// date: without one only "at a set time" makes sense. Resolves null when
/// cancelled.
Future<ReminderEdit?> showReminderEditor(
  BuildContext context, {
  required ReminderSpec spec,
  required bool hasDueDate,
  required LocalDate today,
}) =>
    showTfDialog<ReminderEdit>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.notifsEditCancel,
      builder: (_) => _ReminderEditorDialog(
        spec: spec,
        hasDueDate: hasDueDate,
        today: today,
      ),
    );

class _ReminderEditorDialog extends StatefulWidget {
  const _ReminderEditorDialog({
    required this.spec,
    required this.hasDueDate,
    required this.today,
  });

  final ReminderSpec spec;
  final bool hasDueDate;
  final LocalDate today;

  @override
  State<_ReminderEditorDialog> createState() => _ReminderEditorDialogState();
}

class _ReminderEditorDialogState extends State<_ReminderEditorDialog> {
  late ReminderItem _item;
  bool _tried = false;

  @override
  void initState() {
    super.initState();
    final s = widget.spec;
    var mode = s.mode;
    if (!widget.hasDueDate && mode != ReminderMode.absolute) {
      mode = ReminderMode.absolute;
    }
    _item = ReminderItem(
      key: 0,
      id: s.id,
      mode: mode,
      offsetMinutes: s.offsetMinutes,
      date: s.remindDate,
      minute: s.remindMinute,
    );
  }

  bool get _complete =>
      _item.mode != ReminderMode.absolute ||
      (_item.date != null && _item.minute != null);

  ReminderSpec _spec() => switch (_item.mode) {
        ReminderMode.atDue => ReminderSpec(
            id: widget.spec.id,
            taskId: widget.spec.taskId,
            mode: ReminderMode.atDue,
          ),
        ReminderMode.beforeDue => ReminderSpec(
            id: widget.spec.id,
            taskId: widget.spec.taskId,
            mode: ReminderMode.beforeDue,
            offsetMinutes: _item.offsetMinutes ?? reminderOffsets.first,
          ),
        ReminderMode.absolute => ReminderSpec(
            id: widget.spec.id,
            taskId: widget.spec.taskId,
            mode: ReminderMode.absolute,
            remindDate: _item.date,
            remindMinute: _item.minute,
          ),
      };

  void _save() {
    if (!_complete) {
      setState(() => _tried = true);
      return;
    }
    Navigator.of(context).pop(ReminderEditSave(_spec()));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final modes = <TfSelectOption<ReminderMode>>[
      if (widget.hasDueDate) ...[
        TfSelectOption(
            value: ReminderMode.atDue, label: l10n.taskFormReminderAtDue),
        TfSelectOption(
            value: ReminderMode.beforeDue,
            label: l10n.taskFormReminderBeforeDue),
      ],
      TfSelectOption(
          value: ReminderMode.absolute, label: l10n.taskFormReminderAbsolute),
    ];
    final offsets = {
      ...reminderOffsets,
      if (_item.offsetMinutes != null) _item.offsetMinutes!,
    }.toList()
      ..sort();
    return TfDismissOnEscape(
        child: TfDialog(
      title: l10n.notifsEditTitle,
      errorText: _tried && !_complete ? l10n.notifsEditIncomplete : null,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSelect<ReminderMode>(
            semanticLabel: l10n.taskFormReminderMode,
            emptyMessage: '',
            value: _item.mode,
            options: modes,
            reserveErrorSpace: false,
            onChanged: (m) => setState(() => _item = _item.withMode(m)),
          ),
          const SizedBox(height: TfSpacing.s3),
          if (_item.mode == ReminderMode.beforeDue)
            TfSelect<int>(
              semanticLabel: l10n.taskFormReminderOffset,
              emptyMessage: '',
              value: _item.offsetMinutes,
              options: [
                for (final m in offsets)
                  TfSelectOption(value: m, label: offsetLabel(l10n, m)),
              ],
              reserveErrorSpace: false,
              onChanged: (m) =>
                  setState(() => _item = _item.copyWith(offsetMinutes: m)),
            ),
          if (_item.mode == ReminderMode.absolute)
            Row(
              children: [
                Expanded(
                  child: TfDateField(
                    value: toTfDate(_item.date),
                    displayText: _item.date == null
                        ? null
                        : dateText(context, _item.date!),
                    hintText: l10n.taskFormDateHint,
                    semanticLabel: l10n.taskFormReminderDate,
                    labels: datePickerLabels(context),
                    today: tfToday(widget.today),
                    reserveErrorSpace: false,
                    onChanged: (d) => setState(
                        () => _item = _item.copyWith(date: fromTfDate(d))),
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: TfTimeField(
                    value: _item.minute,
                    hintText: l10n.taskFormTimeHint,
                    semanticLabel: l10n.taskFormReminderTime,
                    labels: timePickerLabels(context),
                    is24Hour: uses24Hour(context),
                    reserveErrorSpace: false,
                    onChanged: (m) =>
                        setState(() => _item = _item.copyWith(minute: m)),
                  ),
                ),
              ],
            ),
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.notifsEditRemove,
          onPressed: () =>
              Navigator.of(context).pop(const ReminderEditRemove()),
        ),
        TfButton.secondary(
          label: l10n.notifsEditCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.notifsEditSave,
          autofocus: true,
          onPressed: _save,
        ),
      ],
    ));
  }
}
