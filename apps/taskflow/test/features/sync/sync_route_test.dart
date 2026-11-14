/// Sync is reachable: the Settings row opens `/settings/sync` inside the
/// shell, on both platforms, and the row says whether sync is on.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/sync/sync_screen.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../../support/pump_app.dart';
import 'support/sync_fakes.dart';

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  for (final platform in TfPlatformKind.values) {
    testWidgets('Settings > Sync opens the screen, $platform', (tester) async {
      final router = buildAppRouter(initialLocation: '/settings');
      addTearDown(router.dispose);
      final f = SyncFixture();
      final h = await pumpApp(
        tester,
        router: router,
        overrides: f.overrides,
        platform: platform,
        size: const Size(360, 3000),
        textScale: 2,
      );
      // The settings hub is a lazy list that grows with every setting:
      // scroll to the row instead of assuming a window tall enough.
      await tester.scrollUntilVisible(
        find.text('Sync between devices'),
        300,
        scrollable: find
            .ancestor(
              of: find.text('Search settings'),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Sync between devices'), findsOneWidget);
      expect(
        find.text('Keep your tasks the same on your PC and your phone'),
        findsOneWidget,
      );
      await tester.tap(find.text('Sync between devices'));
      await h.settle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/settings/$syncPath',
      );
      expect(find.byType(SyncScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the row says On once sync is set up', (tester) async {
    final router = buildAppRouter(initialLocation: '/settings');
    addTearDown(router.dispose);
    final f = SyncFixture(initial: setUpLan);
    await pumpApp(tester, router: router, overrides: f.overrides);
    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('a deep link to /settings/sync lands on the screen',
      (tester) async {
    final router = buildAppRouter(initialLocation: '/settings/sync');
    addTearDown(router.dispose);
    await pumpApp(tester, router: router, overrides: SyncFixture().overrides);
    expect(find.byType(SyncScreen), findsOneWidget);
    expect(find.text('Turn on sync'), findsOneWidget);
  });
}
