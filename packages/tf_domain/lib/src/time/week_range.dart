/// The week a review covers (P4-T14, S-31).
///
/// Reviews are keyed by their ISO Monday (`weekly_reviews.week_start`), so this
/// range is Monday to Sunday and does not follow the calendar's week-start
/// setting. Pure date maths on [LocalDate]: no clock, no timezone.
library;

import '../value_objects/local_date.dart';
import 'week_math.dart';

/// Monday to Sunday, seven days.
final class WeekRange {
  /// [start] must be a Monday.
  WeekRange(this.start) {
    if (start.weekday != 1) {
      throw ArgumentError.value(start, 'start', 'must be a Monday');
    }
  }

  /// The week that contains [date].
  factory WeekRange.containing(LocalDate date) => WeekRange(startOfWeek(date));

  final LocalDate start;

  LocalDate get end => start.addDays(6);

  List<LocalDate> get days => [for (var i = 0; i < 7; i++) start.addDays(i)];

  WeekRange get previous => WeekRange(start.addDays(-7));
  WeekRange get next => WeekRange(start.addDays(7));

  bool contains(LocalDate date) => date >= start && date <= end;

  /// Whether the last day of the week is before [today].
  bool isOver(LocalDate today) => end < today;

  @override
  bool operator ==(Object other) => other is WeekRange && other.start == start;

  @override
  int get hashCode => start.hashCode;

  @override
  String toString() => 'WeekRange($start..$end)';
}

/// Whole-percent change from [previous] to [current], or null when either is
/// missing or [previous] is zero (there is nothing to compare with, and a
/// change from zero is not a percentage).
int? percentChange(num? current, num? previous) {
  if (current == null || previous == null || previous == 0) return null;
  return ((current - previous) / previous * 100).round();
}

/// The mean of [values], or null for none. A week with no readings has no
/// average; it is never shown as zero.
double? meanOf(Iterable<num> values) {
  var n = 0;
  num sum = 0;
  for (final v in values) {
    sum += v;
    n++;
  }
  return n == 0 ? null : sum / n;
}
