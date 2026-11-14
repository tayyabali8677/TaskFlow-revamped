import 'package:flutter/services.dart' show LogicalKeyboardKey, SystemChannels;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';

TfToastData _toast(
  String message, {
  TfToastKind kind = TfToastKind.info,
  String? action,
  VoidCallback? onAction,
  GlobalKey? subject,
  bool persistent = false,
  ValueNotifier<double?>? progress,
}) =>
    TfToastData(
      message: message,
      dismissLabel: 'Dismiss',
      kind: kind,
      actionLabel: action,
      onAction: onAction,
      subject: subject,
      persistent: persistent,
      progress: progress,
      progressLabel: progress == null ? null : 'Exporting',
    );

Future<TfOverlayController> _pump(
  WidgetTester tester, {
  Brightness brightness = Brightness.light,
  TargetPlatform platform = TargetPlatform.windows,
  TfDensity density = TfDensity.comfortable,
  double textScale = 1,
  bool disableAnimations = false,
  Widget? body,
}) async {
  await tester.pumpWidget(
    tfHarness(
      brightness: brightness,
      platform: platform,
      density: density,
      textScale: textScale,
      disableAnimations: disableAnimations,
      overlayScope: true,
      center: false,
      body ?? const SizedBox.expand(),
    ),
  );
  return TfOverlayScope.of(tester.element(find.byType(Scaffold)));
}

void main() {
  group('TfToast', () {
    testWidgets('appears, then leaves by itself after 5 seconds', (
      tester,
    ) async {
      final overlays = await _pump(tester);
      overlays.showToast(_toast('Task completed'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Task completed'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('Task completed'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Task completed'), findsNothing);
    });

    testWidgets('a toast with undo stays for 8 seconds and the action runs', (
      tester,
    ) async {
      var undone = 0;
      final overlays = await _pump(tester);
      overlays.showToast(
        _toast('Task deleted', action: 'Undo', onAction: () => undone++),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('Task deleted'), findsOneWidget);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, 1);
      expect(find.text('Task deleted'), findsNothing);
    });

    // P9-T07 (spec 03 section 8, "time limits"): what the person must read or
    // act on does not vanish on a timer.
    testWidgets('errors and plain warnings stay until dismissed', (
      tester,
    ) async {
      final overlays = await _pump(tester);
      overlays.showToast(_toast('Could not save', kind: TfToastKind.error));
      overlays.showToast(_toast('Sprint blocked', kind: TfToastKind.warning));
      overlays.showToast(
        _toast('Retry later',
            kind: TfToastKind.error, action: 'Retry', onAction: () {}),
      );
      await tester.pump();
      await tester.pump(const Duration(minutes: 2));
      expect(find.text('Could not save'), findsOneWidget);
      expect(find.text('Sprint blocked'), findsOneWidget);
      expect(find.text('Retry later'), findsOneWidget);
      await tester.tap(find.byType(TfIconButton).first);
      await tester.pumpAndSettle();
      expect(find.byType(TfIconButton), findsNWidgets(2));
    });

    testWidgets('only news and undo windows leave on a timer', (tester) async {
      final overlays = await _pump(tester);
      overlays.showToast(_toast('Saved', kind: TfToastKind.success));
      overlays.showToast(
        _toast('Deleted',
            kind: TfToastKind.warning, action: 'Undo', onAction: () {}),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
      expect(find.text('Deleted'), findsNothing);
    });

    testWidgets('the close button and the handle dismiss it', (tester) async {
      final overlays = await _pump(tester);
      overlays.showToast(_toast('One'));
      final handle = overlays.showToast(_toast('Two'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TfIconButton).first);
      await tester.pumpAndSettle();
      handle.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('One'), findsNothing);
      expect(find.text('Two'), findsNothing);
    });

    testWidgets('is a live region and does not take focus', (tester) async {
      final semantics = tester.ensureSemantics();
      final overlays = await _pump(
        tester,
        body: TriggerHost(onOpen: (_) async {}),
      );
      buttonFocus(tester).requestFocus();
      await tester.pump();
      overlays.showToast(_toast('Saved', kind: TfToastKind.success));
      await tester.pumpAndSettle();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      final node = tester.getSemantics(
        find.ancestor(
          of: find.text('Saved'),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.properties.liveRegion == true,
          ),
        ),
      );
      // ignore: deprecated_member_use
      expect(node.hasFlag(SemanticsFlag.isLiveRegion), isTrue);
      semantics.dispose();
    });

    testWidgets('stacks three, queues the rest, newest nearest the edge', (
      tester,
    ) async {
      final overlays = await _pump(tester);
      for (final m in ['A', 'B', 'C', 'D']) {
        overlays.showToast(_toast('Toast $m', persistent: true));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Toast A'), findsOneWidget);
      expect(find.text('Toast C'), findsOneWidget);
      expect(find.text('Toast D'), findsNothing);
      expect(overlays.toasts.queuedCount, 1);
      expect(
        tester.getTopLeft(find.text('Toast C')).dy,
        greaterThan(tester.getTopLeft(find.text('Toast A')).dy),
        reason: 'the newest sits lowest, nearest the bottom edge',
      );
      // Free a slot: the queued toast takes it.
      await tester.tap(find.byType(TfIconButton).first);
      await tester.pumpAndSettle();
      expect(find.text('Toast A'), findsNothing);
      expect(find.text('Toast D'), findsOneWidget);
      expect(overlays.toasts.queuedCount, 0);
    });

    testWidgets('hovering pauses the timer', (tester) async {
      final overlays = await _pump(tester);
      overlays.showToast(_toast('Hold on'));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      final g = await hover(tester, find.text('Hold on'));
      await tester.pump(const Duration(seconds: 10));
      expect(find.text('Hold on'), findsOneWidget);
      await g.moveTo(const Offset(1, 1));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
      expect(find.text('Hold on'), findsNothing);
    });

    testWidgets('never covers its subject: it moves to the other edge', (
      tester,
    ) async {
      setView(tester, const Size(800, 600));
      final subject = GlobalKey();
      final overlays = await _pump(
        tester,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(key: subject, width: 300, height: 120),
        ),
      );
      overlays
          .showToast(_toast('Task moved', subject: subject, persistent: true));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      final toast = tester.getRect(find.text('Task moved'));
      final target = tester.getRect(find.byKey(subject));
      expect(toast.overlaps(target), isFalse);
      expect(toast.top, lessThan(100), reason: 'moved to the top edge');
    });

    testWidgets('stays at the bottom when its subject is elsewhere', (
      tester,
    ) async {
      setView(tester, const Size(800, 600));
      final subject = GlobalKey();
      final overlays = await _pump(
        tester,
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(key: subject, width: 300, height: 120),
        ),
      );
      overlays
          .showToast(_toast('Task moved', subject: subject, persistent: true));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Task moved')).top, greaterThan(400));
    });

    testWidgets('sits above the keyboard and a bottom bar inset', (
      tester,
    ) async {
      setView(tester, const Size(400, 800));
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      final overlays = await _pump(tester);
      overlays.showToast(_toast('Typing', persistent: true));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('Typing')).bottom, lessThan(500));
    });

    testWidgets('with progress: shows a bar that follows the value', (
      tester,
    ) async {
      final progress = ValueNotifier<double?>(0.25);
      final overlays = await _pump(tester);
      overlays
          .showToast(_toast('Exporting', progress: progress, persistent: true));
      await tester.pumpAndSettle();
      expect(find.byType(TfProgressBar), findsOneWidget);
      expect(
        tester.widget<TfProgressBar>(find.byType(TfProgressBar)).value,
        0.25,
      );
      progress.value = 0.75;
      await tester.pump();
      expect(
        tester.widget<TfProgressBar>(find.byType(TfProgressBar)).value,
        0.75,
      );
      await tester.pump(const Duration(seconds: 30));
      expect(find.text('Exporting'), findsOneWidget,
          reason: 'persistent: only the owner closes it');
    });

    testWidgets(
        'keyboard: F6 reaches the action, Escape gives focus back, Enter runs it',
        (
      tester,
    ) async {
      var undone = 0;
      final overlays = await _pump(
        tester,
        body: TriggerHost(onOpen: (_) async {}),
      );
      buttonFocus(tester).requestFocus();
      await tester.pump();
      overlays.showToast(
        _toast('Deleted', action: 'Undo', onAction: () => undone++),
      );
      await tester.pumpAndSettle();
      // F6 moves into the toast stack; Escape gives focus back.
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      expect(focusedButtonLabel(), 'Undo');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(buttonFocus(tester).hasPrimaryFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(undone, 1);
    });

    testWidgets('hover and focus hold the timer separately', (tester) async {
      final overlays = await _pump(
        tester,
        body: TriggerHost(onOpen: (_) async {}),
      );
      buttonFocus(tester).requestFocus();
      await tester.pump();
      overlays.showToast(_toast('Held', action: 'Undo', onAction: () {}));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      await tester.sendKeyEvent(LogicalKeyboardKey.f6);
      await tester.pump();
      expect(focusedButtonLabel(), 'Undo');
      final g = await hover(tester, find.text('Held'));
      await g.moveTo(const Offset(1, 1));
      // The pointer left but Undo still has focus: the toast stays.
      await tester.pump(const Duration(seconds: 20));
      expect(find.text('Held'), findsOneWidget);
      // Focus leaves too: it goes after the full duration.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(seconds: 9));
      await tester.pumpAndSettle();
      expect(find.text('Held'), findsNothing);
    });

    testWidgets('errors announce assertively; others are polite live regions', (
      tester,
    ) async {
      final sent = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<dynamic>(
        SystemChannels.accessibility,
        (m) async {
          sent.add(m);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<dynamic>(
          SystemChannels.accessibility,
          null,
        ),
      );
      final overlays = await _pump(tester);
      bool live(String text) => find
          .ancestor(
            of: find.text(text),
            matching: find.byWidgetPredicate(
              (w) => w is Semantics && w.properties.liveRegion == true,
            ),
          )
          .evaluate()
          .isNotEmpty;
      overlays.showToast(
          _toast('Saved', kind: TfToastKind.success, persistent: true));
      overlays.showToast(
          _toast('Disk full', kind: TfToastKind.error, persistent: true));
      await tester.pumpAndSettle();
      expect(live('Saved'), isTrue);
      expect(live('Disk full'), isFalse);
      final announces = sent
          .whereType<Map<Object?, Object?>>()
          .where((m) => m['type'] == 'announce')
          .toList();
      expect(announces, hasLength(1));
      final data = announces.single['data']! as Map<Object?, Object?>;
      expect(data['message'], 'Disk full');
      expect(data['assertiveness'], Assertiveness.assertive.index);
    });

    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        testWidgets('every kind renders in ${entry.key}, ${density.name}', (
          tester,
        ) async {
          final overlays = await _pump(
            tester,
            brightness: entry.value,
            density: density,
          );
          for (final kind in TfToastKind.values) {
            overlays.showToast(
              _toast(
                'A ${kind.name} message',
                kind: kind,
                action: kind == TfToastKind.error ? 'Retry' : null,
                onAction: kind == TfToastKind.error ? () {} : null,
                persistent: true,
              ),
            );
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.textContaining('message'), findsNWidgets(3));
        });
      }
    }

    for (final view in tfViews.entries) {
      testWidgets('text scale 2.0 does not overflow at ${view.key}', (
        tester,
      ) async {
        setView(tester, view.value);
        final overlays = await _pump(tester, textScale: 2);
        overlays.showToast(
          _toast(
            'A fairly long message that has to wrap at large text sizes',
            action: 'Undo',
            onAction: () {},
            persistent: true,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final rect = tester.getRect(find.textContaining('fairly long'));
        expect(rect.right, lessThanOrEqualTo(view.value.width));
      });
    }

    testWidgets('touch targets are at least 48 on Android', (tester) async {
      final overlays = await _pump(tester, platform: TargetPlatform.android);
      overlays.showToast(
        _toast('Deleted', action: 'Undo', onAction: () {}, persistent: true),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.widgetWithText(TfButton, 'Undo')).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byType(TfIconButton)).shortestSide,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('reduced motion: no movement, still appears', (tester) async {
      final overlays = await _pump(tester, disableAnimations: true);
      overlays.showToast(_toast('Quiet', persistent: true));
      await tester.pump();
      expect(find.text('Quiet'), findsOneWidget);
    });
  });
}
