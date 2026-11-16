// P16-L2: the Android add button hides while the page scrolls down and comes
// back on scroll up, at the top, on focus and on a destination change. A
// screen reader user and reduced motion are respected.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

/// Today is a long list; the other destinations are empty text.
GoRouter _router() => GoRouter(
      initialLocation: '/today',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => AppShell(navigationShell: shell),
          branches: [
            for (final d in TfDestination.values)
              StatefulShellBranch(
                routes: [
                  GoRoute(
                    path: destinationPath(d),
                    builder: (context, state) => d == TfDestination.today
                        ? ListView(
                            key: const ValueKey('long-list'),
                            children: [
                              for (var i = 0; i < 60; i++)
                                SizedBox(height: 56, child: Text('row $i')),
                            ],
                          )
                        : Center(child: Text('screen-${d.name}')),
                  ),
                ],
              ),
          ],
        ),
      ],
    );

Future<GoRouter> _pump(
  WidgetTester tester, {
  bool reduced = false,
  bool screenReader = false,
}) async {
  if (reduced || screenReader) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures(
      disableAnimations: reduced,
      accessibleNavigation: screenReader,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final router = _router();
  addTearDown(router.dispose);
  await pumpApp(
    tester,
    router: router,
    platform: TfPlatformKind.android,
    size: const Size(411, 891),
  );
  await tester.pumpAndSettle();
  return router;
}

final _fade = find.byKey(const ValueKey('shell-fab-fade'));

double _opacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(_fade).opacity;

bool _ignoring(WidgetTester tester) => tester
    .widget<IgnorePointer>(find.byKey(const ValueKey('shell-fab-ignore')))
    .ignoring;

Future<void> _drag(WidgetTester tester, double dy) async {
  await tester.drag(find.byKey(const ValueKey('long-list')), Offset(0, dy));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shown at rest, hides on scroll down, returns on scroll up', (
    tester,
  ) async {
    await _pump(tester);
    expect(_opacity(tester), 1);
    expect(_ignoring(tester), isFalse);

    await _drag(tester, -300);
    expect(_opacity(tester), 0, reason: 'scrolling down hides it');
    expect(_ignoring(tester), isTrue, reason: 'no invisible tap target');

    await _drag(tester, 120);
    expect(_opacity(tester), 1, reason: 'scrolling up brings it back');
    expect(_ignoring(tester), isFalse);
  });

  testWidgets('a tiny scroll does not flicker it', (tester) async {
    await _pump(tester);
    await _drag(tester, -300);
    expect(_opacity(tester), 0);
    await _drag(tester, 6);
    expect(_opacity(tester), 0, reason: 'inside the dead zone');
  });

  testWidgets('back at the top it returns', (tester) async {
    await _pump(tester);
    await _drag(tester, -200);
    expect(_opacity(tester), 0);
    await _drag(tester, 2000);
    expect(_opacity(tester), 1);
  });

  testWidgets('keyboard focus on the button brings it back', (tester) async {
    await _pump(tester);
    await _drag(tester, -300);
    expect(_opacity(tester), 0);
    // The button is still a focus stop while hidden (the test page has no
    // focusable controls, so Tab would stay on the route scope; ask for the
    // button's own node, as a Tab press from the bottom bar would).
    Focus.of(tester.element(find.byKey(const ValueKey('shell-fab'))))
        .requestFocus();
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });

  testWidgets('a screen reader user always has it', (tester) async {
    await _pump(tester, screenReader: true);
    await _drag(tester, -300);
    expect(_opacity(tester), 1);
    expect(_ignoring(tester), isFalse);
  });

  testWidgets('reduced motion: the change is instant and does not move', (
    tester,
  ) async {
    await _pump(tester, reduced: true);
    await tester.drag(
        find.byKey(const ValueKey('long-list')), const Offset(0, -300));
    await tester.pump();
    expect(_opacity(tester), 0);
    final slide = tester.widget<AnimatedSlide>(
      find.byKey(const ValueKey('shell-fab-slide')),
    );
    expect(slide.offset, Offset.zero, reason: 'opacity only');
    expect(slide.duration, Duration.zero);
    await tester.drag(
        find.byKey(const ValueKey('long-list')), const Offset(0, 120));
    await tester.pump();
    expect(_opacity(tester), 1);
  });

  testWidgets('with motion, it slides down while it fades', (tester) async {
    await _pump(tester);
    await _drag(tester, -300);
    final slide = tester.widget<AnimatedSlide>(
      find.byKey(const ValueKey('shell-fab-slide')),
    );
    expect(slide.offset.dy, greaterThan(0));
  });

  testWidgets('switching destination brings it back', (tester) async {
    final router = await _pump(tester);
    await _drag(tester, -300);
    expect(_opacity(tester), 0);
    router.go('/tasks');
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });
}
