import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

final class _Step implements HistoryCommand {
  _Step(this.label, this.log, {this.undoResult = true, this.throws = false});

  @override
  final String label;
  final List<String> log;
  final bool undoResult;
  final bool throws;

  @override
  Future<bool> undo() async {
    if (throws) throw StateError('write failed');
    log.add('undo $label');
    return undoResult;
  }

  @override
  Future<bool> redo() async {
    log.add('redo $label');
    return true;
  }
}

void main() {
  group('stroke codec', () {
    test('round trips to a tenth of a unit', () {
      final json = encodeStroke([1.04, 2.06, 3, 4]);
      expect(decodeStroke(json), [1.0, 2.1, 3.0, 4.0]);
    });

    test('damaged values are no stroke, never an error', () {
      for (final bad in [
        null,
        '',
        'not json',
        '{"a":1}',
        '[1,2,3]',
        '[1,"x"]',
        '[1,null]',
        '[1e999,2]',
      ]) {
        expect(decodeStroke(bad), isNull, reason: '$bad');
      }
      expect(decodeStroke('[]'), isEmpty);
    });

    test('an odd trailing number is dropped on encode', () {
      expect(decodeStroke(encodeStroke([1, 2, 3])), [1.0, 2.0]);
    });

    test('bounds and shift', () {
      expect(strokeBounds([]), isNull);
      final b = strokeBounds([5, 1, -2, 9, 4, 4])!;
      expect((b.minX, b.minY, b.maxX, b.maxY), (-2.0, 1.0, 5.0, 9.0));
      expect(shiftStroke([1, 2, 3, 4], 10, -1), [11.0, 1.0, 13.0, 3.0]);
    });
  });

  group('simplifyStroke', () {
    test('a straight line keeps only its ends', () {
      final line = [
        for (var i = 0; i < 50; i++) ...[i.toDouble(), i * 2.0]
      ];
      expect(simplifyStroke(line, 0.5), [0.0, 0.0, 49.0, 98.0]);
    });

    test('a corner is kept', () {
      final out = simplifyStroke([0, 0, 5, 0, 10, 0, 10, 5, 10, 10], 0.5);
      expect(out, [0.0, 0.0, 10.0, 0.0, 10.0, 10.0]);
    });

    test('short strokes and zero tolerance are returned as they are', () {
      expect(simplifyStroke([1, 2, 3, 4], 5), [1.0, 2.0, 3.0, 4.0]);
      expect(simplifyStroke([0, 0, 1, 1, 2, 0], 0),
          [0.0, 0.0, 1.0, 1.0, 2.0, 0.0]);
    });

    test('seeded property: ends kept, every dropped point within epsilon', () {
      for (var seed = 1; seed <= 40; seed++) {
        final r = Random(seed);
        final n = 5 + r.nextInt(300);
        var x = 0.0;
        var y = 0.0;
        final pts = <double>[];
        for (var i = 0; i < n; i++) {
          x += r.nextDouble() * 4 - 1;
          y += r.nextDouble() * 4 - 2;
          pts
            ..add(x)
            ..add(y);
        }
        const eps = 1.5;
        final out = simplifyStroke(pts, eps);
        expect(out.sublist(0, 2), pts.sublist(0, 2));
        expect(out.sublist(out.length - 2), pts.sublist(pts.length - 2));
        expect(out.length, lessThanOrEqualTo(pts.length));
        // Each original point is within eps of the simplified polyline.
        for (var i = 0; i < pts.length; i += 2) {
          var best = double.infinity;
          for (var j = 0; j + 3 < out.length; j += 2) {
            best = min(
                best,
                _dist(pts[i], pts[i + 1], out[j], out[j + 1], out[j + 2],
                    out[j + 3]));
          }
          expect(best, lessThanOrEqualTo(eps + 1e-9), reason: 'seed $seed');
        }
      }
    });

    test('simplifyToLimit honours the cap', () {
      final r = Random(3);
      final pts = [
        for (var i = 0; i < 6000; i++) ...[i.toDouble(), r.nextDouble() * 20],
      ];
      final out = simplifyToLimit(pts, epsilon: 0.1, maxPoints: 500);
      expect(out.length ~/ 2, lessThanOrEqualTo(500));
    });
  });

  group('CommandHistory', () {
    test('undo and redo walk the stack; a new step clears redo', () async {
      final log = <String>[];
      final h = CommandHistory()
        ..push(_Step('a', log))
        ..push(_Step('b', log));
      expect(h.nextUndoLabel, 'b');
      expect(await h.undo(), HistoryOutcome.done);
      expect(h.canRedo, isTrue);
      expect(await h.redo(), HistoryOutcome.done);
      expect(await h.undo(), HistoryOutcome.done);
      expect(await h.undo(), HistoryOutcome.done);
      expect(await h.undo(), HistoryOutcome.nothing);
      h.push(_Step('c', log));
      expect(h.canRedo, isFalse);
      expect(log, ['undo b', 'redo b', 'undo b', 'undo a']);
    });

    test('a refused undo drops the step and writes nothing more', () async {
      final log = <String>[];
      final h = CommandHistory()
        ..push(_Step('a', log))
        ..push(_Step('b', log, undoResult: false));
      expect(await h.undo(), HistoryOutcome.refused);
      expect(h.undoDepth, 1);
      expect(h.canRedo, isFalse);
    });

    test('a failed undo keeps the step so it can be tried again', () async {
      final log = <String>[];
      final h = CommandHistory()..push(_Step('a', log, throws: true));
      expect(await h.undo(), HistoryOutcome.failed);
      expect(h.undoDepth, 1);
    });

    test('the oldest steps fall off at capacity', () {
      final log = <String>[];
      final h = CommandHistory(capacity: 3);
      for (var i = 0; i < 5; i++) {
        h.push(_Step('s$i', log));
      }
      expect(h.undoDepth, 3);
      h.clear();
      expect(h.canUndo, isFalse);
    });
  });

  group('buildKnowledgeGraph', () {
    const notes = [
      KnowledgeNoteInput(
          id: 'a', title: 'A', tagIds: {'t1'}, taskIds: {'x'}, folderId: 'f1'),
      KnowledgeNoteInput(
          id: 'b', title: 'B', tagIds: {'t1', 't2'}, taskIds: {'x'}),
      KnowledgeNoteInput(id: 'c', title: 'C', tagIds: {'t2'}, folderId: 'f1'),
      KnowledgeNoteInput(id: 'orphan', title: 'Alone'),
    ];
    const tasks = [
      KnowledgeTaskInput(id: 'x', title: 'Task X'),
      KnowledgeTaskInput(id: 'y', title: 'Task Y'),
    ];

    test('applies the four rules', () {
      final g = buildKnowledgeGraph(
        notes: notes,
        tasks: tasks,
        noteLinks: const [GraphArc('a', 'c')],
      );
      KnowledgeEdge e(String f, String t, KnowledgeEdgeKind k) =>
          KnowledgeEdge(f, t, k);
      expect(
          g.edges,
          containsAll([
            e('n:a', 'n:c', KnowledgeEdgeKind.link),
            e('n:a', 't:x', KnowledgeEdgeKind.taskLink),
            e('n:b', 't:x', KnowledgeEdgeKind.taskLink),
            e('n:a', 'n:b', KnowledgeEdgeKind.sharedTag),
            e('n:b', 'n:c', KnowledgeEdgeKind.sharedTag),
            e('n:a', 'n:b', KnowledgeEdgeKind.sharedTask),
          ]));
      expect(g.edges.length, 6);
      // Task Y has no note: not a node. The note without links is an orphan.
      expect(g.node('t:y'), isNull);
      expect(g.orphans, ['n:orphan']);
      expect(g.neighboursOf('n:a'), ['n:b', 'n:c', 't:x']);
    });

    test('odd input is ignored: unknown ends, self links, duplicates', () {
      final g = buildKnowledgeGraph(
        notes: [...notes, notes.first],
        tasks: tasks,
        noteLinks: const [
          GraphArc('a', 'a'),
          GraphArc('a', 'ghost'),
          GraphArc('a', 'c'),
          GraphArc('a', 'c'),
        ],
      );
      expect(g.nodes.where((n) => n.refId == 'a'), hasLength(1));
      expect(
        g.edges.where((e) => e.kind == KnowledgeEdgeKind.link),
        hasLength(1),
      );
    });

    test('a task id that does not exist makes no edge', () {
      final g = buildKnowledgeGraph(
        notes: const [
          KnowledgeNoteInput(id: 'a', title: 'A', taskIds: {'gone'})
        ],
      );
      expect(g.edges, isEmpty);
    });

    test('a popular tag joins its notes in a chain, not every pair', () {
      final many = [
        for (var i = 0; i < 30; i++)
          KnowledgeNoteInput(
              id: 'n${i.toString().padLeft(2, '0')}',
              title: 'N$i',
              tagIds: const {'big'}),
      ];
      final g = buildKnowledgeGraph(notes: many);
      expect(g.edges.length, 29);
    });

    test('clusters by tag or folder', () {
      final byTag = buildKnowledgeGraph(
          notes: notes, tasks: tasks, cluster: KnowledgeCluster.tag);
      expect(byTag.node('n:b')!.cluster, 't1');
      expect(byTag.node('n:orphan')!.cluster, isNull);
      final byFolder = buildKnowledgeGraph(
          notes: notes, tasks: tasks, cluster: KnowledgeCluster.folder);
      expect(byFolder.node('n:a')!.cluster, 'f1');
      expect(byFolder.node('n:b')!.cluster, isNull);
    });

    test('unlinked tasks only when asked; subgraph keeps inner edges', () {
      final all = buildKnowledgeGraph(
          notes: notes, tasks: tasks, includeUnlinkedTasks: true);
      expect(all.node('t:y'), isNotNull);
      final sub = subgraphOf(all, {'n:a', 'n:b'});
      expect(sub.nodes.map((n) => n.id), ['n:a', 'n:b']);
      expect(sub.edges.every((e) => e.from != 't:x' && e.to != 't:x'), isTrue);
    });

    test('seeded property: input order never changes the result', () {
      for (var seed = 1; seed <= 25; seed++) {
        final r = Random(seed);
        final list = [
          for (var i = 0; i < 20; i++)
            KnowledgeNoteInput(
              id: 'n${i.toString().padLeft(2, '0')}',
              title: 'N$i',
              tagIds: {
                for (var k = 0; k < r.nextInt(3); k++) 't${r.nextInt(4)}'
              },
              taskIds: {
                for (var k = 0; k < r.nextInt(2); k++) 'k${r.nextInt(3)}'
              },
            ),
        ];
        final ts = [
          for (var k = 0; k < 3; k++)
            KnowledgeTaskInput(id: 'k$k', title: 'K$k'),
        ];
        final a = buildKnowledgeGraph(notes: list, tasks: ts);
        final b = buildKnowledgeGraph(notes: list.reversed, tasks: ts.reversed);
        expect(a.edges, b.edges, reason: 'seed $seed');
        expect(a.nodes.map((n) => n.id), b.nodes.map((n) => n.id));
      }
    });
  });
}

double _dist(double px, double py, double ax, double ay, double bx, double by) {
  final dx = bx - ax, dy = by - ay;
  final len2 = dx * dx + dy * dy;
  if (len2 == 0) return sqrt(pow(px - ax, 2) + pow(py - ay, 2));
  final t = (((px - ax) * dx + (py - ay) * dy) / len2).clamp(0.0, 1.0);
  return sqrt(pow(ax + t * dx - px, 2) + pow(ay + t * dy - py, 2));
}
