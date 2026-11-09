/// Right-to-left behaviour of the shared components (P9-T04, D-12): bidi
/// isolation of user text, swipe directions, the progress fill, the panel
/// resize handle and the icon mirroring list.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

void main() {
  group('tfIsolate', () {
    test('wraps text in first-strong isolate and pop', () {
      expect(tfIsolate('Buy milk'), '\u2068Buy milk\u2069');
      expect(tfIsolate('دودھ'), '\u2068دودھ\u2069');
    });

    test('leaves the empty string alone', () {
      expect(tfIsolate(''), '');
    });
  });

  group('TfBidiText', () {
    Future<Text> pump(
      WidgetTester tester,
      String text,
      TextDirection ui,
    ) async {
      await tester.pumpWidget(
        tfHarness(TfBidiText(text), direction: ui),
      );
      return tester.widget<Text>(find.text(text));
    }

    testWidgets('English title in a right-to-left interface', (tester) async {
      final t = await pump(tester, 'Call Ali?', TextDirection.rtl);
      expect(t.textDirection, TextDirection.ltr);
      // `end` of a left-to-right paragraph is the right edge: the interface's
      // start edge.
      expect(t.textAlign, TextAlign.end);
    });

    testWidgets('Urdu title in a left-to-right interface', (tester) async {
      final t = await pump(tester, 'خریداری کی فہرست', TextDirection.ltr);
      expect(t.textDirection, TextDirection.rtl);
      expect(t.textAlign, TextAlign.end, reason: 'left edge of an rtl run');
    });

    testWidgets('a title that matches the interface takes no override', (
      tester,
    ) async {
      final t = await pump(tester, 'خریداری', TextDirection.rtl);
      expect(t.textDirection, TextDirection.rtl);
      expect(t.textAlign, TextAlign.start);
      final e = await pump(tester, 'Buy milk', TextDirection.ltr);
      expect(e.textAlign, TextAlign.start);
    });

    testWidgets('digits only keep the interface direction', (tester) async {
      final t = await pump(tester, '2026', TextDirection.rtl);
      expect(t.textDirection, TextDirection.rtl);
    });
  });

  group('icon mirroring list', () {
    // Arrows and chevrons that point along the reading direction mirror.
    final mirrors = <String, IconData>{
      'back': TfIcons.back,
      'previous': TfIcons.previous,
      'next': TfIcons.next,
      'chevronRight': TfIcons.chevronRight,
      'skip': TfIcons.skip,
      'collapseSidebar': TfIcons.collapseSidebar,
      'expandSidebar': TfIcons.expandSidebar,
    };
    // Symbols, objects and vertical directions do not.
    final fixed = <String, IconData>{
      'check': TfIcons.check,
      'close': TfIcons.close,
      'add': TfIcons.add,
      'search': TfIcons.search,
      'arrowUp': TfIcons.arrowUp,
      'arrowDown': TfIcons.arrowDown,
      'expandMore': TfIcons.expandMore,
      'timerStart': TfIcons.timerStart,
      'timerPause': TfIcons.timerPause,
      'delete': TfIcons.delete,
      'edit': TfIcons.edit,
      'dueDate': TfIcons.dueDate,
    };

    for (final e in mirrors.entries) {
      test('${e.key} mirrors', () => expect(e.value.matchTextDirection, true));
    }
    for (final e in fixed.entries) {
      test(
        '${e.key} does not mirror',
        () => expect(e.value.matchTextDirection, false),
      );
    }
  });

  group('task row swipe follows reading direction', () {
    TfSwipeAction swipe(String label, List<String> log) => TfSwipeAction(
          label: label,
          icon: TfIcons.check,
          tone: TfSwipeTone.success,
          onTriggered: () => log.add(label),
        );

    Future<List<String>> pumpRow(
      WidgetTester tester,
      TextDirection direction,
    ) async {
      tester.view.physicalSize = const Size(390, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final log = <String>[];
      await tester.pumpWidget(
        tfHarness(
          TfTaskRow(
            title: 'Pay rent',
            completed: false,
            onToggleComplete: (_) {},
            checkboxLabel: 'Complete Pay rent',
            semanticLabel: 'Pay rent',
            onOpen: () {},
            moreLabel: 'More actions',
            onMore: () {},
            startSwipe: swipe('Start action', log),
            endSwipe: swipe('End action', log),
          ),
          platform: TargetPlatform.android,
          center: false,
          direction: direction,
        ),
      );
      return log;
    }

    testWidgets('left to right: right swipe is the start action', (
      tester,
    ) async {
      final log = await pumpRow(tester, TextDirection.ltr);
      await tester.drag(find.byType(TfTaskRow), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(log, ['Start action']);
    });

    testWidgets('right to left: left swipe is the start action', (
      tester,
    ) async {
      final log = await pumpRow(tester, TextDirection.rtl);
      await tester.drag(find.byType(TfTaskRow), const Offset(-300, 0));
      await tester.pumpAndSettle();
      expect(log, ['Start action']);
      await tester.drag(find.byType(TfTaskRow), const Offset(300, 0));
      await tester.pumpAndSettle();
      expect(log, ['Start action', 'End action']);
    });
  });

  group('progress fills from the reading start', () {
    testWidgets('timer bar fills from the right in rtl, from the left in ltr', (
      tester,
    ) async {
      const labels = TfTimerLabels(
        start: 'Start',
        pause: 'Pause',
        resume: 'Resume',
        skip: 'Skip',
        stop: 'Stop',
      );
      for (final direction in TextDirection.values) {
        await tester.pumpWidget(
          tfHarness(
            const SizedBox(
              width: 300,
              child: TfTimerDisplay(
                state: TfTimerState.runningWork,
                digitsText: '24:59',
                phaseLabel: 'Focus',
                semanticLabel: 'Focus 24:59',
                labels: labels,
                variant: TfTimerVariant.compact,
                progress: 0.4,
              ),
            ),
            direction: direction,
          ),
        );
        final fill = find.descendant(
          of: find.byType(TfTimerDisplay),
          matching: find.byType(FractionallySizedBox),
        );
        expect(fill, findsOneWidget);
        final bar = tester.getRect(
          find.ancestor(of: fill, matching: find.byType(Stack)).first,
        );
        final filled = tester.getRect(fill);
        expect(filled.width, closeTo(bar.width * 0.4, 1));
        if (direction == TextDirection.rtl) {
          expect(filled.right, closeTo(bar.right, 1), reason: 'rtl');
        } else {
          expect(filled.left, closeTo(bar.left, 1), reason: 'ltr');
        }
      }
    });
  });

  group('resize handle follows the drawer edge', () {
    Future<List<double>> openPanel(
      WidgetTester tester,
      TextDirection direction,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final widths = <double>[];
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (c) => showTfPanel<void>(
              c,
              title: 'Panel',
              closeLabel: 'Close panel',
              resizeLabel: 'Resize panel',
              initialWidth: 480,
              onWidthChanged: widths.add,
              builder: (_) => const Text('Panel body'),
            ),
          ),
          direction: direction,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      return widths;
    }

    testWidgets('in rtl the drawer is at the left, its handle on its right', (
      tester,
    ) async {
      final widths = await openPanel(tester, TextDirection.rtl);
      final body = tester.getRect(find.text('Panel body'));
      expect(body.left, greaterThanOrEqualTo(0));
      expect(body.right, lessThanOrEqualTo(480));
      // Dragging the right edge rightwards widens the drawer.
      await tester.dragFrom(const Offset(480 - 4, 400), const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(widths.last, inInclusiveRange(550, 590));
    });

    testWidgets('arrow keys widen away from the handle in rtl', (tester) async {
      final widths = await openPanel(tester, TextDirection.rtl);
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        if (FocusManager.instance.primaryFocus?.debugLabel == 'TfPanelResize') {
          break;
        }
      }
      expect(
        FocusManager.instance.primaryFocus?.debugLabel,
        'TfPanelResize',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(widths.last, 496);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(widths.last, 480);
    });
  });
}
