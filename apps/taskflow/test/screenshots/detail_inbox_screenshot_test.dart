@Tags(['screenshot'])
library;

import 'dart:io';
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

/// Review renders of the task detail and the Inbox (P1-T10, P1-T13).
/// Not a check. Set SHOT_DIR to where the PNGs go:
///
///   SHOT_DIR=/some/dir flutter test --tags screenshot --update-goldens \
///     test/screenshots/detail_inbox_screenshot_test.dart
final _now = DateTime(2026, 11, 1, 10, 30);
final _today = LocalDate(2026, 11, 1);
final _outDir = Platform.environment['SHOT_DIR'] ?? '../../docs/screenshots/p1';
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

String? _taskId;
ProviderContainer? _container;

/// Unmounts the app and disposes the providers inside the test body, so no
/// stream-cleanup or reminder timer is left pending.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  _container?.dispose();
  _container = null;
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> _seed(ProviderContainer c) async {
  final areas = c.read(areaRepositoryProvider);
  final projects = c.read(projectRepositoryProvider);
  final tasks = c.read(taskRepositoryProvider);
  final tags = c.read(tagRepositoryProvider);
  final links = c.read(taskTagRepositoryProvider);
  final subs = c.read(subtaskRepositoryProvider);
  final reminders = c.read(reminderRepositoryProvider);
  LocalDate d(int o) => _today.addDays(o);

  final work = await areas.create(name: 'Work', colour: 'blue', position: 0);
  final launch = await projects.create(
      name: 'Website relaunch', areaId: work.id, colour: 'blue', position: 1);
  await projects.create(
      name: 'Q4 planning', areaId: work.id, colour: 'navy', position: 2);
  await projects.create(name: 'Reading list', colour: 'slate', position: 3);
  final urgent = await tags.create(name: 'urgent', colour: 'red');
  final design = await tags.create(name: 'design', colour: 'purple');

  final t = await tasks.create(
      title: 'Design the new pricing page',
      projectId: launch.id,
      dueDate: d(3),
      startDate: d(-2),
      priority: Priority.high,
      status: TaskStatus.inProgress,
      estimateMinutes: 150,
      isPinned: true,
      notes:
          'Three tiers, annual toggle, and a comparison table.\nCheck the copy with finance before it goes to review.');
  _taskId = t.id;
  await links.setTagsForTask(t.id, {urgent.id, design.id});
  var i = 0;
  for (final (title, done) in [
    ('Sketch the three tiers', true),
    ('Annual and monthly toggle', true),
    ('Comparison table', false),
    ('Review with finance', false),
  ]) {
    final s = await subs.create(taskId: t.id, title: title, position: i++);
    if (done) await subs.toggle(s.id);
  }
  await reminders.setForTask(t.id, [
    ReminderSpec(id: 'r1', taskId: t.id, mode: ReminderMode.atDue),
    ReminderSpec(
        id: 'r2',
        taskId: t.id,
        mode: ReminderMode.beforeDue,
        offsetMinutes: 1440),
  ]);
  await tasks.create(
      title: 'Send invoice for phase one',
      projectId: launch.id,
      dueDate: d(-3),
      priority: Priority.high);
  await tasks.create(
      title: 'Review homepage copy',
      projectId: launch.id,
      dueDate: d(0),
      priority: Priority.veryHigh);
  await tasks.create(title: 'Write release notes', dueDate: d(1));

  // The Inbox: undated, unfiled.
  for (final title in [
    'Call the bank about the card',
    'Book dentist',
    'Ideas for the offsite',
    'Renew passport',
    'Reply to Sam about the lease',
    'Look into a standing desk',
  ]) {
    await tasks.create(title: title);
  }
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
  _container = container;

  await tester.runAsync(() async {
    await container.read(syncContextProvider.future);
    if (seed) {
      await _seed(container);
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
    container
        .read(appRouterProvider)
        .go(location.replaceAll('__ID__', _taskId ?? ''));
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
  final skip = autoUpdateGoldenFiles ? null : 'run with --update-goldens';
  setUpAll(() async {
    if (skip == null) await _loadFonts();
  });
  const desktop = Size(1440, 900);
  const phone = Size(412, 915);
  const phoneRatio = 2.625;

  Future<void> shot(
    WidgetTester t,
    String name,
    String location, {
    bool android = false,
    Brightness brightness = Brightness.light,
    Future<void> Function(WidgetTester t)? after,
  }) async {
    await _pump(
      t,
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
      size: android
          ? phone
          : (location.startsWith('/tasks/') ? const Size(1440, 1500) : desktop),
      ratio: android ? phoneRatio : 1,
      brightness: brightness,
      seed: true,
      location: location,
    );
    if (after != null) await after(t);
    await _capture(t, name);
    await _unmount(t);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.tap(find.text(text).first);
    await _settle(t);
  }

  testWidgets(
      'desktop task detail light',
      skip: skip != null,
      (t) => shot(t, 'desktop-task-detail-light', '/tasks/__ID__'));
  testWidgets(
      'desktop task detail dark',
      skip: skip != null,
      (t) => shot(t, 'desktop-task-detail-dark', '/tasks/__ID__',
          brightness: Brightness.dark));
  testWidgets(
      'android task detail',
      skip: skip != null,
      (t) => shot(t, 'android-task-detail', '/tasks/__ID__', android: true));
  testWidgets(
      'desktop inbox light',
      skip: skip != null,
      (t) => shot(t, 'desktop-inbox-light', '/inbox'));
  testWidgets(
      'desktop inbox dark',
      skip: skip != null,
      (t) =>
          shot(t, 'desktop-inbox-dark', '/inbox', brightness: Brightness.dark));
  testWidgets(
      'android inbox',
      skip: skip != null,
      (t) => shot(t, 'android-inbox', '/inbox', android: true));
  testWidgets(
      'android inbox triage sheet',
      skip: skip != null,
      (t) => shot(t, 'android-inbox-triage', '/inbox',
          android: true, after: (t) => tapText(t, 'Book dentist')));
}
