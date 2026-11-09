import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

List<GraphArc> arcs(List<String> pairs) => [
      for (final p in pairs) GraphArc(p.split('>').first, p.split('>').last),
    ];

bool overlaps(LayoutSpot a, LayoutSpot b, double w, double h) =>
    a.x < b.x + w && b.x < a.x + w && a.y < b.y + h && b.y < a.y + h;

void main() {
  group('layeredLayout', () {
    test('puts a successor one column right of its furthest predecessor', () {
      final l = layeredLayout(
        ['a', 'b', 'c', 'd'],
        arcs(['a>b', 'b>d', 'a>d', 'c>d']),
      );
      expect(l.layerOf, {'a': 0, 'b': 1, 'c': 0, 'd': 2});
      expect(l.spots['d']!.x, greaterThan(l.spots['b']!.x));
      expect(l.leftOut, isEmpty);
    });

    test('an empty graph is an empty layout', () {
      expect(layeredLayout([], []).spots, isEmpty);
    });

    test('a cycle still lays out and the closing arc is reported', () {
      final l = layeredLayout(['a', 'b', 'c'], arcs(['a>b', 'b>c', 'c>a']));
      expect(l.spots.keys, containsAll(['a', 'b', 'c']));
      expect(l.leftOut, [const GraphArc('c', 'a')]);
    });

    test('a self loop is left out, not drawn as a column', () {
      final l = layeredLayout(['a'], arcs(['a>a']));
      expect(l.spots.keys, ['a']);
      expect(l.leftOut, [const GraphArc('a', 'a')]);
    });

    test('seeded property: deterministic, no overlap, arcs run forward', () {
      for (var seed = 1; seed <= 40; seed++) {
        final r = Random(seed);
        final n = 2 + r.nextInt(30);
        final ids = [
          for (var i = 0; i < n; i++) 'n${i.toString().padLeft(2, '0')}'
        ];
        final list = [
          for (var k = 0; k < n * 2; k++)
            GraphArc(ids[r.nextInt(n)], ids[r.nextInt(n)]),
        ];
        final a = layeredLayout(ids, list);
        final b = layeredLayout([...ids].reversed, list.reversed);
        expect(a.spots, b.spots, reason: 'seed $seed');
        final spots = a.spots.entries.toList();
        for (var i = 0; i < spots.length; i++) {
          for (var j = i + 1; j < spots.length; j++) {
            expect(overlaps(spots[i].value, spots[j].value, 168, 56), isFalse,
                reason: 'seed $seed ${spots[i].key} ${spots[j].key}');
          }
        }
        final left = a.leftOut.toSet();
        for (final arc in list) {
          if (arc.from == arc.to || left.contains(arc)) continue;
          expect(a.layerOf[arc.from]! < a.layerOf[arc.to]!, isTrue,
              reason: 'seed $seed $arc');
        }
        for (final s in a.spots.values) {
          expect(s.x + 168, lessThanOrEqualTo(a.width + 0.001));
          expect(s.y + 56, lessThanOrEqualTo(a.height + 0.001));
        }
      }
    });
  });

  group('treeLayout', () {
    test('parents sit level with the middle of their children', () {
      final t = treeLayout(
        ['r'],
        {
          'r': ['a', 'b'],
          'a': ['a1', 'a2'],
        },
      );
      expect(t.layerOf, {'r': 0, 'a': 1, 'b': 1, 'a1': 2, 'a2': 2});
      final a1 = t.spots['a1']!;
      final a2 = t.spots['a2']!;
      expect(t.spots['a']!.y, (a1.y + a2.y) / 2);
      expect(t.spots['r']!.y, (t.spots['a']!.y + t.spots['b']!.y) / 2);
      expect(t.spots['b']!.y, greaterThan(a2.y));
    });

    test('a node reached twice is drawn once; a cycle terminates', () {
      final t = treeLayout(
        ['r'],
        {
          'r': ['a', 'b'],
          'a': ['c', 'r'],
          'b': ['c'],
        },
      );
      expect(t.spots.keys.toSet(), {'r', 'a', 'b', 'c'});
      expect(t.layerOf['c'], 2);
    });

    test('several roots stack and nothing overlaps', () {
      final t = treeLayout([
        'x',
        'y'
      ], {
        'x': ['x1'],
        'y': ['y1', 'y2'],
      });
      final spots = t.spots.entries.toList();
      for (var i = 0; i < spots.length; i++) {
        for (var j = i + 1; j < spots.length; j++) {
          expect(overlaps(spots[i].value, spots[j].value, 168, 44), isFalse);
        }
      }
    });

    test('a 5000-node chain does not overflow the stack', () {
      final kids = <String, List<String>>{
        for (var i = 0; i < 5000; i++) 'n$i': ['n${i + 1}'],
      };
      final t = treeLayout(['n0'], kids);
      expect(t.spots.length, 5001);
    });

    test('empty roots', () {
      expect(treeLayout([], {}).spots, isEmpty);
    });
  });

  group('forceLayout', () {
    List<GraphArc> ring(int n) => [
          for (var i = 0; i < n; i++) GraphArc('n$i', 'n${(i + 1) % n}'),
        ];

    test('the same seed gives the same picture, another seed another', () {
      final ids = [for (var i = 0; i < 30; i++) 'n$i'];
      final a = forceLayout(ids, ring(30), seed: 7);
      final b = forceLayout([...ids].reversed, ring(30), seed: 7);
      final c = forceLayout(ids, ring(30), seed: 8);
      expect(a.spots, b.spots);
      expect(a.spots, isNot(c.spots));
    });

    test('positions are finite and inside the reported size', () {
      final ids = [for (var i = 0; i < 80; i++) 'n$i'];
      final l = forceLayout(ids, ring(80), seed: 3);
      for (final s in l.spots.values) {
        expect(s.x.isFinite && s.y.isFinite, isTrue);
        expect(s.x, inInclusiveRange(0, l.width));
        expect(s.y, inInclusiveRange(0, l.height));
      }
    });

    test('nodes do not stack on one spot', () {
      final ids = [for (var i = 0; i < 40; i++) 'n$i'];
      final l = forceLayout(ids, const [], seed: 2);
      final seen = <LayoutSpot>{};
      for (final s in l.spots.values) {
        expect(seen.add(s), isTrue);
      }
    });

    test('a connected pair ends nearer than two strangers', () {
      final l = forceLayout(
        ['a', 'b', 'c', 'd'],
        arcs(['a>b']),
        seed: 5,
      );
      double d(String x, String y) {
        final p = l.spots[x]!;
        final q = l.spots[y]!;
        return sqrt(pow(p.x - q.x, 2) + pow(p.y - q.y, 2));
      }

      expect(d('a', 'b'), lessThan(max(d('c', 'd'), d('a', 'd'))));
    });

    test('clusters pull their members together', () {
      final ids = [
        for (var i = 0; i < 12; i++) 'n${i.toString().padLeft(2, '0')}'
      ];
      final cluster = {
        for (var i = 0; i < 12; i++) ids[i]: i < 6 ? 'x' : 'y',
      };
      final l = forceLayout(ids, const [], seed: 4, clusterOf: cluster);
      double meanSpread(Iterable<String> group) {
        var cx = 0.0, cy = 0.0;
        for (final id in group) {
          cx += l.spots[id]!.x;
          cy += l.spots[id]!.y;
        }
        cx /= group.length;
        cy /= group.length;
        var s = 0.0;
        for (final id in group) {
          s += sqrt(pow(l.spots[id]!.x - cx, 2) + pow(l.spots[id]!.y - cy, 2));
        }
        return s / group.length;
      }

      final plain = forceLayout(ids, const [], seed: 4);
      double plainSpread(Iterable<String> group) {
        var cx = 0.0, cy = 0.0;
        for (final id in group) {
          cx += plain.spots[id]!.x;
          cy += plain.spots[id]!.y;
        }
        cx /= group.length;
        cy /= group.length;
        var s = 0.0;
        for (final id in group) {
          s += sqrt(pow(plain.spots[id]!.x - cx, 2) +
              pow(plain.spots[id]!.y - cy, 2));
        }
        return s / group.length;
      }

      expect(meanSpread(ids.take(6)), lessThan(plainSpread(ids.take(6))));
    });

    test('empty and single node', () {
      expect(forceLayout([], []).spots, isEmpty);
      expect(forceLayout(['a'], []).spots['a'], const LayoutSpot(0, 0));
    });
  });
}
