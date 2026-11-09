import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

CourseGrade c(String id, int credits, String? letter,
        {String? target, String? semester}) =>
    CourseGrade(
      id: id,
      creditsTenths: credits,
      letter: letter,
      targetLetter: target,
      semester: semester,
    );

void main() {
  const scale = GradeScale.standard;

  group('GradeScale', () {
    test('the old letter map', () {
      expect(scale.pointsFor('A+'), 40000);
      expect(scale.pointsFor('a'), 40000);
      expect(scale.pointsFor(' A- '), 37000);
      expect(scale.pointsFor('B+'), 33000);
      expect(scale.pointsFor('F'), 0);
    });

    test('an unknown or empty letter is not zero', () {
      expect(scale.pointsFor('Z'), isNull);
      expect(scale.pointsFor(''), isNull);
      expect(scale.pointsFor(null), isNull);
    });

    test('percent to letter', () {
      expect(scale.letterForPercentBp(9700), 'A+');
      expect(scale.letterForPercentBp(9299), 'A-');
      expect(scale.letterForPercentBp(5999), 'F');
      expect(scale.letterForPercentBp(0), 'F');
    });

    test('a configured scale replaces the map', () {
      const pass = GradeScale([
        GradeStep('P', 40000, minPercentBp: 5000),
        GradeStep('NP', 0, minPercentBp: 0),
      ]);
      expect(pass.pointsFor('P'), 40000);
      expect(pass.pointsFor('A'), isNull);
      expect(pass.letterForPercentBp(5000), 'P');
    });
  });

  group('gpa', () {
    test('credit-weighted, rounded half up, in exact integers', () {
      // (4.0 * 3 + 3.0 * 1) / 4 = 3.75
      expect(gpa([c('a', 30, 'A'), c('b', 10, 'B')], scale), 37500);
      // (3.7*3 + 3.3*3 + 2.0*2) / 8 = 3.125 -> 31250
      expect(
        gpa([c('a', 30, 'A-'), c('b', 30, 'B+'), c('c', 20, 'C')], scale),
        31250,
      );
    });

    test('ungraded, unknown and zero-credit courses are left out', () {
      expect(gpa([c('a', 30, 'A'), c('b', 30, null)], scale), 40000);
      expect(gpa([c('a', 30, 'A'), c('b', 30, 'Q')], scale), 40000);
      expect(gpa([c('a', 30, 'A'), c('b', 0, 'F')], scale), 40000);
    });

    test('nothing graded is null, not zero', () {
      expect(gpa(const [], scale), isNull);
      expect(gpa([c('a', 30, null)], scale), isNull);
      expect(gpa([c('a', 0, 'A')], scale), isNull);
    });

    test('an F counts against the GPA but earns no credits', () {
      final courses = [c('a', 30, 'A'), c('b', 30, 'F')];
      expect(gpa(courses, scale), 20000);
      expect(creditsCompleted(courses, scale), 30);
    });

    test('rounding is half up at the last unit', () {
      // 3.3 and 4.0 over 3 and 1 credits: (3.3*1 + 4.0*2)/3 = 3.7666.. -> 37667
      expect(gpa([c('a', 10, 'B+'), c('b', 20, 'A')], scale), 37667);
    });
  });

  group('projectedGpa', () {
    test('ungraded courses take their target', () {
      final courses = [
        c('a', 30, 'A'),
        c('b', 30, null, target: 'B'),
        c('c', 30, null),
      ];
      expect(gpa(courses, scale), 40000);
      expect(projectedGpa(courses, scale), 35000);
    });

    test('a graded course keeps its letter over its target', () {
      expect(
        projectedGpa([c('a', 30, 'C', target: 'A')], scale),
        20000,
      );
    });
  });

  group('gpaTrend', () {
    test('semester and running GPA in the order given', () {
      final courses = [
        c('a', 30, 'A', semester: 'S1'),
        c('b', 30, 'C', semester: 'S2'),
        c('c', 30, null, semester: 'S3'),
      ];
      final t = gpaTrend(courses, scale, ['S1', 'S2', 'S3', 'S4']);
      expect([for (final p in t) p.semester], ['S1', 'S2']);
      expect(t[0].semesterGpa, 40000);
      expect(t[0].cumulativeGpa, 40000);
      expect(t[1].semesterGpa, 20000);
      expect(t[1].cumulativeGpa, 30000);
    });
  });

  group('weightedCoursePercentBp', () {
    test('the weighted mean of what is graded', () {
      expect(
        weightedCoursePercentBp(const [
          GradedItem(scoreBp: 9000, weightBp: 3000),
          GradedItem(scoreBp: 8000, weightBp: 1000),
          GradedItem(weightBp: 6000),
        ]),
        8750,
      );
    });

    test('nothing graded with weight is null', () {
      expect(weightedCoursePercentBp(const []), isNull);
      expect(
        weightedCoursePercentBp(const [GradedItem(scoreBp: 9000, weightBp: 0)]),
        isNull,
      );
    });
  });

  group('exams and study', () {
    test('countdown', () {
      final today = LocalDate(2026, 3, 1);
      expect(examCountdownDays(LocalDate(2026, 3, 11), today), 10);
      expect(examCountdownDays(today, today), 0);
      expect(examCountdownDays(LocalDate(2026, 2, 27), today), -2);
    });

    test('study totals by day and subject, ignoring non-positive minutes', () {
      final d = LocalDate(2026, 3, 1);
      final t = studyTotals([
        StudyBlock(subjectId: 'a', minutes: 30, onDate: d),
        StudyBlock(subjectId: 'a', minutes: 20, onDate: d.addDays(1)),
        StudyBlock(subjectId: 'b', minutes: 10, onDate: d),
        StudyBlock(subjectId: 'b', minutes: 0, onDate: d),
        StudyBlock(subjectId: 'b', minutes: -5, onDate: d),
      ]);
      expect(t.byDay[d], 40);
      expect(t.bySubject['a'], 50);
      expect(t.totalMinutes, 60);
    });
  });
}
