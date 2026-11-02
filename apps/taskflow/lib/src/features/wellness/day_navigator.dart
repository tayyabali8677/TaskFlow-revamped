/// Moves a wellness detail screen between days: previous, next, a date field
/// that opens the date picker (SI S-41 and S-42 "past dates"), and a way back
/// to today. Nothing after today can be logged, so "next" stops there.
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';

class DayNavigator extends StatelessWidget {
  const DayNavigator({
    super.key,
    required this.date,
    required this.today,
    required this.onChanged,
    required this.fieldLabel,
  });

  final LocalDate date;
  final LocalDate today;

  /// Called with the chosen day; today is passed as [today] itself.
  final ValueChanged<LocalDate> onChanged;

  /// Accessible name of the date field ("Day", "Night ending on").
  final String fieldLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: TfSpacing.s2,
      runSpacing: TfSpacing.s2,
      children: [
        TfIconButton(
          icon: TfIcons.previous,
          semanticLabel: l10n.wellPrevDay,
          onPressed: () => onChanged(date.addDays(-1)),
        ),
        SizedBox(
          width: 220,
          child: TfDateField(
            value: toTfDate(date),
            displayText: dateText(context, date),
            semanticLabel: fieldLabel,
            labels: datePickerLabels(context),
            today: tfToday(today),
            maxDate: toTfDate(today),
            reserveErrorSpace: false,
            onChanged: (d) {
              final next = fromTfDate(d);
              if (next != null) onChanged(next);
            },
          ),
        ),
        TfIconButton(
          icon: TfIcons.next,
          semanticLabel: l10n.wellNextDay,
          onPressed: date >= today ? null : () => onChanged(date.addDays(1)),
        ),
        if (date != today)
          TfButton.tertiary(
            label: l10n.wellToday,
            onPressed: () => onChanged(today),
          ),
      ],
    );
  }
}
