/// S-84 Settings hub (P7-T35, P7-T37): every section is a row with its current
/// value under the title, a search box filters the rows, and the rows open
/// their sections. Notification settings and Energy zones are reached from
/// here (P7-T37 only asks that the hub links to them).
library;

import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/core/theme/appearance.dart';
import 'package:taskflow/src/di/appearance_providers.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/plan/energy_zones_screen.dart';
import 'package:taskflow/src/features/settings/appearance/appearance_screen.dart';
import 'package:taskflow/src/features/settings/about/about_screen.dart';
import 'package:taskflow/src/features/settings/data_backup/data_backup_screen.dart';
import 'package:taskflow/src/features/settings/health/health_screen.dart';
import 'package:taskflow/src/features/settings/help/help_screen.dart';
import 'package:taskflow/src/features/settings/shortcuts/shortcuts_reference.dart';
import 'package:taskflow/src/features/settings/notifications/notification_settings_screen.dart';
import 'package:taskflow/src/features/settings/notifications/reminders_screen.dart';
import 'package:taskflow/src/features/settings/settings_screen.dart';
import 'package:taskflow/src/features/sync/sync_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/settings_hub.dart';
import 'data_backup/harness.dart' show MemoryBackupStorage;

Future<AppHarness> _pumpHub(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2000),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  MemoryPreferenceStore? prefs,
}) async {
  PackageInfo.setMockInitialValues(
    appName: 'TaskFlow',
    packageName: 'taskflow',
    version: '0.1.0',
    buildNumber: '1',
    buildSignature: '',
  );
  final store = prefs ?? MemoryPreferenceStore();
  final app = await pumpApp(
    tester,
    useApp: true,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [
      preferenceStoreProvider.overrideWith((ref) async => store),
      backupStorageProvider.overrideWithValue(MemoryBackupStorage()),
    ],
  );
  app.container.read(appRouterProvider).go('/settings');
  await app.settle();
  return app;
}

/// The hub's own search box (the desktop top bar has one too).
final Finder _searchField = find.descendant(
  of: find.byType(SettingsScreen),
  matching: find.byType(EditableText),
);

String _location(AppHarness app) =>
    app.container.read(appRouterProvider).state.uri.path;

/// The rows under More settings (P16-K5), closed until opened.
const _moreRows = {
  'Energy zones',
  'Keyboard shortcuts',
  'Export your data',
  'Database health',
  'Custom fields',
  'People',
  'Categories',
};

/// Opens More settings, scrolling the hub to its row first.
Future<void> _openMore(AppHarness app) async {
  await openMoreSettings(app.tester);
  await app.settle();
}

Future<void> _tapRow(AppHarness app, String title) async {
  final tester = app.tester;
  if (_moreRows.contains(title)) await _openMore(app);
  final finder = find.text(title).first;
  await tester.scrollUntilVisible(
    finder,
    120,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.tap(finder);
  await app.settle();
}

void main() {
  group('rows and summaries', () {
    testWidgets('every section is a row under its heading', (tester) async {
      final app = await _pumpHub(tester);
      expect(find.byType(SettingsScreen), findsOneWidget);
      // Up front: the rows most people need (P16-K5).
      for (final text in [
        'Appearance',
        'Theme, accent and text size',
        'Notifications',
        'Notification settings',
        'Reminders',
        'Sync',
        'Data and backup',
        'Backups and import',
        'Help topics',
        'About',
        'About TaskFlow',
        'Version 0.1.0',
        'More settings',
      ]) {
        expect(find.text(text), findsWidgets, reason: text);
      }
      // The rarely used rows wait under More settings, closed by default.
      for (final text in _moreRows) {
        expect(find.text(text), findsNothing, reason: text);
      }
      await _openMore(app);
      for (final text in _moreRows) {
        await tester.scrollUntilVisible(
          find.text(text).first,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(text), findsWidgets, reason: text);
      }
      expect(
          app.container.read(appearanceProvider), AppearanceSettings.defaults);
    });

    testWidgets('More settings says how many rows it holds and opens them',
        (tester) async {
      final handle = tester.ensureSemantics();
      final app = await _pumpHub(tester);
      expect(
        find.text('7 more settings, such as export and database health'),
        findsOneWidget,
      );
      final row = find.byKey(const ValueKey('settings-more'));
      expect(
        tester.getSemantics(row).getSemanticsData().flagsCollection.isExpanded,
        Tristate.isFalse,
      );
      await _openMore(app);
      expect(find.text('Shown below. Tap again to hide them.'), findsOneWidget);
      expect(
        tester.getSemantics(row).getSemanticsData().flagsCollection.isExpanded,
        Tristate.isTrue,
      );
      await tester.tap(row);
      await app.settle();
      expect(find.text('Database health'), findsNothing);
      handle.dispose();
    });

    testWidgets('More settings stays open after visiting one of its rows',
        (tester) async {
      final app = await _pumpHub(tester);
      await _tapRow(app, 'Database health');
      expect(_location(app), '/settings/$databaseHealthPath');
      app.container.read(appRouterProvider).go('/settings');
      await app.settle();
      await tester.scrollUntilVisible(
        find.text('Database health'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Database health'), findsOneWidget);
      await app.dispose();
    });

    testWidgets('the Appearance row shows the current choices', (tester) async {
      final app = await _pumpHub(tester);
      expect(
        find.text('Theme: System. Density: Comfortable. Text: 100%.'),
        findsOneWidget,
      );
      final controller = app.container.read(appearanceProvider.notifier);
      await controller.setThemeMode(ThemeMode.dark);
      await controller.setDensity(TfDensity.compact);
      await controller.setTextScale(1.15);
      await app.settle();
      expect(
        find.text('Theme: Dark. Density: Compact. Text: 115%.'),
        findsOneWidget,
      );
    });
  });

  group('the rows open their sections', () {
    final cases = <(String, String, Type)>[
      (
        'Theme, accent and text size',
        '/settings/$appearancePath',
        AppearanceScreen
      ),
      (
        'Notification settings',
        '/settings/$notificationSettingsPath',
        NotificationSettingsScreen
      ),
      ('Reminders', '/settings/$remindersPath', RemindersScreen),
      ('Backups and import', '/settings/$dataBackupPath', DataBackupScreen),
      ('Help topics', '/settings/$helpPath', HelpScreen),
      ('Database health', '/settings/$databaseHealthPath', HealthScreen),
      ('About TaskFlow', '/settings/$aboutPath', AboutScreen),
    ];
    for (final (title, path, type) in cases) {
      testWidgets(title, (tester) async {
        final app = await _pumpHub(tester);
        await _tapRow(app, title);
        expect(_location(app), path);
        expect(find.byType(type), findsOneWidget);
        await app.dispose();
      });
    }

    testWidgets('Energy zones opens the editor (P7-T37)', (tester) async {
      final app = await _pumpHub(tester);
      await _tapRow(app, 'Energy zones');
      expect(_location(app), '/plan/energy');
      expect(find.byType(EnergyZonesScreen), findsOneWidget);
      await app.dispose();
    });

    testWidgets('Keyboard shortcuts opens the reference (computers only)',
        (tester) async {
      final app = await _pumpHub(tester);
      await _tapRow(app, 'Keyboard shortcuts');
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(ShortcutsReferenceBody), findsOneWidget);
      await app.dispose();
    });

    testWidgets('on a phone the shortcuts row is not promoted; Help has it',
        (tester) async {
      final app = await _pumpHub(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(400, 2000),
      );
      expect(find.text('Help topics'), findsOneWidget);
      expect(find.text('Keyboard shortcuts'), findsNothing);
      // Not under More settings either.
      await _openMore(app);
      expect(find.text('Energy zones'), findsOneWidget);
      expect(find.text('Keyboard shortcuts'), findsNothing);
      await app.dispose();
    });

    testWidgets('a long press on About opens the hidden notification check',
        (tester) async {
      final app = await _pumpHub(tester);
      await tester.longPress(find.text('About TaskFlow'));
      await app.settle();
      expect(_location(app), '/settings/$notificationSpikePath');
      await app.dispose();
    });

    testWidgets('Sync opens the sync page', (tester) async {
      final app = await _pumpHub(tester);
      await _tapRow(app, 'Sync between devices');
      expect(_location(app), '/settings/$syncPath');
      expect(find.byType(SyncScreen), findsOneWidget);
      await app.dispose();
    });
  });

  group('search', () {
    testWidgets('filters by title, summary and keywords', (tester) async {
      final app = await _pumpHub(tester);
      await tester.enterText(_searchField, 'dark');
      await app.settle();
      // "dark" is a keyword of Appearance only.
      expect(find.text('Theme, accent and text size'), findsOneWidget);
      expect(find.text('Notification settings'), findsNothing);
      expect(find.text('Backups and import'), findsNothing);

      await tester.enterText(_searchField, 'BACKUP');
      await app.settle();
      expect(find.text('Backups and import'), findsOneWidget);
      expect(find.text('Theme, accent and text size'), findsNothing);

      await tester.enterText(_searchField, 'quiet hours');
      await app.settle();
      expect(find.text('Notification settings'), findsOneWidget);
      expect(find.text('Reminders'), findsOneWidget);

      // Rows under the closed More settings are found too (P16-K5), and
      // the More row itself is not a search result.
      await tester.enterText(_searchField, 'integrity');
      await app.settle();
      expect(find.text('Database health'), findsOneWidget);
      expect(find.text('Reminders'), findsNothing);
      expect(find.byKey(const ValueKey('settings-more')), findsNothing);

      await tester.enterText(_searchField, 'energy');
      await app.settle();
      expect(find.text('Energy zones'), findsOneWidget);

      await tester.enterText(_searchField, 'licences');
      await app.settle();
      expect(find.text('About TaskFlow'), findsOneWidget);

      await tester.enterText(_searchField, 'hotkeys');
      await app.settle();
      expect(find.text('Keyboard shortcuts'), findsOneWidget);
      expect(find.text('Reminders'), findsNothing);
    });

    testWidgets('a search with no match says so and can be cleared',
        (tester) async {
      final app = await _pumpHub(tester);
      await tester.enterText(_searchField, 'zebra');
      await app.settle();
      expect(find.text('No setting matches "zebra"'), findsOneWidget);
      expect(find.text('Theme, accent and text size'), findsNothing);

      await tester.tap(find.text('Show all settings'));
      await app.settle();
      expect(find.text('No setting matches "zebra"'), findsNothing);
      expect(find.text('Theme, accent and text size'), findsOneWidget);
      expect(
        tester.widget<EditableText>(_searchField).controller.text,
        isEmpty,
      );
    });

    testWidgets('a found row opens, and keys alone reach it', (tester) async {
      final app = await _pumpHub(tester);
      await tester.enterText(_searchField, 'accent');
      await app.settle();
      // Tab from the search field to the single remaining row, then Enter.
      bool onRow() {
        final focused = FocusManager.instance.primaryFocus?.context;
        return focused != null &&
            focused.findAncestorWidgetOfExactType<InkWell>() != null &&
            focused.findAncestorWidgetOfExactType<SettingsScreen>() != null;
      }

      for (var i = 0; i < 8 && !onRow(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onRow(), isTrue, reason: 'the found row is reachable by Tab');
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      expect(_location(app), '/settings/$appearancePath');
    });

    testWidgets('whitespace alone is not a search', (tester) async {
      final app = await _pumpHub(tester);
      await tester.enterText(_searchField, '   ');
      await app.settle();
      expect(find.text('Notifications'), findsWidgets);
      expect(find.textContaining('No setting matches'), findsNothing);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final dark in [false, true]) {
        testWidgets(
            '360 wide, 2x text, ${platform.name}, ${dark ? 'dark' : 'light'}: '
            'no overflow', (tester) async {
          final app = await _pumpHub(
            tester,
            platform: platform,
            size: const Size(360, 700),
            textScale: 2,
            brightness: dark ? Brightness.dark : Brightness.light,
          );
          final list = find.byKey(const ValueKey(TfDestination.settings));
          expect(list, findsOneWidget);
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

  testWidgets('router location of the hub is /settings', (tester) async {
    final app = await _pumpHub(tester);
    expect(_location(app), '/settings');
    expect(app.container.read(appRouterProvider), isA<GoRouter>());
    await app.dispose();
  });
}
