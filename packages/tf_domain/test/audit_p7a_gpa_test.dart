/// P7 audit: the GPA shown to two places must be the exact GPA rounded once.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  test(
      'rounding the stored four places to two never differs from rounding '
      'the exact quotient', () {
    final rnd = Random(7);
    const letters = ['A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'C-', 'D+', 'D'];
    for (var i = 0; i < 200000; i++) {
      final n = 2 + rnd.nextInt(5);
      final courses = [
        for (var c = 0; c < n; c++)
          CourseGrade(
            id: '$c',
            creditsTenths: 1 + rnd.nextInt(60),
            letter: letters[rnd.nextInt(letters.length)],
          ),
      ];
      var w = 0;
      var cr = 0;
      for (final c in courses) {
        w += GradeScale.standard.pointsFor(c.letter)! * c.creditsTenths;
        cr += c.creditsTenths;
      }
      final exactHundredths = (2 * w + 100 * cr) ~/ (200 * cr);
      final shown = (gpa(courses, GradeScale.standard)! + 50) ~/ 100;
      expect(shown, exactHundredths, reason: 'w=$w credits=$cr');
    }
  });
}
