import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(int y, int m, int day) => LocalDate(y, m, day);

void main() {
  group('buckets', () {
    test('weeks start on Monday', () {
      expect(bucketStart(TimeUnit.week, d(2026, 11, 9)), d(2026, 11, 9)); // Mon
      expect(
          bucketStart(TimeUnit.week, d(2026, 11, 15)), d(2026, 11, 9)); // Sun
      expect(bucketStart(TimeUnit.week, d(2026, 11, 16)), d(2026, 11, 16));
    });

    test('months, quarters and years snap to their first day', () {
      expect(bucketStart(TimeUnit.month, d(2026, 2, 17)), d(2026, 2, 1));
      expect(bucketStart(TimeUnit.quarter, d(2026, 5, 31)), d(2026, 4, 1));
      expect(bucketStart(TimeUnit.quarter, d(2026, 12, 31)), d(2026, 10, 1));
      expect(bucketStart(TimeUnit.year, d(2026, 6, 6)), d(2026, 1, 1));
    });

    test('leap year February has 29 days, the next year 28', () {
      final feb2028 =
          bucketsBetween(TimeUnit.month, d(2028, 2, 10), d(2028, 2, 10));
      final feb2027 =
          bucketsBetween(TimeUnit.month, d(2027, 2, 10), d(2027, 2, 10));
      expect(feb2028.single.days, 29);
      expect(feb2027.single.days, 28);
      expect(feb2028.single.end, d(2028, 2, 29));
    });

    test('buckets are contiguous and cover the range', () {
      for (final unit in TimeUnit.values) {
        final list = bucketsBetween(unit, d(2027, 12, 20), d(2028, 3, 3));
        expect(
            list.first.start.compareTo(d(2027, 12, 20)), lessThanOrEqualTo(0));
        expect(list.last.end.compareTo(d(2028, 3, 3)), greaterThanOrEqualTo(0));
        for (var i = 0; i + 1 < list.length; i++) {
          expect(list[i].end.addDays(1), list[i + 1].start, reason: '$unit');
        }
      }
      expect(
          bucketsBetween(TimeUnit.day, d(2026, 1, 2), d(2026, 1, 1)), isEmpty);
    });

    test('day maths crosses the daylight saving changes with whole days', () {
      // Mar 29 2026 and Oct 25 2026 are the EU changes; a LocalDate span is
      // exact either way.
      expect(d(2026, 3, 28).daysUntil(d(2026, 3, 30)), 2);
      final axis = TimelineAxis(
        start: d(2026, 10, 24),
        end: d(2026, 10, 27),
        scale: TimelineScale.day,
      );
      expect(axis.dayCount, 4);
      expect(axis.xOf(d(2026, 10, 26)), 2 * axis.pxPerDay);
    });
  });

  group('TimelineAxis', () {
    test('covers every date and today with room on both sides', () {
      final axis = TimelineAxis.covering(
        [d(2026, 11, 20), d(2027, 1, 5)],
        TimelineScale.month,
        today: d(2026, 11, 9),
      );
      expect(axis.start, d(2026, 10, 1));
      expect(axis.end, d(2027, 2, 28));
      expect(axis.labels.first.start, axis.start);
      expect(axis.labels.last.end, axis.end);
    });

    test('x and date round trip, and clamp at the ends', () {
      final axis = TimelineAxis(
        start: d(2026, 11, 2),
        end: d(2026, 11, 30),
        scale: TimelineScale.week,
      );
      for (var i = 0; i < axis.dayCount; i++) {
        final date = axis.start.addDays(i);
        expect(axis.dateAt(axis.xOf(date) + 1), date);
      }
      expect(axis.dateAt(-50), axis.start);
      expect(axis.dateAt(1e9), axis.end);
      expect(axis.daysFor(axis.pxPerDay * 2.4), 2);
      expect(axis.daysFor(-axis.pxPerDay * 2.6), -3);
    });

    test('a bar spans whole days, both ends included', () {
      final axis = TimelineAxis(
        start: d(2026, 11, 1),
        end: d(2026, 11, 30),
        scale: TimelineScale.day,
      );
      final bar = axis.barOf(
        TimelineSpan(d(2026, 11, 3), d(2026, 11, 5), SpanSource.startAndDue),
      );
      expect(bar.left, 2 * axis.pxPerDay);
      expect(bar.width, 3 * axis.pxPerDay);
    });

    test('every scale has headings above its labels', () {
      for (final s in TimelineScale.values) {
        final axis =
            TimelineAxis(start: d(2026, 1, 1), end: d(2027, 12, 31), scale: s);
        expect(axis.labels, isNotEmpty);
        expect(axis.headings, isNotEmpty);
        expect(axis.headings.length, lessThan(axis.labels.length + 1));
      }
    });
  });

  group('spans and reschedule', () {
    test('the bar comes from the dates a task has', () {
      expect(
        spanOfDates(startDate: d(2026, 5, 1), dueDate: d(2026, 5, 4)),
        TimelineSpan(d(2026, 5, 1), d(2026, 5, 4), SpanSource.startAndDue),
      );
      expect(spanOfDates(dueDate: d(2026, 5, 4))!.source, SpanSource.dueOnly);
      expect(
          spanOfDates(startDate: d(2026, 5, 4))!.source, SpanSource.startOnly);
      expect(spanOfDates(scheduledDate: d(2026, 5, 4))!.resizable, isFalse);
      expect(spanOfDates(), isNull);
      // Start after due: a one-day bar on the due date, never a negative bar.
      expect(
        spanOfDates(startDate: d(2026, 5, 9), dueDate: d(2026, 5, 4))!.days,
        1,
      );
    });

    test('moving a task with both dates writes both', () {
      final before =
          TimelineSpan(d(2026, 5, 1), d(2026, 5, 4), SpanSource.startAndDue);
      final edit = planReschedule(before, shiftSpan(before, 3));
      expect(edit.startDate, d(2026, 5, 4));
      expect(edit.dueDate, d(2026, 5, 7));
      expect(edit.scheduledDate, isNull);
    });

    test('resizing writes only the edge that moved', () {
      final before =
          TimelineSpan(d(2026, 5, 1), d(2026, 5, 4), SpanSource.startAndDue);
      final right =
          planReschedule(before, resizeSpanEnd(before, d(2026, 5, 9)));
      expect(right.startDate, isNull);
      expect(right.dueDate, d(2026, 5, 9));
      final left =
          planReschedule(before, resizeSpanStart(before, d(2026, 4, 28)));
      expect(left.startDate, d(2026, 4, 28));
      expect(left.dueDate, isNull);
    });

    test('a resize cannot cross the other edge', () {
      final before =
          TimelineSpan(d(2026, 5, 1), d(2026, 5, 4), SpanSource.startAndDue);
      expect(resizeSpanEnd(before, d(2026, 4, 1)).end, before.start);
      expect(resizeSpanStart(before, d(2026, 6, 1)).start, before.end);
    });

    test('a due-only task moves its due date and gains a start when stretched',
        () {
      final before = spanOfDates(dueDate: d(2026, 5, 10))!;
      final moved = planReschedule(before, shiftSpan(before, -2));
      expect(moved.dueDate, d(2026, 5, 8));
      expect(moved.startDate, isNull);
      final stretched =
          planReschedule(before, resizeSpanStart(before, d(2026, 5, 6)));
      expect(stretched.startDate, d(2026, 5, 6));
      expect(stretched.dueDate, isNull);
    });

    test(
        'a start-only task moves its start and gains a due date when stretched',
        () {
      final before = spanOfDates(startDate: d(2026, 5, 10))!;
      expect(planReschedule(before, shiftSpan(before, 1)).startDate,
          d(2026, 5, 11));
      final stretched =
          planReschedule(before, resizeSpanEnd(before, d(2026, 5, 14)));
      expect(stretched.dueDate, d(2026, 5, 14));
      expect(stretched.startDate, isNull);
    });

    test('a scheduled-only task moves its scheduled date and never stretches',
        () {
      final before = spanOfDates(scheduledDate: d(2026, 5, 10))!;
      final moved = planReschedule(before, shiftSpan(before, 4));
      expect(moved.scheduledDate, d(2026, 5, 14));
      expect(moved.startDate, isNull);
      expect(resizeSpanEnd(before, d(2026, 5, 20)), before);
    });

    test('no change writes nothing', () {
      final before = spanOfDates(dueDate: d(2026, 5, 10))!;
      expect(planReschedule(before, shiftSpan(before, 0)).isEmpty, isTrue);
    });

    test('seeded property: any move keeps the length and applies cleanly', () {
      final r = Random(11);
      for (var i = 0; i < 300; i++) {
        final start = d(2026, 1, 1).addDays(r.nextInt(900));
        final len = r.nextInt(40);
        final before =
            TimelineSpan(start, start.addDays(len), SpanSource.startAndDue);
        final shift = r.nextInt(120) - 60;
        final next = shiftSpan(before, shift);
        expect(next.days, before.days);
        final edit = planReschedule(before, next);
        if (shift == 0) {
          expect(edit.isEmpty, isTrue);
        } else {
          expect(edit.startDate, next.start);
          expect(edit.dueDate, next.end);
        }
      }
    });
  });

  group('conflictsAfterReschedule', () {
    final spans = {
      'blocker':
          TimelineSpan(d(2026, 5, 1), d(2026, 5, 5), SpanSource.startAndDue),
      'blocked':
          TimelineSpan(d(2026, 5, 6), d(2026, 5, 9), SpanSource.startAndDue),
    };
    final arcs = [const GraphArc('blocker', 'blocked')];

    test('a blocked task that starts before its blocker ends conflicts', () {
      final next =
          TimelineSpan(d(2026, 5, 4), d(2026, 5, 7), SpanSource.startAndDue);
      expect(
        conflictsAfterReschedule(
            taskId: 'blocked', next: next, arcs: arcs, spans: spans),
        [const DependencyConflict(blockerId: 'blocker', blockedId: 'blocked')],
      );
    });

    test('starting the day after the blocker ends is fine', () {
      final next =
          TimelineSpan(d(2026, 5, 6), d(2026, 5, 7), SpanSource.startAndDue);
      expect(
        conflictsAfterReschedule(
            taskId: 'blocked', next: next, arcs: arcs, spans: spans),
        isEmpty,
      );
    });

    test('a blocker pushed past the task it blocks conflicts', () {
      final next =
          TimelineSpan(d(2026, 5, 3), d(2026, 5, 8), SpanSource.startAndDue);
      expect(
        conflictsAfterReschedule(
            taskId: 'blocker', next: next, arcs: arcs, spans: spans),
        hasLength(1),
      );
    });

    test('a task with no bar on the other end is skipped', () {
      final next =
          TimelineSpan(d(2026, 5, 1), d(2026, 5, 2), SpanSource.startAndDue);
      expect(
        conflictsAfterReschedule(
            taskId: 'blocked', next: next, arcs: arcs, spans: const {}),
        isEmpty,
      );
    });
  });
}
