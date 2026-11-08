import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

NoteFolderRow f(String id, String? parent, {String? name, int pos = 0}) =>
    NoteFolderRow(id: id, name: name ?? id, parentId: parent, position: pos);

void main() {
  final tree = FolderTree([
    f('work', null, pos: 1),
    f('home', null, pos: 0),
    f('proj', 'work', pos: 0),
    f('q1', 'proj', pos: 0),
    f('misc', 'work', pos: 1),
  ]);

  group('structure', () {
    test('roots and children follow position, then name, then id', () {
      expect(tree.rootIds, ['home', 'work']);
      expect(tree.childrenOf('work'), ['proj', 'misc']);
      expect(tree.childrenOf('q1'), isEmpty);
      expect(tree.childrenOf(null), ['home', 'work']);
    });

    test('ties on position fall back to case-insensitive name, then id', () {
      final t = FolderTree([
        f('b', null, name: 'beta'),
        f('a', null, name: 'Alpha'),
        f('c2', null, name: 'same'),
        f('c1', null, name: 'same'),
      ]);
      expect(t.rootIds, ['a', 'b', 'c1', 'c2']);
    });

    test('depth, ancestors, path and descendants', () {
      expect(tree.depth('work'), 0);
      expect(tree.depth('q1'), 2);
      expect(tree.ancestors('q1'), ['work', 'proj']);
      expect(tree.pathNames('q1'), ['work', 'proj', 'q1']);
      expect(tree.descendants('work'), ['proj', 'q1', 'misc']);
      expect(tree.descendants('home'), isEmpty);
      expect(tree.parentOf('proj'), 'work');
      expect(tree.parentOf('work'), isNull);
    });

    test('unknown ids throw', () {
      expect(() => tree.depth('nope'), throwsArgumentError);
      expect(() => tree.wouldCycle('nope', null), throwsArgumentError);
      expect(() => tree.wouldCycle('work', 'nope'), throwsArgumentError);
      expect(tree.contains('work'), isTrue);
      expect(tree.row('nope'), isNull);
      expect(tree.length, 5);
    });

    test('an orphan whose parent is gone shows at the root', () {
      final t = FolderTree([f('a', 'ghost'), f('b', 'a')]);
      expect(t.rootIds, ['a']);
      expect(t.depth('b'), 1);
    });

    test('a cycle is broken at the smallest id, the same every time', () {
      final rows = [f('x', 'y'), f('y', 'z'), f('z', 'x'), f('tail', 'y')];
      for (final order in [rows, rows.reversed.toList()]) {
        final t = FolderTree(order);
        expect(t.rootIds, ['x']);
        expect(t.parentOf('y'), 'z');
        expect(t.parentOf('z'), 'x');
        expect(t.depth('tail'), 3);
      }
    });

    test('a self-parented folder becomes a root', () {
      final t = FolderTree([f('a', 'a')]);
      expect(t.rootIds, ['a']);
    });

    test('an empty tree', () {
      final t = FolderTree(const []);
      expect(t.rootIds, isEmpty);
      expect(t.flatten(), isEmpty);
    });
  });

  group('moves', () {
    test('cannot move into itself or its own descendants', () {
      expect(tree.wouldCycle('work', 'work'), isTrue);
      expect(tree.wouldCycle('work', 'q1'), isTrue);
      expect(tree.canMove('work', 'q1'), isFalse);
    });

    test('moving to the root or a non-descendant is fine', () {
      expect(tree.wouldCycle('proj', null), isFalse);
      expect(tree.canMove('q1', 'home'), isTrue);
      expect(tree.canMove('proj', 'misc'), isTrue);
      expect(tree.canMove('misc', 'proj'), isTrue);
    });
  });

  group('delete plan', () {
    test('children move to the deleted folder\'s parent', () {
      final plan = tree.planDelete('proj');
      expect(plan.childFolderIds, ['q1']);
      expect(plan.newParentId, 'work');
    });

    test('deleting a root folder lifts children to the root', () {
      final plan = tree.planDelete('work');
      expect(plan.childFolderIds, ['proj', 'misc']);
      expect(plan.newParentId, isNull);
    });
  });

  group('flatten', () {
    test('depth first in display order', () {
      expect(
        tree.flatten().map((n) => (n.id, n.depth, n.hasChildren)).toList(),
        [
          ('home', 0, false),
          ('work', 0, true),
          ('proj', 1, true),
          ('q1', 2, false),
          ('misc', 1, false),
        ],
      );
    });

    test('collapsed folders hide their descendants but stay visible', () {
      expect(tree.flatten(collapsed: {'work'}).map((n) => n.id), [
        'home',
        'work',
      ]);
      expect(tree.flatten(collapsed: {'proj'}).map((n) => n.id), [
        'home',
        'work',
        'proj',
        'misc',
      ]);
    });
  });

  group('note counts', () {
    final folderOfNote = ['proj', 'proj', 'q1', null, 'ghost', 'home'];

    test('direct counts; unknown folders count as root', () {
      final counts = tree.noteCounts(folderOfNote);
      expect(counts.root, 2);
      expect(counts.perFolder['proj'], 2);
      expect(counts.perFolder['q1'], 1);
      expect(counts.perFolder['work'], 0);
    });

    test('with descendants, parents include their subtree', () {
      final counts = tree.noteCounts(folderOfNote, includeDescendants: true);
      expect(counts.perFolder['work'], 3);
      expect(counts.perFolder['proj'], 3);
      expect(counts.perFolder['q1'], 1);
      expect(counts.perFolder['home'], 1);
    });
  });

  group('random forests', () {
    for (var seed = 0; seed < 30; seed++) {
      test('seed $seed is always a valid forest', () {
        final rng = Random(seed);
        final n = 1 + rng.nextInt(25);
        final rows = [
          for (var i = 0; i < n; i++)
            f(
              'f$i',
              rng.nextInt(4) == 0 ? null : 'f${rng.nextInt(n + 3)}',
              pos: rng.nextInt(3),
            ),
        ];
        final t = FolderTree(rows);
        // Every folder reaches a root; flatten lists each exactly once.
        final flat = t.flatten().map((x) => x.id).toList();
        expect(flat.toSet(), hasLength(n));
        expect(flat, hasLength(n));
        for (final row in rows) {
          expect(t.ancestors(row.id), isNot(contains(row.id)));
          // Any move the tree allows keeps it acyclic.
          final target = 'f${rng.nextInt(n)}';
          if (t.canMove(row.id, target)) {
            final moved = FolderTree([
              for (final r in rows)
                if (r.id == row.id)
                  NoteFolderRow(
                    id: r.id,
                    name: r.name,
                    parentId: target,
                    position: r.position,
                  )
                else
                  r,
            ]);
            expect(moved.parentOf(row.id), t.contains(target) ? target : null);
          }
        }
      });
    }
  });
}
