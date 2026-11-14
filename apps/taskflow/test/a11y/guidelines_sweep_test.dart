/// P9-T07 (1): Flutter's text contrast, Android tap target and labelled tap
/// target guidelines on every reachable route, with an empty database and
/// with a little data, in light and dark. Exceptions live in
/// `allowlist.txt` with a reason each.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';
import 'a11y_support.dart';

void main() {
  final allow = loadAllowList();
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  // Detail routes need a seeded id: opened from Today, then navigated.
  for (final detail in const ['task', 'project']) {
    testWidgets('$detail detail guidelines, light and dark', (tester) async {
      final handle = tester.ensureSemantics();
      final router = buildAppRouter(initialLocation: '/today');
      addTearDown(router.dispose);
      String? path;
      final app = await pumpApp(
        tester,
        router: router,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        seed: (s) async {
          final w = await s.world();
          path = detail == 'task'
              ? '/tasks/${w.tasks['today']!.id}'
              : '/projects/${w.launch.id}';
        },
      );
      await settleRoute(tester, app);
      router.go(path!);
      await settleRoute(tester, app);
      expect(tester.takeException(), isNull);
      final failures = <String>[
        ...(await guidelineFailures(tester, '/$detail-detail', allow))
            .map((f) => 'light $f'),
      ];
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      await settleRoute(tester, app);
      failures.addAll(
          (await guidelineFailures(tester, '/$detail-detail', allow))
              .map((f) => 'dark $f'));
      await closeRoute(tester, app);
      handle.dispose();
      expect(failures, isEmpty, reason: failures.join('\n'));
    });
  }

  for (final route in a11yRoutes) {
    for (final data in [false, if (route.withData) true]) {
      testWidgets(
          '${route.path} guidelines, ${data ? 'with data' : 'empty'}, '
          'light and dark', (tester) async {
        final handle = tester.ensureSemantics();
        final app = await openRoute(tester, route.path, withData: data);
        expect(tester.takeException(), isNull);
        final failures = <String>[];
        failures.addAll((await guidelineFailures(tester, route.path, allow))
            .map((f) => 'light $f'));
        tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
        await settleRoute(tester, app);
        expect(
          Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
          Brightness.dark,
          reason: 'the dark pass must really run on the dark theme',
        );
        failures.addAll((await guidelineFailures(tester, route.path, allow))
            .map((f) => 'dark $f'));
        await closeRoute(tester, app);
        handle.dispose();
        expect(failures, isEmpty,
            reason: '${route.path}:\n${failures.join('\n')}');
      });
    }
  }
}
