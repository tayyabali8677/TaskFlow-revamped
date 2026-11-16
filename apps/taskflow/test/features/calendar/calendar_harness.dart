/// Shared fixtures for the time screens' tests: a Monday as "today", blocks
/// written through the real scheduling repository, and failure injection.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/features/calendar/calendar_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// Monday 2 November 2026: the week the tests look at is 2 to 8 November.
final LocalDate calMon = LocalDate(2026, 11, 2);
final LocalDate calTue = LocalDate(2026, 11, 3);
final LocalDate calWed = LocalDate(2026, 11, 4);

/// 09:00 on [calMon], the fixed wall clock.
final DateTime calNow = DateTime(2026, 11, 2, 9);

/// The calendar screen alone, in a bare scaffold.
Future<AppHarness> pumpCalendar(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder seed)? seed,
  List<Override> overrides = const [],
  DateTime? now,

  /// False when something animates for ever (a loading bar).
  bool settle = true,

  /// The calendar tests describe a Monday week, so they pin the Monday
  /// choice (P16). Null uses the real setting, whose default follows the
  /// language (Sunday in English); `week_start_setting_test.dart` covers it.
  WeekStart? weekStart = WeekStart.monday,
}) async {
  final h = await pumpApp(
    tester,
    home: const CalendarScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    now: now ?? calNow,
    today: LocalDate(
      (now ?? calNow).year,
      (now ?? calNow).month,
      (now ?? calNow).day,
    ),
    seed: seed,
    overrides: [
      if (weekStart != null) weekStartProvider.overrideWithValue(weekStart),
      ...overrides,
    ],
  );
  if (settle) await tester.pumpAndSettle();
  return h;
}

/// A task on [date] at [start] for [minutes], in [project] if given.
///
/// One database operation per `h.write`. Two operations in one real-async run
/// can deadlock under `flutter_test`: the second waits for the connection
/// while a live stream's refresh, which runs on the test's fake clock, waits
/// for a pumped frame. `h.write` pumps between calls, so splitting is enough.
Future<TaskRow> seedBlock(
  AppHarness h,
  String title,
  LocalDate date,
  int start, {
  int minutes = 60,
  ProjectRow? project,
}) async {
  final task = await h.write(
    () => h.tasks.create(title: title, projectId: project?.id),
  );
  await h.write(
    () => h.container.read(schedulingRepositoryProvider).scheduleBlock(
          task.id,
          date: date,
          startMinute: start,
          estimateMinutes: minutes,
        ),
  );
  return readTask(h, task.id);
}

Future<TaskRow> readTask(AppHarness h, String id) =>
    h.write(() async => (await h.tasks.find(id))!);

/// Every write to `tasks` fails from now on (a full disk, a locked file).
Future<void> breakTaskWrites(AppHarness h) => h.write(
      () => h.db.customStatement(
        'CREATE TRIGGER test_boom BEFORE UPDATE ON tasks '
        "BEGIN SELECT RAISE(ABORT, 'boom'); END",
      ),
    );

/// The chip drawing the block titled [title].
Finder blockChip(String title) => find.ancestor(
      of: find.text(title),
      matching: find.byType(TfBlockChip),
    );

/// Moves keyboard focus to the block titled [title] (as Tab would).
Future<void> focusBlock(WidgetTester tester, String title) async {
  Focus.of(tester.element(find.text(title).first)).requestFocus();
  await tester.pump();
}
