import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

List<GraphArc> arcs(List<String> pairs) => [
      for (final p in pairs) GraphArc(p.split('>').first, p.split('>').last),
    ];

/// A random graph from [seed]: `n` nodes named n00.., about `m` arcs. With
/// [acyclic] every arc runs from a lower to a higher index.
(List<String>, List<GraphArc>) randomGraph(
  int seed, {
  required bool acyclic,
  int n = 24,
  int m = 40,
}) {
  final r = Random(seed);
  final nodes = [
    for (var i = 0; i < n; i++) 'n${i.toString().padLeft(2, '0')}'
  ];
  final out = <GraphArc>[];
  for (var i = 0; i < m; i++) {
    var a = r.nextInt(n);
    var b = r.nextInt(n);
    if (acyclic) {
      if (a == b) continue;
      if (a > b) (a, b) = (b, a);
    }
    out.add(GraphArc(nodes[a], nodes[b]));
  }
  return (nodes, out);
}

void main() {
  group('orderTopologically', () {
    test('orders a chain and breaks ties by id', () {
      final o = orderTopologically(
        ['d', 'c', 'b', 'a'],
        arcs(['a>c', 'b>c', 'c>d']),
      );
      expect(o.order, ['a', 'b', 'c', 'd']);
      expect(o.hasCycle, isFalse);
    });

    test('an empty graph and a graph without arcs', () {
      expect(orderTopologically([], []).order, isEmpty);
      expect(orderTopologically(['b', 'a'], []).order, ['a', 'b']);
    });

    test('ignores arcs to unknown nodes and repeated arcs', () {
      final o = orderTopologically(
        ['a', 'b'],
        arcs(['a>b', 'a>b', 'a>zzz', 'zzz>b']),
      );
      expect(o.order, ['a', 'b']);
      expect(o.cycles, isEmpty);
    });

    test('reports a self loop as a cycle and leaves the node out', () {
      final o = orderTopologically(['a', 'b'], arcs(['a>a', 'a>b']));
      expect(o.cycles, [
        ['a']
      ]);
      expect(o.order, isEmpty); // b waits on a, which never becomes ready
    });

    test('reports each cycle once, sorted, with the nodes after it left out',
        () {
      final o = orderTopologically(
        ['a', 'b', 'c', 'd', 'e', 'f', 'g'],
        arcs(['b>c', 'c>b', 'c>d', 'e>f', 'f>g', 'g>e', 'a>b']),
      );
      expect(o.cycles, [
        ['b', 'c'],
        ['e', 'f', 'g'],
      ]);
      expect(o.order, ['a']);
      expect(o.cycleNodes, {'b', 'c', 'e', 'f', 'g'});
    });

    test('seeded property: an acyclic graph orders every arc forward', () {
      for (var seed = 1; seed <= 60; seed++) {
        final (nodes, list) = randomGraph(seed, acyclic: true);
        final o = orderTopologically(nodes, list);
        expect(o.hasCycle, isFalse, reason: 'seed $seed');
        expect(o.order.length, nodes.length, reason: 'seed $seed');
        final pos = {for (var i = 0; i < o.order.length; i++) o.order[i]: i};
        for (final a in list) {
          expect(pos[a.from]! < pos[a.to]!, isTrue, reason: 'seed $seed $a');
        }
        // Deterministic: shuffled input gives the same order.
        final shuffled = [...nodes]..shuffle(Random(seed));
        expect(orderTopologically(shuffled, list.reversed).order, o.order);
      }
    });

    test('seeded property: a graph with a planted cycle reports it', () {
      for (var seed = 1; seed <= 40; seed++) {
        final (nodes, list) = randomGraph(seed, acyclic: true);
        final r = Random(seed);
        // Close a cycle on a random arc.
        final a = list[r.nextInt(list.length)];
        final cyclic = [...list, GraphArc(a.to, a.from)];
        final cycles = detectCycles(nodes, cyclic);
        expect(cycles, isNotEmpty, reason: 'seed $seed');
        expect(
            cycles.any((c) => c.contains(a.from) && c.contains(a.to)), isTrue);
        expect(arcClosesCycle(list, a.to, a.from), isTrue);
      }
    });

    test('a deep chain does not overflow the stack', () {
      final nodes = [for (var i = 0; i < 20000; i++) 'n$i'];
      final list = [
        for (var i = 0; i + 1 < nodes.length; i++)
          GraphArc(nodes[i], nodes[i + 1]),
        GraphArc(nodes.last, nodes.first),
      ];
      final cycles = detectCycles(nodes, list);
      expect(cycles.single.length, nodes.length);
    });
  });

  group('arcClosesCycle and reachability', () {
    test('a new arc closes a cycle only if its end already reaches its start',
        () {
      final list = arcs(['a>b', 'b>c']);
      expect(arcClosesCycle(list, 'c', 'a'), isTrue);
      expect(arcClosesCycle(list, 'a', 'c'), isFalse);
      expect(arcClosesCycle(list, 'a', 'a'), isTrue);
      expect(arcClosesCycle(list, 'x', 'y'), isFalse);
    });

    test('reachableFrom follows arcs one way', () {
      final list = arcs(['a>b', 'b>c', 'd>b']);
      expect(reachableFrom(list, 'a'), {'b', 'c'});
      expect(reachableFrom(list, 'c'), isEmpty);
    });

    test('neighbourhood follows arcs both ways to a depth', () {
      final list = arcs(['a>b', 'b>c', 'd>b', 'c>e']);
      expect(neighbourhood(list, 'b'), ['a', 'b', 'c', 'd']);
      expect(neighbourhood(list, 'b', depth: 2), ['a', 'b', 'c', 'd', 'e']);
      expect(neighbourhood(list, 'zzz'), ['zzz']);
    });
  });
}
