import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('start and end of week', () {
    test('Monday start: a Wednesday goes back to Monday', () {
      final wed = LocalDate(2026, 11, 4);
      expect(wed.weekday, 3);
      expect(startOfWeek(wed), LocalDate(2026, 11, 2));
      expect(endOfWeek(wed), LocalDate(2026, 11, 8));
    });

    test('Sunday start: a Wednesday goes back to Sunday', () {
      final wed = LocalDate(2026, 11, 4);
      expect(
        startOfWeek(wed, weekStart: WeekStart.sunday),
        LocalDate(2026, 11, 1),
      );
      expect(
        endOfWeek(wed, weekStart: WeekStart.sunday),
        LocalDate(2026, 11, 7),
      );
    });

    test('the start of a week is itself', () {
      final mon = LocalDate(2026, 11, 2);
      expect(startOfWeek(mon), mon);
      final sun = LocalDate(2026, 11, 1);
      expect(startOfWeek(sun, weekStart: WeekStart.sunday), sun);
    });

    test('a Sunday belongs to the previous Monday-start week', () {
      expect(startOfWeek(LocalDate(2026, 11, 1)), LocalDate(2026, 10, 26));
    });

    test('crosses a year boundary', () {
      expect(startOfWeek(LocalDate(2027, 1, 1)), LocalDate(2026, 12, 28));
    });

    test('weekDays returns seven consecutive days', () {
      final days = weekDays(LocalDate(2028, 3, 1));
      expect(days.length, 7);
      expect(days.first.weekday, 1);
      for (var i = 1; i < 7; i++) {
        expect(days[i], days[i - 1].addDays(1));
      }
    });

    test('spring-forward weeks still have seven distinct dates', () {
      final days = weekDays(LocalDate(2026, 3, 8), weekStart: WeekStart.sunday);
      expect(days.map((d) => d.toString()).toSet().length, 7);
    });

    test('isWeekend', () {
      expect(isWeekend(LocalDate(2026, 11, 7)), isTrue);
      expect(isWeekend(LocalDate(2026, 11, 8)), isTrue);
      expect(isWeekend(LocalDate(2026, 11, 9)), isFalse);
    });

    test('WeekStart.fromDb defaults to Monday', () {
      expect(WeekStart.fromDb('sunday'), WeekStart.sunday);
      expect(WeekStart.fromDb('monday'), WeekStart.monday);
      expect(WeekStart.fromDb(null), WeekStart.monday);
      expect(WeekStart.fromDb('???'), WeekStart.monday);
    });

    test('a Saturday start (P16): weeks, month grid, week number', () {
      expect(WeekStart.fromDb('saturday'), WeekStart.saturday);
      expect(WeekStart.fromIsoWeekday(6), WeekStart.saturday);
      expect(WeekStart.fromIsoWeekday(7), WeekStart.sunday);
      expect(WeekStart.fromIsoWeekday(1), WeekStart.monday);
      final wed = LocalDate(2026, 11, 4);
      expect(startOfWeek(wed, weekStart: WeekStart.saturday),
          LocalDate(2026, 10, 31));
      expect(endOfWeek(wed, weekStart: WeekStart.saturday),
          LocalDate(2026, 11, 6));
      final grid = monthGrid(2026, 11, weekStart: WeekStart.saturday);
      expect(grid.first.first.weekday, 6);
      expect(grid.every((w) => w.length == 7), isTrue);
      // 1 January 2026 is a Thursday: week 1 starts Saturday 27 December.
      expect(weekNumber(LocalDate(2026, 1, 1), weekStart: WeekStart.saturday),
          (year: 2026, week: 1));
      expect(weekNumber(LocalDate(2026, 1, 3), weekStart: WeekStart.saturday),
          (year: 2026, week: 2));
    });
  });

  group('plan windows', () {
    final anchor = LocalDate(2026, 11, 4); // Wednesday

    test('one day', () {
      expect(windowDates(anchor, PlanWindow.day), [anchor]);
    });

    test('three days start at the anchor', () {
      expect(windowDates(anchor, PlanWindow.threeDay), [
        LocalDate(2026, 11, 4),
        LocalDate(2026, 11, 5),
        LocalDate(2026, 11, 6),
      ]);
    });

    test('a week snaps to the week start', () {
      final w = windowDates(anchor, PlanWindow.week);
      expect(w.first, LocalDate(2026, 11, 2));
      expect(w.last, LocalDate(2026, 11, 8));
      final s =
          windowDates(anchor, PlanWindow.week, weekStart: WeekStart.sunday);
      expect(s.first, LocalDate(2026, 11, 1));
    });

    test('shiftWindow pages by the window length', () {
      expect(shiftWindow(anchor, PlanWindow.day, 1), LocalDate(2026, 11, 5));
      expect(
        shiftWindow(anchor, PlanWindow.threeDay, -1),
        LocalDate(2026, 11, 1),
      );
      expect(shiftWindow(anchor, PlanWindow.week, 2), LocalDate(2026, 11, 18));
    });
  });

  group('week numbers', () {
    test('ISO: 1 January 2026 (a Thursday) is week 1', () {
      expect(weekNumber(LocalDate(2026, 1, 1)), (year: 2026, week: 1));
    });

    test('ISO: late December can be week 1 of the next year', () {
      expect(weekNumber(LocalDate(2024, 12, 30)), (year: 2025, week: 1));
      expect(weekNumber(LocalDate(2024, 12, 31)), (year: 2025, week: 1));
    });

    test('ISO: early January can be week 52 or 53 of the old year', () {
      expect(weekNumber(LocalDate(2021, 1, 1)), (year: 2020, week: 53));
      expect(weekNumber(LocalDate(2027, 1, 1)), (year: 2026, week: 53));
      expect(weekNumber(LocalDate(2022, 1, 2)), (year: 2021, week: 52));
    });

    test('ISO: 53-week year runs to the Sunday', () {
      expect(weekNumber(LocalDate(2020, 12, 31)), (year: 2020, week: 53));
      expect(weekNumber(LocalDate(2021, 1, 3)), (year: 2020, week: 53));
      expect(weekNumber(LocalDate(2021, 1, 4)), (year: 2021, week: 1));
    });

    test('ISO: every day of a week shares one number', () {
      for (final d in weekDays(LocalDate(2026, 6, 10))) {
        expect(weekNumber(d), weekNumber(LocalDate(2026, 6, 10)));
      }
      expect(weekNumber(LocalDate(2026, 6, 10)).week, 24);
    });

    test('Sunday start: week 1 contains 1 January', () {
      expect(
        weekNumber(LocalDate(2023, 1, 1), weekStart: WeekStart.sunday),
        (year: 2023, week: 1),
      );
      expect(
        weekNumber(LocalDate(2022, 12, 31), weekStart: WeekStart.sunday),
        (year: 2022, week: 53),
      );
      expect(
        weekNumber(LocalDate(2024, 12, 29), weekStart: WeekStart.sunday),
        (year: 2025, week: 1),
      );
      expect(
        weekNumber(LocalDate(2026, 1, 1), weekStart: WeekStart.sunday),
        (year: 2026, week: 1),
      );
      expect(
        weekNumber(LocalDate(2026, 1, 4), weekStart: WeekStart.sunday),
        (year: 2026, week: 2),
      );
    });

    test('week numbers increase by one per week across years', () {
      for (final ws in WeekStart.values) {
        var d = startOfWeek(LocalDate(2019, 6, 1), weekStart: ws);
        var previous = weekNumber(d, weekStart: ws);
        for (var i = 0; i < 52 * 12; i++) {
          d = d.addDays(7);
          final n = weekNumber(d, weekStart: ws);
          if (n.year == previous.year) {
            expect(n.week, previous.week + 1, reason: '$d $ws');
          } else {
            expect(n.year, previous.year + 1, reason: '$d $ws');
            expect(n.week, 1, reason: '$d $ws');
            expect(previous.week, anyOf(52, 53), reason: '$d $ws');
          }
          previous = n;
        }
      }
    });
  });

  group('month grid', () {
    test('February 2026 on a Monday start needs five weeks', () {
      final grid = monthGrid(2026, 2);
      expect(grid.length, 5);
      expect(grid.first.first, LocalDate(2026, 1, 26));
      expect(grid.last.last, LocalDate(2026, 3, 1));
    });

    test('February 2026 on a Sunday start is exactly four weeks', () {
      final grid = monthGrid(2026, 2, weekStart: WeekStart.sunday);
      expect(grid.length, 4);
      expect(grid.first.first, LocalDate(2026, 2, 1));
      expect(grid.last.last, LocalDate(2026, 2, 28));
    });

    test('fixedSixRows pads to six weeks', () {
      expect(
          monthGrid(2026, 2, weekStart: WeekStart.sunday, fixedSixRows: true)
              .length,
          6);
      expect(monthGrid(2026, 8, fixedSixRows: true).length, 6);
    });

    test('a month that spills over needs six weeks', () {
      // August 2026 starts on a Saturday and has 31 days.
      expect(monthGrid(2026, 8).length, 6);
    });

    test('every row is seven days, consecutive, covering the month', () {
      for (var m = 1; m <= 12; m++) {
        for (final ws in WeekStart.values) {
          final grid = monthGrid(2028, m, weekStart: ws);
          final flat = grid.expand((w) => w).toList();
          expect(flat.length, grid.length * 7);
          for (var i = 1; i < flat.length; i++) {
            expect(flat[i], flat[i - 1].addDays(1));
          }
          expect(flat.first.weekday, ws.isoWeekday);
          expect(flat.contains(LocalDate(2028, m, 1)), isTrue);
          expect(flat.contains(LocalDate(2028, m, 1).endOfMonth), isTrue);
        }
      }
    });

    test('leap February has 29 in-month days', () {
      final inMonth = monthGrid(2028, 2)
          .expand((w) => w)
          .where((d) => isInMonth(d, 2028, 2));
      expect(inMonth.length, 29);
    });

    test('December grid crosses into January', () {
      final grid = monthGrid(2026, 12);
      expect(grid.last.last.year, 2027);
    });
  });

  group('month arithmetic', () {
    test('firstOfMonthOffset steps whole months and clamps nothing', () {
      expect(
        firstOfMonthOffset(LocalDate(2026, 1, 31), 1),
        LocalDate(2026, 2, 1),
      );
      expect(
        firstOfMonthOffset(LocalDate(2026, 12, 15), 1),
        LocalDate(2027, 1, 1),
      );
      expect(
        firstOfMonthOffset(LocalDate(2026, 1, 15), -1),
        LocalDate(2025, 12, 1),
      );
    });

    test('weeksBetween and monthsBetween', () {
      expect(weeksBetween(LocalDate(2026, 11, 2), LocalDate(2026, 11, 16)), 2);
      expect(weeksBetween(LocalDate(2026, 11, 8), LocalDate(2026, 11, 9)), 1);
      expect(weeksBetween(LocalDate(2026, 11, 9), LocalDate(2026, 11, 2)), -1);
      expect(monthsBetween(LocalDate(2026, 11, 30), LocalDate(2027, 2, 1)), 3);
      expect(monthsBetween(LocalDate(2027, 2, 1), LocalDate(2026, 11, 30)), -3);
    });
  });
}
