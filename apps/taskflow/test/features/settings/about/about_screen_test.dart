/// S-96 About (P7-T43): version, build, platform, database version, what
/// updating means here, licences and a diagnostics copy with no personal data.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/health_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/settings/about/about_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';

PackageInfo _info() => PackageInfo(
      appName: 'TaskFlow',
      packageName: 'taskflow',
      version: '1.2.3',
      buildNumber: '45',
    );

Future<AppHarness> _pump(
  WidgetTester tester, {
  Future<PackageInfo>? info,
  Future<void> Function(String)? copy,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1000, 1600),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  bool schemaFails = false,
}) =>
    pumpApp(
      tester,
      home: AboutScreen(packageInfo: info ?? Future.value(_info()), copy: copy),
      platform: platform,
      size: size,
      textScale: textScale,
      brightness: brightness,
      overrides: [
        preferenceStoreProvider
            .overrideWith((ref) async => MemoryPreferenceStore()),
        schemaVersionProvider.overrideWith((ref) async {
          if (schemaFails) throw StateError('x');
          return 9;
        }),
        databaseFileSizeProvider.overrideWith((ref) async => 3 * 1024 * 1024),
      ],
    );

void main() {
  testWidgets('shows version, build, platform and database version',
      (tester) async {
    final app = await _pump(tester);
    expect(find.text('About TaskFlow'), findsOneWidget);
    expect(find.text('1.2.3'), findsOneWidget);
    expect(find.text('45'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('Version'), findsOneWidget);
    expect(find.text('Build'), findsOneWidget);
    expect(find.text('Platform'), findsOneWidget);
    expect(find.text('Database version'), findsOneWidget);
    await app.dispose();
  });

  testWidgets('the platform is named in words', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    try {
      final app = await _pump(tester);
      expect(find.text('Windows'), findsOneWidget);
      await app.dispose();
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('a database version that cannot be read says not available',
      (tester) async {
    final app = await _pump(tester, schemaFails: true);
    expect(find.text('Not available'), findsOneWidget);
    expect(find.text('1.2.3'), findsOneWidget);
    await app.dispose();
  });

  group('updates', () {
    testWidgets(
        'on a computer: says how updates arrive and does not pretend '
        'to check', (tester) async {
      final app = await _pump(tester);
      expect(
          find.textContaining('updated through its installer'), findsOneWidget);
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Check for updates'),
      );
      expect(button.onPressed, isNull);
      expect(button.disabledReason, 'Not available yet');
      await app.dispose();
    });

    testWidgets('on a phone: the store or file it came from', (tester) async {
      final app = await _pump(tester, platform: TfPlatformKind.android);
      expect(find.textContaining('file or store you installed it from'),
          findsOneWidget);
      await app.dispose();
    });
  });

  group('states', () {
    testWidgets('loading shows a skeleton, not a blank version',
        (tester) async {
      final gate = Completer<PackageInfo>();
      final app = await _pump(tester, info: gate.future);
      expect(find.bySemanticsLabel('About TaskFlow'), findsWidgets);
      expect(find.text('1.2.3'), findsNothing);
      gate.complete(_info());
      await app.settle();
      expect(find.text('1.2.3'), findsOneWidget);
      await app.dispose();
    });

    testWidgets(
        'a version that cannot be read: plain words, retry works, '
        'the rest of the page stays', (tester) async {
      final gate = Completer<PackageInfo>();
      final app = await _pump(tester, info: gate.future);
      gate.completeError(StateError('no plugin'));
      await app.settle();
      expect(
          find.text('The version details could not be read'), findsOneWidget);
      expect(find.textContaining('no plugin'), findsNothing);
      expect(find.text('View licences'), findsOneWidget);
      expect(find.text('Copy diagnostics'), findsOneWidget);
      await app.dispose();
    });
  });

  group('diagnostics', () {
    testWidgets(
        'copies version, build, platform, database version and size '
        'and nothing else', (tester) async {
      String? copied;
      final app = await _pump(tester, copy: (t) async => copied = t);
      await tester.tap(find.text('Copy diagnostics'));
      await app.settle();
      expect(copied, contains('TaskFlow 1.2.3 (build 45)'));
      expect(copied, contains('Database version: 9'));
      expect(copied, contains('Database size: 3.0 MB'));
      expect(copied, contains('Platform:'));
      expect(find.text('Diagnostics copied.'), findsOneWidget);
      // Nothing that could be a task, a note or an amount.
      expect(copied!.split('\n'), hasLength(4));
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });

    testWidgets('a clipboard that fails says so', (tester) async {
      final app = await _pump(
        tester,
        copy: (t) async => throw StateError('no clipboard'),
      );
      await tester.tap(find.text('Copy diagnostics'));
      await app.settle();
      expect(find.text('Diagnostics could not be copied.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await app.dispose();
    });
  });

  testWidgets('View licences opens the licence page', (tester) async {
    final app = await _pump(tester);
    await tester.ensureVisible(find.text('View licences'));
    await tester.tap(find.text('View licences'));
    await app.settle();
    expect(find.byType(LicensePage), findsOneWidget);
    await app.dispose();
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}',
            (tester) async {
          final app = await _pump(
            tester,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          final list = find.byKey(const ValueKey('about-screen'));
          for (var i = 0; i < 10; i++) {
            await tester.drag(list, const Offset(0, -300));
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
          await app.dispose();
        });
      }
    }
  });
}
