/// The theme matrix (P14-T01): one mount of the real router and shell per
/// palette and brightness, then a walk over a list of [ThemeStep]s. Each step
/// opens a screen (a route, a sheet, the tour, a pressed button) and is then
/// checked for framework errors (an overflow names the step and the widget)
/// and for the accessibility guidelines of `a11y_support.dart` (text
/// contrast and labelled tap targets by default), with the shared allow-list.
///
/// Mounting once per palette keeps the matrix fast: the database, the seed
/// and the shell are built once, and every step after that is a navigation.
library;

import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../a11y/a11y_support.dart';
import '../hardening/hardening_support.dart' show hardeningToday;
import '../support/pump_app.dart';
import '../support/seed.dart';

/// What a step can reach while it runs.
class ThemeRun {
  ThemeRun(this.tester, this.app, this.router);

  final WidgetTester tester;
  final AppHarness app;
  final GoRouter router;

  /// Problems a step found itself (a screen part that did not appear).
  final List<String> notes = [];

  /// The root navigator's context (sheets and dialogs open from here).
  BuildContext get rootContext =>
      router.routerDelegate.navigatorKey.currentContext!;

  /// Lets streams deliver and short animations run out, without
  /// `pumpAndSettle`'s open-ended wait (some screens tick).
  Future<void> settle() async {
    for (var i = 0; i < 3; i++) {
      await tester.pump();
      await app.settle();
    }
    await tester.pump(const Duration(milliseconds: 400));
    await app.settle();
    await tester.pump(const Duration(milliseconds: 400));
  }

  /// Navigates and settles.
  Future<void> go(String location) async {
    router.go(location);
    await settle();
  }

  /// Records a note unless [finder] finds something.
  void expectShown(Finder finder, String what) {
    if (finder.evaluate().isEmpty) notes.add('$what is not shown');
  }

  /// Scrolls the last scrollable until [finder] is built, then into view
  /// (long pages are lazy lists).
  Future<void> reveal(Finder finder) async {
    for (var i = 0; i < 30 && finder.evaluate().isEmpty; i++) {
      final scrollables = find.byType(Scrollable);
      if (scrollables.evaluate().isEmpty) break;
      await tester.drag(scrollables.last, Offset(0, i < 15 ? -300 : 300));
      await tester.pump();
    }
    if (finder.evaluate().isEmpty) return;
    await tester.ensureVisible(finder.first);
    await tester.pump();
  }

  /// Reveals and taps [finder], then settles.
  Future<void> tap(Finder finder) async {
    await reveal(finder);
    if (finder.evaluate().isEmpty) {
      notes.add('$finder is not there to tap');
      return;
    }
    await tester.tap(finder.first);
    await settle();
  }
}

/// One screen of the matrix.
class ThemeStep {
  const ThemeStep(
    this.name,
    this.open, {
    this.route,
    this.a11y = true,
    this.close,
    this.pages = 1,
    this.seen = const {},
  });

  final String name;

  /// Opens the screen from wherever the last step left the app.
  final Future<void> Function(ThemeRun run) open;

  /// The allow-list key for the guidelines (a path); defaults to [name].
  final String? route;

  /// Whether the guidelines run on this step (overflow is always checked).
  final bool a11y;

  /// Undoes what [open] put on top (a sheet, the tour) after the checks.
  final Future<void> Function(ThemeRun run)? close;

  /// How many screenfuls are checked: after each check the page is dragged
  /// up by most of the window, so a long page is laid out and checked to its
  /// end.
  final int pages;

  /// Parts that must have been built at some point of the walk, by key,
  /// with what to call them when they are missing.
  final Map<String, String> seen;

  /// A step that navigates to [path].
  static ThemeStep path(
    String name,
    String path, {
    bool a11y = true,
    int pages = 1,
    Map<String, String> seen = const {},
  }) =>
      ThemeStep(name, (r) => r.go(path),
          route: path, a11y: a11y, pages: pages, seen: seen);
}

final List<String> _errors = [];
String _current = '';

void _capture(FlutterErrorDetails details) {
  final text = details.toString();
  if (Platform.environment['SWEEP_VERBOSE'] != null) {
    // ignore: avoid_print
    print('--- $_current\n$text');
  }
  final first = details.exceptionAsString().split('\n').first;
  final widget = RegExp(r'error-causing widget was:\s*\n\s*(.*\n.*)')
      .firstMatch(text)
      ?.group(1)
      ?.replaceAll(RegExp(r'\s+'), ' ');
  final line = '$_current: $first${widget == null ? '' : ' at $widget'}';
  if (!_errors.contains(line)) _errors.add(line);
}

/// Mounts the app once in [palette] and [brightness] and runs [steps];
/// returns one line per framework error, guideline failure and step note.
Future<List<String>> runThemeMatrix(
  WidgetTester tester, {
  required TfPalette palette,
  required Brightness brightness,
  required List<ThemeStep> steps,
  String start = '/today',
  Size size = const Size(360, 740),
  double textScale = 2,
  TfPlatformKind platform = TfPlatformKind.android,
  Future<void> Function(Seeder s)? seed,
  List<Override> overrides = const [],
  Set<String> guidelines = const {'contrast', 'label'},
  DateTime? now,

  /// Called with each step's screen open, before its checks (the screenshot
  /// sets of `test/screenshots/p16_theme_sheets_test.dart` draw it here).
  Future<void> Function(ThemeStep step, ThemeRun run)? afterOpen,

  /// False skips the guideline checks and the extra screenfuls (a run made
  /// only to look at the screens).
  bool checks = true,
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'TaskFlow',
    packageName: 'app.taskflow',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final allow = loadAllowList();
  final handle = tester.ensureSemantics();
  _errors.clear();
  _current = 'mount';
  final previous = FlutterError.onError;
  FlutterError.onError = _capture;
  addTearDown(() => FlutterError.onError = previous);

  final router = buildAppRouter(initialLocation: start);
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    palette: palette,
    now: now ?? DateTime(2026, 11, 2, 9),
    today: hardeningToday,
    seed: seed,
    overrides: overrides,
  );
  final run = ThemeRun(tester, app, router);
  await run.settle();

  final failures = <String>[];
  for (final step in steps) {
    _current = step.name;
    if (Platform.environment['SWEEP_TRACE'] != null) {
      // ignore: avoid_print
      print('theme matrix: ${palette.id} ${brightness.name} ${step.name}');
    }
    await step.open(run);
    await afterOpen?.call(step, run);
    final theme = Theme.of(tester.element(find.byType(Navigator).first));
    if (theme.extension<TfColors>()?.set != palette.colorsFor(brightness)) {
      failures.add('${step.name}: not drawn in ${palette.id} '
          '${brightness.name}');
    }
    final missing = {...step.seen.keys};
    for (var page = 0; page < (checks ? step.pages : 1); page++) {
      if (page > 0) {
        await tester.dragFrom(
          Offset(size.width / 2, size.height * 0.85),
          Offset(0, -size.height * 0.6),
        );
        await run.settle();
      }
      missing.removeWhere((k) => find.byKey(ValueKey(k)).evaluate().isNotEmpty);
      if (step.a11y && checks) {
        for (final f in await guidelineFailures(
          tester,
          step.route ?? step.name,
          allow,
          only: guidelines,
        )) {
          final line = '${step.name}: $f';
          if (!failures.contains(line)) failures.add(line);
        }
      }
    }
    failures.addAll(missing.map((k) => '${step.name}: ${step.seen[k]} '
        'was never built'));
    failures.addAll(run.notes.map((n) => '${step.name}: $n'));
    run.notes.clear();
    await step.close?.call(run);
  }
  _current = 'unmount';
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
  handle.dispose();
  FlutterError.onError = previous;
  return [..._errors, ...failures];
}
