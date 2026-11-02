import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/time_support.dart';

const double _hour = 56;
const double _ppm = _hour / 60;

class _Calls {
  final taps = <String>[];
  final moves = <(String, int, int)>[];
  final resizes = <(String, int)>[];
  final slots = <(int, int)>[];
  final ranges = <(int, int, int)>[];
  final allDay = <String>[];
}

Widget _grid(
  _Calls calls, {
  List<TfTimeGridDay>? days,
  int count = 3,
  bool placeMode = false,
  double width = 800,
  double height = 600,
  String? selected,
  int start = 360,
  int end = 1320,
  int? scrollTo,
}) {
  final list = days ??
      [
        day(0, blocks: [block('a')], now: 600, today: true),
        day(1),
        day(2),
      ].take(count).toList();
  return SizedBox(
    width: width,
    height: height,
    child: TfTimeGrid(
      days: list,
      labels: gridLabels,
      startMinute: start,
      endMinute: end,
      hourHeight: _hour,
      selectedBlockId: selected,
      placeMode: placeMode,
      initialScrollMinute: scrollTo,
      onBlockTap: calls.taps.add,
      onBlockMoved: (id, d, m) => calls.moves.add((id, d, m)),
      onBlockResized: (id, e) => calls.resizes.add((id, e)),
      onSlotTap: (d, m) => calls.slots.add((d, m)),
      onRangeCreated: (d, s, e) => calls.ranges.add((d, s, e)),
      onAllDayTap: calls.allDay.add,
    ),
  );
}

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(900, 700),
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.windows,
  double textScale = 1,
  TextDirection? direction,
}) async {
  await setSize(tester, size);
  await tester.pumpWidget(
    tfHarness(
      direction == null
          ? child
          : Directionality(textDirection: direction, child: child),
      center: false,
      brightness: brightness,
      platform: platform,
      textScale: textScale,
    ),
  );
  await tester.pump();
}

Finder _block(String id) => find.byKey(ValueKey('block-$id'));

void main() {
  group('geometry', () {
    testWidgets('a block lands on the pixel rows of its time', (tester) async {
      await _pump(tester, _grid(_Calls()));
      final origin = bodyOrigin(tester);
      final rect = tester.getRect(_block('a'));
      // 09:00 is 180 minutes after the 06:00 range start.
      expect(rect.top - origin.dy, closeTo(180 * _ppm, 0.5));
      expect(rect.height, closeTo(60 * _ppm - 1, 0.5));
    });

    testWidgets('hour labels sit on the hour lines', (tester) async {
      await _pump(tester, _grid(_Calls()));
      expect(find.text('7:00'), findsOneWidget);
      expect(find.text('22:00'), findsOneWidget);
      final origin = bodyOrigin(tester);
      final y = tester.getCenter(find.text('9:00')).dy - origin.dy;
      expect(y, closeTo(180 * _ppm, 8));
    });

    testWidgets('overlapping blocks sit side by side and none is hidden',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(
          calls,
          days: [
            day(0, blocks: [
              block('a', laneCount: 2),
              block('b', lane: 1, laneCount: 2, start: 570, end: 630),
            ]),
          ],
        ),
      );
      final a = tester.getRect(_block('a'));
      final b = tester.getRect(_block('b'));
      expect(a.overlaps(b), isFalse);
      expect(a.width, closeTo(b.width, 1));
      await tester.tap(find.text('Task b'));
      expect(calls.taps, ['b']);
    });

    testWidgets('a block that spans lanes is wider', (tester) async {
      await _pump(
        tester,
        _grid(
          _Calls(),
          days: [
            day(0, blocks: [
              block('a', laneCount: 3),
              block('wide', lane: 1, laneCount: 3, laneSpan: 2),
            ]),
          ],
        ),
      );
      expect(
        tester.getSize(_block('wide')).width,
        greaterThan(tester.getSize(_block('a')).width * 1.8),
      );
    });

    testWidgets('a tiny block keeps a tappable height', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), days: [
          day(0, blocks: [block('a', start: 540, end: 545)])
        ]),
      );
      expect(tester.getSize(_block('a')).height, greaterThanOrEqualTo(19));
    });

    testWidgets('the now line is drawn at the injected minute', (tester) async {
      await _pump(tester, _grid(_Calls()));
      final origin = bodyOrigin(tester);
      final line = find.byType(TfNowLine);
      expect(line, findsOneWidget);
      // 10:00 is 240 minutes in; the line is centred on its dot.
      expect(
        tester.getCenter(line).dy - origin.dy,
        closeTo(240 * _ppm, 1),
      );
    });

    testWidgets('no now line when the day has none', (tester) async {
      await _pump(tester, _grid(_Calls(), days: [day(0), day(1)]));
      expect(find.byType(TfNowLine), findsNothing);
    });

    testWidgets('an empty week still renders the grid', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), days: [for (var i = 0; i < 7; i++) day(i)]),
      );
      expect(find.text('Day 6'), findsOneWidget);
      expect(find.byType(TfBlockChip), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('initial scroll jumps to a minute', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), start: 0, end: 1440, scrollTo: 600, height: 400),
      );
      await tester.pump();
      // The hours scroll; the day header above them can too (it scrolls only
      // when large text leaves it too little room), and comes first.
      final scroll =
          tester.state<ScrollableState>(find.byType(Scrollable).last);
      expect(scroll.position.pixels, closeTo(600 * _ppm, 1));
    });

    testWidgets('a short space at large text scrolls the header, no overflow',
        (tester) async {
      // 40 px tall at 2x text: the day header alone is taller than 60% of it.
      await _pump(
        tester,
        _grid(_Calls(), height: 40),
        size: const Size(360, 700),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      // The hours still have room, and the header is reachable by scrolling.
      expect(find.byType(Scrollable), findsNWidgets(2));
    });

    test('columns by width', () {
      expect(TfTimeGrid.columnsForWidth(1280), 7);
      expect(TfTimeGrid.columnsForWidth(700), 3);
      expect(TfTimeGrid.columnsForWidth(390), 1);
      expect(TfTimeGrid.columnsForWidth(900), 7);
      expect(TfTimeGrid.columnsForWidth(560), 3);
      expect(TfTimeGrid.columnsForWidth(559), 1);
    });

    testWidgets('all-day items and zones render, overflow text shows',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(
          calls,
          days: [
            day(
              0,
              allDay: [
                for (var i = 0; i < 4; i++)
                  TfAllDayItem(
                    id: 'ad$i',
                    title: 'Dated $i',
                    semanticLabel: 'Dated $i, all day',
                  ),
              ],
              zones: const [
                TfTimeGridZone(
                  startMinute: 360,
                  endMinute: 720,
                  level: TfEnergyLevel.peak,
                  label: 'Peak',
                  semanticLabel: 'Peak energy 6:00 to 12:00',
                  current: true,
                ),
              ],
            ),
          ],
        ),
      );
      expect(find.text('Dated 0'), findsOneWidget);
      expect(find.text('Dated 2'), findsNothing);
      expect(find.text('+more'), findsOneWidget);
      expect(find.byType(TfEnergyBand), findsOneWidget);
      await tester.tap(find.text('Dated 1'));
      expect(calls.allDay, ['ad1']);
    });
  });

  group('pointer', () {
    testWidgets('tapping a block opens it; tapping empty space reports a slot',
        (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      await tester.tap(find.text('Task a'));
      expect(calls.taps, ['a']);
      final origin = bodyOrigin(tester);
      const colW = (900 - 0) / 3; // approximate; gutter is small
      await tester.tapAt(origin + const Offset(colW * 1.5, 120 * _ppm + 1));
      expect(calls.slots, hasLength(1));
      expect(calls.slots.single.$1, 1);
      // 120 minutes after 06:00, snapped to 15.
      expect(calls.slots.single.$2, 480);
    });

    testWidgets('dragging a block moves it by snapped minutes', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final centre = tester.getCenter(_block('a'));
      final g = await mouseDown(tester, centre);
      await g.moveBy(const Offset(0, 20));
      await g.moveBy(const Offset(0, _hour - 20));
      await tester.pump();
      // The ghost follows the pointer while dragging.
      expect(find.byKey(const ValueKey('ghost-a')), findsOneWidget);
      await g.up();
      await tester.pump();
      expect(calls.moves, [('a', 0, 600)]);
      expect(find.byKey(const ValueKey('ghost-a')), findsNothing);
    });

    testWidgets('dragging sideways moves the block to another day',
        (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final colW = tester.getSize(_block('a')).width + 2;
      final g = await mouseDown(tester, tester.getCenter(_block('a')));
      await g.moveBy(Offset(colW / 2, 0));
      await g.moveBy(Offset(colW / 2 + 4, 0));
      await g.up();
      await tester.pump();
      expect(calls.moves, [('a', 1, 540)]);
    });

    testWidgets('a move is clamped to the visible range', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final g = await mouseDown(tester, tester.getCenter(_block('a')));
      await g.moveBy(const Offset(0, -10));
      await g.moveBy(const Offset(0, -2000));
      await g.up();
      await tester.pump();
      expect(calls.moves.single.$3, 360);
    });

    testWidgets('dragging the bottom edge resizes the block', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final rect = tester.getRect(_block('a'));
      final g =
          await mouseDown(tester, Offset(rect.center.dx, rect.bottom - 3));
      await g.moveBy(const Offset(0, 10));
      await g.moveBy(const Offset(0, _hour / 2 - 10));
      await g.up();
      await tester.pump();
      expect(calls.resizes, [('a', 630)]);
      expect(calls.moves, isEmpty);
    });

    testWidgets('a resize cannot go below the minimum length', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final rect = tester.getRect(_block('a'));
      final g =
          await mouseDown(tester, Offset(rect.center.dx, rect.bottom - 3));
      await g.moveBy(const Offset(0, -10));
      await g.moveBy(const Offset(0, -300));
      await g.up();
      await tester.pump();
      expect(calls.resizes.single.$2, 555);
    });

    testWidgets('dragging empty space creates a range', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final origin = bodyOrigin(tester);
      const colW = 900 / 3;
      final x = origin.dx + colW * 1.5;
      final g = await mouseDown(tester, Offset(x, origin.dy + 240 * _ppm));
      await g.moveBy(const Offset(0, 20));
      await g.moveBy(const Offset(0, 120 * _ppm - 20));
      await tester.pump();
      await g.up();
      await tester.pump();
      expect(calls.ranges, [(1, 600, 720)]);
    });

    testWidgets('a block that is not editable cannot be dragged',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, days: [
          day(0, blocks: [block('f', editable: false)]),
        ]),
      );
      final g = await mouseDown(tester, tester.getCenter(_block('f')));
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, 30));
      await g.up();
      await tester.pump();
      expect(calls.moves, isEmpty);
    });

    testWidgets('touch: a long press then drag moves the block',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, width: 390, count: 1),
        platform: TargetPlatform.android,
        size: const Size(390, 700),
      );
      final g = await tester.startGesture(tester.getCenter(_block('a')));
      await tester.pump(const Duration(milliseconds: 700));
      await g.moveBy(const Offset(0, _hour));
      await tester.pump();
      await g.up();
      await tester.pump();
      expect(calls.moves, [('a', 0, 600)]);
    });

    testWidgets('touch: no resize handle is drawn', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), width: 390, count: 1),
        platform: TargetPlatform.android,
        size: const Size(390, 700),
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is MouseRegion && w.cursor == SystemMouseCursors.resizeUpDown,
        ),
        findsNothing,
      );
    });
  });

  group('tap to place', () {
    testWidgets('every half hour is a button that reports its slot',
        (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls, placeMode: true, count: 2));
      final handle = tester.ensureSemantics();
      await tester.pump();
      expect(find.bySemanticsLabel('Place on day 1 at 540'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('keyboard: Tab to a slot, Enter places', (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, placeMode: true, days: [day(0), day(1)]),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(calls.slots, [(0, 360)]);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      // Tab runs down the day, not across the row.
      expect(calls.slots.last, (0, 390));
    });

    testWidgets('a slot shows the focus ring', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), placeMode: true, days: [day(0)]),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      const c = TfColorSet.light;
      final ring = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration)
                    .boxShadow
                    ?.any((s) => s.color == c.focusRing) ==
                true,
      );
      expect(ring, findsOneWidget);
    });

    testWidgets('tapping a slot with the pointer places', (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, placeMode: true, days: [day(0)], width: 390),
        size: const Size(390, 700),
      );
      final origin = bodyOrigin(tester);
      await tester.tapAt(origin + const Offset(200, 90 * _ppm + 2));
      expect(calls.slots, [(0, 450)]);
    });
  });

  group('keyboard on blocks', () {
    Future<void> focusFirst(WidgetTester tester) async {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }

    testWidgets('arrow keys move by the snap step', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      await focusFirst(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(calls.moves, [('a', 0, 555), ('a', 0, 525), ('a', 1, 540)]);
    });

    testWidgets('Left does nothing on the first day', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      await focusFirst(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(calls.moves, isEmpty);
    });

    testWidgets('Shift plus arrows change the length', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      await focusFirst(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(calls.resizes, [('a', 615), ('a', 585)]);
      expect(calls.moves, isEmpty);
    });

    testWidgets('Enter and Space open the block', (tester) async {
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      await focusFirst(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(calls.taps, ['a', 'a']);
    });

    testWidgets('a block at the top edge does not move further up',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, days: [
          day(0, blocks: [block('a', start: 360, end: 420)]),
        ]),
      );
      await focusFirst(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(calls.moves, isEmpty);
    });

    testWidgets('a focused block shows the focus ring', (tester) async {
      await _pump(tester, _grid(_Calls()));
      await focusFirst(tester);
      const c = TfColorSet.light;
      final ring = find.descendant(
        of: _block('a'),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration)
                      .boxShadow
                      ?.any((s) => s.color == c.focusRing) ==
                  true,
        ),
      );
      expect(ring, findsOneWidget);
    });

    testWidgets('a locked block ignores move keys but still opens',
        (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, days: [
          day(0, blocks: [block('f', editable: false)]),
        ]),
      );
      await focusFirst(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(calls.moves, isEmpty);
      expect(calls.taps, ['f']);
    });
  });

  group('semantics', () {
    testWidgets('grid, day headers and blocks have labels', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, _grid(_Calls(), selected: 'a'));
      expect(find.bySemanticsLabel('Week grid'), findsOneWidget);
      expect(find.bySemanticsLabel('Day 0 full'), findsOneWidget);
      final node =
          tester.getSemantics(find.bySemanticsLabel('Task a, 540 to 600'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(find.bySemanticsLabel('Now, 600'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('moves and resizes are offered as custom actions',
        (tester) async {
      final handle = tester.ensureSemantics();
      final calls = _Calls();
      await _pump(tester, _grid(calls));
      final node =
          tester.getSemantics(find.bySemanticsLabel('Task a, 540 to 600'));
      final data = node.getSemanticsData();
      expect(data.customSemanticsActionIds, isNotEmpty);
      final labels = [
        for (final id in data.customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(
        labels,
        containsAll([
          'Move earlier',
          'Move later',
          'Move to next day',
          'Make longer',
          'Make shorter',
        ]),
      );
      expect(labels, isNot(contains('Move to previous day')));
      performCustom(tester, 'Task a, 540 to 600', 'Move later');
      expect(calls.moves, [('a', 0, 555)]);
      handle.dispose();
    });
  });

  group('adaptation', () {
    for (final entry in tfBrightnesses.entries) {
      testWidgets('seven days at 360px in ${entry.key} do not overflow',
          (tester) async {
        await _pump(
          tester,
          _grid(
            _Calls(),
            width: 360,
            days: [
              for (var i = 0; i < 7; i++)
                day(i,
                    blocks: [
                      block('a$i', title: 'A fairly long task title $i'),
                      block('b$i', start: 560, end: 620, lane: 1, laneCount: 2),
                    ],
                    now: i == 0 ? 600 : null,
                    today: i == 0),
            ],
          ),
          size: const Size(360, 700),
          brightness: entry.value,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('2x text scale still lays out and rows grow', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), days: allDayMixed()),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      final origin = bodyOrigin(tester);
      final rect = tester.getRect(_block('a'));
      // At 2x the hour row is taller than the 56px design height, but the
      // block still starts at its minute.
      final ppm = (rect.top - origin.dy) / 180;
      expect(ppm, greaterThanOrEqualTo(_ppm - 0.01));
    });

    testWidgets('RTL puts the first day on the right', (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), days: [
          day(0, blocks: [block('a')]),
          day(1, blocks: [block('b')]),
        ]),
        direction: TextDirection.rtl,
      );
      expect(
        tester.getCenter(_block('a')).dx,
        greaterThan(tester.getCenter(_block('b')).dx),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('RTL: dragging left moves to the next day', (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, days: [
          day(0, blocks: [block('a')]),
          day(1)
        ]),
        direction: TextDirection.rtl,
      );
      final w = tester.getSize(_block('a')).width + 2;
      final g = await mouseDown(tester, tester.getCenter(_block('a')));
      await g.moveBy(Offset(-w / 2, 0));
      await g.moveBy(Offset(-w / 2 - 4, 0));
      await g.up();
      await tester.pump();
      expect(calls.moves, [('a', 1, 540)]);
    });

    testWidgets('RTL: arrow Left moves to the next day', (tester) async {
      final calls = _Calls();
      await _pump(
        tester,
        _grid(calls, days: [
          day(0, blocks: [block('a')]),
          day(1)
        ]),
        direction: TextDirection.rtl,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      expect(calls.moves, [('a', 1, 540)]);
    });

    testWidgets('a project colour is used, otherwise the block is neutral',
        (tester) async {
      await _pump(
        tester,
        _grid(_Calls(), days: [
          day(0, blocks: [
            block('a', color: const Color(0xFF2563EB)),
            block('b', start: 700, end: 760),
          ]),
        ]),
      );
      Color stripe(String id) {
        final box = find.descendant(
          of: _block(id),
          matching: find.byWidgetPredicate(
            (w) => w is ColoredBox && w.child is SizedBox,
          ),
        );
        return tester.widget<ColoredBox>(box.first).color;
      }

      expect(stripe('a'), const Color(0xFF2563EB));
      expect(stripe('b'), TfColorSet.light.borderStrong);
    });
  });
}

List<TfTimeGridDay> allDayMixed() => [
      day(0, blocks: [block('a')], now: 600, today: true),
      day(1, allDay: const [
        TfAllDayItem(id: 'x', title: 'Dated', semanticLabel: 'Dated'),
      ]),
    ];
