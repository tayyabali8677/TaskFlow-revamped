/// The week a review covers (P4-T14, S-31; P17-N3).
///
/// Seven days from [start]: the calendar's first day of the week
/// (`language.weekStart`: Monday, Sunday or Saturday). Reviews are STORED by
/// the week's Monday ([key], `weekly_reviews.week_start`, written since P4),
/// and every 7-day range holds exactly one Monday, so the same row serves
/// whichever first day is chosen: nothing is migrated, rows written with the
/// old Monday-to-Sunday weeks are found unchanged, and two devices with
/// different settings agree on which row is which week. Pure date maths on
/// [LocalDate]: no clock, no timezone.
library;

import '../value_objects/local_date.dart';
import 'week_math.dart';

/// Seven days, starting on a Monday, Saturday or Sunday.
final class WeekRange {
  /// [start] must be a Monday, Saturday or Sunday (the CLDR first days).
  WeekRange(this.start) {
    if (start.weekday != 1 && start.weekday != 6 && start.weekday != 7) {
      throw ArgumentError.value(
        start,
        'start',
        'must be a Monday, Saturday or Sunday',
      );
    }
  }

  /// The week that contains [date], starting on [weekStart].
  factory WeekRange.containing(
    LocalDate date, {
    WeekStart weekStart = WeekStart.monday,
  }) =>
      WeekRange(startOfWeek(date, weekStart: weekStart));

  /// The week stored under [monday] (its [key]) when weeks start on
  /// [weekStart]: Monday itself, the Sunday before it or the Saturday before.
  factory WeekRange.forKey(
    LocalDate monday, {
    WeekStart weekStart = WeekStart.monday,
  }) {
    if (monday.weekday != 1) {
      throw ArgumentError.value(monday, 'monday', 'must be a Monday');
    }
    return WeekRange(monday.addDays(-((8 - weekStart.isoWeekday) % 7)));
  }

  final LocalDate start;

  /// The Monday inside this week: the stable key of its review, the same
  /// whatever day the week starts on.
  LocalDate get key => start.addDays((8 - start.weekday) % 7);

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
