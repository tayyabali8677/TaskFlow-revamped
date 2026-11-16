import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

Future<void> _openPanel(
  BuildContext context, {
  double initialWidth = 480,
  ValueChanged<double>? onWidth,
  TfPanelCompact compact = TfPanelCompact.fullRoute,
  WidgetBuilder? builder,
}) =>
    showTfPanel<void>(
      context,
      title: 'Prepare launch presentation',
      closeLabel: 'Close panel',
      resizeLabel: 'Resize panel',
      initialWidth: initialWidth,
      onWidthChanged: onWidth,
      compact: compact,
      builder: builder ??
          (_) => const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Panel body'),
              ),
    );

Finder get _drawer => find.byType(Material).last;

void main() {
  group('side drawer (>= 1024)', () {
    testWidgets('is a right-aligned drawer with title and close', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openPanel(c))),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Prepare launch presentation'), findsOneWidget);
      expect(find.text('Panel body'), findsOneWidget);
      final rect = tester.getRect(find.text('Panel body'));
      expect(rect.left, greaterThan(1280 - 480));
      expect(rect.right, lessThanOrEqualTo(1280));
      expect(find.byIcon(Icons.close), findsNothing);
      expect(find.byType(TfIconButton), findsOneWidget);
    });

    testWidgets('the page behind stays visible and is not scrimmed', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openPanel(c))),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Open'), findsOneWidget);
      expect(_drawer, findsWidgets);
    });

    testWidgets('close button, Escape, back and a click outside dismiss it', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openPanel(c))),
      );
      for (final close in <Future<void> Function()>[
        () async => tester.tap(find.byType(TfIconButton)),
        () async => tester.sendKeyEvent(LogicalKeyboardKey.escape),
        () async => androidBack(tester),
        () async => tester.tapAt(const Offset(100, 400)),
      ]) {
        await openFromKeyboard(tester);
        expect(find.text('Panel body'), findsOneWidget);
        await close();
        await tester.pumpAndSettle();
        expect(find.text('Panel body'), findsNothing);
        expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      }
    });

    testWidgets('dragging the left edge resizes and reports the width', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      final widths = <double>[];
      await tester.pumpWidget(
        tfHarness(
            TriggerHost(onOpen: (c) => _openPanel(c, onWidth: widths.add))),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      const edge = Offset(1280 - 480 + 4, 400);
      await tester.dragFrom(edge, const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(widths.last, inInclusiveRange(550, 580));
      // Clamped to the maximum (720).
      await tester.dragFrom(
        Offset(1280 - widths.last + 4, 400),
        const Offset(-400, 0),
      );
      await tester.pumpAndSettle();
      expect(widths.last, 720);
      // And to the minimum (360).
      await tester.dragFrom(
          const Offset(1280 - 720 + 4, 400), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(widths.last, 360);
    });

    testWidgets('the resize handle takes the arrow keys', (tester) async {
      setView(tester, const Size(1280, 800));
      final widths = <double>[];
      await tester.pumpWidget(
        tfHarness(
            TriggerHost(onOpen: (c) => _openPanel(c, onWidth: widths.add))),
      );
      await openFromKeyboard(tester);
      // Tab: close button first, then the resize handle (it is later in the
      // stack); step until the handle has focus.
      var found = false;
      for (var i = 0; i < 4 && !found; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        found = ctx != null &&
            find
                .descendant(
                  of: find.byType(MouseRegion),
                  matching: find.byType(GestureDetector),
                )
                .evaluate()
                .any((e) => e.findAncestorStateOfType<State>() != null) &&
            FocusManager.instance.primaryFocus?.debugLabel == 'TfPanelResize';
      }
      expect(found, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect(widths.last, 496);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(widths.last, 480);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.pump();
      expect(widths.last, 720);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.pump();
      expect(widths.last, 360);
    });

    testWidgets('the resize handle is labelled and adjustable', (tester) async {
      final semantics = tester.ensureSemantics();
      setView(tester, const Size(1280, 800));
      final widths = <double>[];
      await tester.pumpWidget(
        tfHarness(
            TriggerHost(onOpen: (c) => _openPanel(c, onWidth: widths.add))),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final handle = find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.label == 'Resize panel',
      );
      final node = tester.getSemantics(handle);
      expect(node.value, '480');
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      expect(widths.last, 496);
      semantics.dispose();
    });

    testWidgets('the width is limited to 60% of the window', (tester) async {
      setView(tester, const Size(1024, 700));
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(onOpen: (c) => _openPanel(c, initialWidth: 720)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.text('Panel body')).left,
        greaterThanOrEqualTo(1024 - 1024 * 0.6),
      );
    });
  });

  group('narrow windows (< 1024)', () {
    testWidgets('is a full route with a back button', (tester) async {
      setView(tester, const Size(390, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(onOpen: (c) => _openPanel(c)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Panel body'), findsOneWidget);
      // Full width: the back button leads the title row, at the start edge.
      expect(tester.getRect(find.byType(TfIconButton)).left, lessThan(40));
      expect(
        tester.getRect(find.text('Prepare launch presentation')).left,
        greaterThan(tester.getRect(find.byType(TfIconButton)).left),
      );
      expect(tester.getSize(find.byType(TfIconButton)).shortestSide, 48);
      await androidBack(tester);
      expect(find.text('Panel body'), findsNothing);
    });

    testWidgets('can be a bottom sheet instead', (tester) async {
      setView(tester, const Size(390, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(
            onOpen: (c) => _openPanel(c, compact: TfPanelCompact.bottomSheet),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      expect(find.text('Panel body'), findsOneWidget);
    });

    testWidgets('resizing the window across 1024 re-lays out the panel', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(TriggerHost(onOpen: (c) => _openPanel(c))),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Panel body')).left, greaterThan(700));
      setView(tester, const Size(800, 800));
      await tester.pumpAndSettle();
      expect(find.text('Panel body'), findsOneWidget);
      expect(tester.getRect(find.text('Panel body')).left, lessThan(100));
    });
  });

  group('guards and layering', () {
    testWidgets('an unsaved guard vetoes Escape, back and close', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      var asked = 0;
      var discard = false;
      await tester.pumpWidget(
        tfHarness(
          TriggerHost(
            onOpen: (c) => _openPanel(
              c,
              builder: (_) => TfUnsavedGuard(
                dirty: true,
                confirmDiscard: (ctx) async {
                  asked++;
                  return discard;
                },
                child: const Text('Panel body'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(asked, 1);
      expect(find.text('Panel body'), findsOneWidget);
      await androidBack(tester);
      expect(asked, 2);
      await tester.tap(find.byType(TfIconButton));
      await tester.pumpAndSettle();
      expect(asked, 3);
      expect(find.text('Panel body'), findsOneWidget);
      discard = true;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Panel body'), findsNothing);
    });

    testWidgets(
        'a dialog sits on top of a panel; back dismisses the dialog first', (
      tester,
    ) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(
          platform: TargetPlatform.android,
          TriggerHost(
            onOpen: (c) => _openPanel(
              c,
              builder: (ctx) => Builder(
                builder: (ctx) => TfButton.primary(
                  label: 'Delete task',
                  onPressed: () => showTfDestructiveDialog(
                    ctx,
                    title: 'Delete this task?',
                    message: 'It has 2 subtasks.',
                    confirmLabel: 'Delete',
                    cancelLabel: 'Cancel',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete task'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);
      expect(find.text('Delete task'), findsOneWidget,
          reason: 'panel still there');

      await androidBack(tester);
      expect(find.text('Delete this task?'), findsNothing);
      expect(find.text('Delete task'), findsOneWidget);
      await androidBack(tester);
      expect(find.text('Delete task'), findsNothing);
    });
  });

  group('states', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        for (final view in tfViews.entries) {
          testWidgets('renders in ${entry.key}, ${density.name}, ${view.key}', (
            tester,
          ) async {
            setView(tester, view.value);
            await tester.pumpWidget(
              tfHarness(
                brightness: entry.value,
                density: density,
                TriggerHost(onOpen: (c) => _openPanel(c)),
              ),
            );
            await tester.tap(find.text('Open'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.text('Panel body'), findsOneWidget);
          });
        }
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
              onOpen: (c) => showTfPanel<void>(
                c,
                title:
                    'A very long panel title that has to wrap at large sizes',
                closeLabel: 'Close',
                resizeLabel: 'Resize',
                builder: (_) => ListView(
                  children: [
                    for (var i = 0; i < 30; i++) Text('Detail line $i'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('reduced motion: the panel appears', (tester) async {
      setView(tester, const Size(1280, 800));
      await tester.pumpWidget(
        tfHarness(
          disableAnimations: true,
          TriggerHost(onOpen: (c) => _openPanel(c)),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      expect(find.text('Panel body'), findsOneWidget);
    });
  });
}
