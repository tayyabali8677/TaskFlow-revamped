import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

ScheduleEntry e(String id, int start, int duration) =>
    ScheduleEntry(id: id, startMinute: start, durationMinutes: duration);

void main() {
  group('ScheduleEntry', () {
    test('defaults a missing or non-positive estimate to 30 minutes', () {
      expect(ScheduleEntry(id: 'a', startMinute: 60).durationMinutes, 30);
      expect(
        ScheduleEntry(
          id: 'a',
          startMinute: 60,
          durationMinutes: 0,
        ).durationMinutes,
        30,
      );
      expect(
        ScheduleEntry(
          id: 'a',
          startMinute: 60,
          durationMinutes: -5,
        ).durationMinutes,
        30,
      );
    });

    test('an entry without a start is all-day and takes no time', () {
      final a = ScheduleEntry(id: 'a', durationMinutes: 60);
      expect(a.isAllDay, isTrue);
      expect(a.endMinute, isNull);
      expect(a.scheduledMinutes, 0);
      expect(a.overlaps(e('b', 0, 600)), isFalse);
    });

    test('a block past midnight is clipped to the day', () {
      final late = e('a', 23 * 60, 120);
      expect(late.endMinute, 1440);
      expect(late.scheduledMinutes, 60);
    });

    test('rejects a start outside the day', () {
      expect(
        () => ScheduleEntry(id: 'a', startMinute: 1440),
        throwsArgumentError,
      );
      expect(
        () => ScheduleEntry(id: 'a', startMinute: -1),
        throwsArgumentError,
      );
    });

    test('touching blocks do not overlap', () {
      expect(e('a', 60, 30).overlaps(e('b', 90, 30)), isFalse);
      expect(e('a', 60, 31).overlaps(e('b', 90, 30)), isTrue);
    });
  });

  group('layoutDay', () {
    test('zero entries', () {
      final l = layoutDay(const []);
      expect(l.allDay, isEmpty);
      expect(l.blocks, isEmpty);
      expect(l.maxColumns, 0);
    });

    test('one block takes the full width', () {
      final l = layoutDay([e('a', 540, 60)]);
      expect(l.blocks.length, 1);
      final b = l.blocks.single;
      expect(b.column, 0);
      expect(b.columnCount, 1);
      expect(b.left, 0);
      expect(b.width, 1);
      expect(l.maxColumns, 1);
    });

    test('two overlapping blocks sit side by side', () {
      final l = layoutDay([e('a', 540, 60), e('b', 570, 60)]);
      expect(l.maxColumns, 2);
      expect(l.blocks.map((b) => b.column), [0, 1]);
      expect(l.blocks.every((b) => b.columnCount == 2), isTrue);
      expect(l.blocks.first.width, 0.5);
      expect(l.blocks.last.left, 0.5);
    });

    test('back-to-back blocks do not share columns', () {
      final l = layoutDay([e('a', 540, 60), e('b', 600, 60)]);
      expect(l.maxColumns, 1);
      expect(l.blocks.every((b) => b.columnCount == 1), isTrue);
    });

    test('twelve identical blocks get twelve columns', () {
      final l = layoutDay([for (var i = 0; i < 12; i++) e('t$i', 600, 60)]);
      expect(l.maxColumns, 12);
      expect(l.blocks.map((b) => b.column).toSet().length, 12);
      expect(l.blocks.every((b) => b.columnCount == 12), isTrue);
      // Ties are broken by id, so the order is stable.
      expect(l.blocks.map((b) => b.entry.id).toList(), [
        't0',
        't1',
        't10',
        't11',
        't2',
        't3',
        't4',
        't5',
        't6',
        't7',
        't8',
        't9',
      ]);
    });

    test('a chain of overlaps shares one cluster column count', () {
      // a overlaps b, b overlaps c, a does not overlap c.
      final l = layoutDay([e('a', 0, 60), e('b', 30, 60), e('c', 70, 60)]);
      final byId = {for (final b in l.blocks) b.entry.id: b};
      expect(byId['a']!.column, 0);
      expect(byId['b']!.column, 1);
      expect(byId['c']!.column, 0, reason: 'a column frees up once a ends');
      expect(byId.values.every((b) => b.columnCount == 2), isTrue);
    });

    test('separate clusters have independent column counts', () {
      final l = layoutDay([e('a', 0, 60), e('b', 30, 60), e('c', 300, 60)]);
      final byId = {for (final b in l.blocks) b.entry.id: b};
      expect(byId['a']!.columnCount, 2);
      expect(byId['c']!.columnCount, 1);
      expect(l.maxColumns, 2);
    });

    test('a block widens into free columns to its right', () {
      // a is long and alone in column 0 at the end; b and c are short and
      // stacked in column 1 and 2 early on.
      final l = layoutDay([
        e('a', 0, 120),
        e('b', 0, 30),
        e('c', 0, 30),
        e('d', 60, 30),
      ]);
      final byId = {for (final b in l.blocks) b.entry.id: b};
      expect(byId['a']!.columnCount, 3);
      expect(byId['a']!.columnSpan, 1);
      // d starts after b and c ended: column 1 frees, and d may widen over 2.
      expect(byId['d']!.columnSpan, 2);
    });

    test('the longer block goes first on equal starts', () {
      final l = layoutDay([e('short', 600, 15), e('long', 600, 120)]);
      expect(l.blocks.first.entry.id, 'long');
      expect(l.blocks.first.column, 0);
    });

    test('a short task is drawn at the minimum visual height', () {
      final l = layoutDay([e('a', 600, 5), e('b', 608, 30)]);
      final a = l.blocks.firstWhere((b) => b.entry.id == 'a');
      expect(a.visualEndMinute, 615);
      // a's real end is 605 (before b starts) but its visual end is 615,
      // so they must not be stacked in one column.
      expect(l.maxColumns, 2);
    });

    test('minimum visual height is clipped at the end of the day', () {
      final l = layoutDay([e('a', 1438, 1)]);
      expect(l.blocks.single.visualEndMinute, 1440);
    });

    test('splits all-day from timed and orders all-day by id', () {
      final l = layoutDay([
        ScheduleEntry(id: 'z'),
        e('t', 600, 30),
        ScheduleEntry(id: 'a', durationMinutes: 600),
      ]);
      expect(l.allDay.map((x) => x.id), ['a', 'z']);
      expect(l.blocks.map((b) => b.entry.id), ['t']);
    });

    test('input order does not change the layout', () {
      final rng = Random(7);
      final items = [
        for (var i = 0; i < 25; i++)
          e(
            't${i.toString().padLeft(2, '0')}',
            rng.nextInt(20) * 30,
            15 + rng.nextInt(6) * 30,
          ),
      ];
      String describe(List<ScheduleEntry> list) => layoutDay(list).blocks
          .map(
            (b) => '${b.entry.id}:${b.column}/${b.columnCount}/${b.columnSpan}',
          )
          .join(',');
      final reference = describe(items);
      for (var k = 0; k < 10; k++) {
        expect(describe(List.of(items)..shuffle(rng)), reference);
      }
    });

    test('property: no two blocks in one column overlap, columns in range', () {
      for (var seed = 1; seed <= 200; seed++) {
        final rng = Random(seed);
        final items = [
          for (var i = 0; i < rng.nextInt(20); i++)
            e('t$i', rng.nextInt(96) * 15, 5 + rng.nextInt(12) * 15),
        ];
        final l = layoutDay(items);
        expect(l.blocks.length, items.length);
        for (final a in l.blocks) {
          expect(a.column, inInclusiveRange(0, a.columnCount - 1));
          expect(a.column + a.columnSpan, lessThanOrEqualTo(a.columnCount));
          expect(a.visualEndMinute, greaterThan(a.visualStartMinute));
          for (final b in l.blocks) {
            if (identical(a, b)) continue;
            final overlap =
                a.visualStartMinute < b.visualEndMinute &&
                b.visualStartMinute < a.visualEndMinute;
            if (!overlap) continue;
            // Overlapping blocks must not occupy the same column, nor may
            // either one's widened span cover the other's column.
            expect(a.column, isNot(b.column), reason: 'seed $seed');
            final aCovers =
                b.column > a.column && b.column < a.column + a.columnSpan;
            expect(aCovers, isFalse, reason: 'seed $seed');
          }
        }
      }
    });
  });
}
