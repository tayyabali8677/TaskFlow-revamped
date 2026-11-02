/// The pure parts of the Goals screen: quarters, the stepper size, the
/// weekly check-in rule and what a card derives from its rows.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/goals/goals_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

GoalRow goal(String id, String quarter, {String status = 'active'}) => GoalRow(
      id: id,
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      title: id,
      quarter: quarter,
      status: status,
      position: 0,
    );

KeyResultRow kr(String id, double current, double target) => KeyResultRow(
      id: id,
      hlc: 'h',
      updatedAt: 0,
      lastDeviceId: 'd',
      goalId: 'g',
      title: id,
      currentValue: current,
      targetValue: target,
      position: 0,
    );

GoalCardModel card(
  String quarter, {
  List<KeyResultRow> krs = const [],
  List<GoalLinkItem> links = const [],
  String status = 'active',
}) =>
    GoalCardModel(
      goal: goal('g', quarter, status: status),
      progress: GoalProgress.of(krs),
      keyResults: krs,
      links: links,
    );

void main() {
  group('quarters', () {
    test('the previous quarter wraps the year', () {
      expect(previousQuarter('2026-Q4'), '2026-Q3');
      expect(previousQuarter('2027-Q1'), '2026-Q4');
      expect(() => previousQuarter('nope'), throwsArgumentError);
    });

    test(
        'the selector offers two either side, the shown one and any with goals',
        () {
      expect(quarterOptions('2026-Q4', const []), [
        '2026-Q2',
        '2026-Q3',
        '2026-Q4',
        '2027-Q1',
        '2027-Q2',
      ]);
      expect(quarterOptions('2026-Q4', ['2025-Q1']).first, '2025-Q1');
      expect(
        quarterOptions('2026-Q4', ['2026-Q4', '2026-Q3']).toSet().length,
        5,
      );
    });

    test('year and number', () {
      expect(quarterYear('2026-Q4'), 2026);
      expect(quarterNumber('2026-Q4'), 4);
    });

    test('a board knows the latest earlier quarter that has goals', () {
      const board = GoalsBoard(
        quarter: '2026-Q4',
        goals: [],
        otherQuarters: {'2026-Q2': 1, '2026-Q3': 2, '2027-Q1': 1},
      );
      expect(board.isEmpty, isTrue);
      expect(board.latestEarlier, '2026-Q3');
      expect(board.selectorQuarters('2026-Q4'), contains('2027-Q1'));
    });

    test('no earlier quarter with goals is null', () {
      const board = GoalsBoard(
        quarter: '2026-Q4',
        goals: [],
        otherQuarters: {'2027-Q1': 1},
      );
      expect(board.latestEarlier, isNull);
    });
  });

  group('the stepper', () {
    test('steps by the size of the target', () {
      expect(keyResultStep(8), 1);
      expect(keyResultStep(20), 1);
      expect(keyResultStep(50), 5);
      expect(keyResultStep(500), 10);
      expect(keyResultStep(10000), 100);
      expect(keyResultStep(1000000), 10000);
    });
  });

  group('a card', () {
    test('percent is the mean of the clamped key results', () {
      final c = card('2026-Q4', krs: [kr('a', 5, 10), kr('b', 30, 20)]);
      // 0.5 and 1 (clamped): mean 0.75.
      expect(c.percent, 75);
      expect(c.progress.hasKeyResults, isTrue);
    });

    test('no key results is no progress, flagged, not 100', () {
      final c = card('2026-Q4');
      expect(c.percent, 0);
      expect(c.progress.hasKeyResults, isFalse);
    });

    test('links are counted by type', () {
      final c = card('2026-Q4', links: const [
        GoalLinkItem(type: 'task', id: '1', name: 'a'),
        GoalLinkItem(type: 'task', id: '2', name: 'b'),
        GoalLinkItem(type: 'habit', id: '3', name: 'c'),
      ]);
      expect(c.count('task'), 2);
      expect(c.count('habit'), 1);
      expect(c.count('project'), 0);
      expect(c.ofType('habit').single.name, 'c');
    });
  });

  group('the weekly check-in', () {
    // 2026-11-01 is a Sunday, so its week began on Monday 2026-10-26.
    final today = LocalDate(2026, 11, 1);
    final goals = [
      card('2026-Q4', krs: [kr('a', 1, 4)]),
    ];

    bool due(LocalDate? last, {bool current = true, List<GoalCardModel>? g}) =>
        checkInDue(
          today: today,
          lastCheckIn: last,
          isCurrentQuarter: current,
          goals: g ?? goals,
        );

    test('due when there was never a check-in', () {
      expect(due(null), isTrue);
    });

    test('due when the last check-in was in an earlier week', () {
      expect(due(LocalDate(2026, 10, 25)), isTrue);
    });

    test('not due once this week has had one', () {
      expect(due(LocalDate(2026, 10, 26)), isFalse);
      expect(due(LocalDate(2026, 11, 1)), isFalse);
    });

    test('not due outside the current quarter', () {
      expect(due(null, current: false), isFalse);
    });

    test('not due with nothing to update', () {
      expect(due(null, g: [card('2026-Q4')]), isFalse);
      expect(
        due(null, g: [
          card('2026-Q4', krs: [kr('a', 1, 4)], status: 'achieved')
        ]),
        isFalse,
      );
    });
  });
}
