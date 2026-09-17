/// Which days a habit is meant to happen on.
///
/// A habit that runs Monday, Wednesday and Friday has not "missed" Tuesday.
/// Treating every calendar day as a scheduled day is the mistake that makes a
/// three-day-a-week habit look permanently broken.
library;

import '../value_objects/local_date.dart';

/// The days a habit is due.
final class HabitSchedule {
  const HabitSchedule._(this._weekdays);

  /// Due every calendar day.
  const HabitSchedule.daily() : _weekdays = null;

  /// Due only on the given ISO weekdays, where Monday is 1 and Sunday is 7.
  ///
  /// The old app stored these as 0 for Sunday through 6 for Saturday. The
  /// domain uses ISO numbering throughout, matching [LocalDate.weekday], and
  /// the conversion belongs at the database boundary rather than leaking a
  /// second numbering scheme through the rules.
  factory HabitSchedule.onWeekdays(Set<int> weekdays) {
    if (weekdays.isEmpty) {
      throw ArgumentError.value(
        weekdays,
        'weekdays',
        'a scheduled habit needs at least one day; use HabitSchedule.daily() '
            'for every day',
      );
    }
    for (final day in weekdays) {
      if (day < 1 || day > 7) {
        throw ArgumentError.value(
          day,
          'weekdays',
          'must be an ISO weekday, 1 (Monday) to 7 (Sunday)',
        );
      }
    }
    return HabitSchedule._(Set.unmodifiable(weekdays));
  }

  /// Monday to Friday.
  factory HabitSchedule.weekdaysOnly() =>
      HabitSchedule.onWeekdays(const {1, 2, 3, 4, 5});

  /// Null when the habit is due every day.
  final Set<int>? _weekdays;

  bool get isDaily => _weekdays == null;

  /// The ISO weekdays this habit is due on. Every day when [isDaily].
  Set<int> get weekdays => _weekdays ?? const {1, 2, 3, 4, 5, 6, 7};

  /// How many times this habit is due in a full week.
  int get timesPerWeek => weekdays.length;

  /// Whether [date] is a day this habit is due.
  bool isScheduledOn(LocalDate date) =>
      _weekdays == null || _weekdays.contains(date.weekday);

  /// The most recent scheduled day on or before [date].
  ///
  /// Never null: any schedule has at least one weekday, so one exists within
  /// seven days.
  LocalDate scheduledOnOrBefore(LocalDate date) {
    var candidate = date;
    for (var i = 0; i < 7; i++) {
      if (isScheduledOn(candidate)) return candidate;
      candidate = candidate.addDays(-1);
    }
    throw StateError('unreachable: every schedule has at least one weekday');
  }

  /// The next scheduled day strictly after [date].
  LocalDate scheduledAfter(LocalDate date) {
    var candidate = date.addDays(1);
    for (var i = 0; i < 7; i++) {
      if (isScheduledOn(candidate)) return candidate;
      candidate = candidate.addDays(1);
    }
    throw StateError('unreachable: every schedule has at least one weekday');
  }

  /// Every scheduled day in [from]..[to] inclusive.
  List<LocalDate> scheduledBetween(LocalDate from, LocalDate to) {
    if (to < from) return const [];
    final days = <LocalDate>[];
    var date = from;
    while (date <= to) {
      if (isScheduledOn(date)) days.add(date);
      date = date.addDays(1);
    }
    return days;
  }

  /// Plain language, for example "Mon, Wed, Fri".
  String describe() {
    if (isDaily) return 'Every day';
    if (weekdays.length == 7) return 'Every day';

    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final ordered = weekdays.toList()..sort();

    if (ordered.length == 5 && !weekdays.contains(6) && !weekdays.contains(7)) {
      return 'Every weekday';
    }
    if (ordered.length == 2 && weekdays.contains(6) && weekdays.contains(7)) {
      return 'Weekends';
    }
    return ordered.map((d) => names[d - 1]).join(', ');
  }

  @override
  bool operator ==(Object other) =>
      other is HabitSchedule &&
      other.isDaily == isDaily &&
      _setEquals(other.weekdays, weekdays);

  @override
  int get hashCode => Object.hashAllUnordered(weekdays);

  @override
  String toString() => 'HabitSchedule(${describe()})';

  static bool _setEquals(Set<int> a, Set<int> b) =>
      a.length == b.length && a.every(b.contains);
}
