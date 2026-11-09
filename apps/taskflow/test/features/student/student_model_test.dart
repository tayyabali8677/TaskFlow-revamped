/// The figures and filters of Student mode without a screen (P7-T31): integer
/// formatting and parsing, the Overdue and Upcoming filters, and the heat map.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/student/student_model.dart';
import 'package:tf_data/tf_data.dart' show AssignmentRow;
import 'package:tf_domain/tf_domain.dart';

final _today = LocalDate(2026, 11, 4); // a Wednesday

AssignmentRow assignment(
  String id, {
  LocalDate? due,
  String status = 'todo',
  String title = 'T',
  String subject = 's1',
}) =>
    AssignmentRow(
      id: id,
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      subjectId: subject,
      title: title,
      assignmentType: 'homework',
      dueDate: due,
      status: status,
      weightBp: 0,
    );

void main() {
  group('writing integers', () {
    test('grade points are rounded half up to two places', () {
      expect(formatGradePoints(36400), '3.64');
      expect(formatGradePoints(40000), '4.00');
      expect(formatGradePoints(0), '0.00');
      expect(formatGradePoints(37000), '3.70');
      expect(formatGradePoints(35714), '3.57');
      expect(formatGradePoints(35750), '3.58', reason: 'half rounds up');
      expect(formatGradePoints(35749), '3.57');
      expect(formatGradePoints(99), '0.01');
      expect(formatGradePoints(49), '0.00');
    });

    test('credits are tenths', () {
      expect(formatTenths(35), '3.5');
      expect(formatTenths(40), '4');
      expect(formatTenths(0), '0');
      expect(formatTenths(5), '0.5');
      expect(formatTenths(1000), '100');
    });

    test('percents are hundredths, trailing zeros dropped', () {
      expect(formatPercentBp(8700), '87%');
      expect(formatPercentBp(8750), '87.5%');
      expect(formatPercentBp(8735), '87.35%');
      expect(formatPercentBp(8705), '87.05%');
      expect(formatPercentBp(0), '0%');
      expect(formatPercentBp(10000), '100%');
    });
  });

  group('reading integers', () {
    test('credits: whole or one decimal, a comma works, nothing else', () {
      expect(parseCreditsTenths('3'), 30);
      expect(parseCreditsTenths('3.5'), 35);
      expect(parseCreditsTenths(' 3,5 '), 35);
      expect(parseCreditsTenths('0.5'), 5);
      expect(parseCreditsTenths('100'), 1000);
      for (final bad in [
        '',
        'abc',
        '3.55',
        '-1',
        '101',
        '3.5.1',
        '1e2',
        '.5'
      ]) {
        expect(parseCreditsTenths(bad), isNull, reason: bad);
      }
    });

    test('percent: whole, one or two decimals', () {
      expect(parsePercentBp('87'), 8700);
      expect(parsePercentBp('87.5'), 8750);
      expect(parsePercentBp('87.25'), 8725);
      expect(parsePercentBp('87,5'), 8750);
      expect(parsePercentBp('0'), 0);
      expect(parsePercentBp('100'), 10000);
      for (final bad in ['', 'x', '-5', '87.255', '1001', '8 7']) {
        expect(parsePercentBp(bad), isNull, reason: bad);
      }
    });

    test('what is written can be read back', () {
      for (final tenths in [0, 5, 30, 35, 120, 1000]) {
        expect(parseCreditsTenths(formatTenths(tenths)), tenths);
      }
      for (final bp in [0, 5, 100, 8700, 8750, 8735, 10000]) {
        expect(
          parsePercentBp(formatPercentBp(bp).replaceAll('%', '')),
          bp,
        );
      }
    });
  });

  group('filters', () {
    final late = assignment('late', due: _today.addDays(-3));
    final yesterday = assignment('yday', due: _today.addDays(-1));
    final now = assignment('now', due: _today);
    final soon = assignment('soon', due: _today.addDays(2));
    final undated = assignment('undated');
    final doneLate =
        assignment('done', due: _today.addDays(-5), status: 'done');
    final all = [soon, doneLate, undated, now, late, yesterday];

    test('standing', () {
      expect(standingOf(late, _today), AssignmentStanding.overdue);
      expect(standingOf(now, _today), AssignmentStanding.dueToday);
      expect(standingOf(soon, _today), AssignmentStanding.upcoming);
      expect(standingOf(undated, _today), AssignmentStanding.undated);
      expect(standingOf(doneLate, _today), AssignmentStanding.done,
          reason: 'done wins over a past date');
    });

    test('days to the due date', () {
      expect(daysToDue(late, _today), -3);
      expect(daysToDue(now, _today), 0);
      expect(daysToDue(soon, _today), 2);
      expect(daysToDue(undated, _today), isNull);
    });

    test('overdue keeps open work before today', () {
      final ids = visibleAssignments(all,
              filter: AssignmentFilter.overdue, today: _today)
          .map((a) => a.id);
      expect(ids, ['late', 'yday']);
    });

    test('upcoming keeps open work due today or later, soonest first', () {
      final ids = visibleAssignments(all,
              filter: AssignmentFilter.upcoming, today: _today)
          .map((a) => a.id);
      expect(ids, ['now', 'soon']);
    });

    test('all shows everything: overdue, today, upcoming, undated, done', () {
      final ids =
          visibleAssignments(all, filter: AssignmentFilter.all, today: _today)
              .map((a) => a.id);
      expect(ids, ['late', 'yday', 'now', 'soon', 'undated', 'done']);
    });

    test('a subject narrows every filter', () {
      final other = assignment('other', due: _today.addDays(-2), subject: 's2');
      final mixed = [...all, other];
      expect(
        visibleAssignments(mixed,
                filter: AssignmentFilter.overdue,
                today: _today,
                subjectId: 's2')
            .map((a) => a.id),
        ['other'],
      );
      final counts = filterCounts(mixed, _today, subjectId: 's1');
      expect(counts[AssignmentFilter.all], 6);
      expect(counts[AssignmentFilter.overdue], 2);
      expect(counts[AssignmentFilter.upcoming], 2);
    });

    test('equal dates are ordered by title', () {
      final b = assignment('b', due: _today, title: 'Beta');
      final a = assignment('a', due: _today, title: 'Alpha');
      expect(
        visibleAssignments([b, a], filter: AssignmentFilter.all, today: _today)
            .map((x) => x.id),
        ['a', 'b'],
      );
    });
  });

  group('heat map', () {
    test('levels by minutes', () {
      expect(studyLevel(0), 0);
      expect(studyLevel(-5), 0);
      expect(studyLevel(1), 1);
      expect(studyLevel(29), 1);
      expect(studyLevel(30), 2);
      expect(studyLevel(59), 2);
      expect(studyLevel(60), 3);
      expect(studyLevel(119), 3);
      expect(studyLevel(120), 4);
      expect(studyLevel(900), 4);
    });

    test('twelve Monday-first columns ending with the week of today', () {
      final cols = heatmapColumns({}, _today);
      expect(cols, hasLength(12));
      expect(cols.every((c) => c.length == 7), isTrue);
      // The last column is this week: Monday Nov 2 to Sunday Nov 8; days after
      // Wednesday Nov 4 are not yet.
      final last = cols.last;
      expect(last[0]!.date, LocalDate(2026, 11, 2));
      expect(last[2]!.date, _today);
      expect(last[3], isNull);
      expect(last[6], isNull);
      // The first column starts eleven weeks earlier.
      expect(cols.first[0]!.date, LocalDate(2026, 11, 2).addDays(-77));
    });

    test('minutes land on their day, other days are empty', () {
      final cols = heatmapColumns({
        _today: 45,
        _today.addDays(-1): 130,
        _today.addDays(-200): 500,
      }, _today);
      final last = cols.last;
      expect(last[2]!.minutes, 45);
      expect(last[2]!.level, 2);
      expect(last[1]!.minutes, 130);
      expect(last[1]!.level, 4);
      final total = [
        for (final c in cols)
          for (final d in c)
            if (d != null) d.minutes,
      ].fold(0, (a, b) => a + b);
      expect(total, 175, reason: 'a day outside the window is not drawn');
    });

    test('a Sunday today fills the last column completely', () {
      final sunday = LocalDate(2026, 11, 8);
      final cols = heatmapColumns({}, sunday);
      expect(cols.last.every((d) => d != null), isTrue);
      expect(cols.last.last!.date, sunday);
    });
  });
}
