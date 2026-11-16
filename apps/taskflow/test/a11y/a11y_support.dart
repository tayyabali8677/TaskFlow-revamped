/// Shared by the accessibility sweep (P9-T07): the route list the sweeps walk,
/// the allow-list of intentional exceptions, and the guideline runner.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_ui/tf_ui.dart' show TfPalette;

import '../hardening/hardening_support.dart' show hardeningToday, seedTime;
import '../support/pump_app.dart';

/// One reachable route and whether it is also mounted with data.
typedef A11yRoute = ({String path, bool withData});

/// Every reachable route of the router, mounted with seeded empty data.
/// Detail routes that need an id (task, project, habit, note, area, debt,
/// whiteboard) are opened by the specific tests that seed one; `/onboarding`
/// sits outside the shell and is listed because a first run starts there.
/// `/daily` is not listed: it hands off to the note editor (`/notes/:id`),
/// which is one of the detail routes above and is not swept.
///
/// [withData] routes are also mounted with a little data (`seedTime`).
const List<A11yRoute> a11yRoutes = [
  (path: '/today', withData: true),
  (path: '/inbox', withData: true),
  (path: '/tasks', withData: true),
  (path: '/recurrence', withData: true),
  (path: '/eisenhower', withData: true),
  (path: '/logbook', withData: true),
  (path: '/schedule', withData: true),
  (path: '/templates', withData: false),
  (path: '/calendar', withData: true),
  (path: '/calendar/heatmap', withData: true),
  (path: '/plan', withData: true),
  (path: '/plan/energy', withData: false),
  (path: '/projects', withData: true),
  (path: '/areas', withData: true),
  (path: '/tags', withData: true),
  (path: '/roadmap', withData: true),
  (path: '/dependencies', withData: false),
  (path: '/milestones', withData: false),
  (path: '/sprints', withData: false),
  (path: '/student', withData: false),
  (path: '/habits', withData: false),
  (path: '/routine', withData: false),
  (path: '/goals', withData: false),
  (path: '/rpg', withData: false),
  (path: '/rpg/collection', withData: false),
  (path: '/rpg/program', withData: false),
  (path: '/rpg/achievements', withData: false),
  (path: '/rpg/seasons', withData: false),
  (path: '/rpg/records', withData: false),
  (path: '/wellness', withData: false),
  (path: '/wellness/mood', withData: false),
  (path: '/wellness/sleep', withData: false),
  (path: '/wellness/gratitude', withData: false),
  (path: '/wellness/water', withData: false),
  (path: '/wellness/report', withData: false),
  (path: '/ritual', withData: false),
  (path: '/weekly-review', withData: false),
  (path: '/focus', withData: true),
  (path: '/focus/history', withData: true),
  (path: '/focus/sound', withData: false),
  (path: '/focus/blocker', withData: false),
  (path: '/notes', withData: false),
  (path: '/reading', withData: false),
  (path: '/knowledge-graph', withData: false),
  (path: '/whiteboard', withData: false),
  (path: '/finance', withData: false),
  (path: '/finance/transactions', withData: false),
  (path: '/finance/accounts', withData: false),
  (path: '/finance/transfers', withData: false),
  (path: '/finance/budgets', withData: false),
  (path: '/finance/goals', withData: false),
  (path: '/finance/debts', withData: false),
  (path: '/finance/receipts', withData: false),
  (path: '/finance/statements', withData: false),
  (path: '/finance/analytics', withData: false),
  (path: '/analytics', withData: true),
  (path: '/activity', withData: false),
  (path: '/automations', withData: false),
  (path: '/search', withData: true),
  (path: '/settings', withData: false),
  (path: '/settings/appearance', withData: false),
  (path: '/settings/data-backup', withData: false),
  (path: '/settings/export', withData: false),
  (path: '/settings/custom-fields', withData: false),
  (path: '/settings/people', withData: false),
  (path: '/settings/categories', withData: false),
  (path: '/settings/modules', withData: false),
  (path: '/settings/sync', withData: false),
  (path: '/settings/notifications', withData: false),
  (path: '/settings/reminders', withData: false),
  (path: '/settings/database-health', withData: false),
  (path: '/settings/about', withData: false),
  (path: '/settings/help', withData: false),
  (path: '/settings/voice', withData: false),
  (path: '/settings/notification-check', withData: false),
  (path: '/onboarding', withData: false),
];

/// One intentional exception: [route] is a path or `*`, [guideline] one of
/// `contrast`, `tap-target`, `label`, `*`; a failure line is excused when it
/// contains [match] (empty matches any line).
typedef A11yException = ({
  String route,
  String guideline,
  String match,
  String reason,
});

/// Reads `test/a11y/allowlist.txt`: `route | guideline | match | reason`.
List<A11yException> loadAllowList() {
  final out = <A11yException>[];
  for (final raw in File('test/a11y/allowlist.txt').readAsLinesSync()) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final cells = line.split('|').map((c) => c.trim()).toList();
    if (cells.length != 4 || cells[3].isEmpty) {
      throw StateError('allowlist line needs 4 cells and a reason: $raw');
    }
    out.add((
      route: cells[0],
      guideline: cells[1],
      match: cells[2],
      reason: cells[3],
    ));
  }
  return out;
}

/// Runs the three guidelines on the mounted screen and returns the failure
/// lines that no allow-list entry excuses.
///
/// [only] limits the run to some of `contrast`, `tap-target` and `label`.
Future<List<String>> guidelineFailures(
  WidgetTester tester,
  String route,
  List<A11yException> allow, {
  Set<String>? only,
}) async {
  final checks = <String, AccessibilityGuideline>{
    'contrast': textContrastGuideline,
    'tap-target': androidTapTargetGuideline,
    'label': labeledTapTargetGuideline,
  };
  final failures = <String>[];
  for (final entry in checks.entries) {
    if (only != null && !only.contains(entry.key)) continue;
    final result = await entry.value.evaluate(tester);
    if (result.passed) continue;
    final flat = (result.reason ?? 'failed').replaceAll(RegExp(r'\s+'), ' ');
    final blocks = flat
        .split(RegExp(r'(?=SemanticsNode#)'))
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty && !b.startsWith('See also'));
    for (final block in blocks) {
      final line = _compact(block);
      final excused = allow.any((e) =>
          (e.route == '*' || e.route == route) &&
          (e.guideline == '*' || e.guideline == entry.key) &&
          (e.match.isEmpty || line.contains(e.match)));
      final text = '${entry.key}: $line';
      if (!excused && !failures.contains(text)) failures.add(text);
    }
  }
  return failures;
}

/// Mounts the real route tree at [path] with the plain `pumpApp` harness (the
/// focus harness's teardown hangs on some live-stream screens) and lets data
/// arrive without `pumpAndSettle`'s open-ended wait.
Future<AppHarness> openRoute(
  WidgetTester tester,
  String path, {
  TfPlatformKind platform = TfPlatformKind.android,
  Size size = const Size(360, 740),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool withData = false,
  TfPalette? palette,
}) async {
  final router = buildAppRouter(initialLocation: path);
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    now: DateTime(2026, 11, 2, 9),
    today: hardeningToday,
    seed: withData ? seedTime : null,
    palette: palette,
  );
  await settleRoute(tester, app);
  return app;
}

/// Lets streams deliver and short animations finish.
Future<void> settleRoute(WidgetTester tester, AppHarness app) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
    await app.settle();
  }
  await tester.pump(const Duration(milliseconds: 400));
  await app.settle();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Unmounts and lets debounce and toast timers run out.
Future<void> closeRoute(WidgetTester tester, AppHarness app) async {
  await app.dispose();
  await tester.pump(const Duration(seconds: 12));
}

/// One short line for a guideline failure: the control's label, size and
/// flags, no node ids (those change between runs).
String _compact(String block) {
  final label = RegExp(r'label: "([^"]*)"').firstMatch(block)?[1];
  final tooltip = RegExp(r'tooltip: "([^"]*)"').firstMatch(block)?[1];
  final size = RegExp(r'found Size\(([\d.]+), ([\d.]+)\)').firstMatch(block);
  final flags = RegExp(r'flags: \[([^\]]*)\]').firstMatch(block)?[1] ?? '';
  final actions = RegExp(r'actions: \[([^\]]*)\]').firstMatch(block)?[1] ?? '';
  final contrast = RegExp(r'ratio of at least ([\d.]+) but found ([\d.]+)')
      .firstMatch(block);
  final rect = RegExp(r'Rect\.fromLTRB\(([^)]*)\)').firstMatch(block)?[1];
  if (contrast != null) {
    return 'contrast ${contrast[2]} < ${contrast[1]} label="${label ?? ''}" '
        'rect=${rect ?? ''} '
        '${RegExp(r'(light|dark) color was: \S+').allMatches(block).map((m) => m[0]).join(' ')}';
  }
  final sz = size == null
      ? ''
      : ' ${double.parse(size[1]!).round()}x${double.parse(size[2]!).round()}';
  return 'label="${label ?? tooltip ?? ''}"$sz '
      'flags=[${flags.split(', ').take(3).join(',')}] '
      'actions=[$actions] rect=${rect ?? ''}';
}
