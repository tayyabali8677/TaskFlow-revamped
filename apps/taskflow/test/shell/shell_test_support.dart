import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_ui/tf_ui.dart';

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

/// Pumps the shell for [platform] at [size] logical pixels.
Future<GoRouter> pumpShell(
  WidgetTester tester, {
  required TfPlatformKind platform,
  required Size size,
  double textScale = 1,
  Brightness brightness = Brightness.light,
  String initialLocation = '/today',
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });

  final router = buildShellTestRouter(initialLocation: initialLocation);
  addTearDown(router.dispose);
  // Component density and tooltips follow the theme's platform; the test
  // binding defaults to Android, so say which one this run is.
  final themePlatform = platform == TfPlatformKind.android
      ? TargetPlatform.android
      : TargetPlatform.windows;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [platformKindProvider.overrideWithValue(platform)],
      child: MaterialApp.router(
        routerConfig: router,
        theme: TfTheme.light().copyWith(platform: themePlatform),
        darkTheme: TfTheme.dark().copyWith(platform: themePlatform),
        themeMode: ThemeMode.system,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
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
