/// The override sheet (S-20, O-16): change one occurrence's day, priority or
/// note, or put it back to what the rule says. A dialog on every platform; it
/// is short, and Android shows it as a centred card above the keyboard.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart'
    show dateText, fromTfDate, tfToday, toTfDate;
import '../tasks/task_pickers.dart';
import 'occurrence_model.dart';
import 'rule_text.dart';

/// What the sheet returns.
sealed class OccurrenceSheetResult {
  const OccurrenceSheetResult();
}

final class OccurrenceSheetSave extends OccurrenceSheetResult {
  const OccurrenceSheetSave({
    required this.rescheduledTo,
    required this.priority,
    required this.notes,
  });

  final LocalDate? rescheduledTo;
  final Priority? priority;
  final String? notes;
}

final class OccurrenceSheetClear extends OccurrenceSheetResult {
  const OccurrenceSheetClear();
}

/// "Open task": the sheet closes without saving and the caller opens the
/// repeating task's own page.
final class OccurrenceSheetOpenTask extends OccurrenceSheetResult {
  const OccurrenceSheetOpenTask();
}

Future<OccurrenceSheetResult?> showOccurrenceSheet(
  BuildContext context, {
  required OccurrenceItem item,
  required LocalDate today,
}) {
  final l10n = context.l10n;
  return showTfDialog<OccurrenceSheetResult>(
    context,
    barrierDismissible: true,
    barrierLabel: l10n.commonClose,
    builder: (ctx) => _OccurrenceSheet(item: item, today: today),
  );
}

class _OccurrenceSheet extends StatefulWidget {
  const _OccurrenceSheet({required this.item, required this.today});

  final OccurrenceItem item;
  final LocalDate today;

  @override
  State<_OccurrenceSheet> createState() => _OccurrenceSheetState();
}

class _OccurrenceSheetState extends State<_OccurrenceSheet> {
  late LocalDate _date = widget.item.effectiveDate;
  late int _priority = widget.item.priority.index;
  late final TextEditingController _notes =
      TextEditingController(text: widget.item.notes ?? '');

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final item = widget.item;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return TfDismissOnEscape(
      child: TfDialog(
        title: l10n.occSheetTitle(item.title),
        message: l10n.occSheetScheduled(shortDate(locale, item.scheduledDate)),
        body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfFormField(
              label: l10n.occSheetDate,
              reserveErrorSpace: false,
              child: TfDateField(
                key: const ValueKey('occ-date'),
                value: toTfDate(_date),
                displayText: dateText(context, _date),
                semanticLabel: l10n.occSheetDate,
                labels: datePickerLabels(context),
                today: tfToday(widget.today),
                reserveErrorSpace: false,
                onChanged: (d) {
                  final next = fromTfDate(d);
                  if (next != null) setState(() => _date = next);
                },
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.occSheetPriority,
              reserveErrorSpace: false,
              child: TfSelect<int>(
                key: const ValueKey('occ-priority'),
                options: [
                  for (final p in Priority.values)
                    TfSelectOption(
                      value: p.index,
                      label: priorityName(l10n, p),
                    ),
                ],
                value: _priority,
                semanticLabel: l10n.occSheetPriority,
                sheetTitle: l10n.occSheetPriority,
                emptyMessage: l10n.occSheetPriority,
                reserveErrorSpace: false,
                onChanged: (v) => setState(() => _priority = v),
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.occSheetNotes,
              markerText: l10n.occSheetOptional,
              reserveErrorSpace: false,
              child: TfTextArea(
                key: const ValueKey('occ-notes'),
                controller: _notes,
                semanticLabel: l10n.occSheetNotes,
                reserveErrorSpace: false,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.occSheetHelp,
              style: text.bodySmall?.copyWith(color: c.textSecondary),
            ),
          ],
        ),
        actions: [
          TfButton.tertiary(
            key: const ValueKey('occ-open-task'),
            label: l10n.rstopOpenTask,
            onPressed: () =>
                Navigator.of(context).pop(const OccurrenceSheetOpenTask()),
          ),
          if (item.hasOverride)
            TfButton.tertiary(
              key: const ValueKey('occ-clear'),
              label: l10n.occSheetClear,
              onPressed: () =>
                  Navigator.of(context).pop(const OccurrenceSheetClear()),
            ),
          TfButton.secondary(
            label: l10n.occSheetCancel,
            onPressed: () => Navigator.of(context).pop(),
          ),
          TfButton.primary(
            key: const ValueKey('occ-save'),
            label: l10n.occSheetSave,
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(
              OccurrenceSheetSave(
                rescheduledTo: _date,
                // The repeating task's own priority means "no change".
                priority: _priority == item.templatePriority.index
                    ? null
                    : Priority.values[_priority],
                notes: _notes.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
