/// A calendar date with no time and no time zone, and the small amount of
/// date arithmetic the pickers need.
///
/// The pickers must not read the wall clock and must not suffer daylight-saving
/// surprises, so dates are plain year/month/day triples and all arithmetic goes
/// through UTC `DateTime`s. The app converts to and from its own date type at
/// the boundary (tf_ui does not import `tf_domain`).
library;

import 'package:flutter/foundation.dart';

@immutable
final class TfDate implements Comparable<TfDate> {
  const TfDate(this.year, this.month, this.day);

  /// The date part of [value], read in the value's own zone.
  factory TfDate.fromDateTime(DateTime value) =>
      TfDate(value.year, value.month, value.day);

  final int year;

  /// 1 to 12.
  final int month;

  /// 1 to 31.
  final int day;

  /// 1 (Monday) to 7 (Sunday), the same numbering as `DateTime.weekday`.
  int get weekday => _utc.weekday;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// This date at local midnight.
  DateTime toDateTime() => DateTime(year, month, day);

  TfDate addDays(int days) =>
      TfDate.fromDateTime(_utc.add(Duration(days: days)));

  /// Moves by whole months, keeping the day when it exists and otherwise
  /// clamping to the last day of the target month (31 Jan + 1 month is 28 or
  /// 29 Feb).
  TfDate addMonths(int months) {
    final index = year * 12 + (month - 1) + months;
    final y = index ~/ 12;
    final m = index % 12 + 1;
    final last = tfDaysInMonth(y, m);
    return TfDate(y, m, day > last ? last : day);
  }

  TfDate get firstOfMonth => TfDate(year, month, 1);

  /// Whole days from [other] to this date (negative when earlier).
  int daysFrom(TfDate other) => _utc.difference(other._utc).inDays;

  bool isBefore(TfDate other) => compareTo(other) < 0;
  bool isAfter(TfDate other) => compareTo(other) > 0;

  @override
  int compareTo(TfDate other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is TfDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// `yyyy-mm-dd`.
  @override
  String toString() => '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}

bool tfIsLeapYear(int year) =>
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;

int tfDaysInMonth(int year, int month) => switch (month) {
      2 => tfIsLeapYear(year) ? 29 : 28,
      4 || 6 || 9 || 11 => 30,
      _ => 31,
    };

/// How many days [date] is after the start of its week, where the week starts
/// on [weekStart] (`DateTime.monday` to `DateTime.sunday`).
int tfWeekdayOffset(TfDate date, int weekStart) =>
    (date.weekday - weekStart + 7) % 7;

/// The 42 dates (six whole weeks) shown for [month], starting on the
/// [weekStart] on or before the 1st. Six rows always, so the grid never
/// changes height when the month changes.
List<TfDate> tfMonthGrid(TfDate month, {int weekStart = DateTime.monday}) {
  final first = month.firstOfMonth;
  final start = first.addDays(-tfWeekdayOffset(first, weekStart));
  return [for (var i = 0; i < 42; i++) start.addDays(i)];
}

/// The four quick picks of C-15.
@immutable
final class TfQuickPickDates {
  const TfQuickPickDates({
    required this.today,
    required this.tomorrow,
    required this.nextWeek,
    required this.weekend,
  });

  final TfDate today;
  final TfDate tomorrow;

  /// The first day of next week (the next [weekStart] strictly after today).
  final TfDate nextWeek;

  /// The coming Saturday; today when today is Saturday. On a Sunday it is the
  /// following Saturday, because "this weekend" has no days left to plan.
  final TfDate weekend;
}

TfQuickPickDates tfQuickPicks(TfDate today, {int weekStart = DateTime.monday}) {
  final untilNextWeek = 7 - tfWeekdayOffset(today, weekStart);
  final untilSaturday = (DateTime.saturday - today.weekday + 7) % 7;
  return TfQuickPickDates(
    today: today,
    tomorrow: today.addDays(1),
    nextWeek: today.addDays(untilNextWeek),
    weekend: today.addDays(untilSaturday),
  );
}
