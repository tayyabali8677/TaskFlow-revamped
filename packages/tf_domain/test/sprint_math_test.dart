import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

void main() {
  final d = LocalDate(2026, 11, 2); // a Monday

  group('lifecycle', () {
    test('only a planned sprint starts, and not beside an active one', () {
      expect(SprintRules.canStart(SprintPhase.planned, const []), isNull);
      expect(SprintRules.canStart(SprintPhase.planned, [SprintPhase.completed]),
          isNull);
      expect(SprintRules.canStart(SprintPhase.planned, [SprintPhase.active]),
          StartRefusal.otherActive);
      expect(SprintRules.canStart(SprintPhase.active, const []),
          StartRefusal.notPlanned);
      expect(SprintRules.canStart(SprintPhase.completed, const []),
          StartRefusal.notPlanned);
    });

    test('only an active sprint completes', () {
      expect(SprintRules.canComplete(SprintPhase.active), isTrue);
      expect(SprintRules.canComplete(SprintPhase.planned), isFalse);
      expect(SprintRules.canComplete(SprintPhase.completed), isFalse);
    });

    test('days remaining count today and the last day, never negative', () {
      final end = d.addDays(13); // two weeks
      expect(SprintRules.daysRemaining(end, d), 14);
      expect(SprintRules.daysRemaining(end, end), 1);
      expect(SprintRules.daysRemaining(end, end.addDays(1)), 0);
      expect(SprintRules.daysRemaining(end, end.addDays(9)), 0);
      expect(SprintRules.daysOverdue(end, end), 0);
      expect(SprintRules.daysOverdue(end, end.addDays(3)), 3);
    });

    test('the next sprint is the planned one starting soonest, not itself', () {
      expect(
        SprintRules.nextSprintId('a', [
          ('b', d.addDays(14)),
          ('c', d.addDays(7)),
          ('a', d),
        ]),
        'c',
      );
      expect(SprintRules.nextSprintId('a', [('a', d)]), isNull);
      expect(
        SprintRules.nextSprintId('a', [('z', d), ('y', d)]),
        'y',
        reason: 'ties break by id so every device agrees',
      );
    });

    test('phase names round trip', () {
      for (final p in SprintPhase.values) {
        expect(SprintPhase.fromDb(p.dbValue), p);
      }
      expect(SprintPhase.fromDb('nope'), isNull);
    });
  });

  group('burndown', () {
    final start = d;
    final end = d.addDays(4); // five days

    test('points: ideal falls evenly, actual drops on completion days', () {
      final r = sprintBurndown(
        start: start,
        end: end,
        today: d.addDays(2),
        tasks: [
          SprintTaskFact(points: 5, done: true, completedOn: d.addDays(1)),
          const SprintTaskFact(points: 3, done: false),
          SprintTaskFact(points: 2, done: true, completedOn: d.addDays(2)),
        ],
      );
      expect(r.unit, SprintBurndownUnit.points);
      expect(r.total, 10);
      expect([for (final p in r.points) p.ideal], [10, 7.5, 5, 2.5, 0]);
      expect([for (final p in r.points) p.actual], [10, 5, 3, null, null]);
    });

    test('unestimated tasks count as tasks', () {
      final r = sprintBurndown(
        start: start,
        end: end,
        today: end,
        tasks: [
          SprintTaskFact(points: 0, done: true, completedOn: d),
          const SprintTaskFact(points: 0, done: false),
        ],
      );
      expect(r.unit, SprintBurndownUnit.tasks);
      expect(r.total, 2);
      expect([for (final p in r.points) p.actual], [1, 1, 1, 1, 1]);
    });

    test('a done task with no date counts on today, not before', () {
      final r = sprintBurndown(
        start: start,
        end: end,
        today: d.addDays(1),
        tasks: [const SprintTaskFact(points: 4, done: true)],
      );
      expect([for (final p in r.points) p.actual], [4, 0, null, null, null]);
    });

    test('a completion before the start counts from day one', () {
      final r = sprintBurndown(
        start: start,
        end: end,
        today: start,
        tasks: [
          SprintTaskFact(points: 4, done: true, completedOn: d.addDays(-3)),
          const SprintTaskFact(points: 4, done: false),
        ],
      );
      expect(r.points.first.actual, 4);
    });

    test('a one day sprint and an empty sprint do not divide by zero', () {
      final one = sprintBurndown(
        start: start,
        end: start,
        today: start,
        tasks: const [SprintTaskFact(points: 3, done: false)],
      );
      expect(one.points.single.ideal, 0);
      expect(one.points.single.actual, 3);
      final none =
          sprintBurndown(start: start, end: end, today: end, tasks: const []);
      expect(none.total, 0);
      expect([for (final p in none.points) p.ideal], everyElement(0));
      expect([for (final p in none.points) p.actual], everyElement(0));
    });

    test('a sprint spanning a month end and a leap day is plain dates', () {
      final s = LocalDate(2028, 2, 27);
      final r = sprintBurndown(
        start: s,
        end: LocalDate(2028, 3, 2),
        today: LocalDate(2028, 3, 2),
        tasks: [
          SprintTaskFact(
              points: 2, done: true, completedOn: LocalDate(2028, 2, 29)),
        ],
      );
      expect(r.points.length, 5);
      expect(r.points[2].day, LocalDate(2028, 2, 29));
      expect(r.points[1].actual, 2);
      expect(r.points[2].actual, 0);
    });

    test('before the sprint starts nothing is measured yet', () {
      final r = sprintBurndown(
        start: start,
        end: end,
        today: start.addDays(-2),
        tasks: const [SprintTaskFact(points: 3, done: false)],
      );
      expect([for (final p in r.points) p.actual], everyElement(isNull));
    });
  });

  group('velocity', () {
    SprintResult r(int done) => SprintResult(
          id: 'x$done',
          name: 'S$done',
          committedPoints: done + 2,
          donePoints: done,
          committedTasks: 4,
          doneTasks: 3,
        );

    test('the mean of the last three, one decimal', () {
      expect(averageVelocity(const []), isNull);
      expect(averageVelocity([r(10)]), 10);
      expect(averageVelocity([r(10), r(5)]), 7.5);
      expect(averageVelocity([r(30), r(10), r(5), r(6)]), 7);
      expect(averageVelocity([r(1), r(1), r(2)]), 1.3);
    });
  });
}
