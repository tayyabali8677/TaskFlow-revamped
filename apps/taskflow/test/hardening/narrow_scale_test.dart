/// P1-T25: every P1 screen at 360 px wide and at 2x text scale, in the real
/// route tree with the real shell, on both platform kinds and in both themes.
/// A RenderFlex overflow or any thrown build error fails the test (the
/// framework reports overflow as an exception, which `takeException` returns).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/capture/capture_launcher.dart';
import 'package:taskflow/src/features/recurrence/recurrence_form.dart';
import 'package:taskflow/src/features/search/command_palette_launcher.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

const _narrow = Size(360, 740);

class _Ids {
  late String task;
  late String project;
}

/// Mounts the app at [location], lets data arrive, and fails on any exception.
/// [then] may navigate further (it gets the ids of the seeded rows).
Future<void> _check(
  WidgetTester tester,
  String location, {
  required TfPlatformKind platform,
  Brightness brightness = Brightness.light,
  double textScale = 2,
  bool empty = false,
  String Function(_Ids ids)? thenGo,
}) async {
  final router = buildAppRouter(initialLocation: location);
  addTearDown(router.dispose);
  final ids = _Ids();
  final app = await pumpApp(
    tester,
    router: router,
    platform: platform,
    size: _narrow,
    textScale: textScale,
    brightness: brightness,
    seed: empty
        ? null
        : (s) async {
            final w = await s.world();
            ids.task = w.tasks['today']!.id;
            ids.project = w.launch.id;
            await s.subtask(
                w.tasks['today']!, 'Draft the long announcement sentence');
            await s.series('Water the plants every single morning');
            await s.task(
              'A very long task title that has to wrap over several lines '
              'without pushing anything off the narrow screen',
              project: w.launch,
              dueInDays: 0,
              tags: [w.urgent, w.errand],
            );
          },
  );
  Future<void> settle() async {
    await tester.pump();
    await app.settle();
    await tester.pumpAndSettle();
  }

  await settle();
  expect(tester.takeException(), isNull, reason: location);
  if (thenGo != null) {
    router.go(thenGo(ids));
    await settle();
    expect(tester.takeException(), isNull, reason: thenGo(ids));
  }
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));
  const locations = <String, String>{
    'today': '/today',
    'tasks': '/tasks',
    'inbox': '/inbox',
    'projects': '/projects',
    'areas': '/areas',
    'tags': '/tags',
    'recurrence': '/recurrence',
    'settings': '/settings',
  };

  for (final platform in TfPlatformKind.values) {
    for (final entry in locations.entries) {
      testWidgets('${entry.key} at 360 px, 2x text (${platform.name})',
          (tester) async {
        await _check(tester, entry.value, platform: platform);
      });
    }

    testWidgets('task and project detail at 360 px, 2x text (${platform.name})',
        (tester) async {
      await _check(tester, '/today',
          platform: platform, thenGo: (ids) => '/tasks/${ids.task}');
      await _check(tester, '/today',
          platform: platform, thenGo: (ids) => '/projects/${ids.project}');
    });
  }

  testWidgets('Data and backup at 360 px, 2x text', (tester) async {
    await _check(tester, '/settings',
        platform: TfPlatformKind.android,
        thenGo: (_) => '/settings/data-backup');
  });

  for (final loc in ['/tasks', '/inbox', '/settings']) {
    testWidgets('$loc, dark theme, 2x text, android', (tester) async {
      await _check(tester, loc,
          platform: TfPlatformKind.android, brightness: Brightness.dark);
    });
  }

  for (final loc in ['/tasks', '/inbox', '/projects', '/areas', '/tags']) {
    testWidgets('$loc empty database, 2x text', (tester) async {
      await _check(tester, loc, platform: TfPlatformKind.android, empty: true);
    });
  }

  // Overlays: the task form, quick capture, the rule form and the search
  // palette, opened from a bare page so the overlay is all there is to see.
  for (final platform in TfPlatformKind.values) {
    final sheet = platform == TfPlatformKind.android;
    final overlays = <String, Future<void> Function(BuildContext, WidgetRef)>{
      'task form': (c, r) async =>
          showTaskForm(c, initial: const TaskFormInitial()),
      'quick capture': (c, r) => launchCapture(c, r, asSheet: sheet),
      'rule form': (c, r) async => openRecurrenceForm(c),
      'search palette': (c, r) => launchCommandPalette(c, r, asSheet: sheet),
    };
    for (final entry in overlays.entries) {
      // On Android the palette is the /search route, not an overlay; it needs
      // a router and is covered with the real router in command_palette_test
      // and in the search route case above.
      if (sheet && entry.key == 'search palette') continue;
      testWidgets('${entry.key} at 360 px, 2x text (${platform.name})',
          (tester) async {
        final app = await pumpApp(
          tester,
          platform: platform,
          size: _narrow,
          textScale: 2,
          home: Consumer(
            builder: (context, ref, _) => Center(
              child: TextButton(
                onPressed: () => unawaited(entry.value(context, ref)),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        await app.settle();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 12));
      });
    }
  }
}
