/// A calendar date with no time and no timezone.
///
/// This type exists because the previous TaskFlow used `DateTime` for both
/// calendar dates and instants, and the two are not the same thing. Half the
/// bugs in that app came from the confusion: `new Date().toISOString()` returns
/// the **UTC** date, so for a user at UTC+5 "today" flipped at 5am on some
/// screens and at midnight on others. Streaks, finance totals and habit logs
/// disagreed about what day it was.
///
/// Making them separate types means the compiler catches the mistake.
///
/// ### Why the arithmetic avoids `DateTime`
///
/// All date maths here runs on an **epoch day number** (days since
/// 1970-01-01) using exact integer conversions. Nothing routes through
/// `DateTime`, so a daylight-saving transition cannot add or lose a day.
/// `DateTime(2026, 3, 8).add(Duration(days: 1))` is 23 hours on a
/// spring-forward day in some zones and can land back on the same date;
/// `LocalDate.addDays(1)` always advances exactly one calendar day.
///
/// `DateTime` is used in exactly one place: [LocalDate.today], which reads the
/// device's local wall clock. That is the only correct use of it here.
library;

/// An immutable calendar date: year, month and day, nothing else.
final class LocalDate implements Comparable<LocalDate> {
  /// Creates a date from its parts.
  ///
  /// Throws [ArgumentError] if the combination is not a real date, so
  /// 31 February fails loudly rather than silently rolling into March the way
  /// `DateTime` does.
  factory LocalDate(int year, int month, int day) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be 1..12');
    }
    final maxDay = daysInMonth(year, month);
    if (day < 1 || day > maxDay) {
      throw ArgumentError.value(
        day,
        'day',
        'must be 1..$maxDay for ${_pad4(year)}-${_pad2(month)}',
      );
    }
    return LocalDate._(year, month, day);
  }

  const LocalDate._(this.year, this.month, this.day);

  /// The date in the **device's local timezone**.
  ///
  /// Never derive today's date from a UTC instant. That is the original bug.
  factory LocalDate.today({DateTime Function()? clock}) {
    final now = (clock ?? DateTime.now)();
    return LocalDate(now.year, now.month, now.day);
  }

  /// Builds a date from a number of days since the Unix epoch.
  factory LocalDate.fromEpochDay(int epochDay) {
    var z = epochDay + 719468;
    final era = (z >= 0 ? z : z - 146096) ~/ 146097;
    final doe = z - era * 146097;
    final yoe = (doe - doe ~/ 1460 + doe ~/ 36524 - doe ~/ 146096) ~/ 365;
    final doy = doe - (365 * yoe + yoe ~/ 4 - yoe ~/ 100);
    final mp = (5 * doy + 2) ~/ 153;
    final d = doy - (153 * mp + 2) ~/ 5 + 1;
    final m = mp + (mp < 10 ? 3 : -9);
    var y = yoe + era * 400;
    if (m <= 2) y += 1;
    z = 0; // discourage reuse
    return LocalDate._(y, m, d);
  }

  /// Parses `YYYY-MM-DD`.
  ///
  /// Strict on purpose: the length, the separators and the digit count must
  /// all be right. A lenient parser here would let a malformed value reach the
  /// database and sort wrongly.
  factory LocalDate.parse(String iso) {
    final parsed = tryParse(iso);
    if (parsed == null) {
      throw FormatException('Not a YYYY-MM-DD date', iso);
    }
    return parsed;
  }

  /// Like [LocalDate.parse] but returns null instead of throwing.
  static LocalDate? tryParse(String iso) {
    if (iso.length != 10) return null;
    if (iso.codeUnitAt(4) != _dash || iso.codeUnitAt(7) != _dash) return null;

    final y = _digits(iso, 0, 4);
    final m = _digits(iso, 5, 7);
    final d = _digits(iso, 8, 10);
    if (y == null || m == null || d == null) return null;
    if (m < 1 || m > 12) return null;
    if (d < 1 || d > daysInMonth(y, m)) return null;

    return LocalDate._(y, m, d);
  }

  final int year;
  final int month;
  final int day;

  static const int _dash = 0x2D;

  /// Days since 1970-01-01. Negative before it.
  ///
  /// This is the canonical internal representation for all arithmetic and
  /// comparison. Exact integer maths, immune to timezones.
  int get epochDay {
    final y = year - (month <= 2 ? 1 : 0);
    final era = (y >= 0 ? y : y - 399) ~/ 400;
    final yoe = y - era * 400;
    final mp = month + (month > 2 ? -3 : 9);
    final doy = (153 * mp + 2) ~/ 5 + day - 1;
    final doe = yoe * 365 + yoe ~/ 4 - yoe ~/ 100 + doy;
    return era * 146097 + doe - 719468;
  }

  /// ISO weekday: Monday is 1, Sunday is 7.
  int get weekday {
    // 1970-01-01 was a Thursday (ISO 4).
    final w = (epochDay + 3) % 7;
    return (w < 0 ? w + 7 : w) + 1;
  }

  /// Adds [days], which may be negative. Always exact calendar days.
  LocalDate addDays(int days) => LocalDate.fromEpochDay(epochDay + days);

  /// Adds [months], clamping the day to the end of the target month.
  ///
  /// 31 January plus one month is 28 or 29 February, not 2 or 3 March. This
  /// clamping behaviour is what the recurrence engine needs for a "monthly on
  /// the 31st" rule, and it is specified rather than accidental.
  LocalDate addMonths(int months) {
    final total = year * 12 + (month - 1) + months;
    final y = total ~/ 12;
    final m = total % 12 + 1;
    final d = day <= daysInMonth(y, m) ? day : daysInMonth(y, m);
    return LocalDate._(y, m, d);
  }

  /// Adds whole years, clamping 29 February to the 28th in a common year.
  LocalDate addYears(int years) => addMonths(years * 12);

  /// The last day of this date's month.
  LocalDate get endOfMonth =>
      LocalDate._(year, month, daysInMonth(year, month));

  /// The first day of this date's month.
  LocalDate get startOfMonth => LocalDate._(year, month, 1);

  /// Whole days from this date to [other]. Positive if [other] is later.
  int daysUntil(LocalDate other) => other.epochDay - epochDay;

  bool isBefore(LocalDate other) => epochDay < other.epochDay;
  bool isAfter(LocalDate other) => epochDay > other.epochDay;

  /// Whether this date falls in [start]..[end] inclusive.
  bool isBetween(LocalDate start, LocalDate end) =>
      epochDay >= start.epochDay && epochDay <= end.epochDay;

  /// `YYYY-MM-DD`. Sorts lexicographically in the same order as chronologically,
  /// which is why this is also the database storage format.
  @override
  String toString() => '${_pad4(year)}-${_pad2(month)}-${_pad2(day)}';

  @override
  int compareTo(LocalDate other) => epochDay.compareTo(other.epochDay);

  bool operator <(LocalDate other) => epochDay < other.epochDay;
  bool operator <=(LocalDate other) => epochDay <= other.epochDay;
  bool operator >(LocalDate other) => epochDay > other.epochDay;
  bool operator >=(LocalDate other) => epochDay >= other.epochDay;

  @override
  bool operator ==(Object other) =>
      other is LocalDate &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  /// Whether [year] is a leap year in the proleptic Gregorian calendar.
  static bool isLeapYear(int year) =>
      year % 4 == 0 && (year % 100 != 0 || year % 400 == 0);

  /// Number of days in [month] of [year].
  static int daysInMonth(int year, int month) {
    const lengths = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    if (month == 2 && isLeapYear(year)) return 29;
    return lengths[month - 1];
  }

  static int? _digits(String s, int start, int end) {
    var value = 0;
    for (var i = start; i < end; i++) {
      final c = s.codeUnitAt(i);
      if (c < 0x30 || c > 0x39) return null;
      value = value * 10 + (c - 0x30);
    }
    return value;
  }

  static String _pad2(int n) => n.toString().padLeft(2, '0');
  static String _pad4(int n) => n.toString().padLeft(4, '0');
}
