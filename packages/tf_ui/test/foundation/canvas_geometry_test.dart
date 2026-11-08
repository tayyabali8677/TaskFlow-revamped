import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

final class _P implements TfCanvasPlaced {
  const _P(this.id, this.rect);
  @override
  final String id;
  @override
  final Rect rect;
}

void main() {
  group('TfCanvasTransform', () {
    test('scene and viewport conversions are inverses', () {
      const t = TfCanvasTransform(scale: 2, offset: Offset(30, -10));
      const p = Offset(12.5, 40);
      expect(t.toScene(t.toViewport(p)), p);
      expect(t.toViewport(Offset.zero), const Offset(30, -10));
    });

    test('zoomedAt keeps the scene point under the focal point', () {
      const t = TfCanvasTransform(scale: 1, offset: Offset(10, 20));
      const focal = Offset(200, 120);
      final before = t.toScene(focal);
      final z = t.zoomedAt(focal, 2.5);
      expect(z.scale, 2.5);
      expect(z.toScene(focal).dx, closeTo(before.dx, 1e-9));
      expect(z.toScene(focal).dy, closeTo(before.dy, 1e-9));
    });

    test('zoom is clamped to the limits', () {
      const t = TfCanvasTransform();
      expect(t.zoomedAt(Offset.zero, 1000).scale, tfCanvasMaxScale);
      expect(t.zoomedAt(Offset.zero, 0.0001).scale, tfCanvasMinScale);
      expect(t.zoomedAt(Offset.zero, 10, max: 2).scale, 2);
    });

    test('visibleScene is the viewport seen through the transform', () {
      const t = TfCanvasTransform(scale: 2, offset: Offset(-100, -50));
      expect(
        t.visibleScene(const Size(400, 200)),
        const Rect.fromLTRB(50, 25, 250, 125),
      );
    });

    test('fit shows the content centred and never magnifies past 1', () {
      final big = TfCanvasTransform.fit(
        const Rect.fromLTWH(0, 0, 2000, 1000),
        const Size(500, 400),
        padding: 0,
      );
      expect(big.scale, 0.25);
      final v = big.rectToViewport(const Rect.fromLTWH(0, 0, 2000, 1000));
      expect(v.center, const Offset(250, 200));

      final small = TfCanvasTransform.fit(
        const Rect.fromLTWH(0, 0, 10, 10),
        const Size(500, 400),
      );
      expect(small.scale, 1);
      expect(
        small.rectToViewport(const Rect.fromLTWH(0, 0, 10, 10)).center,
        const Offset(250, 200),
      );
    });

    test('fit of nothing or of a zero-size viewport is the identity', () {
      expect(
        TfCanvasTransform.fit(Rect.zero, const Size(100, 100)),
        TfCanvasTransform.identity,
      );
      expect(
        TfCanvasTransform.fit(const Rect.fromLTWH(0, 0, 5, 5), Size.zero),
        TfCanvasTransform.identity,
      );
    });
  });

  group('resizeRect', () {
    const start = Rect.fromLTWH(100, 100, 100, 60);

    test('each handle moves only its edges', () {
      expect(
        resizeRect(start, TfCanvasHandle.bottomRight, const Offset(10, 20)),
        const Rect.fromLTRB(100, 100, 210, 180),
      );
      expect(
        resizeRect(start, TfCanvasHandle.topLeft, const Offset(10, 20)),
        const Rect.fromLTRB(110, 120, 200, 160),
      );
      expect(
        resizeRect(start, TfCanvasHandle.right, const Offset(10, 99)),
        const Rect.fromLTRB(100, 100, 210, 160),
      );
      expect(
        resizeRect(start, TfCanvasHandle.top, const Offset(99, -10)),
        const Rect.fromLTRB(100, 90, 200, 160),
      );
    });

    test('an edge stops at the minimum size and never crosses', () {
      final r = resizeRect(
        start,
        TfCanvasHandle.left,
        const Offset(500, 0),
        minSize: const Size(30, 30),
      );
      expect(r.left, 170);
      expect(r.right, 200);
      final b = resizeRect(
        start,
        TfCanvasHandle.bottom,
        const Offset(0, -500),
        minSize: const Size(30, 30),
      );
      expect(b.bottom, 130);
      expect(b.top, 100);
    });
  });

  group('hit testing', () {
    test('hitHandle finds corners before edges and misses far points', () {
      const r = Rect.fromLTWH(0, 0, 100, 100);
      expect(hitHandle(r, const Offset(1, 2), 6), TfCanvasHandle.topLeft);
      expect(hitHandle(r, const Offset(99, 51), 6), TfCanvasHandle.right);
      expect(hitHandle(r, const Offset(50, 50), 6), isNull);
      const tiny = Rect.fromLTWH(0, 0, 8, 8);
      expect(hitHandle(tiny, const Offset(0, 0), 6), TfCanvasHandle.topLeft);
    });

    test('the topmost (last) item wins and slop widens the hit', () {
      const items = [
        _P('under', Rect.fromLTWH(0, 0, 100, 100)),
        _P('over', Rect.fromLTWH(50, 50, 100, 100)),
      ];
      expect(hitTestItems(items, const Offset(60, 60))!.id, 'over');
      expect(hitTestItems(items, const Offset(10, 10))!.id, 'under');
      expect(hitTestItems(items, const Offset(-3, 10)), isNull);
      expect(hitTestItems(items, const Offset(-3, 10), slop: 4)!.id, 'under');
    });

    test('itemsInRect selects every item the marquee touches', () {
      const items = [
        _P('a', Rect.fromLTWH(0, 0, 10, 10)),
        _P('b', Rect.fromLTWH(100, 0, 10, 10)),
        _P('c', Rect.fromLTWH(0, 100, 10, 10)),
      ];
      expect(
        itemsInRect(items, const Rect.fromLTRB(5, 5, 105, 8)),
        ['a', 'b'],
      );
      expect(
        itemsInRect(items, const Rect.fromLTRB(500, 500, 600, 600)),
        isEmpty,
      );
    });

    test('boundsOf unions rectangles and is null for none', () {
      expect(boundsOf(const []), isNull);
      expect(
        boundsOf(const [
          Rect.fromLTWH(0, 0, 10, 10),
          Rect.fromLTWH(20, 30, 10, 10),
        ]),
        const Rect.fromLTRB(0, 0, 30, 40),
      );
    });
  });

  group('keyboard navigation', () {
    const a = _P('a', Rect.fromLTWH(0, 0, 40, 40));
    const b = _P('b', Rect.fromLTWH(200, 0, 40, 40));
    const c = _P('c', Rect.fromLTWH(0, 200, 40, 40));
    const d = _P('d', Rect.fromLTWH(200, 200, 40, 40));
    const items = [a, b, c, d];

    test('moves to the neighbour in each direction', () {
      expect(neighbourInDirection(items, a, TfCanvasDirection.right)!.id, 'b');
      expect(neighbourInDirection(items, a, TfCanvasDirection.down)!.id, 'c');
      expect(neighbourInDirection(items, d, TfCanvasDirection.left)!.id, 'c');
      expect(neighbourInDirection(items, d, TfCanvasDirection.up)!.id, 'b');
    });

    test('an item in line beats a nearer one off to the side', () {
      const inLine = _P('inline', Rect.fromLTWH(300, 0, 40, 40));
      const near = _P('near', Rect.fromLTWH(150, 130, 40, 40));
      expect(
        neighbourInDirection([a, near, inLine], a, TfCanvasDirection.right)!.id,
        'inline',
      );
    });

    test('nothing that way gives null', () {
      expect(neighbourInDirection(items, a, TfCanvasDirection.left), isNull);
      expect(neighbourInDirection(items, a, TfCanvasDirection.up), isNull);
      expect(neighbourInDirection([a], a, TfCanvasDirection.right), isNull);
    });

    test('items outside the 90 degree cone are not neighbours', () {
      const far = _P('far', Rect.fromLTWH(20, 400, 40, 40));
      expect(
        neighbourInDirection([a, far], a, TfCanvasDirection.right),
        isNull,
      );
      expect(
        neighbourInDirection([a, far], a, TfCanvasDirection.down)!.id,
        'far',
      );
    });

    test('reading order starts top to bottom then left to right', () {
      expect(firstInReadingOrder([d, c, b, a])!.id, 'a');
      expect(firstInReadingOrder([d, c, b])!.id, 'b');
      expect(firstInReadingOrder(<_P>[]), isNull);
    });
  });

  group('TfCanvasSnapper', () {
    test('snaps a moving edge to a neighbour and reports the guide', () {
      const s = TfCanvasSnapper(guideThreshold: 8);
      final r = s.snapMove(
        const Rect.fromLTWH(103, 300, 50, 50),
        const [Rect.fromLTWH(0, 0, 100, 100)],
      );
      expect(r.rect.left, 100);
      expect(
        r.guides,
        contains(const TfSnapGuide(isVertical: true, position: 100)),
      );
      expect(r.rect.top, 300);
    });

    test('snaps centre to centre', () {
      const s = TfCanvasSnapper(guideThreshold: 8);
      final r = s.snapMove(
        const Rect.fromLTWH(0, 205, 60, 40),
        const [Rect.fromLTWH(300, 200, 60, 50)],
      );
      expect(r.rect.center.dy, 225);
    });

    test('the pull is the same in pixels at every zoom', () {
      const s = TfCanvasSnapper(guideThreshold: 6);
      const others = [Rect.fromLTWH(0, 0, 100, 100)];
      const moving = Rect.fromLTWH(110, 300, 50, 50);
      expect(s.snapMove(moving, others).rect.left, 110);
      expect(s.snapMove(moving, others, scale: 0.5).rect.left, 100);
    });

    test('a grid snaps the leading edge when no guide applies', () {
      const s = TfCanvasSnapper(grid: 20, guideThreshold: 0);
      final r = s.snapMove(const Rect.fromLTWH(33, 47, 50, 50), const []);
      expect(r.rect.topLeft, const Offset(40, 40));
      expect(r.guides, isEmpty);
      expect(s.snapPoint(const Offset(31, 29)), const Offset(40, 20));
    });

    test('none does not pull towards a distant edge', () {
      final r = TfCanvasSnapper.none.snapMove(
        const Rect.fromLTWH(3, 4, 5, 6),
        const [Rect.fromLTWH(10, 10, 5, 6)],
      );
      expect(r.rect, const Rect.fromLTWH(3, 4, 5, 6));
    });

    test('snapResize moves only the dragged edges and keeps the minimum', () {
      const s = TfCanvasSnapper(guideThreshold: 8);
      const others = [Rect.fromLTWH(300, 0, 100, 100)];
      final r = s.snapResize(
        const Rect.fromLTRB(0, 0, 296, 90),
        TfCanvasHandle.right,
        others,
      );
      expect(r.right, 300);
      expect(r.left, 0);
      expect(r.bottom, 90);

      final min = s.snapResize(
        const Rect.fromLTRB(0, 0, 10, 90),
        TfCanvasHandle.right,
        const [],
        minSize: const Size(30, 30),
      );
      expect(min.right, 30);
    });
  });
}
