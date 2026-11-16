/// Shared setup of the ritual tests: mounting the hub, seeding what the steps
/// read, and finders.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart' hide today;
import 'package:taskflow/src/features/ritual/ritual_hub_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/monday_weeks.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

LocalDate get today => testToday;
LocalDate get yesterday => testToday.addDays(-1);
LocalDate get tomorrow => testToday.addDays(1);
LocalDate get monday => startOfWeek(testToday);

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

RitualRepository rituals(AppHarness h) =>
    h.container.read(ritualRepositoryProvider);
WeeklyReviewRepository reviews(AppHarness h) =>
    h.container.read(weeklyReviewRepositoryProvider);
TaskRepository tasksOf(AppHarness h) =>
    h.container.read(taskRepositoryProvider);

/// Marks the explainers as seen, so a test starts on the first step.
Future<void> skipExplainers(Seeder s) async {
  final store = await s.container.read(preferenceStoreProvider.future);
  for (final k in ['morning', 'evening', 'weekly']) {
    await store.set('ritual.explained.$k', '1');
  }
}

/// Tasks for the morning: one completed yesterday, one left open yesterday,
/// one due today and one overdue.
Future<void> seedMorning(Seeder s) async {
  final tasks = s.container.read(taskRepositoryProvider);
  final done = await tasks.create(title: 'Send the invoice');
  await tasks.update(
    done.id,
    status: const Value(TaskStatus.completed),
    completedAt: Value(DateTime(2026, 10, 31, 12).millisecondsSinceEpoch),
  );
  await tasks.create(title: 'Fix the footer', dueDate: yesterday);
  await tasks.create(title: 'Draft the proposal', dueDate: today);
  await tasks.create(title: 'Reply to Sam', dueDate: today.addDays(-2));
}

/// Tasks for the evening: one completed today, two open and due today.
Future<void> seedEvening(Seeder s) async {
  final tasks = s.container.read(taskRepositoryProvider);
  final done = await tasks.create(title: 'Pay the rent');
  await tasks.complete(done.id);
  await tasks.create(title: 'Call the plumber', dueDate: today);
  await tasks.create(title: 'Buy milk', dueDate: today);
}

Future<AppHarness> openRitual(
  WidgetTester tester, {
  RitualKind? kind,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2400),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder s)? seed,
  bool explained = true,
  List<Override> overrides = const [],
  DateTime? now,
  TaskFlowDatabase? db,
}) async {
  final h = await pumpApp(
    tester,
    home: RitualHubScreen(link: RitualRoute(kind: kind)),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [mondayWeeks, ...overrides],
    now: now,
    db: db,
    seed: (s) async {
      if (explained) await skipExplainers(s);
      if (seed != null) await seed(s);
    },
  );
  await waitLoaded(tester, h);
  return h;
}

/// Sections load on the real event loop; wait until none is a skeleton. A
/// skeleton animates for ever, so this pumps by time, not to settle.
Future<void> waitLoaded(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 40; i++) {
    await h.settle();
    await tester.pump(const Duration(milliseconds: 100));
    if (find.byType(TfSkeleton).evaluate().isEmpty) break;
  }
  if (find.byType(TfSkeleton).evaluate().isEmpty) await tester.pumpAndSettle();
}

/// Taps [label] and lets whatever it opens load.
Future<void> tapText(WidgetTester tester, AppHarness h, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pump();
  await waitLoaded(tester, h);
}

Finder get textArea => find.descendant(
      of: find.byType(TfTextArea),
      matching: find.byType(EditableText),
    );

Future<void> typeIn(WidgetTester tester, String text, {int index = 0}) async {
  await tester.enterText(textArea.at(index), text);
  await tester.pump();
}

Finder stepOf(int n, int of) => find.text('Step $n of $of');

Finder iconButton(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );
