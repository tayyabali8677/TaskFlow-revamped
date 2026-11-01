/// The recurrence rule: a description of when something repeats.
///
/// A rule is not a list of tasks. It is a formula, and occurrences are
/// computed from it on demand. Exceptions live separately as overrides, so a
/// rescheduled Tuesday does not disturb any other Tuesday. That separation is
/// the one piece of the old app's design worth keeping unchanged.
///
/// ### Two bugs this deliberately does not port
///
/// **Rolling month arithmetic.** The old engine advanced a monthly rule with
/// `d.setMonth(d.getMonth() + 1)`. In JavaScript, 31 January plus one month is
/// 3 March, because the overflow rolls. Worse, the next step then works from
/// 3 March, so the rule permanently drifts off its anchor day.
///
/// Here every occurrence is computed **from the start date by index**, never
/// by stepping from the previous occurrence. A monthly rule anchored on the
/// 31st yields 31 Jan, 28 Feb, 31 Mar, 30 Apr: it clamps for short months and
/// returns to the 31st afterwards, because the anchor never moves.
///
/// **Linear fast-forward.** The old engine walked from the rule's first date
/// to the start of the requested range one occurrence at a time. A daily rule
/// from 2020 queried in 2030 meant several thousand iterations per call, on
/// every render. Here the first index in a range is computed arithmetically.
library;

import '../value_objects/local_date.dart';

/// How often a rule repeats.
enum Frequency {
  /// Every calendar day.
  daily('daily'),

  /// Monday to Friday, skipping weekends.
  weekdays('weekdays'),

  /// Every 7 days from the start date.
  weekly('weekly'),

  /// Every 14 days from the start date.
  biweekly('biweekly'),

  /// The same day-of-month each month, clamped in short months.
  monthly('monthly'),

  /// The final day of each month, whatever its length.
  lastDayOfMonth('last_day_of_month'),

  /// Every [RecurrenceRule.interval] days.
  custom('custom');

  const Frequency(this.dbValue);

  /// Stable string written to the database.
  final String dbValue;

  /// Whether this frequency steps in whole months rather than days.
  bool get isMonthly => this == monthly || this == lastDayOfMonth;

  static Frequency fromDb(String value) => values.firstWhere(
        (f) => f.dbValue == value,
        orElse: () =>
            throw ArgumentError.value(value, 'value', 'unknown frequency'),
      );
}

/// When a rule stops producing occurrences.
///
/// The old schema had no end condition at all, so every rule ran forever.
/// `docs/specs/01-SCREEN-INVENTORY.md` S-19 adds all three.
sealed class RecurrenceEnd {
  const RecurrenceEnd();

  /// Repeats indefinitely.
  const factory RecurrenceEnd.never() = _Never;

  /// Repeats up to and including [date].
  const factory RecurrenceEnd.onDate(LocalDate date) = _OnDate;

  /// Produces exactly [count] occurrences.
  factory RecurrenceEnd.afterOccurrences(int count) {
    if (count < 1) {
      throw ArgumentError.value(count, 'count', 'must be at least 1');
    }
    return _AfterCount(count);
  }
}

final class _Never extends RecurrenceEnd {
  const _Never();
  @override
  bool operator ==(Object other) => other is _Never;
  @override
  int get hashCode => 0;
  @override
  String toString() => 'never';
}

final class _OnDate extends RecurrenceEnd {
  const _OnDate(this.date);
  final LocalDate date;
  @override
  bool operator ==(Object other) => other is _OnDate && other.date == date;
  @override
  int get hashCode => date.hashCode;
  @override
  String toString() => 'until $date';
}

final class _AfterCount extends RecurrenceEnd {
  const _AfterCount(this.count);
  final int count;
  @override
  bool operator ==(Object other) =>
      other is _AfterCount && other.count == count;
  @override
  int get hashCode => count.hashCode;
  @override
  String toString() => 'after $count';
}

/// A repeating schedule.
final class RecurrenceRule {
  RecurrenceRule({
    required this.frequency,
    required this.startDate,
    this.interval = 1,
    this.end = const RecurrenceEnd.never(),
  }) {
    if (frequency == Frequency.custom && interval < 1) {
      // The old engine silently coerced this with `Math.max(1, interval)`,
      // which turns a data bug into a wrong schedule nobody notices.
      throw ArgumentError.value(
        interval,
        'interval',
        'a custom frequency repeats every N days and N must be at least 1',
      );
    }
    final endCondition = end;
    if (endCondition is _OnDate && endCondition.date < startDate) {
      throw ArgumentError.value(
        endCondition.date,
        'end',
        'the end date cannot fall before the start date',
      );
    }
  }

  final Frequency frequency;

  /// The anchor. Every occurrence is derived from this date by index, which
  /// is what keeps a monthly rule on its day-of-month.
  final LocalDate startDate;

  /// Days between occurrences when [frequency] is [Frequency.custom].
  final int interval;

  final RecurrenceEnd end;

  /// Total number of occurrences, or null when the rule never ends.
  int? get totalOccurrences => switch (end) {
        _AfterCount(:final count) => count,
        _ => null,
      };

  /// The end date when [end] is `onDate`, otherwise null. Lets persistence map
  /// the sealed [RecurrenceEnd] without reaching into its private subtypes.
  LocalDate? get endDate => switch (end) {
        _OnDate(:final date) => date,
        _ => null,
      };

  /// The occurrence at [index], zero-based, or null if the rule has ended.
  ///
  /// Always computed from [startDate], never by stepping from the previous
  /// occurrence. That is what makes monthly clamping non-destructive.
  LocalDate? occurrenceAt(int index) {
    if (index < 0) return null;

    final endCondition = end;
    if (endCondition is _AfterCount && index >= endCondition.count) return null;

    final date = _rawOccurrenceAt(index);
    if (endCondition is _OnDate && date > endCondition.date) return null;

    return date;
  }

  LocalDate _rawOccurrenceAt(int index) => switch (frequency) {
        Frequency.daily => startDate.addDays(index),
        Frequency.custom => startDate.addDays(index * interval),
        Frequency.weekly => startDate.addDays(index * 7),
        Frequency.biweekly => startDate.addDays(index * 14),
        Frequency.weekdays => _weekdayAt(index),
        Frequency.monthly => startDate.addMonths(index),
        Frequency.lastDayOfMonth => startDate.addMonths(index).endOfMonth,
      };

  /// The first occurrence, or null if the rule somehow produces none.
  LocalDate? get firstOccurrence => occurrenceAt(0);

  /// The last occurrence, or null when the rule never ends.
  LocalDate? get lastOccurrence {
    final endCondition = end;
    if (endCondition is _AfterCount) {
      return occurrenceAt(endCondition.count - 1);
    }
    if (endCondition is _OnDate) {
      final index = _lastIndexOnOrBefore(endCondition.date);
      return index < 0 ? null : occurrenceAt(index);
    }
    return null; // never ends
  }

  /// Whether [date] is an occurrence of this rule.
  bool includes(LocalDate date) {
    final index = _indexOnOrAfter(date);
    final candidate = occurrenceAt(index);
    return candidate == date;
  }

  /// The next occurrence strictly after [date], or null if there is none.
  LocalDate? nextAfter(LocalDate date) {
    final index = _indexOnOrAfter(date.addDays(1));
    return occurrenceAt(index);
  }

  /// The occurrence on or after [date], or null if there is none.
  LocalDate? onOrAfter(LocalDate date) => occurrenceAt(_indexOnOrAfter(date));

  /// Every occurrence in [from]..[to] inclusive.
  ///
  /// The first index is computed arithmetically rather than by walking from
  /// the start date, so querying a decade-old daily rule costs the same as
  /// querying a new one.
  List<LocalDate> between(LocalDate from, LocalDate to) {
    if (to < from) return const [];

    final dates = <LocalDate>[];
    var index = _indexOnOrAfter(from);
    if (index < 0) index = 0;

    while (true) {
      final date = occurrenceAt(index);
      if (date == null || date > to) break;
      // Guard: a clamped monthly rule can repeat a date (31 Jan and 31 Mar
      // both clamp to 28 Feb only if the anchor moved, which it does not
      // here, but lastDayOfMonth from a mid-month anchor can still land
      // before `from` on the first index).
      if (date >= from) dates.add(date);
      index++;
    }
    return dates;
  }

  /// The next [count] occurrences on or after [from].
  ///
  /// This is what the rule form's live preview shows. Seeing "31 Jan, 28 Feb,
  /// 31 Mar" before saving is how a user learns what a monthly rule on the
  /// 31st actually does, rather than discovering it in March.
  List<LocalDate> preview(int count, {LocalDate? from}) {
    if (count < 1) return const [];
    final anchor = from ?? startDate;

    final dates = <LocalDate>[];
    var index = _indexOnOrAfter(anchor);
    if (index < 0) index = 0;

    while (dates.length < count) {
      final date = occurrenceAt(index);
      if (date == null) break;
      if (date >= anchor) dates.add(date);
      index++;
    }
    return dates;
  }

  /// A plain-language description, for example "Every weekday".
  String describe() => switch (frequency) {
        Frequency.daily => 'Every day',
        Frequency.weekdays => 'Every weekday',
        Frequency.weekly => 'Every week',
        Frequency.biweekly => 'Every 2 weeks',
        Frequency.monthly => 'Every month on the ${_ordinal(startDate.day)}',
        Frequency.lastDayOfMonth => 'Last day of each month',
        Frequency.custom =>
          interval == 1 ? 'Every day' : 'Every $interval days',
      };

  /// The description plus its end condition, for example
  /// "Every week, until 2026-12-31".
  String describeFull() {
    final base = describe();
    return switch (end) {
      _Never() => base,
      _OnDate(:final date) => '$base, until $date',
      _AfterCount(:final count) => '$base, $count time${count == 1 ? '' : 's'}',
    };
  }

  RecurrenceRule copyWith({
    Frequency? frequency,
    LocalDate? startDate,
    int? interval,
    RecurrenceEnd? end,
  }) =>
      RecurrenceRule(
        frequency: frequency ?? this.frequency,
        startDate: startDate ?? this.startDate,
        interval: interval ?? this.interval,
        end: end ?? this.end,
      );

  // ── index maths ─────────────────────────────────────────────────────────

  /// The smallest index whose occurrence falls on or after [date].
  ///
  /// Constant time for every frequency. The estimate can land one step out
  /// because of clamping, so it is corrected by a bounded nudge rather than
  /// trusted outright.
  int _indexOnOrAfter(LocalDate date) {
    if (date <= startDate) return 0;

    var estimate = switch (frequency) {
      Frequency.daily => startDate.daysUntil(date),
      Frequency.custom => _ceilDiv(startDate.daysUntil(date), interval),
      Frequency.weekly => _ceilDiv(startDate.daysUntil(date), 7),
      Frequency.biweekly => _ceilDiv(startDate.daysUntil(date), 14),
      Frequency.weekdays =>
        _weekdayOrdinal(_nextWeekdayOnOrAfter(date)) - _weekdayOrdinal(_start),
      Frequency.monthly || Frequency.lastDayOfMonth => _monthsBetween(date),
    };

    if (estimate < 0) estimate = 0;

    // Correct for clamping. At most a couple of steps in either direction.
    while (estimate > 0 && _rawOccurrenceAt(estimate - 1) >= date) {
      estimate--;
    }
    while (_rawOccurrenceAt(estimate) < date) {
      estimate++;
    }
    return estimate;
  }

  int _lastIndexOnOrBefore(LocalDate date) {
    if (date < startDate) return -1;
    var index = _indexOnOrAfter(date);
    if (_rawOccurrenceAt(index) > date) index--;
    return index;
  }

  int _monthsBetween(LocalDate date) =>
      (date.year - startDate.year) * 12 + (date.month - startDate.month);

  /// The rule's anchor for weekday frequencies: the first weekday on or after
  /// [startDate], so a rule created on a Saturday begins on the Monday.
  LocalDate get _start => frequency == Frequency.weekdays
      ? _nextWeekdayOnOrAfter(startDate)
      : startDate;

  LocalDate _weekdayAt(int index) =>
      _weekdayFromOrdinal(_weekdayOrdinal(_start) + index);

  static LocalDate _nextWeekdayOnOrAfter(LocalDate date) {
    var d = date;
    while (d.weekday > 5) {
      d = d.addDays(1);
    }
    return d;
  }

  /// How many weekdays have elapsed before [date], counting from a fixed
  /// Monday epoch. Defined only for dates that are themselves weekdays.
  static int _weekdayOrdinal(LocalDate date) {
    // 1969-12-29 was a Monday; epochDay -3.
    final k = date.epochDay + 3;
    final week = _floorDiv(k, 7);
    final dayOfWeek = k - week * 7; // 0 = Monday .. 6 = Sunday
    return week * 5 + (dayOfWeek > 4 ? 4 : dayOfWeek);
  }

  static LocalDate _weekdayFromOrdinal(int ordinal) {
    final week = _floorDiv(ordinal, 5);
    final dayOfWeek = ordinal - week * 5; // 0..4
    return LocalDate.fromEpochDay(week * 7 + dayOfWeek - 3);
  }

  static int _floorDiv(int a, int b) {
    final q = a ~/ b;
    return (a % b != 0 && (a < 0) != (b < 0)) ? q - 1 : q;
  }

  static int _ceilDiv(int a, int b) => (a + b - 1) ~/ b;

  static String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }

  @override
  bool operator ==(Object other) =>
      other is RecurrenceRule &&
      other.frequency == frequency &&
      other.startDate == startDate &&
      other.interval == interval &&
      other.end == end;

  @override
  int get hashCode => Object.hash(frequency, startDate, interval, end);

  @override
  String toString() => 'RecurrenceRule(${describeFull()} from $startDate)';
}
