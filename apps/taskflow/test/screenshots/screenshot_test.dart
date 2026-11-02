@Tags(['screenshot'])
library;

import 'dart:io';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'dart:ui' as ui;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/app.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart' hide Tags;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

/// Screenshot harness for visual review. Not a check: it rewrites the PNGs in
/// docs/screenshots/p0. Run from apps/taskflow:
///
///   flutter test --tags screenshot --update-goldens test/screenshots
///
/// It pumps the real [TaskFlowApp] (real router, shell and Today screen) on an
/// in-memory database seeded through the real repositories, with the clock
/// fixed at 2026-11-01 10:30 (Asia/Karachi wall time). Images are rendered
/// with `toImage` and written directly, so the output does not depend on a
/// golden comparator.
final _now = DateTime(2026, 11, 1, 10, 30);
final _today = LocalDate(2026, 11, 1);

/// docs/screenshots/p0, relative to apps/taskflow (the test working directory).
const _outDir = '../../docs/screenshots/p0';

final _repaintKey = GlobalKey();

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  const fonts = '../../packages/tf_ui/fonts';
  for (final prefix in ['', 'packages/tf_ui/']) {
    await _loadFont('${prefix}Inter', ['$fonts/Inter.ttf']);
    await _loadFont(
      '${prefix}Tinos',
      ['$fonts/Tinos-Regular.ttf', '$fonts/Tinos-Bold.ttf'],
    );
  }
  final config = File('.dart_tool/package_config.json').readAsStringSync();
  final match = RegExp(
    r'"name": "material_symbols_icons",\s*"rootUri": "([^"]+)"',
  ).firstMatch(config)!;
  final root = Uri.parse(match.group(1)!).toFilePath();
  final symbols = '$root/lib/fonts/MaterialSymbolsOutlined.ttf';
  await _loadFont('MaterialSymbolsOutlined', [symbols]);
  await _loadFont('packages/material_symbols_icons/MaterialSymbolsOutlined', [
    symbols,
  ]);
}

Future<void> _seed(
  TaskRepository tasks,
  AreaRepository areas,
  ProjectRepository projects,
) async {
  LocalDate d(int offset) {
    final x = DateTime(2026, 11, 1 + offset);
    return LocalDate(x.year, x.month, x.day);
  }

  final work = await areas.create(name: 'Work', position: 0);
  final home = await areas.create(name: 'Home', position: 1);
  final health = await areas.create(name: 'Health', position: 2);
  final budget = await projects.create(
    areaId: work.id,
    name: 'Q4 Planning',
    position: 0,
  );
  final launch = await projects.create(
    areaId: work.id,
    name: 'Website Relaunch',
    position: 1,
  );
  final move = await projects.create(
    areaId: home.id,
    name: 'Apartment Move',
    position: 2,
  );
  final admin = await projects.create(
    areaId: home.id,
    name: 'Household Admin',
    position: 3,
  );
  final fit = await projects.create(
    areaId: health.id,
    name: 'Marathon Training',
    position: 4,
  );

  Future<void> t(
    String title,
    String? project,
    int? due,
    Priority p, {
    bool done = false,
    TaskStatus status = TaskStatus.notStarted,
  }) async {
    final row = await tasks.create(
      title: title,
      projectId: project,
      dueDate: due == null ? null : d(due),
      priority: p,
      status: status,
    );
    if (done) await tasks.setStatus(row.id, TaskStatus.completed);
  }

  // Overdue.
  await t('Renew car insurance', admin.id, -6, Priority.veryHigh);
  await t('Send invoice to Northwind', budget.id, -3, Priority.high);
  await t('Book dentist appointment', null, -1, Priority.medium);
  await t('Reply to landlord about deposit', move.id, -2, Priority.high);
  // Due today.
  await t('Draft Q4 budget review', budget.id, 0, Priority.veryHigh);
  await t(
    'Review homepage copy with Sana',
    launch.id,
    0,
    Priority.high,
    status: TaskStatus.inProgress,
  );
  await t('Pay electricity bill', admin.id, 0, Priority.medium);
  await t('Long run, 14 km easy pace', fit.id, 0, Priority.low);
  await t('Pack kitchen boxes', move.id, 0, Priority.low);
  await t('Call the bank about the card limit', null, 0, Priority.medium);
  // Completed.
  await t('Submit expense report', budget.id, 0, Priority.medium, done: true);
  await t(
    'Confirm moving truck booking',
    move.id,
    -1,
    Priority.high,
    done: true,
  );
  await t(
    'Update team on launch timeline',
    launch.id,
    -2,
    Priority.medium,
    done: true,
  );
  // Future.
  await t('Prepare board slides', budget.id, 1, Priority.high);
  await t('Order new running shoes', fit.id, 2, Priority.low);
  await t('QA checklist for staging site', launch.id, 3, Priority.medium);
  await t('Schedule annual health check-up', null, 5, Priority.medium);
  await t('Renew passport', admin.id, 9, Priority.high);
  await t('Plan weekend hike', null, 6, Priority.veryLow);
  await t('Hand back old apartment keys', move.id, 12, Priority.medium);
  await t('Write launch announcement', launch.id, 8, Priority.high);
  await t('Interval training, 6 x 800 m', fit.id, 4, Priority.medium);
  await t(
      'Cancel unused streaming subscription', admin.id, 14, Priority.veryLow);
  // No date.
  await t('Research standing desks', null, null, Priority.veryLow);
  await t('Organise photo archive', null, null, Priority.low);
}

Future<void> _pump(
  WidgetTester tester, {
  required TfPlatformKind platform,
  required Size size,
  required double ratio,
  required Brightness brightness,
  required bool seed,
  String location = '/today',
}) async {
  tester.view.physicalSize = size * ratio;
  tester.view.devicePixelRatio = ratio;
  tester.platformDispatcher.platformBrightnessTestValue = brightness;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });

  final db = TaskFlowDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final container = ProviderContainer(
    overrides: [
      platformKindProvider.overrideWithValue(platform),
      notificationSchedulerProvider.overrideWithValue(
        FakeNotificationScheduler(),
      ),
      databaseProvider.overrideWith((ref) async => db),
      clockProvider.overrideWithValue(() => _now),
      todayProvider.overrideWithValue(_today),
      syncContextProvider.overrideWith((ref) async {
        final id = await ref.watch(deviceProvider.future);
        return SyncContext(
          deviceId: id,
          wallClock: () => _now.millisecondsSinceEpoch,
        );
      }),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    container.dispose();
  });

  await tester.runAsync(() async {
    await container.read(syncContextProvider.future);
    if (seed) {
      await _seed(
        container.read(taskRepositoryProvider),
        container.read(areaRepositoryProvider),
        container.read(projectRepositoryProvider),
      );
    }
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: _repaintKey, child: const TaskFlowApp()),
    ),
  );
  await _settle(tester);
  if (location != '/today') {
    container.read(appRouterProvider).go(location);
    await _settle(tester);
  }
}

/// Lets Drift's timer-driven streams deliver, then rebuilds.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _capture(WidgetTester tester, String name) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_repaintKey),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(
      pixelRatio: tester.view.devicePixelRatio,
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$_outDir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  // Only `--update-goldens` regenerates the PNGs; a plain run skips.
  final skip = autoUpdateGoldenFiles ? null : 'run with --update-goldens';
  setUpAll(() async {
    if (skip == null) await _loadFonts();
  });

  const desktop = Size(1440, 900);
  const phone = Size(412, 915);
  const phoneRatio = 2.625;

  Future<void> desktopShot(
    WidgetTester tester,
    String name, {
    Brightness brightness = Brightness.light,
    String location = '/today',
    bool seed = true,
    bool collapse = false,
    Future<void> Function(WidgetTester tester)? act,
  }) async {
    // The test binding themes as Android; a desktop shot must look desktop.
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    await _pump(
      tester,
      platform: TfPlatformKind.desktop,
      size: desktop,
      ratio: 1,
      brightness: brightness,
      seed: seed,
      location: location,
    );
    if (collapse) {
      await tester.tap(find.byKey(const ValueKey('sidebar-toggle')));
      await _settle(tester);
    }
    if (act != null) await act(tester);
    await _capture(tester, name);
    debugDefaultTargetPlatformOverride = null;
  }

  Future<void> phoneShot(
    WidgetTester tester,
    String name, {
    Brightness brightness = Brightness.light,
    bool openMore = false,
    bool seed = true,
    String location = '/today',
    Future<void> Function(WidgetTester tester)? act,
  }) async {
    await _pump(
      tester,
      platform: TfPlatformKind.android,
      size: phone,
      ratio: phoneRatio,
      brightness: brightness,
      seed: seed,
      location: location,
    );
    if (act != null) await act(tester);
    if (openMore) {
      await tester.tap(find.byKey(const ValueKey('bottom-more')));
      await _settle(tester);
    }
    await _capture(tester, name);
  }

  testWidgets(
      'desktop today light',
      skip: skip != null,
      (t) => desktopShot(t, 'desktop-today-light'));
  testWidgets(
    'desktop today dark',
    skip: skip != null,
    (t) => desktopShot(t, 'desktop-today-dark', brightness: Brightness.dark),
  );
  testWidgets(
    'desktop today sidebar collapsed',
    skip: skip != null,
    (t) => desktopShot(t, 'desktop-today-collapsed', collapse: true),
  );
  testWidgets(
    'desktop settings',
    skip: skip != null,
    (t) => desktopShot(t, 'desktop-settings', location: '/settings'),
  );
  testWidgets(
    'desktop today empty',
    skip: skip != null,
    (t) => desktopShot(t, 'desktop-today-empty', seed: false),
  );
  testWidgets(
      'android today light',
      skip: skip != null,
      (t) => phoneShot(t, 'android-today-light'));
  testWidgets(
    'android today dark',
    skip: skip != null,
    (t) => phoneShot(t, 'android-today-dark', brightness: Brightness.dark),
  );
  testWidgets(
    'android more sheet',
    skip: skip != null,
    (t) => phoneShot(t, 'android-more-sheet', openMore: true),
  );
  testWidgets(
    'android today empty',
    skip: skip != null,
    (t) => phoneShot(t, 'android-today-empty', seed: false),
  );

  // ── Tasks workspace (P1-T09, T14) ──
  const p1 = '../p1/';
  Future<void> ctrlClick(WidgetTester t, String title) async {
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.tap(find.text(title));
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(t);
  }

  Future<void> allTab(WidgetTester t) async {
    await t.tap(find.descendant(
      of: find.byType(TfTabs),
      matching: find.textContaining('All'),
    ));
    await _settle(t);
  }

  testWidgets(
    'desktop tasks light',
    skip: skip != null,
    (t) => desktopShot(t, '${p1}tasks-desktop-light', location: '/tasks'),
  );
  testWidgets(
    'desktop tasks dark',
    skip: skip != null,
    (t) => desktopShot(
      t,
      '${p1}tasks-desktop-dark',
      location: '/tasks',
      brightness: Brightness.dark,
    ),
  );
  testWidgets(
    'desktop tasks all grouped',
    skip: skip != null,
    (t) => desktopShot(
      t,
      '${p1}tasks-desktop-grouped',
      location: '/tasks',
      act: (t) async {
        await allTab(t);
        await t.tap(find.text('Group: None'));
        await t.pumpAndSettle();
        await t.tap(find.text('Project').last);
        await _settle(t);
      },
    ),
  );
  testWidgets(
    'desktop tasks selection',
    skip: skip != null,
    (t) => desktopShot(
      t,
      '${p1}tasks-desktop-selection',
      location: '/tasks',
      act: (t) async {
        await ctrlClick(t, 'Draft Q4 budget review');
        await ctrlClick(t, 'Pay electricity bill');
      },
    ),
  );
  testWidgets(
    'desktop tasks empty',
    skip: skip != null,
    (t) => desktopShot(
      t,
      '${p1}tasks-desktop-empty',
      location: '/tasks',
      seed: false,
    ),
  );
  testWidgets(
    'android tasks light',
    skip: skip != null,
    (t) => phoneShot(t, '${p1}tasks-android-light', location: '/tasks'),
  );
  testWidgets(
    'android tasks selection',
    skip: skip != null,
    (t) => phoneShot(
      t,
      '${p1}tasks-android-selection',
      location: '/tasks',
      act: (t) async {
        await t.longPress(find.text('Draft Q4 budget review'));
        await _settle(t);
      },
    ),
  );
  testWidgets(
    'android tasks dark',
    skip: skip != null,
    (t) => phoneShot(
      t,
      '${p1}tasks-android-dark',
      location: '/tasks',
      brightness: Brightness.dark,
    ),
  );
}
