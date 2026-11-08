import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('DueLabel', () {
    final today = LocalDate(2026, 2, 28);
    DueLabel of(LocalDate? due, {LocalDate? done, int? time}) => DueLabel.of(
      due: due,
      today: today,
      completedOn: done,
      timeMinute: time,
    );

    test('none', () => expect(of(null).kind, DueKind.none));
    test('today and tomorrow, across leap day', () {
      expect(of(today).kind, DueKind.today);
      expect(of(LocalDate(2026, 3, 1)).kind, DueKind.tomorrow);
      final leap = DueLabel.of(
        due: LocalDate(2028, 3, 1),
        today: LocalDate(2028, 2, 28),
      );
      expect(leap.kind, DueKind.inDays);
      expect(leap.days, 2);
    });
    test('overdue counts days', () {
      final l = of(LocalDate(2026, 2, 20), time: 600);
      expect(l.kind, DueKind.overdue);
      expect(l.days, 8);
      expect(l.isOverdue, isTrue);
      expect(l.timeMinute, 600);
    });
    test('completed on time and late', () {
      expect(of(today, done: today).kind, DueKind.completedOnTime);
      expect(of(today, done: today.addDays(-3)).kind, DueKind.completedOnTime);
      final late = of(today, done: today.addDays(2));
      expect(late.kind, DueKind.completedLate);
      expect(late.days, 2);
    });
    test('equality and toString', () {
      expect(of(today), of(today));
      expect(of(today).hashCode, of(today).hashCode);
      expect(of(today) == of(null), isFalse);
      expect(of(today).toString(), contains('today'));
    });
  });

  group('Position', () {
    test('append, prepend, first', () {
      expect(Position.append(null), 1024);
      expect(Position.append(2048), 3072);
      expect(Position.prepend(null), 1024);
      expect(Position.prepend(1024), 0);
    });
    test('between', () {
      expect(Position.between(null, null), 1024);
      expect(Position.between(null, 1024), 0);
      expect(Position.between(1024, null), 2048);
      expect(Position.between(1024, 2048), 1536);
      expect(Position.between(5, 6), isNull);
      expect(Position.between(5, 5), isNull);
      expect(Position.between(5, 7), 6);
    });
    test('insertAt', () {
      expect(Position.insertAt([], 0), 1024);
      expect(Position.insertAt([1024, 2048], 0), 0);
      expect(Position.insertAt([1024, 2048], 1), 1536);
      expect(Position.insertAt([1024, 2048], 2), 3072);
      expect(Position.insertAt([1, 2], 1), isNull);
      expect(() => Position.insertAt([1], 2), throwsRangeError);
      expect(() => Position.insertAt([1], -1), throwsRangeError);
    });
    test('needsRebalance and rebalance', () {
      expect(Position.needsRebalance([]), isFalse);
      expect(Position.needsRebalance([1024, 2048]), isFalse);
      expect(Position.needsRebalance([1, 2]), isTrue);
      expect(Position.needsRebalance([3, 3]), isTrue);
      expect(Position.rebalance(3), [1024, 2048, 3072]);
      expect(Position.rebalance(0), isEmpty);
    });

    test('property: random inserts never collide, rebalance restores room', () {
      final rng = Random(42);
      for (var round = 0; round < 20; round++) {
        final list = <int>[];
        for (var i = 0; i < 400; i++) {
          final index = rng.nextInt(list.length + 1);
          // Biased towards the front to exhaust gaps quickly.
          final at = rng.nextBool() ? min(index, 1) : index;
          var pos = Position.insertAt(list, at);
          if (pos == null) {
            final fresh = Position.rebalance(list.length);
            list
              ..clear()
              ..addAll(fresh);
            pos = Position.insertAt(list, at)!;
          }
          list.insert(at, pos);
          expect(list.toSet().length, list.length);
          for (var j = 1; j < list.length; j++) {
            expect(list[j] > list[j - 1], isTrue);
          }
        }
      }
    });
  });

  group('TaskNumber', () {
    test('parses stored form and upper-cases the prefix', () {
      final n = TaskNumber.parse('a3-42');
      expect(n.prefix, 'A3');
      expect(n.number, 42);
      expect(n.data, 'A3-42');
      expect(n.display, 'TASK-42');
      expect(n.toString(), 'A3-42');
    });
    test('parses display and legacy bare forms', () {
      expect(TaskNumber.parse('TASK-7').prefix, isNull);
      expect(TaskNumber.parse('task-7').number, 7);
      expect(TaskNumber.parse(' 12 ').number, 12);
      expect(TaskNumber.parse('TASK-7').data, 'TASK-7');
    });
    test('rejects junk', () {
      for (final s in [
        '',
        'A-1',
        'ABC-1',
        'A3-0',
        'A3-',
        '0',
        '-3',
        'A3-x',
        'TASK-0',
      ]) {
        expect(TaskNumber.tryParse(s), isNull, reason: s);
      }
      expect(() => TaskNumber.parse('zz'), throwsFormatException);
      expect(() => TaskNumber(0), throwsArgumentError);
      expect(() => TaskNumber(1, prefix: 'ABC'), throwsArgumentError);
    });
    test('equality and ordering', () {
      expect(TaskNumber(3, prefix: 'a1'), TaskNumber(3, prefix: 'A1'));
      expect(
        TaskNumber(3, prefix: 'a1').hashCode,
        TaskNumber(3, prefix: 'A1').hashCode,
      );
      final sorted = [
        TaskNumber(10, prefix: 'B2'),
        TaskNumber(2, prefix: 'B2'),
        TaskNumber(2, prefix: 'A1'),
        TaskNumber(2),
      ]..sort();
      expect(sorted.map((e) => e.toString()).toList(), [
        'TASK-2',
        'A1-2',
        'B2-2',
        'B2-10',
      ]);
    });
  });

  group('TaskSnapshot', () {
    test('isParked and hasCategory', () {
      TaskSnapshot s({TaskStatus st = TaskStatus.pending, bool some = false}) =>
          TaskSnapshot(
            id: '1',
            title: 't',
            status: st,
            createdAt: DateTime(2026),
            isSomeday: some,
            category: 'a',
          );
      expect(s().isParked, isFalse);
      expect(s(some: true).isParked, isTrue);
      expect(s(st: TaskStatus.onHold).isParked, isTrue);
      expect(s().hasCategory, isTrue);
    });
  });

  group('LocalMoment', () {
    test('plusMinutes crosses midnight both ways', () {
      final m = LocalMoment(LocalDate(2026, 2, 28), 30);
      expect(
        m.plusMinutes(-60),
        LocalMoment(LocalDate(2026, 2, 27), 23 * 60 + 30),
      );
      expect(m.plusMinutes(1440 * 2), LocalMoment(LocalDate(2026, 3, 2), 30));
      expect(
        LocalMoment(LocalDate(2028, 2, 28), 1439).plusMinutes(1).date,
        LocalDate(2028, 2, 29),
      );
    });
    test('negative epoch', () {
      final m = LocalMoment(LocalDate(1969, 12, 31), 1439);
      expect(LocalMoment.fromEpochMinutes(m.epochMinutes), m);
      expect(m.epochMinutes, -1);
    });
    test('validation, compare, format', () {
      expect(
        () => LocalMoment(LocalDate(2026, 1, 1), 1440),
        throwsArgumentError,
      );
      expect(() => LocalMoment(LocalDate(2026, 1, 1), -1), throwsArgumentError);
      final a = LocalMoment(LocalDate(2026, 1, 1), 5);
      final b = LocalMoment(LocalDate(2026, 1, 1), 65);
      expect(a.isBefore(b), isTrue);
      expect(b.isAfter(a), isTrue);
      expect(a.compareTo(b), lessThan(0));
      expect(a.toString(), '2026-01-01 00:05');
      expect(a.hashCode, LocalMoment(LocalDate(2026, 1, 1), 5).hashCode);
      expect(
        LocalMoment.fromDateTime(DateTime(2026, 5, 6, 7, 8, 59)),
        LocalMoment(LocalDate(2026, 5, 6), 428),
      );
      expect(a.toUtc(), DateTime(2026, 1, 1, 0, 5).toUtc());
    });
  });
}
