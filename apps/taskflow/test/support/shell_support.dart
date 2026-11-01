/// Helpers for tests of the navigation chrome (`AppShell`).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_ui/tf_ui.dart';

import 'pump_app.dart';

/// A router with the real [AppShell] and twelve trivial screens, so the shell
/// tests do not depend on any feature screen or its providers.
GoRouter buildShellTestRouter({String initialLocation = '/today'}) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          for (final destination in TfDestination.values)
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: destinationPath(destination),
                  builder: (context, state) => Center(
                    child: Text(
                      'screen-${destination.name}',
                      key: ValueKey('screen-${destination.name}'),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    ],
  );
}

/// Pumps the shell for [platform] at [size] logical pixels, through `pumpApp`
/// (so toasts and overlays work as in the app).
Future<GoRouter> pumpShell(
  WidgetTester tester, {
  required TfPlatformKind platform,
  Size? size,
  List<Override> overrides = const [],
  double textScale = 1,
  Brightness brightness = Brightness.light,
  String initialLocation = '/today',
}) async {
  final router = buildShellTestRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  await pumpApp(
    tester,
    router: router,
    platform: platform,
    overrides: overrides,
    size: size ??
        (platform == TfPlatformKind.android
            ? const Size(390, 800)
            : const Size(1280, 800)),
    textScale: textScale,
    brightness: brightness,
  );
  await tester.pumpAndSettle();
  return router;
}

/// The label of the nav item that currently holds keyboard focus, if any.
String? focusedNavLabel() {
  final context = FocusManager.instance.primaryFocus?.context;
  return context?.findAncestorWidgetOfExactType<TfNavItem>()?.label;
}

/// Puts keyboard focus in the sidebar the way a keyboard user gets there from
/// the top bar: focus on "New", then Shift+Tab back through the toggle (when
/// shown) to the sidebar's one Tab stop.
///
/// The test pages have no focusable controls of their own, so a page's route
/// scope would hold focus and swallow Tab; real pages are not empty.
Future<void> shiftTabIntoSidebar(
  WidgetTester tester, {
  bool hasToggle = true,
}) async {
  tester.state<TfButtonState>(find.byType(TfButton)).focusNode.requestFocus();
  await tester.pump();
  for (var i = 0; i < (hasToggle ? 2 : 1); i++) {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
    await tester.pump();
  }
}
