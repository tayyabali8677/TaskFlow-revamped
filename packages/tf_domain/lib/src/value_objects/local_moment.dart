/// A floating wall-clock moment: a calendar date plus minutes after midnight.
///
/// "Floating" means it has no timezone. A reminder at 09:00 fires at 09:00 on
/// whatever clock the device is on, which is what a person means by it. All
/// arithmetic here is integer minutes, so a daylight-saving change cannot
/// add or lose an hour; only converting to an instant ([toUtc]) involves the
/// platform zone.
library;

import 'local_date.dart';

/// Minutes in a day.
const int minutesPerDay = 1440;

/// An immutable (date, minute-of-day) pair.
final class LocalMoment implements Comparable<LocalMoment> {
  LocalMoment(this.date, this.minute) {
    if (minute < 0 || minute >= minutesPerDay) {
      throw ArgumentError.value(minute, 'minute', 'must be 0..1439');
    }
  }

  /// Reads the wall-clock fields of [time]; seconds are dropped.
  factory LocalMoment.fromDateTime(DateTime time) => LocalMoment(
        LocalDate(time.year, time.month, time.day),
        time.hour * 60 + time.minute,
      );

  /// Builds a moment from minutes since 1970-01-01 00:00 floating.
  factory LocalMoment.fromEpochMinutes(int minutes) {
    // Floor division, so negative minutes land on the previous day.
    final day = (minutes - (minutes % minutesPerDay)) ~/ minutesPerDay;
    return LocalMoment(
      LocalDate.fromEpochDay(day),
      minutes - day * minutesPerDay,
    );
  }

  final LocalDate date;

  /// Minutes after local midnight, 0..1439.
  final int minute;

  /// Minutes since 1970-01-01 00:00 floating. The canonical comparison key.
  int get epochMinutes => date.epochDay * minutesPerDay + minute;

  /// Adds [minutes], which may be negative and may cross midnight.
  LocalMoment plusMinutes(int minutes) =>
      LocalMoment.fromEpochMinutes(epochMinutes + minutes);

  /// The instant this wall-clock moment is on the device's zone, in UTC.
  ///
  /// Platform-defined in a daylight-saving gap or overlap; the reminder
  /// planner uses a `ZoneResolver` instead, which fixes the rule.
  DateTime toUtc() =>
      DateTime(date.year, date.month, date.day, minute ~/ 60, minute % 60)
          .toUtc();

  bool isBefore(LocalMoment other) => epochMinutes < other.epochMinutes;
  bool isAfter(LocalMoment other) => epochMinutes > other.epochMinutes;

  @override
  int compareTo(LocalMoment other) =>
      epochMinutes.compareTo(other.epochMinutes);

  @override
  bool operator ==(Object other) =>
      other is LocalMoment && other.date == date && other.minute == minute;

  @override
  int get hashCode => Object.hash(date, minute);

  @override
  String toString() {
    final h = (minute ~/ 60).toString().padLeft(2, '0');
    final m = (minute % 60).toString().padLeft(2, '0');
    return '$date $h:$m';
  }
}
