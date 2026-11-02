/// The pure part of the routine screen (S-39): completion, over-target,
/// streaks and history strips are derived from the logged values.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/routine/routine_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

final _today = LocalDate(2026, 11, 4);

RoutineItemRow _item({
  String id = 'i1',
  String kind = 'check',
  int target = 1,
  bool archived = false,
}) =>
    RoutineItemRow(
      id: id,
      hlc: 'x',
      updatedAt: 0,
      lastDeviceId: 'd',
      name: 'Water',
      kind: kind,
      target: target,
      position: 0,
      archived: archived,
    );

Map<LocalDate, int> _values(Map<int, int> back) => {
      for (final e in back.entries) _today.addDays(-e.key): e.value,
    };

void main() {
  group('RoutineItemModel', () {
    test('a check is complete at 1; a counter at its target', () {
      final check = RoutineItemModel.build(
        item: _item(),
        values: _values({0: 1}),
        date: _today,
        today: _today,
      );
      expect(check.complete, isTrue);
      final counter = RoutineItemModel.build(
        item: _item(kind: 'counter', target: 8),
        values: _values({0: 7}),
        date: _today,
        today: _today,
      );
      expect(counter.complete, isFalse);
      expect(counter.fraction, closeTo(7 / 8, 1e-9));
    });

    test('a counter past its target is over target and still full', () {
      final m = RoutineItemModel.build(
        item: _item(kind: 'counter', target: 8),
        values: _values({0: 10}),
        date: _today,
        today: _today,
      );
      expect(m.complete, isTrue);
      expect(m.overTarget, isTrue);
      expect(m.fraction, 1);
    });

    test('streak counts complete days back from the selected day', () {
      final m = RoutineItemModel.build(
        item: _item(),
        values: _values({0: 1, 1: 1, 2: 1, 4: 1}),
        date: _today,
        today: _today,
      );
      expect(m.streak, 3);
    });

    test('an unfinished today does not break a streak that ran to yesterday',
        () {
      final m = RoutineItemModel.build(
        item: _item(),
        values: _values({1: 1, 2: 1}),
        date: _today,
        today: _today,
      );
      expect(m.streak, 2);
    });

    test('an unfinished past day does end the streak', () {
      final yesterday = _today.addDays(-1);
      final m = RoutineItemModel.build(
        item: _item(),
        values: _values({2: 1, 3: 1}),
        date: yesterday,
        today: _today,
      );
      expect(m.streak, 0); // yesterday itself is not done
    });

    test('the history is the last N days ending on the selected day', () {
      final m = RoutineItemModel.build(
        item: _item(kind: 'counter', target: 2),
        values: _values({0: 2, 1: 1}),
        date: _today,
        today: _today,
      );
      final strip = m.history(3);
      expect([
        for (final c in strip) c.date
      ], [
        _today.addDays(-2),
        _today.addDays(-1),
        _today,
      ]);
      expect([
        for (final c in strip) c.state
      ], [
        RoutineDayState.empty,
        RoutineDayState.partial,
        RoutineDayState.complete,
      ]);
    });
  });

  group('RoutineBoard', () {
    test('completion is the share of items complete, 0 with no items', () {
      final a = RoutineItemModel.build(
        item: _item(id: 'a'),
        values: _values({0: 1}),
        date: _today,
        today: _today,
      );
      final b = RoutineItemModel.build(
        item: _item(id: 'b'),
        values: const {},
        date: _today,
        today: _today,
      );
      final board = RoutineBoard(date: _today, items: [a, b], archived: []);
      expect(board.completeCount, 1);
      expect(board.completion, 0.5);
      expect(
        RoutineBoard(date: _today, items: const [], archived: const [])
            .completion,
        0,
      );
    });
  });
}
