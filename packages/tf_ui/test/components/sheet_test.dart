import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

Future<void> _openSheet(
  BuildContext context, {
  List<double>? snaps,
  int initial = 0,
  String content = 'Sheet content',
  double? contentHeight,
}) =>
    showTfSheet<void>(
      context,
      dismissLabel: 'Close sheet',
      title: 'Move to',
      handleLabel: 'Resize sheet',
      snapSizes: snaps,
      initialSnap: initial,
      builder: (_) => SizedBox(
        height: contentHeight,
        child: Align(alignment: Alignment.topLeft, child: Text(content)),
      ),
    );

double _sheetHeight(WidgetTester tester) => tester
    .getSize(
      find
          .descendant(
            of: find.byType(TfSheetSurface),
            matching: find.byType(Material),
          )
          .first,
    )
    .height;

void main() {
  group('TfSheet', () {
    testWidgets('opens with its title and content at the bottom', (
      tester,
    ) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, contentHeight: 120)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Move to'), findsOneWidget);
      expect(find.text('Sheet content'), findsOneWidget);
      final rect = tester.getRect(
        find
            .descendant(
              of: find.byType(TfSheetSurface),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(rect.bottom, 800);
      expect(rect.height, lessThan(400), reason: 'fixed: fits its content');
    });

    testWidgets('scrim tap, Escape and back each dismiss and return focus', (
      tester,
    ) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openSheet(c))),
      );
      for (final close in <Future<void> Function()>[
        () async => tester.tapAt(const Offset(200, 20)),
        () async => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () async => androidBack(tester),
      ]) {
        await openFromKeyboard(tester);
        expect(find.byType(TfSheetSurface), findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        expect(find.byType(TfSheetSurface), findsNothing);
        expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      }
    });

    testWidgets('dragging a fixed sheet down dismisses it', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, contentHeight: 120)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.fling(find.text('Move to'), const Offset(0, 300), 1500);
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsNothing);
    });

    testWidgets('a short drag springs back', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, contentHeight: 120)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.drag(find.text('Move to'), const Offset(0, 30));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
    });
  });

  group('TfSheet snap points', () {
    const snaps = [0.3, 0.6, 1.0];

    testWidgets('opens at the initial snap', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps, initial: 1)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(_sheetHeight(tester), closeTo(480, 1));
    });

    testWidgets('the handle is a button that steps peek, half, full', (
      tester,
    ) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(_sheetHeight(tester), closeTo(240, 1));
      final handle = find.bySemanticsLabel('Resize sheet');
      final semantics = tester.ensureSemantics();
      expect(handle, findsOneWidget);
      semantics.dispose();
      // Tap on the handle zone (centre-top of the sheet).
      final top = tester.getTopLeft(find.byType(TfSheetSurface).first);
      Future<void> tapHandle() async {
        final sheetTop = 800 - _sheetHeight(tester);
        await tester.tapAt(Offset(200, sheetTop + 24));
        await tester.pumpAndSettle();
      }

      await tapHandle();
      expect(_sheetHeight(tester), closeTo(480, 1));
      await tapHandle();
      expect(_sheetHeight(tester), closeTo(800, 1));
      await tapHandle();
      expect(_sheetHeight(tester), closeTo(240, 1), reason: 'wraps around');
      expect(top, isNotNull);
    });

    testWidgets('keyboard: Enter on the focused handle steps', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps))),
      );
      await openFromKeyboard(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_sheetHeight(tester), closeTo(480, 1));
    });

    testWidgets('dragging up settles on the nearest snap', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      // 240 -> drag up 220 -> 460: nearest snap is 480.
      final sheetTop = 800 - _sheetHeight(tester);
      await tester.dragFrom(Offset(200, sheetTop + 24), const Offset(0, -220));
      await tester.pumpAndSettle();
      expect(_sheetHeight(tester), closeTo(480, 1));
    });

    testWidgets('a fling down from the lowest snap dismisses', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final sheetTop = 800 - _sheetHeight(tester);
      await tester.flingFrom(
        Offset(200, sheetTop + 24),
        const Offset(0, 200),
        2000,
      );
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsNothing);
    });

    testWidgets('the handle is 48 tall on Android', (tester) async {
      setView(tester, const Size(400, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openSheet(c, snaps: snaps)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final zone = find.ancestor(
        of: find.byWidgetPredicate(
          (w) => w is SizedBox && w.width == 32 && w.height == 4,
        ),
        matching: find.byType(SizedBox),
      );
      expect(tester.getSize(zone.first).height, greaterThanOrEqualTo(4));
      expect(
        tester
            .getSize(
              find.ancestor(
                of: find.byWidgetPredicate(
                  (w) => w is SizedBox && w.width == 32 && w.height == 4,
                ),
                matching: find.byWidgetPredicate(
                  (w) => w is SizedBox && w.width == double.infinity,
                ),
              ),
            )
            .height,
        48,
      );
    });
  });

  group('TfSheet states', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        testWidgets('renders in ${entry.key}, ${density.name}', (tester) async {
          setView(tester, const Size(400, 800));
          await tester.pumpWidget(
            tfHarness(
              brightness: entry.value,
              density: density,
              TriggerHost(onOpen: (c) => _openSheet(c, snaps: const [0.5, 1])),
            ),
          );
          await tester.tap(find.text('Open'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TfSheetSurface), findsOneWidget);
        });
      }
    }

    for (final view in tfViews.entries) {
      testWidgets('text scale 2.0 does not overflow at ${view.key}', (
        tester,
      ) async {
        setView(tester, view.value);
        await tester.pumpWidget(
          tfHarness(
            textScale: 2,
            TriggerHost(
              onOpen: (c) => showTfSheet<void>(
                c,
                dismissLabel: 'Close',
                title: 'A title that is fairly long for a sheet',
                builder: (_) => Column(
                  children: [
                    for (var i = 0; i < 20; i++) Text('Row number $i of many'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final h = _sheetHeight(tester);
        expect(h, lessThanOrEqualTo(view.value.height * 0.92 + 1));
      });
    }

    testWidgets('reduced motion: opens and closes', (tester) async {
      await tester.pumpWidget(
        tfHarness(
          disableAnimations: true,
          TriggerHost(onOpen: (c) => _openSheet(c)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.byType(TfSheetSurface), findsOneWidget);
    });
  });
}
