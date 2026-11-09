/// How the Export screen is reached: from Settings, from Data and backup, and
/// by its address.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/data_backup/data_backup_screen.dart';
import 'package:taskflow/src/features/settings/export/export_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

Future<(GoRouter, AppHarness)> _open(
  WidgetTester tester,
  String location, {
  TfPlatformKind platform = TfPlatformKind.desktop,
}) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final h = await pumpApp(tester, router: router, platform: platform);
  await h.settle();
  await h.settle();
  return (router, h);
}

String _path(GoRouter r) => r.routeInformationProvider.value.uri.path;

void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'TaskFlow',
      packageName: 'app.taskflow',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  testWidgets('the address opens the screen inside the shell', (tester) async {
    await _open(tester, '/settings/export');
    expect(find.byType(ExportScreen), findsOneWidget);
    expect(find.byKey(const ValueKey('nav-settings')), findsOneWidget);
  });

  testWidgets('Settings has an Export row that opens it', (tester) async {
    final (router, h) = await _open(tester, '/settings');
    final row = find.text('Save a copy as JSON, a calendar file or '
        'spreadsheets');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find
          .ancestor(
            of: find.text('Search settings'),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
    await tester.tap(row);
    await h.settle();
    expect(_path(router), '/settings/export');
    expect(find.byType(ExportScreen), findsOneWidget);
  });

  testWidgets('Data and backup points to it, and Back returns to Settings',
      (tester) async {
    final (router, h) = await _open(tester, '/settings/data-backup');
    expect(find.byType(DataBackupScreen), findsOneWidget);
    await tester.tap(find.widgetWithText(TfButton, 'Export your data'));
    await h.settle();
    expect(_path(router), '/settings/export');
    await tester.tap(find.widgetWithText(TfButton, 'Settings'));
    await h.settle();
    expect(_path(router), '/settings');
  });

  testWidgets('the same on Android', (tester) async {
    final (router, _) = await _open(
      tester,
      '/settings/export',
      platform: TfPlatformKind.android,
    );
    expect(find.byType(ExportScreen), findsOneWidget);
    expect(_path(router), '/settings/export');
  });
}
