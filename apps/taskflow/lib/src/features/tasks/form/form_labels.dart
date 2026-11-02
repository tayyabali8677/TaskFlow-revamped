/// Localised labels the task form hands to the tf_ui pickers, and small
/// conversions between domain and picker types. Shared with quick capture.
library;

import 'package:flutter/services.dart'
    show TextInputFormatter, TextEditingValue, TextSelection;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';

TfDate? toTfDate(LocalDate? d) =>
    d == null ? null : TfDate(d.year, d.month, d.day);

LocalDate? fromTfDate(TfDate? d) =>
    d == null ? null : LocalDate(d.year, d.month, d.day);

TfDate tfToday(LocalDate d) => TfDate(d.year, d.month, d.day);

DateTime _dt(TfDate d) => DateTime(d.year, d.month, d.day);

String dateText(BuildContext context, LocalDate d) =>
    context.l10n.taskFormDateValue(DateTime(d.year, d.month, d.day));

/// Whether the platform asks for 24-hour times.
bool uses24Hour(BuildContext context) =>
    MediaQuery.maybeAlwaysUse24HourFormatOf(context) ?? false;

TfDatePickerLabels datePickerLabels(BuildContext context) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  final fmt = DateFormat.E(locale);
  return TfDatePickerLabels(
    // 2026-11-02 is a Monday.
    weekdayNames: [
      for (var i = 0; i < 7; i++) fmt.format(DateTime(2026, 11, 2 + i)),
    ],
    monthTitle: (m) => l10n.taskFormMonthTitle(_dt(m)),
    dayName: (d) => l10n.taskFormDayName(_dt(d)),
    previousMonth: l10n.taskFormDatePrev,
    nextMonth: l10n.taskFormDateNext,
    todayLabel: l10n.taskFormDateToday,
    tomorrowLabel: l10n.taskFormDateTomorrow,
    nextWeekLabel: l10n.taskFormDateNextWeek,
    weekendLabel: l10n.taskFormDateWeekend,
    clearLabel: l10n.taskFormDateClear,
    hasContentLabel: l10n.taskFormDateHasTasks,
    todayMarker: l10n.taskFormDateTodayMarker,
    pickerLabel: l10n.taskFormDatePicker,
    closeLabel: l10n.taskFormPickerClose,
  );
}

TfTimePickerLabels timePickerLabels(BuildContext context) {
  final l10n = context.l10n;
  return TfTimePickerLabels(
    entryLabel: l10n.taskFormTimeEntry,
    entryHint: l10n.taskFormTimeEntryHint,
    invalidMessage: l10n.taskFormTimeInvalid,
    clearLabel: l10n.taskFormTimeClear,
    pickerLabel: l10n.taskFormTimePicker,
    closeLabel: l10n.taskFormPickerClose,
  );
}

TfEntityPickerLabels projectPickerLabels(BuildContext context) {
  final l10n = context.l10n;
  return TfEntityPickerLabels(
    searchHint: l10n.taskFormProjectSearch,
    searchLabel: l10n.taskFormProjectSearch,
    noResults: l10n.taskFormProjectNoResults,
    emptyOptions: l10n.taskFormProjectEmpty,
    pickerLabel: l10n.taskFormProjectPicker,
    closeLabel: l10n.taskFormPickerClose,
    loadingLabel: l10n.taskFormProjectLoading,
    doneLabel: l10n.taskFormPickerDone,
    clearLabel: l10n.taskFormProjectNone,
    createLabel: (q) => l10n.taskFormProjectCreate(q),
    createFailed: l10n.taskFormProjectCreateFailed,
    createExists: (q) => l10n.taskFormProjectExists(q),
  );
}

TfEntityPickerLabels tagPickerLabels(BuildContext context) {
  final l10n = context.l10n;
  return TfEntityPickerLabels(
    searchHint: l10n.taskFormTagSearch,
    searchLabel: l10n.taskFormTagSearch,
    noResults: l10n.taskFormTagNoResults,
    emptyOptions: l10n.taskFormTagEmpty,
    pickerLabel: l10n.taskFormTagPicker,
    closeLabel: l10n.taskFormPickerClose,
    loadingLabel: l10n.taskFormTagLoading,
    doneLabel: l10n.taskFormPickerDone,
    createLabel: (q) => l10n.taskFormTagCreate(q),
    createFailed: l10n.taskFormTagCreateFailed,
    createExists: (q) => l10n.taskFormTagExists(q),
  );
}

String priorityName(AppLocalizations l10n, Priority p) => switch (p) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };

TfPriorityLevel priorityLevel(Priority p) => switch (p) {
      Priority.veryHigh => TfPriorityLevel.veryHigh,
      Priority.high => TfPriorityLevel.high,
      Priority.medium => TfPriorityLevel.medium,
      Priority.low => TfPriorityLevel.low,
      Priority.veryLow => TfPriorityLevel.veryLow,
    };

String statusName(AppLocalizations l10n, TaskStatus s) => switch (s) {
      TaskStatus.notStarted => l10n.taskFormStatusNotStarted,
      TaskStatus.inProgress => l10n.taskFormStatusInProgress,
      TaskStatus.pending => l10n.taskFormStatusPending,
      TaskStatus.onHold => l10n.taskFormStatusOnHold,
      TaskStatus.completed => l10n.taskFormStatusCompleted,
      TaskStatus.cancelled => l10n.taskFormStatusCancelled,
    };

String offsetLabel(AppLocalizations l10n, int minutes) {
  if (minutes % 1440 == 0) return l10n.taskFormOffsetDays(minutes ~/ 1440);
  if (minutes % 60 == 0) return l10n.taskFormOffsetHours(minutes ~/ 60);
  return l10n.taskFormOffsetMinutes(minutes);
}

/// A title is one line. A pasted paragraph keeps its words: each run of line
/// breaks (and the spaces around it) becomes one space, instead of the
/// single-line field silently gluing the lines together ("milk" + "eggs" would
/// become "milkeggs").
final class SingleLineTitleFormatter extends TextInputFormatter {
  const SingleLineTitleFormatter();

  static final RegExp _breaks = RegExp(r'\s*[\r\n\u0085\u2028\u2029\t]+\s*');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (!_breaks.hasMatch(text)) return newValue;
    final folded = text.replaceAll(_breaks, ' ');
    return TextEditingValue(
      text: folded,
      selection: TextSelection.collapsed(offset: folded.length),
    );
  }
}

/// Formatters for every single-line title field (task, subtask, capture).
const List<TextInputFormatter> titleFormatters = [SingleLineTitleFormatter()];
