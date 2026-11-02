/// P1-T25: keyboard-only use. Tab walks each P1 screen in reading order (top
/// to bottom, left to right within a line), never gets stuck, and every stop
/// is visible on screen.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

/// Tabs through the page and returns the focused widget's rect at each stop.
Future<List<Rect>> _walk(WidgetTester tester, String location) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: TfPlatformKind.desktop,
    size: const Size(1280, 900),
    seed: (s) async {
      final w = await s.world();
      await s.subtask(w.tasks['today']!, 'Draft the announcement');
      await s.series('Water the plants');
    },
  );
  await tester.pump();
  await app.settle();
  await tester.pumpAndSettle();

  final stops = <Rect>[];
  final seen = <String>{};
  for (var i = 0; i < 80; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (focus == null || ctx == null) continue;
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.attached) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    stops.add(rect);
    if (!seen.add('${rect.left},${rect.top},${rect.width}')) {
      break; // came back round to a stop already visited: the cycle closed
    }
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
  return stops;
}

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  for (final loc in [
    '/tasks',
    '/inbox',
    '/projects',
    '/areas',
    '/tags',
    '/recurrence',
    '/settings',
  ]) {
    testWidgets('Tab order on $loc', (tester) async {
      final stops = await _walk(tester, loc);
      expect(stops.length, greaterThan(1), reason: 'focus never moved on $loc');
      // Page content: stops right of the sidebar.
      final page = [
        for (final r in stops)
          if (r.left > 260) r
      ];
      expect(page, isNotEmpty, reason: 'no focusable control on the page');
      for (final r in page) {
        expect(r.top, lessThan(900), reason: 'stop below the window: $r');
        expect(r.bottom, greaterThan(0), reason: 'stop above the window: $r');
      }
      // Reading order: a stop may not sit clearly above the previous one
      // unless the walk has wrapped round (it then restarts near the top).
      var wraps = 0;
      for (var i = 1; i < page.length; i++) {
        final back = page[i - 1].top - page[i].top;
        if (back > 24) wraps++;
      }
      expect(wraps, lessThanOrEqualTo(1),
          reason: 'focus jumps backwards up the page on $loc:\n'
              '${page.map((r) => r.topLeft).join('\n')}');
    });
  }
}
