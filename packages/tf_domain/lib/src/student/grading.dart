/// Student mode rules (S-35): grade scale, GPA, weighted course grade, credits,
/// projected GPA, exam countdown and study totals.
///
/// Pure functions over plain values. **No `double`**: a grade point is an
/// integer in units of 0.0001 ([GradePoints], so 3.7 is 37000), credits are
/// integer tenths (3.5 credits is 35) and a percent grade is an integer in
/// hundredths of a percent (85.5% is 8550). A GPA is therefore exactly
/// reproducible on every platform, which a float fold is not.
///
/// The default scale is the old app's letter map (`GRADE_POINTS`: A+ and A 4.0,
/// A- 3.7, B+ 3.3 ... F 0); it is data, so a person can configure another
/// (decision D-10).
library;

import '../value_objects/local_date.dart';

/// Grade points in units of 0.0001 (a 4.0 is `40000`).
typedef GradePoints = int;

/// One letter of a scale.
final class GradeStep {
  const GradeStep(this.letter, this.points, {this.minPercentBp});

  /// `A+`, `B`, ...
  final String letter;

  /// The points this letter is worth.
  final GradePoints points;

  /// The least percent (in hundredths of a percent) that earns this letter,
  /// or null when the scale cannot be read from a percent.
  final int? minPercentBp;
}

/// A letter scale: ordered best first.
final class GradeScale {
  const GradeScale(this.steps);

  /// The old app's scale, with the usual percent cut-offs.
  static const GradeScale standard = GradeScale([
    GradeStep('A+', 40000, minPercentBp: 9700),
    GradeStep('A', 40000, minPercentBp: 9300),
    GradeStep('A-', 37000, minPercentBp: 9000),
    GradeStep('B+', 33000, minPercentBp: 8700),
    GradeStep('B', 30000, minPercentBp: 8300),
    GradeStep('B-', 27000, minPercentBp: 8000),
    GradeStep('C+', 23000, minPercentBp: 7700),
    GradeStep('C', 20000, minPercentBp: 7300),
    GradeStep('C-', 17000, minPercentBp: 7000),
    GradeStep('D+', 13000, minPercentBp: 6700),
    GradeStep('D', 10000, minPercentBp: 6000),
    GradeStep('F', 0, minPercentBp: 0),
  ]);

  final List<GradeStep> steps;

  /// The points for [letter] (case-insensitive, trimmed), or null when the
  /// scale has no such letter (an ungraded or unknown grade is not zero).
  GradePoints? pointsFor(String? letter) {
    final wanted = letter?.trim().toUpperCase();
    if (wanted == null || wanted.isEmpty) return null;
    for (final s in steps) {
      if (s.letter.toUpperCase() == wanted) return s.points;
    }
    return null;
  }

  /// The letter a percent (hundredths of a percent) earns, or null when no
  /// step has a cut-off.
  String? letterForPercentBp(int percentBp) {
    for (final s in steps) {
      final min = s.minPercentBp;
      if (min != null && percentBp >= min) return s.letter;
    }
    return null;
  }
}

/// One course for the GPA.
final class CourseGrade {
  const CourseGrade({
    required this.id,
    required this.creditsTenths,
    this.letter,
    this.targetLetter,
    this.semester,
  });

  final String id;

  /// Credits in tenths (3.5 credits is 35).
  final int creditsTenths;

  /// The final letter, or null while the course is not graded.
  final String? letter;

  /// The letter the student is aiming for (used by [projectedGpa]).
  final String? targetLetter;

  /// A label that orders semesters through the list given to [gpaTrend].
  final String? semester;
}

/// Rounds `numerator / denominator` half up (both positive).
int _divRound(int numerator, int denominator) =>
    (numerator * 2 + denominator) ~/ (denominator * 2);

/// The credit-weighted GPA of the graded courses, in grade points (units of
/// 0.0001), or null when no course is graded or the graded ones carry no
/// credit. An ungraded course, one with an unknown letter and one with zero
/// credits are left out (they are not a zero).
GradePoints? gpa(Iterable<CourseGrade> courses, GradeScale scale) {
  var weighted = 0;
  var credits = 0;
  for (final c in courses) {
    final p = scale.pointsFor(c.letter);
    if (p == null || c.creditsTenths <= 0) continue;
    weighted += p * c.creditsTenths;
    credits += c.creditsTenths;
  }
  return credits == 0 ? null : _gpaRound(weighted, credits);
}

/// [_divRound] for a GPA that is shown to two places (hundredths, half up).
///
/// Rounding to four places and then the screen rounding to two is a double
/// rounding: 2.09496 becomes 2.0950 and is shown as 2.10 where the exact value
/// rounds to 2.09. A value that lands on a two-place half boundary (...50) from
/// below is therefore stored one unit lower (...49), so rounding it again
/// gives the same two places as rounding the exact quotient.
int _gpaRound(int numerator, int denominator) {
  final q = _divRound(numerator, denominator);
  return q % 100 == 50 && numerator < q * denominator ? q - 1 : q;
}

/// The GPA if every ungraded course that has a target letter ends on it. A
/// graded course keeps its letter; a course with neither is left out.
GradePoints? projectedGpa(Iterable<CourseGrade> courses, GradeScale scale) =>
    gpa([
      for (final c in courses)
        CourseGrade(
          id: c.id,
          creditsTenths: c.creditsTenths,
          letter: scale.pointsFor(c.letter) != null ? c.letter : c.targetLetter,
          semester: c.semester,
        ),
    ], scale);

/// Credits earned, in tenths: graded courses whose letter is worth more than
/// zero (a fail is attempted, not earned).
int creditsCompleted(Iterable<CourseGrade> courses, GradeScale scale) {
  var sum = 0;
  for (final c in courses) {
    final p = scale.pointsFor(c.letter);
    if (p != null && p > 0 && c.creditsTenths > 0) sum += c.creditsTenths;
  }
  return sum;
}

/// The GPA of each semester in [order] (those with no graded course are
/// omitted), then the running GPA through that semester.
final class GpaTrendPoint {
  const GpaTrendPoint({
    required this.semester,
    required this.semesterGpa,
    required this.cumulativeGpa,
  });

  final String semester;
  final GradePoints semesterGpa;
  final GradePoints cumulativeGpa;
}

/// The per-semester and cumulative GPA, in the order of [semesterOrder].
List<GpaTrendPoint> gpaTrend(
  Iterable<CourseGrade> courses,
  GradeScale scale,
  List<String> semesterOrder,
) {
  final all = courses.toList();
  final out = <GpaTrendPoint>[];
  final seen = <CourseGrade>[];
  for (final semester in semesterOrder) {
    final inSemester = [
      for (final c in all)
        if (c.semester == semester) c,
    ];
    seen.addAll(inSemester);
    final own = gpa(inSemester, scale);
    final running = gpa(seen, scale);
    if (own != null && running != null) {
      out.add(GpaTrendPoint(
        semester: semester,
        semesterGpa: own,
        cumulativeGpa: running,
      ));
    }
  }
  return out;
}

/// One graded piece of a course (an assignment or an exam).
final class GradedItem {
  const GradedItem({this.scoreBp, required this.weightBp});

  /// The score in hundredths of a percent, or null while ungraded.
  final int? scoreBp;

  /// The weight in hundredths of a percent of the course.
  final int weightBp;
}

/// The course grade so far, in hundredths of a percent: the weighted mean of
/// the graded items, so a course that is half marked is judged on that half.
/// Null when nothing graded carries weight.
int? weightedCoursePercentBp(Iterable<GradedItem> items) {
  var sum = 0;
  var weight = 0;
  for (final i in items) {
    final s = i.scoreBp;
    if (s == null || i.weightBp <= 0) continue;
    sum += s * i.weightBp;
    weight += i.weightBp;
  }
  return weight == 0 ? null : _divRound(sum, weight);
}

/// Whole days from [today] to [examDate]; negative once it has passed.
int examCountdownDays(LocalDate examDate, LocalDate today) =>
    today.daysUntil(examDate);

/// Study minutes per day, then per subject, for the heat map and the totals.
final class StudyTotals {
  const StudyTotals({required this.byDay, required this.bySubject});

  final Map<LocalDate, int> byDay;
  final Map<String, int> bySubject;

  int get totalMinutes => byDay.values.fold(0, (a, b) => a + b);
}

/// One logged study block.
final class StudyBlock {
  const StudyBlock({
    required this.subjectId,
    required this.minutes,
    required this.onDate,
  });

  final String subjectId;
  final int minutes;
  final LocalDate onDate;
}

/// Totals of [blocks]. Non-positive minutes are ignored.
StudyTotals studyTotals(Iterable<StudyBlock> blocks) {
  final byDay = <LocalDate, int>{};
  final bySubject = <String, int>{};
  for (final b in blocks) {
    if (b.minutes <= 0) continue;
    byDay[b.onDate] = (byDay[b.onDate] ?? 0) + b.minutes;
    bySubject[b.subjectId] = (bySubject[b.subjectId] ?? 0) + b.minutes;
  }
  return StudyTotals(
    byDay: Map.unmodifiable(byDay),
    bySubject: Map.unmodifiable(bySubject),
  );
}
