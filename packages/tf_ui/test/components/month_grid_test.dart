import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/time_support.dart';

const _labels = TfMonthGridLabels(
  gridLabel: 'November 2026',
  weekdays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  overdueLabel: 'Has overdue tasks',
);

List<TfMonthCell> _cells({int today = 8, int overdue = -1}) => [
      for (var i = 0; i < 35; i++)
        TfMonthCell(
          dayText: '${i + 1}',
          semanticLabel: 'Day ${i + 1}, ${i % 3 == 0 ? '4 tasks' : 'no tasks'}',
          inMonth: i >= 2 && i < 32,
          isToday: i == today,
          overdue: i == overdue,
          density: i % 3 == 0 ? 3 : 0,
          countText: i % 3 == 0 ? '4 tasks' : null,
          overflowText: i % 3 == 0 ? '+1 more' : null,
          items: i % 3 == 0
              ? [
                  for (var k = 0; k < 4; k++)
                    TfMonthItem(
                      title: 'Task $k on ${i + 1}',
                      color: k == 0 ? const Color(0xFF2563EB) : null,
                    ),
                ]
              : const [],
        ),
    ];

Future<void> _pump(
  WidgetTester tester,
  Widget grid, {
  Size size = const Size(840, 600),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  TextDirection? direction,
}) async {
  await setSize(tester, size);
  await tester.pumpWidget(
    tfHarness(
      SizedBox(
        width: size.width,
        height: size.height,
        child: direction == null
            ? grid
            : Directionality(textDirection: direction, child: grid),
      ),
      center: false,
      brightness: brightness,
      textScale: textScale,
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('wide cells show titles and the overflow line', (tester) async {
    await _pump(tester, TfMonthGrid(cells: _cells(), labels: _labels));
    expect(find.text('Task 0 on 1'), findsOneWidget);
    expect(find.text('Task 2 on 1'), findsOneWidget);
    expect(find.text('Task 3 on 1'), findsNothing);
    expect(find.text('+1 more'), findsWidgets);
    expect(find.text('4 tasks'), findsNothing);
  });

  testWidgets('medium cells degrade to a count', (tester) async {
    await _pump(
      tester,
      TfMonthGrid(cells: _cells(), labels: _labels),
      size: const Size(560, 600),
    );
    expect(find.text('Task 0 on 1'), findsNothing);
    expect(find.text('4 tasks'), findsWidgets);
  });

  testWidgets('narrow cells degrade to dots', (tester) async {
    await _pump(
      tester,
      TfMonthGrid(cells: _cells(), labels: _labels),
      size: const Size(320, 600),
    );
    expect(find.text('Task 0 on 1'), findsNothing);
    expect(find.text('4 tasks'), findsNothing);
    final dots = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    expect(dots, findsWidgets);
    expect(tester.takeException(), isNull);
  });

  for (final entry in tfBrightnesses.entries) {
    testWidgets('renders without overflow at 2x text in ${entry.key}',
        (tester) async {
      await _pump(
        tester,
        TfMonthGrid(cells: _cells(overdue: 3), labels: _labels),
        textScale: 2,
        brightness: entry.value,
        size: const Size(390, 700),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('unbounded height grows with its rows', (tester) async {
    await setSize(tester, const Size(840, 900));
    await tester.pumpWidget(
      tfHarness(
        SingleChildScrollView(
          child: TfMonthGrid(cells: _cells(), labels: _labels),
        ),
        center: false,
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Mon'), findsOneWidget);
  });

  testWidgets('tapping selects, and the selection is spoken', (tester) async {
    final handle = tester.ensureSemantics();
    final picked = <int>[];
    await _pump(
      tester,
      TfMonthGrid(
        cells: _cells(),
        labels: _labels,
        selectedIndex: 10,
        onSelect: picked.add,
      ),
    );
    await tester.tap(find.text('12'));
    expect(picked, [11]);
    final node = tester.getSemantics(find.bySemanticsLabel('Day 11, no tasks'));
    expect(node.flagsCollection.isSelected, Tristate.isTrue);
    expect(node.flagsCollection.isButton, isTrue);
    expect(find.bySemanticsLabel('November 2026'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('a disabled day cannot be selected', (tester) async {
    final picked = <int>[];
    final cells = _cells();
    cells[4] = const TfMonthCell(
      dayText: '5',
      semanticLabel: 'Day 5, unavailable',
      disabled: true,
    );
    await _pump(
      tester,
      TfMonthGrid(cells: cells, labels: _labels, onSelect: picked.add),
    );
    await tester.tap(find.text('5'));
    expect(picked, isEmpty);
  });

  group('keyboard', () {
    testWidgets('arrows move the focus, Enter selects', (tester) async {
      final picked = <int>[];
      await _pump(
        tester,
        TfMonthGrid(
            cells: _cells(today: 8), labels: _labels, onSelect: picked.add),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [16]);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(picked.last, 8);
    });

    testWidgets('Home and End go to the row ends; edges clamp', (tester) async {
      final picked = <int>[];
      await _pump(
        tester,
        TfMonthGrid(
            cells: _cells(today: 9), labels: _labels, onSelect: picked.add),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [7, 13]);
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked.last, 34);
    });

    testWidgets('Page Up and Page Down ask for another month', (tester) async {
      var prev = 0, next = 0;
      await _pump(
        tester,
        TfMonthGrid(
          cells: _cells(),
          labels: _labels,
          onPreviousMonth: () => prev++,
          onNextMonth: () => next++,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      expect((prev, next), (1, 2));
    });

    testWidgets('the focused cell shows the focus ring', (tester) async {
      await _pump(tester, TfMonthGrid(cells: _cells(), labels: _labels));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final ring = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration)
                    .boxShadow
                    ?.any((s) => s.color == TfColorSet.light.focusRing) ==
                true,
      );
      expect(ring, findsOneWidget);
    });

    testWidgets('RTL flips the horizontal arrows', (tester) async {
      final picked = <int>[];
      await _pump(
        tester,
        TfMonthGrid(
            cells: _cells(today: 8), labels: _labels, onSelect: picked.add),
        direction: TextDirection.rtl,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, [9]);
    });
  });

  testWidgets('overdue marker carries its own label', (tester) async {
    await _pump(
      tester,
      TfMonthGrid(cells: _cells(overdue: 3), labels: _labels),
    );
    expect(find.byIcon(TfIcons.overdue), findsOneWidget);
    expect(find.byTooltip('Has overdue tasks'), findsOneWidget);
  });

  testWidgets('today carries the copper rule, other days do not',
      (tester) async {
    await _pump(tester, TfMonthGrid(cells: _cells(), labels: _labels));
    final rule = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.color == TfColorSet.light.copperFill &&
          w.constraints?.maxHeight == 2,
    );
    expect(rule, findsOneWidget);
  });

  testWidgets('a dragged object dropped on a cell is reported', (tester) async {
    final dropped = <(int, Object)>[];
    await _pump(
      tester,
      Column(
        children: [
          const Draggable<Object>(
            data: 'task-1',
            feedback: SizedBox(width: 20, height: 20),
            child: SizedBox(width: 60, height: 30, child: Text('drag me')),
          ),
          Expanded(
            child: TfMonthGrid(
              cells: _cells(),
              labels: _labels,
              onItemDropped: (i, d) => dropped.add((i, d)),
            ),
          ),
        ],
      ),
    );
    final g = await tester.startGesture(tester.getCenter(find.text('drag me')));
    await g.moveBy(const Offset(0, 30));
    await tester.pump();
    await g.moveTo(tester.getCenter(find.text('15')) + const Offset(0, 20));
    await tester.pump();
    await g.up();
    await tester.pump();
    expect(dropped, [(14, 'task-1')]);
  });
}
