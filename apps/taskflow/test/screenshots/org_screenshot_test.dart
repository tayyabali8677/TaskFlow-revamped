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

/// Review renders of Projects, project detail, Areas and Tags (P1-T15..T17).
/// Not a check. Set SHOT_DIR to where the PNGs go:
///
///   SHOT_DIR=/some/dir flutter test --tags screenshot --update-goldens \
///     test/screenshots/org_screenshot_test.dart
final _now = DateTime(2026, 11, 1, 10, 30);
final _today = LocalDate(2026, 11, 1);
final _outDir = Platform.environment['SHOT_DIR'] ?? '../../docs/screenshots/p1';
final _repaintKey = GlobalKey();

String? _projectId;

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
  final areas = c.read(areaRepositoryProvider);
  final projects = c.read(projectRepositoryProvider);
  final tasks = c.read(taskRepositoryProvider);
  final tags = c.read(tagRepositoryProvider);
  final links = c.read(taskTagRepositoryProvider);
  LocalDate d(int o) => _today.addDays(o);

  final work = await areas.create(
      name: 'Work',
      colour: 'blue',
      description: 'Client and team projects',
      position: 0);
  final home = await areas.create(name: 'Home', colour: 'green', position: 1);
  final health =
      await areas.create(name: 'Health', colour: 'copper', position: 2);
  await areas.create(name: 'Learning', colour: 'purple', position: 3);

  Future<ProjectRow> p(String name, AreaRow? a,
          {String? icon,
          String? colour,
          String? description,
          ProjectStatus status = ProjectStatus.active,
          int pos = 0}) =>
      projects.create(
          name: name,
          areaId: a?.id,
          icon: icon,
          colour: colour,
          description: description,
          status: status,
          position: pos);
  final launch = await p('Website relaunch', work,
      icon: 'bolt',
      colour: 'blue',
      description: 'New marketing site with the redesigned pricing page.',
      pos: 1);
  _projectId = launch.id;
  await p('Q4 planning', work,
      icon: 'calendar_month',
      colour: 'navy',
      description: 'Budget, hiring and the roadmap for next quarter.',
      pos: 2);
  await p('Client onboarding', work,
      icon: 'checklist',
      colour: 'purple',
      status: ProjectStatus.paused,
      pos: 3);
  await p('Apartment move', home,
      icon: 'folder',
      colour: 'green',
      description: 'Boxes, keys and the new lease.',
      pos: 4);
  await p('Household admin', home, icon: 'list_alt', colour: 'amber', pos: 5);
  await p('Marathon training', health,
      icon: 'directions_run',
      colour: 'copper',
      description: 'Sixteen weeks to the October race.',
      pos: 6);
  await p('Reading list', null, icon: 'menu_book', colour: 'slate', pos: 7);
  await p('Old tax return', home, status: ProjectStatus.archived, pos: 8);

  Future<void> t(String title, ProjectRow pr, int? due, Priority pri,
      {bool done = false, TaskStatus status = TaskStatus.notStarted}) async {
    final row = await tasks.create(
        title: title,
        projectId: pr.id,
        dueDate: due == null ? null : d(due),
        priority: pri,
        status: status);
    if (done) await tasks.setStatus(row.id, TaskStatus.completed);
  }

  await t('Send invoice for phase one', launch, -3, Priority.high);
  await t('Review homepage copy', launch, 0, Priority.veryHigh);
  await t('Write release notes', launch, 1, Priority.medium);
  await t('QA checklist for staging', launch, 4, Priority.medium);
  await t('Confirm hosting plan', launch, null, Priority.low);
  await t('Sign off the design', launch, -5, Priority.medium, done: true);
  await t('Pick a CMS', launch, -9, Priority.medium, done: true);

  final all = await projects.watchAll().first;
  for (final pr in all) {
    if (pr.id == launch.id) continue;
    await t('First task of ${pr.name}', pr, 2, Priority.medium);
  }

  final urgent = await tags.create(name: 'urgent', colour: 'red');
  final errand = await tags.create(name: 'errand', colour: 'green');
  await tags.create(name: 'waiting', colour: 'amber');
  await tags.create(name: 'ideas');
  await tags.create(name: 'كتاب خانه', colour: 'purple');
  final open = await tasks.listForProject(launch.id);
  await links.setTagsForTask(open[0].id, {urgent.id});
  await links.setTagsForTask(open[1].id, {urgent.id, errand.id});
  await links.setTagsForTask(open[2].id, {errand.id});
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
        .go(location.replaceAll('__ID__', _projectId ?? ''));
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
    bool detail = false,
  }) async {
    await _pump(
      t,
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
      size: android ? phone : desktop,
      ratio: android ? phoneRatio : 1,
      brightness: brightness,
      seed: true,
      location: detail ? '/projects/__ID__' : location,
    );
    if (after != null) await after(t);
    await _capture(t, name);
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.tap(find.text(text).first);
    await _settle(t);
  }

  for (final (name, loc) in [
    ('projects', '/projects'),
    ('areas', '/areas'),
    ('tags', '/tags'),
  ]) {
    testWidgets(
        'desktop $name light',
        skip: skip != null,
        (t) => shot(t, 'desktop-$name-light', loc));
    testWidgets(
        'desktop $name dark',
        skip: skip != null,
        (t) => shot(t, 'desktop-$name-dark', loc, brightness: Brightness.dark));
    testWidgets(
        'android $name',
        skip: skip != null,
        (t) => shot(t, 'android-$name', loc, android: true));
  }
  testWidgets(
      'desktop project detail',
      skip: skip != null,
      (t) => shot(t, 'desktop-project-detail', '', detail: true));
  testWidgets(
      'android project detail',
      skip: skip != null,
      (t) =>
          shot(t, 'android-project-detail', '', detail: true, android: true));
  testWidgets(
      'desktop projects list layout',
      skip: skip != null,
      (t) => shot(t, 'desktop-projects-list', '/projects',
          after: (t) => tapText(t, 'List')));
  testWidgets(
      'desktop project form',
      skip: skip != null,
      (t) => shot(t, 'desktop-project-form', '/projects',
          after: (t) => tapText(t, 'Add project')));
  testWidgets(
      'android project form',
      skip: skip != null,
      (t) => shot(t, 'android-project-form', '/projects',
          android: true, after: (t) => tapText(t, 'Add project')));
  testWidgets(
      'desktop area delete',
      skip: skip != null,
      (t) => shot(t, 'desktop-area-delete', '/areas', after: (t) async {
            await t.tap(find.bySemanticsLabel('Actions for Work'));
            await _settle(t);
            await tapText(t, 'Delete area');
          }));
  testWidgets(
      'desktop tag merge',
      skip: skip != null,
      (t) => shot(t, 'desktop-tag-merge', '/tags', after: (t) async {
            await t.tap(find.bySemanticsLabel('Actions for errand'));
            await _settle(t);
            await tapText(t, 'Merge into another tag');
            await tapText(t, 'Choose a tag');
            await t.tap(find.textContaining('urgent (').last);
            await _settle(t);
          }));
}
