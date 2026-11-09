import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

void main() {
  group('computeCriticalPath', () {
    // Hand computed. Durations: A 3, B 2, C 4, D 2, E 3.
    // A -> C, B -> C, C -> D, C -> E, B -> E.
    // ES: A0 B0 C3 D7 E7. EF: A3 B2 C7 D9 E10. Length 10.
    // LF: E10 D10 C7 B4 (min of C.LS=3, E.LS=7 -> 3, so B LF=3) A3.
    const activities = [
      CpmActivity('A', 3),
      CpmActivity('B', 2),
      CpmActivity('C', 4),
      CpmActivity('D', 2),
      CpmActivity('E', 3),
    ];
    final links = [
      const GraphArc('A', 'C'),
      const GraphArc('B', 'C'),
      const GraphArc('C', 'D'),
      const GraphArc('C', 'E'),
      const GraphArc('B', 'E'),
    ];

    test('matches the hand-computed fixture', () {
      final s = computeCriticalPath(activities, links);
      expect(s.lengthDays, 10);
      expect(s.earliestStart, {'A': 0, 'B': 0, 'C': 3, 'D': 7, 'E': 7});
      expect(s.earliestFinish, {'A': 3, 'B': 2, 'C': 7, 'D': 9, 'E': 10});
      expect(s.latestFinish, {'A': 3, 'B': 3, 'C': 7, 'D': 10, 'E': 10});
      expect(s.slack, {'A': 0, 'B': 1, 'C': 0, 'D': 1, 'E': 0});
      expect(s.critical, {'A', 'C', 'E'});
      expect(s.chain, ['A', 'C', 'E']);
      expect(s.unscheduled, isEmpty);
    });

    test('an empty input and a single activity', () {
      expect(computeCriticalPath([], []).lengthDays, 0);
      final s = computeCriticalPath([const CpmActivity('x', 5)], []);
      expect(s.lengthDays, 5);
      expect(s.chain, ['x']);
      expect(s.slack['x'], 0);
    });

    test('independent chains: only the longest is critical', () {
      final s = computeCriticalPath(
        const [CpmActivity('a', 5), CpmActivity('b', 2)],
        const [],
      );
      expect(s.critical, {'a'});
      expect(s.slack['b'], 3);
    });

    test('two chains that tie are both critical', () {
      final s = computeCriticalPath(
        const [CpmActivity('a', 4), CpmActivity('b', 4)],
        const [],
      );
      expect(s.critical, {'a', 'b'});
      expect(s.chain, ['a']); // lowest id wins the single reported chain
    });

    test('a cycle leaves its activities out and schedules the rest', () {
      final s = computeCriticalPath(
        const [
          CpmActivity('a', 2),
          CpmActivity('b', 2),
          CpmActivity('c', 2),
          CpmActivity('z', 1),
        ],
        const [GraphArc('a', 'b'), GraphArc('b', 'a'), GraphArc('b', 'c')],
      );
      expect(s.unscheduled, {'a', 'b', 'c'});
      expect(s.critical, {'z'});
      expect(s.lengthDays, 1);
    });

    test('a self loop is unscheduled, not an infinite loop', () {
      final s = computeCriticalPath(
        const [CpmActivity('a', 2)],
        const [GraphArc('a', 'a')],
      );
      expect(s.unscheduled, {'a'});
      expect(s.lengthDays, 0);
    });

    test('zero-length activities do not break the chain', () {
      final s = computeCriticalPath(
        const [CpmActivity('m', 0), CpmActivity('a', 2), CpmActivity('b', 3)],
        const [GraphArc('a', 'm'), GraphArc('m', 'b')],
      );
      expect(s.lengthDays, 5);
      expect(s.chain, ['a', 'm', 'b']);
    });

    test('seeded property: the length equals a brute-force longest path', () {
      for (var seed = 1; seed <= 80; seed++) {
        final r = Random(seed);
        final n = 3 + r.nextInt(14);
        final ids = [
          for (var i = 0; i < n; i++) 'n${i.toString().padLeft(2, '0')}'
        ];
        final dur = [for (var i = 0; i < n; i++) r.nextInt(6)];
        final list = <GraphArc>[];
        for (var k = 0; k < n * 2; k++) {
          final a = r.nextInt(n);
          final b = r.nextInt(n);
          if (a < b) list.add(GraphArc(ids[a], ids[b]));
        }
        final s = computeCriticalPath(
          [for (var i = 0; i < n; i++) CpmActivity(ids[i], dur[i])],
          list,
        );
        // Longest path by plain DP over index order (arcs go low to high).
        final best = List<int>.filled(n, 0);
        for (var i = 0; i < n; i++) {
          var start = 0;
          for (final a in list) {
            if (a.to == ids[i]) {
              final j = ids.indexOf(a.from);
              if (best[j] > start) start = best[j];
            }
          }
          best[i] = start + dur[i];
        }
        expect(s.lengthDays, best.reduce(max), reason: 'seed $seed');
        // Every critical activity has no slack and the chain is a real path.
        for (final id in s.critical) {
          expect(s.slack[id], 0);
        }
        for (var i = 0; i + 1 < s.chain.length; i++) {
          expect(list.contains(GraphArc(s.chain[i], s.chain[i + 1])), isTrue);
        }
        final chainLength = s.chain
            .map((id) => dur[ids.indexOf(id)])
            .fold<int>(0, (a, b) => a + b);
        expect(chainLength, s.lengthDays, reason: 'seed $seed');
      }
    });
  });

  group('taskDurationDays', () {
    test('uses the dates, then the estimate, then one day', () {
      expect(taskDurationDays(startEpochDay: 10, dueEpochDay: 12), 3);
      expect(taskDurationDays(startEpochDay: 10, dueEpochDay: 10), 1);
      expect(taskDurationDays(startEpochDay: 12, dueEpochDay: 10), 1);
      expect(taskDurationDays(estimateMinutes: 480), 1);
      expect(taskDurationDays(estimateMinutes: 481), 2);
      expect(taskDurationDays(estimateMinutes: 960), 2);
      expect(taskDurationDays(), 1);
      expect(taskDurationDays(dueEpochDay: 4, estimateMinutes: 1000), 3);
    });
  });
}
