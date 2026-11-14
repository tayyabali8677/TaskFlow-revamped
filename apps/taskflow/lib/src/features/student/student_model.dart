/// Student mode rules that belong to the screen (P7-T31, S-35): how integer
/// figures are written and read, which assignments an Overdue or Upcoming
/// filter keeps, and the study heat map's cells.
///
/// **Integers only.** A grade point is an integer in units of 0.0001, credits
/// are integer tenths and a percent is an integer in hundredths of a percent
/// (the domain's units, `tf_domain` `student/grading.dart`). Nothing here
/// builds a `double`: text is split at the decimal point and the two halves
/// are read as integers, and a figure is written from integer division.
library;

import 'package:tf_data/tf_data.dart' show AssignmentRow;
import 'package:tf_domain/tf_domain.dart';

/// Grade points written to two places, rounded half up: `36400` is `3.64`.
/// With [format] the point and the digits follow the language and the Number
/// format setting (`3,64`, `٣٫٦٤`); without it the text is plain ASCII, which
/// is also what an editable field shows.
String formatGradePoints(int points, {TfLocaleFormat? format}) {
  final hundredths = (points + 50) ~/ 100;
  if (format != null) return format.formatFixed(hundredths, 2);
  final whole = hundredths ~/ 100;
  final frac = (hundredths % 100).toString().padLeft(2, '0');
  return '$whole.$frac';
}

/// Credits in tenths: `35` is `3.5`, `40` is `4`.
String formatTenths(int tenths, {TfLocaleFormat? format}) {
  final whole = tenths ~/ 10;
  final frac = tenths % 10;
  if (format != null) {
    return frac == 0
        ? format.formatFixed(whole, 0)
        : format.formatFixed(tenths, 1);
  }
  return frac == 0 ? '$whole' : '$whole.$frac';
}

/// A percent held in hundredths: `8700` is `87%`, `8750` is `87.5%`, `8735`
/// is `87.35%`. With [format] the point and digits follow the language.
String formatPercentBp(int bp, {TfLocaleFormat? format}) {
  final whole = bp ~/ 100;
  final frac = bp % 100;
  if (format != null) {
    final number = frac == 0
        ? format.formatFixed(whole, 0)
        : frac % 10 == 0
            ? format.formatFixed(bp ~/ 10, 1)
            : format.formatFixed(bp, 2);
    return '$number%';
  }
  if (frac == 0) return '$whole%';
  final digits = frac.toString().padLeft(2, '0');
  final trimmed = digits.endsWith('0') ? digits.substring(0, 1) : digits;
  return '$whole.$trimmed%';
}

final RegExp _decimal = RegExp(r'^(\d{1,4})(?:[.,](\d{0,2}))?$');

/// Reads `3`, `3.5` or `3,5` as credits in tenths (`30`, `35`, `35`); null for
/// anything else, for more than one decimal place and for more than 100
/// credits.
int? parseCreditsTenths(String text) {
  final m = _decimal.firstMatch(text.trim());
  if (m == null) return null;
  final frac = m.group(2) ?? '';
  if (frac.length > 1) return null;
  final tenths =
      int.parse(m.group(1)!) * 10 + (frac.isEmpty ? 0 : int.parse(frac));
  return tenths > 1000 ? null : tenths;
}

/// Reads `87` or `87.5` or `87.25` as a percent in hundredths (`8700`,
/// `8750`, `8725`); null for anything else and for more than 1000%.
int? parsePercentBp(String text) {
  final m = _decimal.firstMatch(text.trim());
  if (m == null) return null;
  final frac = (m.group(2) ?? '').padRight(2, '0');
  final bp = int.parse(m.group(1)!) * 100 + int.parse(frac);
  return bp > 100000 ? null : bp;
}

/// The assignment filters of the table.
enum AssignmentFilter { all, overdue, upcoming }

/// Where an assignment stands against [today].
enum AssignmentStanding { done, overdue, dueToday, upcoming, undated }

AssignmentStanding standingOf(AssignmentRow a, LocalDate today) {
  if (a.status == 'done') return AssignmentStanding.done;
  final due = a.dueDate;
  if (due == null) return AssignmentStanding.undated;
  if (due.isBefore(today)) return AssignmentStanding.overdue;
  if (due == today) return AssignmentStanding.dueToday;
  return AssignmentStanding.upcoming;
}

/// Whole days from [today] to the due date: negative when overdue, null when
/// there is none.
int? daysToDue(AssignmentRow a, LocalDate today) {
  final due = a.dueDate;
  return due == null ? null : today.daysUntil(due);
}

/// Whether [filter] keeps [a]. Upcoming is open work due today or later.
bool keeps(AssignmentFilter filter, AssignmentRow a, LocalDate today) {
  final s = standingOf(a, today);
  return switch (filter) {
    AssignmentFilter.all => true,
    AssignmentFilter.overdue => s == AssignmentStanding.overdue,
    AssignmentFilter.upcoming =>
      s == AssignmentStanding.dueToday || s == AssignmentStanding.upcoming,
  };
}

/// The assignments of [rows] that pass the filter and, when given, the
/// subject, in the order the table shows them: overdue first (oldest due date
/// first), then by due date, undated and done last.
List<AssignmentRow> visibleAssignments(
  List<AssignmentRow> rows, {
  required AssignmentFilter filter,
  required LocalDate today,
  String? subjectId,
}) {
  int rank(AssignmentRow a) => switch (standingOf(a, today)) {
        AssignmentStanding.overdue => 0,
        AssignmentStanding.dueToday => 1,
        AssignmentStanding.upcoming => 2,
        AssignmentStanding.undated => 3,
        AssignmentStanding.done => 4,
      };
  final kept = [
    for (final a in rows)
      if (keeps(filter, a, today) &&
          (subjectId == null || a.subjectId == subjectId))
        a,
  ]..sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      if (byRank != 0) return byRank;
      final ad = a.dueDate;
      final bd = b.dueDate;
      if (ad != null && bd != null && ad != bd) return ad.compareTo(bd);
      return a.title.compareTo(b.title);
    });
  return kept;
}

/// How many of [rows] each filter keeps (for the tab counts).
Map<AssignmentFilter, int> filterCounts(
  List<AssignmentRow> rows,
  LocalDate today, {
  String? subjectId,
}) =>
    {
      for (final f in AssignmentFilter.values)
        f: visibleAssignments(
          rows,
          filter: f,
          today: today,
          subjectId: subjectId,
        ).length,
    };

/// One day of the study heat map.
final class StudyCell {
  const StudyCell({required this.date, required this.minutes});

  final LocalDate date;
  final int minutes;

  /// 0 for nothing, then 1 to 4 by minutes studied that day.
  int get level => studyLevel(minutes);
}

/// The heat level of a day's minutes: none, under half an hour, under an
/// hour, under two hours, two hours or more.
int studyLevel(int minutes) {
  if (minutes <= 0) return 0;
  if (minutes < 30) return 1;
  if (minutes < 60) return 2;
  if (minutes < 120) return 3;
  return 4;
}

/// The last [weeks] weeks as columns of seven days, Monday first, the last
/// column holding [today]. Days after today are null (not yet).
List<List<StudyCell?>> heatmapColumns(
  Map<LocalDate, int> byDay,
  LocalDate today, {
  int weeks = 12,
}) {
  final monday = today.addDays(-(today.weekday - 1));
  final first = monday.addDays(-7 * (weeks - 1));
  return [
    for (var w = 0; w < weeks; w++)
      [
        for (var d = 0; d < 7; d++)
          () {
            final date = first.addDays(w * 7 + d);
            return date.isAfter(today)
                ? null
                : StudyCell(date: date, minutes: byDay[date] ?? 0);
          }(),
      ],
  ];
}
