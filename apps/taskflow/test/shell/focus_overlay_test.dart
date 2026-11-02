/// The floating focus widget (S-47) inside the real shells: hidden when idle,
/// visible on every screen while a session exists, its controls, its tap to
/// the hub, and that it never overlaps the bottom navigation, the add button
/// or (on desktop) the sidebar, at phone sizes and 2x text.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/focus_overlay.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/focus/focus_harness.dart';
import '../support/shell_support.dart';

final Finder _bar = find.byKey(const ValueKey('focus-mini'));
final Finder _digits = find.byKey(const ValueKey('focus-mini-digits'));

Future<(FocusEnv, GoRouter)> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.android,
  Size? size,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  String initialLocation = '/today',
  FocusEnv? previous,
}) async {
  final router = buildShellTestRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  final e = await openFocus(
    tester,
    router: router,
    platform: platform,
    size: size ??
        (platform == TfPlatformKind.android
            ? const Size(390, 800)
            : const Size(1280, 800)),
    textScale: textScale,
    brightness: brightness,
    db: previous?.h.db,
    clock: previous?.clock,
    scheduler: previous?.scheduler,
  );
  await e.settle();
  return (e, router);
}

Future<void> _start(FocusEnv e, {String? title}) async {
  final done = e.controller
      .start(taskId: title == null ? null : 't-$title', taskTitle: title);
  await e.settle();
  await done;
}

Future<void> _tapKey(FocusEnv e, String key) async {
  await e.tester.tap(find.byKey(ValueKey(key)));
  await e.tester.pump(const Duration(milliseconds: 50));
  await e.settle();
}

Future<void> _go(FocusEnv e, GoRouter router, String path) async {
  router.go(path);
  await e.tester.pump(const Duration(milliseconds: 100));
  await e.settle();
}

Future<void> _end(FocusEnv e) async {
  await e.dispose();
  await e.tester.pump(const Duration(seconds: 12));
}

Rect _navRect(WidgetTester tester) {
  var rect = tester.getRect(find.byKey(const ValueKey('bottom-today')));
  for (final name in ['tasks', 'calendar', 'focus', 'more']) {
    rect = rect.expandToInclude(
      tester.getRect(find.byKey(ValueKey('bottom-$name'))),
    );
  }
  return rect;
}

void main() {
  group('visibility', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('${platform.name}: hidden when idle, shown when running',
          (tester) async {
        final (e, _) = await _open(tester, platform: platform);
        expect(_bar, findsNothing);

        await _start(e, title: 'Write the report');
        expect(_bar, findsOneWidget);
        expect(find.text('Focus'), findsWidgets);
        expect(find.text('Write the report'), findsOneWidget);

        await _tapKey(e, 'focus-mini-stop');
        expect(_bar, findsNothing);
        await _end(e);
      });

      testWidgets('${platform.name}: on every destination but the hub',
          (tester) async {
        final (e, router) = await _open(tester, platform: platform);
        await _start(e);
        for (final destination in TfDestination.values) {
          await _go(e, router, destinationPath(destination));
          if (destination == TfDestination.focus) {
            expect(_bar, findsNothing, reason: 'the hub shows the timer');
          } else {
            expect(_bar, findsOneWidget, reason: destination.name);
            expect(_digits, findsOneWidget, reason: destination.name);
          }
        }
        await _end(e);
      });
    }

    test('only the hub path itself hides it', () {
      expect(isFocusHubPath('/focus'), isTrue);
      expect(isFocusHubPath('/focus/'), isTrue);
      expect(isFocusHubPath('/focus/history'), isFalse);
      expect(isFocusHubPath('/today'), isFalse);
    });
  });

  group('controls', () {
    testWidgets('pause, resume and stop go through the controller',
        (tester) async {
      final (e, _) = await _open(tester);
      await _start(e);

      await _tapKey(e, 'focus-mini-pause');
      expect(e.timer.status, FocusStatus.paused);
      expect(find.byKey(const ValueKey('focus-mini-resume')), findsOneWidget);
      expect(find.byKey(const ValueKey('focus-mini-pause')), findsNothing);
      expect(find.text('Paused'), findsOneWidget);

      await _tapKey(e, 'focus-mini-resume');
      expect(e.timer.status, FocusStatus.running);

      await _tapKey(e, 'focus-mini-stop');
      expect(e.timer.isIdle, isTrue);
      expect(_bar, findsNothing);
      await _end(e);
    });

    testWidgets('after a phase ends with auto-advance off, one tap continues',
        (tester) async {
      final (e, _) = await _open(tester);
      await e.controller.applySettings(const FocusSettings(autoAdvance: false));
      await e.settle();
      await _start(e);
      await e.elapse(const Duration(minutes: 26));
      expect(e.timer.status, FocusStatus.overrun);
      expect(find.byKey(const ValueKey('focus-mini-pause')), findsNothing);
      expect(find.text('Focus time is up'), findsOneWidget);

      await _tapKey(e, 'focus-mini-next');
      expect(e.timer.phase, FocusPhase.shortBreak);
      expect(e.timer.status, FocusStatus.running);
      await _end(e);
    });

    testWidgets('tapping the timer opens the Focus hub', (tester) async {
      final (e, router) = await _open(tester);
      await _start(e);
      await tester.tap(find.byKey(const ValueKey('focus-mini-open')));
      await tester.pump(const Duration(milliseconds: 300));
      await e.settle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/focus');
      expect(_bar, findsNothing);
      await _end(e);
    });

    testWidgets('the digits count down once a second', (tester) async {
      final (e, _) = await _open(tester);
      await _start(e);
      String text() => tester.widget<Text>(_digits).data!;
      final first = text();
      await tester.pump(const Duration(seconds: 2));
      final second = text();
      expect(second, isNot(first));
      expect(first, matches(RegExp(r'^\d\d:\d\d$')));
      await tester.pump(const Duration(seconds: 60));
      expect(text(), isNot(second));
      await _end(e);
    });

    testWidgets('keyboard: focus a control, Enter or Space operates it',
        (tester) async {
      final (e, _) = await _open(tester, platform: TfPlatformKind.desktop);
      await _start(e);

      Future<void> focusKey(String key) async {
        final icon = find.descendant(
          of: find.byKey(ValueKey(key)),
          matching: find.byType(Icon),
        );
        Focus.of(tester.element(icon)).requestFocus();
        await tester.pump();
      }

      await focusKey('focus-mini-pause');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.status, FocusStatus.paused);

      await focusKey('focus-mini-resume');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(milliseconds: 50));
      await e.settle();
      expect(e.timer.status, FocusStatus.running);

      // The name opens the hub from the keyboard too.
      final inner = find.descendant(
        of: find.byKey(const ValueKey('focus-mini-open')),
        matching: find.byType(Padding),
      );
      Focus.of(tester.element(inner.first)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump(const Duration(milliseconds: 300));
      await e.settle();
      expect(_bar, findsNothing);
      await _end(e);
    });
  });

  group('recovery', () {
    testWidgets('a restored session says so instead of showing a wrong time',
        (tester) async {
      final (first, _) = await _open(tester);
      await _start(first);
      await first.dispose();
      await tester.pump(const Duration(minutes: 27));

      final (e, _) = await _open(tester, previous: first);
      expect(find.text('Session restored'), findsOneWidget);
      expect(_digits, findsOneWidget);
      await _end(e);
    });

    testWidgets('a long absence shows a review line and no time',
        (tester) async {
      final (first, _) = await _open(tester);
      await _start(first);
      await first.dispose();
      await tester.pump(const Duration(hours: 10));

      final (e, router) = await _open(tester, previous: first);
      expect(find.text('Review your focus time'), findsOneWidget);
      expect(_digits, findsNothing);
      expect(find.byKey(const ValueKey('focus-mini-stop')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('focus-mini-open')));
      await tester.pump(const Duration(milliseconds: 300));
      await e.settle();
      expect(router.routerDelegate.currentConfiguration.uri.path, '/focus');
      await _end(e);
    });
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(412, 915)]) {
      for (final scale in const [1.0, 2.0]) {
        testWidgets(
            'android ${size.width.toInt()}x${size.height.toInt()} at '
            '${scale}x text: above the navigation, clear of the add button',
            (tester) async {
          final (e, _) = await _open(
            tester,
            size: size,
            textScale: scale,
          );
          await _start(e, title: 'A long task title that must not push things');
          expect(tester.takeException(), isNull);

          final bar = tester.getRect(_bar);
          final nav = _navRect(tester);
          final fab = tester.getRect(find.byKey(const ValueKey('shell-fab')));
          final screen = Offset.zero & size;

          expect(bar.width, size.width);
          expect(bar.left, greaterThanOrEqualTo(0));
          expect(bar.right, lessThanOrEqualTo(size.width));
          expect(bar.bottom, lessThanOrEqualTo(nav.top + 0.5),
              reason: 'the bar sits above the navigation');
          expect(bar.overlaps(nav), isFalse);
          expect(bar.overlaps(fab), isFalse,
              reason: 'the add button floats above the bar');
          expect(nav.overlaps(fab), isFalse);
          expect(screen.contains(fab.center), isTrue);
          expect(fab.bottom, lessThanOrEqualTo(bar.top + 0.5));
          await _end(e);
        });
      }
    }

    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px at 2x text, ${platform.name}, ${brightness.name}: '
            'everything stays inside the window', (tester) async {
          final (e, _) = await _open(
            tester,
            platform: platform,
            size: const Size(360, 640),
            textScale: 2,
            brightness: brightness,
          );
          await _start(e, title: 'A rather long task title that has to wrap');
          await _tapKey(e, 'focus-mini-pause');
          expect(tester.takeException(), isNull);
          final bar = tester.getRect(_bar);
          expect(bar.left, greaterThanOrEqualTo(0));
          expect(bar.right, lessThanOrEqualTo(360));
          for (final key in ['focus-mini-resume', 'focus-mini-stop']) {
            final r = tester.getRect(find.byKey(ValueKey(key)));
            expect(r.right, lessThanOrEqualTo(360), reason: key);
            expect(
              r.width,
              greaterThanOrEqualTo(
                  platform == TfPlatformKind.android ? 44 : 36),
              reason: key,
            );
          }
          await _end(e);
        });
      }
    }

    testWidgets('desktop: along the bottom of the content, clear of the page',
        (tester) async {
      final (e, _) = await _open(tester, platform: TfPlatformKind.desktop);
      await _start(e);
      final bar = tester.getRect(_bar);
      final page = tester.getRect(find.byKey(const ValueKey('screen-today')));
      expect(bar.bottom, closeTo(800, 0.5));
      expect(bar.overlaps(page), isFalse);
      expect(bar.left, greaterThan(0), reason: 'right of the sidebar');
      await _end(e);
    });
  });
}
