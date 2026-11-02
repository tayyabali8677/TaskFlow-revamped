/// The day dialog (03 O-56 skip reason, S-36 "date picker for backfill", S-37
/// "date detail"): pick a day of one habit and mark it done, skip it with a
/// reason, or take either back.
///
/// The dialog only chooses. It pops a [DayChoice] and the caller performs the
/// write, so the toast that follows is shown by the screen, not by a dialog
/// that has just closed.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'habit_labels.dart';
import 'habit_model.dart';
import 'habits_providers.dart';

/// What the person chose in the day dialog.
enum DayAction { markDone, removeDone, skip, removeSkip }

class DayChoice {
  const DayChoice(this.date, this.action, {this.reason});

  final LocalDate date;
  final DayAction action;

  /// The skip reason, for [DayAction.skip].
  final String? reason;
}

/// Opens the dialog for [model]'s habit, starting on [initial].
Future<DayChoice?> showDayDialog(
  BuildContext context, {
  required HabitRowModel model,
  required LocalDate initial,
}) =>
    showTfDialog<DayChoice>(
      context,
      barrierDismissible: true,
      barrierLabel: context.l10n.commonClose,
      builder: (_) => _DayDialog(model: model, initial: initial),
    );

class _DayDialog extends ConsumerStatefulWidget {
  const _DayDialog({required this.model, required this.initial});

  final HabitRowModel model;
  final LocalDate initial;

  @override
  ConsumerState<_DayDialog> createState() => _DayDialogState();
}

class _DayDialogState extends ConsumerState<_DayDialog> {
  late LocalDate _date = widget.initial;
  final _reason = TextEditingController();
  String? _reasonOfDate;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  void _pop(DayAction action) => Navigator.of(context).pop(
        DayChoice(
          _date,
          action,
          reason: action == DayAction.skip ? _reason.text : null,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final model = widget.model;
    final today = model.today;
    final state = model.stateOn(_date);
    final done = state == HabitDayState.done;
    final skipped = state == HabitDayState.skipped;
    final theme = Theme.of(context);

    // Show the stored reason of a skipped day once per date.
    final skips = ref.watch(habitSkipsProvider(model.habit.id)).value;
    if (skipped && _reasonOfDate != _date.toString() && skips != null) {
      _reasonOfDate = _date.toString();
      final stored = skips.where((s) => s.date == _date).firstOrNull?.reason;
      _reason.text = stored ?? '';
    } else if (!skipped && _reasonOfDate != null) {
      _reasonOfDate = null;
    }

    return TfDialog(
      title: l10n.habitsDayTitle(model.habit.name),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TfFormField(
            label: l10n.habitsDayDate,
            reserveErrorSpace: false,
            child: TfDateField(
              value: toTfDate(_date),
              displayText: dateText(context, _date),
              semanticLabel: l10n.habitsDayDate,
              labels: datePickerLabels(context),
              today: tfToday(today),
              maxDate: toTfDate(today),
              reserveErrorSpace: false,
              onChanged: (d) {
                final next = fromTfDate(d);
                if (next != null) setState(() => _date = next);
              },
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          Text(
            key: const ValueKey('day-state'),
            l10n.habitsDayState(dayStateName(l10n, state)),
            style: theme.textTheme.labelLarge,
          ),
          if (!done) ...[
            const SizedBox(height: TfSpacing.s4),
            TfFormField(
              label: l10n.habitsSkipReason,
              markerText: l10n.habitsFieldOptional,
              reserveErrorSpace: false,
              child: TfTextField(
                controller: _reason,
                semanticLabel: l10n.habitsSkipReason,
                hintText: l10n.habitsSkipReasonHint,
                reserveErrorSpace: false,
              ),
            ),
          ],
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.habitsClose,
          onPressed: () => Navigator.of(context).pop(),
        ),
        if (done)
          TfButton.secondary(
            label: l10n.habitsDayRemoveDone,
            onPressed: () => _pop(DayAction.removeDone),
          ),
        if (skipped)
          TfButton.secondary(
            label: l10n.habitsDayRemoveSkip,
            onPressed: () => _pop(DayAction.removeSkip),
          ),
        if (!done)
          TfButton.secondary(
            label: skipped ? l10n.habitsDayUpdateSkip : l10n.habitsDaySkip,
            onPressed: () => _pop(DayAction.skip),
          ),
        if (!done)
          TfButton.primary(
            label: l10n.habitsDayMarkDone,
            onPressed: () => _pop(DayAction.markDone),
          ),
      ],
    );
  }
}
