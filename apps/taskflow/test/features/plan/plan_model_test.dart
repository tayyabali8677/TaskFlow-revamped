/// The daily plan's pure rules: capacity, the visible range, the priority
/// tabs and where a drop lands.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/calendar/calendar_model.dart';
import 'package:taskflow/src/features/plan/plan_model.dart';
import 'package:tf_domain/tf_domain.dart';

import '../recurrence/series_fixture.dart';

CalendarItem _block(
  String id,
  int start,
  int minutes, {
  CalendarItemKind kind = CalendarItemKind.task,
}) =>
    CalendarItem(
      id: id,
      kind: kind,
      title: id,
      date: LocalDate(2026, 11, 2),
      startMinute: start,
      durationMinutes: minutes,
      taskId: id,
    );

void main() {
  group('capacity', () {
    test('planned time is counted inside the 09:00 to 17:00 window', () {
      final c = planCapacity([
        _block('a', 9 * 60, 90),
        _block('b', 13 * 60, 60),
        _block('early', 6 * 60, 60),
      ], EnergyProfile.defaults);
      expect(c.scheduledMinutes, 150, reason: 'the 06:00 block is outside');
      expect(c.availableMinutes, 8 * 60);
      expect(c.remainingMinutes, 330);
      expect(c.isOverCommitted, isFalse);
    });

    test('more than the window holds is over-committed', () {
      final c = planCapacity([
        _block('a', 9 * 60, 240),
        _block('b', 13 * 60, 240),
        _block('c', 16 * 60, 60),
      ], EnergyProfile.defaults);
      expect(c.scheduledMinutes, 540);
      expect(c.isOverCommitted, isTrue);
    });

    test('overlap is double-booking, not extra capacity', () {
      final c = planCapacity([
        _block('a', 9 * 60, 60),
        _block('b', 9 * 60 + 30, 60),
      ], EnergyProfile.defaults);
      expect(c.hasDoubleBooking, isTrue);
      expect(c.overlapMinutes, 30);
    });

    test('focus phases and all-day items take no part', () {
      final c = planCapacity([
        _block('f', 9 * 60, 120, kind: CalendarItemKind.focus),
        CalendarItem(
          id: 'd',
          kind: CalendarItemKind.task,
          title: 'd',
          date: LocalDate(2026, 11, 2),
          durationMinutes: 60,
        ),
      ], EnergyProfile.defaults);
      expect(c.scheduledMinutes, 0);
    });

    test('peak work beyond the peak hours is reported', () {
      final c = planCapacity([
        _block('a', 9 * 60, 180),
        _block('b', 9 * 60, 180),
      ], EnergyProfile.defaults);
      expect(c.overCommittedIn(EnergyLevel.peak), greaterThan(0));
    });

    test('an empty day has all of its window free', () {
      final c = planCapacity(const [], EnergyProfile.defaults);
      expect(c.scheduledMinutes, 0);
      expect(c.remainingMinutes, 8 * 60);
    });
  });

  group('visible range', () {
    test('06:00 to 22:00 unless a block lies outside', () {
      expect(planRange(const []), (start: 360, end: 1320));
      expect(planRange([_block('a', 9 * 60, 60)]), (start: 360, end: 1320));
    });

    test('widens to whole hours around an early or late block', () {
      expect(planRange([_block('a', 5 * 60 + 30, 30)]).start, 5 * 60);
      expect(planRange([_block('a', 22 * 60 + 15, 60)]).end, 24 * 60);
    });
  });

  group('priority tabs', () {
    test('rows fall under the right tab and the counts add up', () async {
      final w = await SeriesWorld.open();
      final rows = [
        await w.tasks.create(title: 'vh', priority: Priority.veryHigh),
        await w.tasks.create(title: 'h', priority: Priority.high),
        await w.tasks.create(title: 'm'),
        await w.tasks.create(title: 'l', priority: Priority.low),
        await w.tasks.create(title: 'vl', priority: Priority.veryLow),
      ];
      expect(candidatesIn(rows, PlanTab.all), hasLength(5));
      expect(candidatesIn(rows, PlanTab.high).map((r) => r.title), ['vh', 'h']);
      expect(candidatesIn(rows, PlanTab.medium).map((r) => r.title), ['m']);
      expect(candidatesIn(rows, PlanTab.low).map((r) => r.title), ['l', 'vl']);
      expect(tabCounts(rows), {
        PlanTab.all: 5,
        PlanTab.high: 2,
        PlanTab.medium: 1,
        PlanTab.low: 2,
      });
      await w.close();
    });
  });

  group('drop minute', () {
    int drop(double dy, {double scroll = 0, int length = 60}) => dropMinute(
          viewportDy: dy,
          scrollOffset: scroll,
          pixelsPerMinute: 56 / 60,
          rangeStart: 360,
          rangeEnd: 1320,
          length: length,
        );

    test('the top of the grid is the first visible minute', () {
      expect(drop(0), 360);
    });

    test('an hour of pixels is an hour, snapped to 15 minutes', () {
      expect(drop(56), 420);
      expect(drop(56 + 5), 420);
      expect(drop(56 + 9), 435);
    });

    test('the scroll offset counts', () {
      expect(drop(0, scroll: 112), 480);
    });

    test('a long block is kept inside the visible range', () {
      expect(drop(2000, length: 120), 1320 - 120);
      expect(drop(-50), 360);
    });
  });
}
