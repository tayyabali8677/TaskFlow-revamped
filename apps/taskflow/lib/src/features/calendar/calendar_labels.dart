/// Text of the calendar, daily plan and energy screens: dates, times,
/// durations and the labels the time grid needs. Every string comes from the
/// ARB through `context.l10n`; this file only decides which message and which
/// values.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'calendar_model.dart';

/// Midnight of [date] as a `DateTime`, for the ARB's date formats.
DateTime dateTimeOf(LocalDate date) =>
    DateTime(date.year, date.month, date.day);

/// A time of day as a `DateTime` (the day is irrelevant), for the ARB's time
/// formats. 1440 is the end of the day.
DateTime clockTime(int minute) =>
    DateTime(2000, 1, 1, minute ~/ 60, minute % 60);

/// "1h 30m", "45m", "2h".
String durationText(AppLocalizations l10n, int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  if (h == 0) return l10n.tasklistEstimateM(m);
  if (m == 0) return l10n.tasklistEstimateH(h);
  return l10n.tasklistEstimateHM(h, m);
}

/// "3 tasks, 4h" (just "3 tasks" when nothing has a time), or null for an
/// empty day.
String? dayTotalsText(AppLocalizations l10n, DayTotals totals) {
  if (totals.count == 0) return null;
  if (totals.scheduledMinutes == 0) return l10n.todayTaskCount(totals.count);
  return l10n.calDayTotals(
    totals.count,
    durationText(l10n, totals.scheduledMinutes),
  );
}

/// "9:00 AM to 10:30 AM" for a block.
String rangeText(AppLocalizations l10n, int start, int end) =>
    l10n.calTimeRange(clockTime(start), clockTime(end));

/// What a screen reader says for one block.
String blockSemantics(AppLocalizations l10n, CalendarItem item) {
  final kind = switch (item.kind) {
    CalendarItemKind.focus => 'focus',
    CalendarItemKind.recurring => 'repeat',
    CalendarItemKind.task => item.completed ? 'done' : 'task',
  };
  final range = item.isTimed
      ? rangeText(l10n, item.startMinute!, item.endMinute)
      : l10n.calAllDay;
  return l10n.calBlockLabel(kind, item.title, range);
}

/// The grid's own labels for [firstDay]'s window.
TfTimeGridLabels timeGridLabels(
  BuildContext context, {
  required List<LocalDate> days,
}) {
  final l10n = context.l10n;
  return TfTimeGridLabels(
    gridLabel: l10n.calGridLabel(dateTimeOf(days.first)),
    allDayLabel: l10n.calAllDay,
    hourLabel: (h) => l10n.calHour(clockTime(h * 60)),
    slotLabel: (dayIndex, minute) => l10n.calSlotLabel(
      dateTimeOf(days[dayIndex.clamp(0, days.length - 1)]),
      clockTime(minute),
    ),
    moveEarlier: l10n.calMoveEarlier,
    moveLater: l10n.calMoveLater,
    moveToPreviousDay: l10n.calMovePreviousDay,
    moveToNextDay: l10n.calMoveNextDay,
    longer: l10n.calLonger,
    shorter: l10n.calShorter,
  );
}
