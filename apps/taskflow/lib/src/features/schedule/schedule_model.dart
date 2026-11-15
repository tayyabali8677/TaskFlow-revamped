/// The schedule (S-20) as plain data: the open occurrences of repeating tasks
/// for the next [scheduleDays] days, grouped by the day they land on.
///
/// Nothing here computes a recurrence. `occurrencesBetween` asks
/// `OccurrenceProjector` (the function every list uses), so a day here lists
/// exactly what the Tasks list and Today list for that day.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../recurrence/occurrence_model.dart';

/// How many days the screen looks ahead, today included: today through
/// today + 29.
const int scheduleDays = 30;

/// One day with its occurrences.
final class ScheduleDay {
  const ScheduleDay(this.day, this.items);

  final LocalDate day;
  final List<OccurrenceItem> items;
}

/// The window of the screen for [today].
({LocalDate from, LocalDate to}) scheduleWindow(
  LocalDate today, {
  int days = scheduleDays,
}) =>
    (from: today, to: today.addDays(days - 1));

/// The days of the next [days] days that have an occurrence, in date order.
/// A day with none is not listed. An occurrence that was moved is listed on
/// the day it was moved to.
List<ScheduleDay> scheduleFor({
  required List<RecurrenceSeries> series,
  required LocalDate today,
  int days = scheduleDays,
}) {
  final window = scheduleWindow(today, days: days);
  final items = occurrencesBetween(
    series: series,
    from: window.from,
    to: window.to,
    today: today,
  );
  final out = <ScheduleDay>[];
  for (final item in items) {
    if (out.isEmpty || out.last.day != item.effectiveDate) {
      out.add(ScheduleDay(item.effectiveDate, []));
    }
    out.last.items.add(item);
  }
  return out;
}
