/// Settings now has Appearance, Data and backup and About; the Data and
/// backup row opens the page, and a failed automatic backup shows on it.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/data_backup_screen.dart';
import 'package:taskflow/src/features/settings/settings_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';

import '../../../support/back_finder.dart';
import 'harness.dart';

void main() {
  PackageInfo info() => PackageInfo(
        appName: 'TaskFlow',
        packageName: 'taskflow',
        version: '0.1.0',
        buildNumber: '1',
      );

  Future<GoRouter> startSettings(
    DataHarness h, {
    Size size = const Size(1280, 800),
    double textScale = 1,
    Brightness brightness = Brightness.light,
    Future<void> Function()? seed,
  }) async {
    final router = GoRouter(
      initialLocation: '/settings',
      routes: [
        GoRoute(
          path: '/settings',
          builder: (c, s) => SettingsScreen(packageInfo: Future.value(info())),
          routes: [
            GoRoute(
              path: dataBackupPath,
              builder: (c, s) => const DataBackupScreen(),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await h.start(
      size: size,
      textScale: textScale,
      brightness: brightness,
      seed: seed,
      screen: Router(
        routerDelegate: router.routerDelegate,
        routeInformationParser: router.routeInformationParser,
        routeInformationProvider: router.routeInformationProvider,
        backButtonDispatcher: RootBackButtonDispatcher(),
      ),
    );
    return router;
  }

  testWidgets('lists the three sections and opens Data and backup', (
    tester,
  ) async {
    final h = DataHarness(tester);
    // Tall enough to build the whole list (it is lazy).
    final router = await startSettings(h, size: const Size(1280, 1800));

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Data and backup'), findsOneWidget);
    // The page is a lazy list; About is below the fold now that Settings
    // has the Export and Modules rows.
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -900));
    await h.settle(2);
    expect(find.text('About'), findsOneWidget);
    // The About row carries the version.
    expect(find.text('Version 0.1.0'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 900));
    await h.settle(2);

    await tester.tap(find.text('Backups and import'));
    await h.settle(4);
    expect(
      router.routeInformationProvider.value.uri.path,
      '/settings/$dataBackupPath',
    );
    expect(find.byType(DataBackupScreen), findsOneWidget);
    expect(find.text('Back up now'), findsOneWidget);
    expect(
      find.text('Export for the old app', skipOffstage: false),
      findsWidgets,
    );

    await tester.tap(findBackArrow('Back to Settings'));
    await h.settle(4);
    expect(find.text('Backups and import'), findsOneWidget);
  });

  testWidgets('a failed automatic backup is shown quietly on the row', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await startSettings(
      h,
      seed: () async {
        final prefs = await h.container.read(preferenceStoreProvider.future);
        await prefs.set(BackupPrefKeys.lastFailure, '2026-10-30');
      },
    );
    await h.settle(4);

    expect(
      find.text('The last automatic backup did not finish. '
          'Open to see details.'),
      findsOneWidget,
    );
  });

  group('layout', () {
    for (final size in const [Size(360, 640), Size(1280, 800)]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets(
            '${size.width.toInt()}x${size.height.toInt()} '
            '${dark ? 'dark' : 'light'} ${scale}x text has no overflow',
            (tester) async {
              final h = DataHarness(tester);
              await startSettings(
                h,
                size: size,
                textScale: scale,
                brightness: dark ? Brightness.dark : Brightness.light,
              );
              expect(tester.takeException(), isNull);
              await tester.scrollUntilVisible(
                find.text('Backups and import'),
                100,
                // The search box has a scrollable of its own.
                scrollable: find.byType(Scrollable).first,
              );
              // The row meets the touch target on a phone.
              final row = tester.getSize(
                find.ancestor(
                  of: find.text('Backups and import'),
                  matching: find.byType(InkWell),
                ),
              );
              expect(row.height, greaterThanOrEqualTo(48));
            },
          );
        }
      }
    }
  });
}
