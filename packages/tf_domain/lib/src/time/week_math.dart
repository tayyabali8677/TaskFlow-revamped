/// Week and month arithmetic for the calendar and plan screens.
///
/// Everything runs on [LocalDate] epoch-day maths, so a daylight-saving
/// change can never add or drop a day. The week start (Monday or Sunday) is a
/// setting, so every function takes it as a parameter rather than reading
/// global state.
library;

import '../value_objects/local_date.dart';

/// The first day of the week, a user setting (Monday, Sunday or Saturday:
/// the three CLDR first days).
enum WeekStart {
  monday(1, 'monday'),
  sunday(7, 'sunday'),
  saturday(6, 'saturday');

  const WeekStart(this.isoWeekday, this.dbValue);

  /// ISO weekday number: Monday is 1, Sunday is 7.
  final int isoWeekday;

  /// Stable string written to settings.
  final String dbValue;

  static WeekStart fromDb(String? value) => switch (value) {
        'sunday' => WeekStart.sunday,
        'saturday' => WeekStart.saturday,
        _ => WeekStart.monday,
      };

  /// The week start of an ISO weekday (`TfLocaleFormat.firstWeekday`): 7 is
  /// Sunday, 6 Saturday, anything else Monday.
  static WeekStart fromIsoWeekday(int isoWeekday) => switch (isoWeekday) {
        7 => WeekStart.sunday,
        6 => WeekStart.saturday,
        _ => WeekStart.monday,
      };
}

/// How many days the plan and week screens show at once.
enum PlanWindow {
  day(1),
  threeDay(3),
  week(7);

  const PlanWindow(this.length);

  final int length;
}

/// A week number together with the year that week belongs to. The two differ
/// around New Year: 31 December is often week 1 of the next year.
typedef WeekNumber = ({int year, int week});

/// The first day of the week containing [date].
LocalDate startOfWeek(
  LocalDate date, {
  WeekStart weekStart = WeekStart.monday,
}) {
  final back = (date.weekday - weekStart.isoWeekday) % 7;
  return date.addDays(-back);
}

/// The last day of the week containing [date].
LocalDate endOfWeek(LocalDate date, {WeekStart weekStart = WeekStart.monday}) =>
    startOfWeek(date, weekStart: weekStart).addDays(6);

/// The seven dates of the week containing [date], in order.
List<LocalDate> weekDays(
  LocalDate date, {
  WeekStart weekStart = WeekStart.monday,
}) {
  final first = startOfWeek(date, weekStart: weekStart);
  return [for (var i = 0; i < 7; i++) first.addDays(i)];
}

/// Whether [date] is a Saturday or Sunday.
bool isWeekend(LocalDate date) => date.weekday >= 6;

/// The dates a plan view shows for [window] around [anchor].
///
/// A week window snaps to the week start; day and three-day windows begin at
/// the anchor itself.
List<LocalDate> windowDates(
  LocalDate anchor,
  PlanWindow window, {
  WeekStart weekStart = WeekStart.monday,
}) {
  final first = window == PlanWindow.week
      ? startOfWeek(anchor, weekStart: weekStart)
      : anchor;
  return [for (var i = 0; i < window.length; i++) first.addDays(i)];
}

/// The anchor after paging [pages] windows forward (negative for back).
LocalDate shiftWindow(LocalDate anchor, PlanWindow window, int pages) =>
    anchor.addDays(window.length * pages);

/// The week number of [date].
///
/// With a Monday start this is ISO 8601: week 1 is the week containing the
/// year's first Thursday. With a Sunday or Saturday start it follows the
/// North American and Middle Eastern convention: week 1 is the week
/// containing 1 January.
WeekNumber weekNumber(
  LocalDate date, {
  WeekStart weekStart = WeekStart.monday,
}) {
  final first = startOfWeek(date, weekStart: weekStart);
  if (weekStart == WeekStart.monday) {
    final thursday = first.addDays(3);
    final jan1 = LocalDate(thursday.year, 1, 1);
    return (year: thursday.year, week: jan1.daysUntil(thursday) ~/ 7 + 1);
  }
  final last = first.addDays(6);
  final week1 = startOfWeek(
    LocalDate(last.year, 1, 1),
    weekStart: weekStart,
  );
  return (year: last.year, week: week1.daysUntil(first) ~/ 7 + 1);
}

/// The first day of the month [months] after the month of [date].
LocalDate firstOfMonthOffset(LocalDate date, int months) =>
    date.startOfMonth.addMonths(months);

/// The weeks of a month grid, each a list of seven dates.
///
/// The grid starts on the week containing the 1st and ends on the week
/// containing the last day. With [fixedSixRows] it is padded to six weeks so
/// the screen does not change height between months.
List<List<LocalDate>> monthGrid(
  int year,
  int month, {
  WeekStart weekStart = WeekStart.monday,
  bool fixedSixRows = false,
}) {
  final first = LocalDate(year, month, 1);
  final last = first.endOfMonth;
  var cursor = startOfWeek(first, weekStart: weekStart);
  final end = endOfWeek(last, weekStart: weekStart);
  final weeks = <List<LocalDate>>[];
  while (cursor <= end || (fixedSixRows && weeks.length < 6)) {
    weeks.add([for (var i = 0; i < 7; i++) cursor.addDays(i)]);
    cursor = cursor.addDays(7);
  }
  return weeks;
}

/// Whether [date] falls in [month] of [year], for dimming the padding days of
/// a month grid.
bool isInMonth(LocalDate date, int year, int month) =>
    date.year == year && date.month == month;

/// Whole weeks from the week containing [a] to the week containing [b].
int weeksBetween(
  LocalDate a,
  LocalDate b, {
  WeekStart weekStart = WeekStart.monday,
}) =>
    startOfWeek(a, weekStart: weekStart)
        .daysUntil(startOfWeek(b, weekStart: weekStart)) ~/
    7;

/// Calendar months from the month of [a] to the month of [b].
int monthsBetween(LocalDate a, LocalDate b) =>
    (b.year - a.year) * 12 + (b.month - a.month);
