/// Reminder rows of the task form: at due time, before due (with an offset),
/// or at a set date and time. Saved through the reminder repository by the
/// task save coordinator.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import 'form_labels.dart';
import 'task_form_controller.dart';
import 'task_form_values.dart';

class RemindersEditor extends StatelessWidget {
  const RemindersEditor({
    super.key,
    required this.controller,
    required this.today,
  });

  final TaskFormController controller;
  final LocalDate today;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final items = controller.values.reminders;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final r in items)
          Padding(
            key: ValueKey('reminder-${r.key}'),
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: _ReminderRow(
              item: r,
              today: today,
              error: switch (controller.errors.reminders[r.key]) {
                TaskFormIssue.reminderNeedsDueDate =>
                  l10n.taskFormErrReminderNeedsDue,
                TaskFormIssue.reminderIncomplete =>
                  l10n.taskFormErrReminderIncomplete,
                _ => null,
              },
              showError: controller.showErrors,
              onChanged: (n) => controller.replaceReminder(n),
              onRemove: () => controller.removeReminder(r.key),
            ),
          ),
        TfButton.secondary(
          key: const ValueKey('reminder-add'),
          label: l10n.taskFormReminderAdd,
          onPressed: controller.addReminder,
        ),
      ],
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.item,
    required this.today,
    required this.error,
    required this.showError,
    required this.onChanged,
    required this.onRemove,
  });

  final ReminderItem item;
  final LocalDate today;
  final String? error;
  final bool showError;
  final ValueChanged<ReminderItem> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final mode = TfSelect<ReminderMode>(
      semanticLabel: l10n.taskFormReminderMode,
      emptyMessage: '',
      value: item.mode,
      options: [
        TfSelectOption(
            value: ReminderMode.atDue, label: l10n.taskFormReminderAtDue),
        TfSelectOption(
            value: ReminderMode.beforeDue,
            label: l10n.taskFormReminderBeforeDue),
        TfSelectOption(
            value: ReminderMode.absolute, label: l10n.taskFormReminderAbsolute),
      ],
      reserveErrorSpace: false,
      onChanged: (m) => onChanged(item.withMode(m)),
    );
    final Widget? detail = switch (item.mode) {
      ReminderMode.atDue => null,
      ReminderMode.beforeDue => TfSelect<int>(
          semanticLabel: l10n.taskFormReminderOffset,
          emptyMessage: '',
          value: item.offsetMinutes,
          options: [
            for (final m in reminderOffsets)
              TfSelectOption(value: m, label: offsetLabel(l10n, m)),
          ],
          reserveErrorSpace: false,
          onChanged: (m) => onChanged(item.copyWith(offsetMinutes: m)),
        ),
      ReminderMode.absolute => Row(
          children: [
            Expanded(
              child: TfDateField(
                value: toTfDate(item.date),
                displayText:
                    item.date == null ? null : dateText(context, item.date!),
                hintText: l10n.taskFormDateHint,
                semanticLabel: l10n.taskFormReminderDate,
                labels: datePickerLabels(context),
                today: tfToday(today),
                reserveErrorSpace: false,
                onChanged: (d) => onChanged(item.copyWith(date: fromTfDate(d))),
              ),
            ),
            const SizedBox(width: TfSpacing.s3),
            Expanded(
              child: TfTimeField(
                value: item.minute,
                hintText: l10n.taskFormTimeHint,
                semanticLabel: l10n.taskFormReminderTime,
                labels: timePickerLabels(context),
                is24Hour: uses24Hour(context),
                reserveErrorSpace: false,
                onChanged: (m) => onChanged(item.copyWith(minute: m)),
              ),
            ),
          ],
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(child: mode),
            if (detail != null && item.mode == ReminderMode.beforeDue) ...[
              const SizedBox(width: TfSpacing.s3),
              Expanded(child: detail),
            ],
            TfIconButton(
              icon: Symbols.close,
              semanticLabel: l10n.taskFormReminderRemove,
              tooltip: l10n.taskFormReminderRemove,
              onPressed: onRemove,
            ),
          ],
        ),
        if (detail != null && item.mode == ReminderMode.absolute) ...[
          const SizedBox(height: TfSpacing.s3),
          detail,
        ],
        if (error != null && showError)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s2),
            child: TfValidationMessage(
                kind: TfValidationKind.error, message: error!),
          ),
      ],
    );
  }
}
