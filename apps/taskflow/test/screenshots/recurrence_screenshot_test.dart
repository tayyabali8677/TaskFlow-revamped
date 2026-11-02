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
import 'package:taskflow/src/features/reminders/reminder_service_providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart' hide Tags;
import 'package:tf_domain/tf_domain.dart';

/// Review renders of the rule form, the rule list and occurrences in lists
/// (P1-T18, T19). Not a check. Set SHOT_DIR to where the PNGs go:
///
///   SHOT_DIR=/some/dir flutter test --tags screenshot --update-goldens \
///     test/screenshots/recurrence_screenshot_test.dart
final _now = DateTime(2026, 11, 2, 10, 30);
final _today = LocalDate(2026, 11, 2);
final _outDir =
    Platform.environment['SHOT_DIR'] ?? '../../docs/screenshots/p1-recurrence';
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

Future<void> _seed(ProviderContainer c) async {
  final tasks = c.read(taskRepositoryProvider);
  final rules = c.read(recurrenceRuleRepositoryProvider);
  final overrides = c.read(recurrenceOverrideRepositoryProvider);
  final projects = c.read(projectRepositoryProvider);
  LocalDate d(int o) => _today.addDays(o);

  final home = await projects.create(name: 'Home', colour: 'green');
  await tasks.create(
    title: 'Send invoice for phase one',
    dueDate: d(-2),
    priority: Priority.high,
  );
  await tasks.create(title: 'Review homepage copy', dueDate: d(0));

  Future<RecurrenceRuleEntry> s(
    String title,
    RecurrenceRule rule, {
    Priority priority = Priority.medium,
    String? projectId,
  }) =>
      rules.createWithTemplate(
        title: title,
        rule: rule,
        priority: priority,
        projectId: projectId,
      );

  final water = await s(
    'Water the plants',
    RecurrenceRule(frequency: Frequency.daily, startDate: d(-3)),
    projectId: home.id,
  );
  await s(
    'Team standup',
    RecurrenceRule(frequency: Frequency.weekdays, startDate: d(-60)),
    priority: Priority.high,
  );
  final rent = await s(
    'Pay rent',
    RecurrenceRule(
      frequency: Frequency.monthly,
      startDate: LocalDate(2026, 1, 31),
    ),
    priority: Priority.veryHigh,
  );
  final review = await s(
    'Weekly review',
    RecurrenceRule(frequency: Frequency.weekly, startDate: d(-1)),
  );
  final paused = await s(
    'Piano practice',
    RecurrenceRule(
      frequency: Frequency.custom,
      interval: 3,
      startDate: d(-9),
      end: RecurrenceEnd.afterOccurrences(12),
    ),
  );
  await s(
    'Finish the course',
    RecurrenceRule(
      frequency: Frequency.biweekly,
      startDate: d(-40),
      end: RecurrenceEnd.afterOccurrences(3),
    ),
  );
  await rules.pause(paused.id);

  // Water the plants: yesterday done, today moved to tomorrow with a note.
  await overrides.apply(
    water.id,
    d(-1),
    (c) => c.copyWith(status: const Value(TaskStatus.completed)),
  );
  await overrides.apply(
    water.id,
    d(0),
    (c) => c.copyWith(
      rescheduledTo: Value(d(1)),
      notes: const Value('Fertiliser this time'),
    ),
  );
  await overrides.apply(
    review.id,
    d(-1),
    (c) => c.copyWith(priority: const Value(Priority.high)),
  );
  await overrides.apply(
    rent.id,
    LocalDate(2026, 10, 31),
    (c) => c.copyWith(status: const Value(TaskStatus.completed)),
  );
}

Future<void> _pump(
  WidgetTester tester, {
  required TfPlatformKind platform,
  required Size size,
  required double ratio,
  required Brightness brightness,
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
      reminderServiceEnabledProvider.overrideWithValue(false),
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
    await _seed(container);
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
      size: android ? phone : desktop,
      ratio: android ? phoneRatio : 1,
      brightness: brightness,
      location: location,
    );
    if (after != null) await after(t);
    await _capture(t, name);
  }

  Future<void> tapText(WidgetTester t, String text, {bool last = false}) async {
    final f = find.text(text);
    await t.tap(last ? f.last : f.first);
    await _settle(t);
  }

  testWidgets(
      'desktop rules light',
      skip: skip != null,
      (t) => shot(t, 'desktop-rules-light', '/recurrence'));
  testWidgets(
      'desktop rules dark',
      skip: skip != null,
      (t) => shot(t, 'desktop-rules-dark', '/recurrence',
          brightness: Brightness.dark));
  testWidgets(
      'android rules',
      skip: skip != null,
      (t) => shot(t, 'android-rules', '/recurrence', android: true));
  testWidgets(
      'desktop rule form (monthly on the 31st)',
      skip: skip != null,
      (t) => shot(t, 'desktop-rule-form-light', '/recurrence',
          after: (t) => tapText(t, 'Pay rent')));
  testWidgets(
      'desktop rule form dark',
      skip: skip != null,
      (t) => shot(t, 'desktop-rule-form-dark', '/recurrence',
          brightness: Brightness.dark,
          after: (t) => tapText(t, 'Piano practice')));
  testWidgets(
      'desktop new rule form with errors',
      skip: skip != null,
      (t) => shot(t, 'desktop-rule-form-new', '/recurrence', after: (t) async {
            await tapText(t, 'New repeating task', last: true);
            await tapText(t, 'Every week', last: true);
            await tapText(t, 'Every N days', last: true);
            await t.enterText(find.byKey(const ValueKey('rule-interval')), '0');
            await tapText(t, 'Create');
          }));
  testWidgets(
      'android rule form',
      skip: skip != null,
      (t) => shot(t, 'android-rule-form', '/recurrence', android: true,
              after: (t) async {
            await tapText(t, 'Pay rent');
            await t.tap(find.byKey(const ValueKey('rule-preview-toggle')));
            await _settle(t);
          }));
  testWidgets(
      'desktop tasks list with occurrences',
      skip: skip != null,
      (t) => shot(t, 'desktop-tasks-occurrences', '/tasks'));
  testWidgets(
      'desktop tasks list dark',
      skip: skip != null,
      (t) => shot(t, 'desktop-tasks-occurrences-dark', '/tasks',
          brightness: Brightness.dark));
  testWidgets(
      'android tasks list with occurrences',
      skip: skip != null,
      (t) => shot(t, 'android-tasks-occurrences', '/tasks', android: true));
  testWidgets(
      'desktop today with occurrences',
      skip: skip != null,
      (t) => shot(t, 'desktop-today-occurrences', '/today'));
  testWidgets(
      'android occurrence menu',
      skip: skip != null,
      (t) => shot(t, 'android-occurrence-menu', '/tasks', android: true,
              after: (t) async {
            await t
                .tap(find.bySemanticsLabel('Actions for Team standup').first);
            await _settle(t);
          }));
  testWidgets(
      'desktop occurrence sheet',
      skip: skip != null,
      (t) => shot(t, 'desktop-occurrence-sheet', '/tasks',
          after: (t) => tapText(t, 'Team standup')));
}
