/// A calendar month with no day and no timezone.
///
/// Budgets, statements and analytics are all "per month". A month is its own
/// type, not a [LocalDate] on the first of the month, so a budget cannot be
/// accidentally keyed to the 17th, and the storage form (`YYYY-MM`) sorts the
/// same way the months do.
library;

import 'local_date.dart';

final class LocalMonth implements Comparable<LocalMonth> {
  /// Creates a month. Throws [ArgumentError] unless [month] is 1..12.
  factory LocalMonth(int year, int month) {
    if (month < 1 || month > 12) {
      throw ArgumentError.value(month, 'month', 'must be 1..12');
    }
    if (year < 0 || year > 9999) {
      throw ArgumentError.value(year, 'year', 'must be 0..9999');
    }
    return LocalMonth._(year, month);
  }

  const LocalMonth._(this.year, this.month);

  /// The month containing [date].
  factory LocalMonth.of(LocalDate date) => LocalMonth._(date.year, date.month);

  /// Parses `YYYY-MM`. Throws [FormatException] otherwise.
  factory LocalMonth.parse(String text) {
    final parsed = tryParse(text);
    if (parsed == null) {
      throw FormatException('expected YYYY-MM', text);
    }
    return parsed;
  }

  /// Like [parse] but returns null on bad input.
  static LocalMonth? tryParse(String text) {
    final match = RegExp(r'^(\d{4})-(\d{2})$').firstMatch(text);
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    if (month < 1 || month > 12) return null;
    return LocalMonth._(year, month);
  }

  final int year;

  /// 1 to 12.
  final int month;

  /// The first day of the month.
  LocalDate get start => LocalDate(year, month, 1);

  /// The last day of the month.
  LocalDate get end => start.endOfMonth;

  int get daysInMonth => LocalDate.daysInMonth(year, month);

  /// Whether [date] falls in this month.
  bool contains(LocalDate date) => date.year == year && date.month == month;

  /// This month shifted by [months], which may be negative.
  LocalMonth plusMonths(int months) {
    final total = year * 12 + (month - 1) + months;
    // Dart's `%` is never negative, so floor the year with it; `~/` truncates
    // toward zero and would turn month -1 into year 0, month 12.
    final m0 = total % 12;
    return LocalMonth((total - m0) ~/ 12, m0 + 1);
  }

  LocalMonth get next => plusMonths(1);
  LocalMonth get previous => plusMonths(-1);

  /// Whole months from this month to [other]; positive if [other] is later.
  int monthsUntil(LocalMonth other) =>
      (other.year - year) * 12 + (other.month - month);

  /// Every month from this one to [last] inclusive.
  List<LocalMonth> through(LocalMonth last) => [
        for (var i = 0; i <= monthsUntil(last); i++) plusMonths(i),
      ];

  /// `YYYY-MM`, the storage form.
  @override
  String toString() =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}';

  @override
  int compareTo(LocalMonth other) =>
      (year * 12 + month).compareTo(other.year * 12 + other.month);

  bool operator <(LocalMonth other) => compareTo(other) < 0;
  bool operator <=(LocalMonth other) => compareTo(other) <= 0;
  bool operator >(LocalMonth other) => compareTo(other) > 0;
  bool operator >=(LocalMonth other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is LocalMonth && other.year == year && other.month == month;

  @override
  int get hashCode => Object.hash(year, month);
}
