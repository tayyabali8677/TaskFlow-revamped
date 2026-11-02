/// The real `TaskFlowApp`: overlay scope, toast inset and the app-wide
/// shortcut layer, exercised from a cold start (nothing clicked yet).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/selection/selection_controller.dart';
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/shell/android_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import 'support/overlay_helpers.dart';
import 'support/pump_app.dart';
import 'support/seed.dart';

Future<AppHarness> _app(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Future<void> Function(Seeder seed)? seed,
  DateTime Function()? clock,
}) =>
    pumpApp(
      tester,
      useApp: true,
      platform: platform,
      size: platform == TfPlatformKind.android
          ? const Size(390, 800)
          : const Size(1280, 800),
      clock: clock,
      seed: seed,
    );

Future<void> _chord(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  LogicalKeyboardKey modifier = LogicalKeyboardKey.control,
}) async {
  await tester.sendKeyDownEvent(modifier);
  await tester.sendKeyEvent(key);
  await tester.sendKeyUpEvent(modifier);
  await tester.pumpAndSettle();
}

void main() {
  group('wiring', () {
    testWidgets('toasts clear the bottom bar on Android only', (tester) async {
      await _app(tester, platform: TfPlatformKind.android);
      expect(
        tester
            .widget<TfOverlayScope>(find.byType(TfOverlayScope))
            .toastBottomInset,
        androidToastBottomInset,
      );
    });

    testWidgets('no toast inset on desktop', (tester) async {
      await _app(tester);
      expect(
        tester
            .widget<TfOverlayScope>(find.byType(TfOverlayScope))
            .toastBottomInset,
        0,
      );
    });
  });

  group('cold-start shortcuts (nothing has been clicked)', () {
    testWidgets('Ctrl+K opens the command palette', (tester) async {
      await _app(tester);
      await _chord(tester, LogicalKeyboardKey.keyK);
      expect(find.byKey(const ValueKey('palette-input')), findsOneWidget);
    });

    testWidgets('Ctrl+N opens quick capture, as a sheet on Android',
        (tester) async {
      await _app(tester, platform: TfPlatformKind.android);
      await _chord(tester, LogicalKeyboardKey.keyN);
      expect(find.text('Quick capture'), findsOneWidget);
    });

    testWidgets('Cmd+K works too', (tester) async {
      await _app(tester);
      await _chord(
        tester,
        LogicalKeyboardKey.keyK,
        modifier: LogicalKeyboardKey.meta,
      );
      expect(find.byKey(const ValueKey('palette-input')), findsOneWidget);
    });

    testWidgets('a second shortcut does nothing while a modal is open',
        (tester) async {
      await _app(tester);
      await _chord(tester, LogicalKeyboardKey.keyK);
      await _chord(tester, LogicalKeyboardKey.keyN);
      expect(find.text('Quick capture'), findsNothing);
      expect(find.byKey(const ValueKey('palette-input')), findsOneWidget);
    });

    testWidgets('Escape closes an overlay', (tester) async {
      await _app(tester);
      await _chord(tester, LogicalKeyboardKey.keyK);
      await pressEscape(tester);
      expect(find.byKey(const ValueKey('palette-input')), findsNothing);
    });

    testWidgets('Escape clears a list selection', (tester) async {
      final app = await _app(tester);
      final selection = app.container.read(selectionControllerProvider('t'));
      app.container.listen(selectionControllerProvider('t'), (_, __) {});
      selection.selectAll(['a', 'b']);
      expect(selection.count, 2);

      await pressEscape(tester);
      expect(selection.count, 0);
    });

    testWidgets('Escape leaves an empty selection alone', (tester) async {
      await _app(tester);
      await pressEscape(tester);
      expect(find.text('Today'), findsWidgets);
    });
  });

  group('Ctrl+Z', () {
    testWidgets('undoes the newest action and says so', (tester) async {
      final app = await _app(tester);
      var undone = false;
      app.container.read(undoServiceProvider).record(() async => undone = true);

      await _chord(tester, LogicalKeyboardKey.keyZ);

      expect(undone, isTrue);
      expectToast('Undone.');
    });

    testWidgets('does nothing when there is nothing to undo', (tester) async {
      await _app(tester);
      await _chord(tester, LogicalKeyboardKey.keyZ);
      expectNoToast('Undone.');
    });

    testWidgets('leaves an expired action alone', (tester) async {
      var now = testNow;
      final app = await _app(tester, clock: () => now);
      var undone = false;
      app.container.read(undoServiceProvider).record(() async => undone = true);
      now = now.add(const Duration(hours: 1));

      await _chord(tester, LogicalKeyboardKey.keyZ);

      expect(undone, isFalse);
      await app.dispose();
    });

    testWidgets('is the text field\'s own undo while typing', (tester) async {
      final app = await _app(tester);
      var undone = false;
      app.container.read(undoServiceProvider).record(() async => undone = true);

      await tester.tap(find.byType(EditableText).last);
      await tester.pump();
      await _chord(tester, LogicalKeyboardKey.keyZ);

      expect(undone, isFalse);
      expect(app.container.read(undoServiceProvider).canUndo, isTrue);
    });
  });

  group('inbox badge', () {
    testWidgets('a quiet count beside Inbox, from the live counts',
        (tester) async {
      final app = await _app(
        tester,
        seed: (s) async {
          await s.task('Captured one');
          await s.task('Captured two');
        },
      );
      await app.settle();

      final inbox = find.byKey(const ValueKey('nav-inbox'));
      expect(
        find.descendant(of: inbox, matching: find.text('2')),
        findsOneWidget,
      );
      // Not a red badge: plain text, no badge widget.
      expect(
        find.descendant(of: inbox, matching: find.byType(TfBadge)),
        findsNothing,
      );
    });

    testWidgets('shows nothing at zero, and updates when a task is captured',
        (tester) async {
      final app = await _app(tester);
      final inbox = find.byKey(const ValueKey('nav-inbox'));
      expect(
        find.descendant(of: inbox, matching: find.byType(TfCount)),
        findsNothing,
      );

      await app.write(() => app.seed.task('New'));
      await app.settle();
      expect(
        find.descendant(of: inbox, matching: find.text('1')),
        findsOneWidget,
      );
    });
  });
}
