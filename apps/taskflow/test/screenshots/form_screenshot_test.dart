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
import 'dart:async';
import 'package:taskflow/src/app.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_providers.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart' hide Tags;
import 'package:tf_domain/tf_domain.dart';

/// Screenshot harness for visual review. Not a check: it rewrites the PNGs in
/// docs/screenshots/p1-form. Run from apps/taskflow:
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

/// docs/screenshots/p1-form, relative to apps/taskflow (the test working directory).
const _outDir = '../../docs/screenshots/p1-form';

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
  final container = _container = ProviderContainer(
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
    if (seed) await _seed(container);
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

late ProviderContainer _container;
String? _taskId;

Future<void> _seed(ProviderContainer c) async {
  final areas = c.read(areaRepositoryProvider);
  final projects = c.read(projectRepositoryProvider);
  final tags = c.read(tagRepositoryProvider);
  final work = await areas.create(name: 'Work');
  final launch =
      await projects.create(areaId: work.id, name: 'Website Relaunch');
  await projects.create(areaId: work.id, name: 'Q4 Planning');
  final urgent = await tags.create(name: 'urgent');
  final q2 = await tags.create(name: 'Q2');
  final bundle = await c.read(taskSaveCoordinatorProvider).create(
        TaskDraft(
          title: 'Prepare investor update',
          notes:
              'Pull the latest numbers and check them with finance before Friday.',
          projectId: launch.id,
          priority: Priority.high,
          status: TaskStatus.inProgress,
          dueDate: LocalDate(2026, 11, 6),
          dueTimeMinute: 17 * 60,
          startDate: LocalDate(2026, 11, 2),
          estimateMinutes: 120,
          tagIds: {urgent.id, q2.id},
          subtasks: const [
            SubtaskDraft(title: 'Collect latest financial data', done: true),
            SubtaskDraft(title: 'Review with team'),
          ],
          reminders: const [
            ReminderDraft(mode: ReminderMode.beforeDue, offsetMinutes: 1440),
          ],
        ),
      );
  _taskId = bundle.task.id;
}

BuildContext _overlayContext() =>
    _container.read(appNavigatorKeyProvider).currentState!.overlay!.context;

void main() {
  final skip = autoUpdateGoldenFiles ? null : 'run with --update-goldens';
  setUpAll(() async {
    if (skip == null) await _loadFonts();
  });

  const desktop = Size(1440, 900);
  const phone = Size(412, 915);
  const phoneRatio = 2.625;

  Future<void> shot(
    WidgetTester tester,
    String name, {
    required TfPlatformKind platform,
    Brightness brightness = Brightness.light,
    required Future<void> Function() open,
    Future<void> Function()? after,
  }) async {
    final isPhone = platform == TfPlatformKind.android;
    await _pump(
      tester,
      platform: platform,
      size: isPhone ? phone : desktop,
      ratio: isPhone ? phoneRatio : 1,
      brightness: brightness,
      seed: true,
    );
    unawaited(open());
    await _settle(tester);
    if (after != null) {
      await after();
      await _settle(tester);
    }
    await _capture(tester, name);
  }

  Future<void> openForm({String? id, TaskFormInitial? initial}) async {
    await showTaskForm(_overlayContext(),
        taskId: id, initial: initial ?? const TaskFormInitial());
  }

  Future<void> openCapture(bool sheet) => _container
      .read(captureLauncherProvider)
      .open(_overlayContext(), CaptureRequest(asSheet: sheet));

  for (final b in Brightness.values) {
    testWidgets('form desktop edit ${b.name}', skip: skip != null, (t) async {
      await shot(t, 'form-desktop-edit-${b.name}',
          platform: TfPlatformKind.desktop,
          brightness: b,
          open: () => openForm(id: _taskId));
    });
  }
  testWidgets('form desktop new', skip: skip != null, (t) async {
    await shot(t, 'form-desktop-new',
        platform: TfPlatformKind.desktop, open: () => openForm());
  });
  testWidgets('form desktop errors', skip: skip != null, (t) async {
    await shot(t, 'form-desktop-errors',
        platform: TfPlatformKind.desktop,
        open: () => openForm(
              initial: TaskFormInitial(
                title: 'Draft',
                dueDate: LocalDate(2026, 11, 3),
                startDate: LocalDate(2026, 11, 8),
              ),
            ),
        after: () async {
          await t.enterText(find.byKey(const ValueKey('task-title')), '');
          await t.pump();
          await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          await t.sendKeyEvent(LogicalKeyboardKey.enter);
          await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        });
  });
  testWidgets('form android edit', skip: skip != null, (t) async {
    await shot(t, 'form-android-edit',
        platform: TfPlatformKind.android, open: () => openForm(id: _taskId));
  });
  testWidgets('form android new dark', skip: skip != null, (t) async {
    await shot(t, 'form-android-new-dark',
        platform: TfPlatformKind.android,
        brightness: Brightness.dark,
        open: () => openForm());
  });
  testWidgets('capture desktop', skip: skip != null, (t) async {
    await shot(t, 'capture-desktop',
        platform: TfPlatformKind.desktop,
        open: () => openCapture(false),
        after: () async {
          await t.enterText(find.byKey(const ValueKey('capture-title')),
              'Submit quarterly report');
          await t.tap(find.byKey(const ValueKey('capture-due-tomorrow')));
        });
  });
  testWidgets('capture android', skip: skip != null, (t) async {
    await shot(t, 'capture-android',
        platform: TfPlatformKind.android,
        open: () => openCapture(true),
        after: () async {
          await t.enterText(find.byKey(const ValueKey('capture-title')),
              'Submit quarterly report');
          await t.tap(find.byKey(const ValueKey('capture-due-today')));
        });
  });
}
