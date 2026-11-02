/// The daily plan on real data (P3-T07): capacity and the over-commit warning,
/// dragging and tap-placing candidates, moving, resizing and returning blocks,
/// the energy overlay, the now line, guarded writes, the states, and the
/// layout at 360 px and 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/features/plan/plan_providers.dart';
import 'package:taskflow/src/features/plan/plan_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';
import '../calendar/calendar_harness.dart';

const double _ppm = 56 / 60;

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

Future<AppHarness> _plan(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder seed)? seed,
  List<Override> overrides = const [],
  DateTime? now,
}) async {
  final at = now ?? calNow;
  final h = await pumpApp(
    tester,
    home: const PlanScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    now: at,
    today: LocalDate(at.year, at.month, at.day),
    seed: seed,
    overrides: overrides,
  );
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<TaskRow> _candidate(
  AppHarness h,
  String title, {
  int? estimate,
  Priority priority = Priority.medium,
}) =>
    h.write(
      () => h.tasks.create(
        title: title,
        dueDate: calMon,
        estimateMinutes: estimate,
        priority: priority,
      ),
    );

/// A text finder that treats any space (intl puts a narrow no-break space
/// before AM and PM) as a space: the pattern is written with `\s`.
Finder _text(String pattern) => find.byWidgetPredicate(
      (w) => w is Text && RegExp(pattern).hasMatch(w.data ?? ''),
    );

/// The semantics label of a place-mode slot ("Place on Monday at 10:30 AM").
Finder _slot(String time) =>
    find.bySemanticsLabel(RegExp('^Place on Monday at $time\\sAM\$'));

/// Where the hour line of the grid is, from its hour label ("11 AM").
double _yOf(WidgetTester tester, String hour) =>
    tester.getCenter(_text('^$hour\\sAM\$').first).dy;

void main() {
  group('capacity', () {
    testWidgets('planned time is set against the working window',
        (tester) async {
      final h = await _plan(tester);
      await seedBlock(h, 'Deep work', calMon, 9 * 60, minutes: 90);
      await seedBlock(h, 'Review', calMon, 13 * 60);
      await h.settle();
      expect(find.text('Planned 2h 30m of 8h'), findsOneWidget);
      expect(_text(r'^9:00\sAM to 5:00\sPM$'), findsOneWidget);
      expect(find.text('5h 30m free'), findsOneWidget);
      expect(
          find.text('You have planned more than the day holds'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('planning more than the window holds warns', (tester) async {
      final h = await _plan(tester);
      await seedBlock(h, 'Block A', calMon, 9 * 60, minutes: 240);
      await seedBlock(h, 'Block B', calMon, 13 * 60, minutes: 240);
      await seedBlock(h, 'Block C', calMon, 16 * 60, minutes: 60);
      await h.settle();
      expect(find.text('You have planned more than the day holds'),
          findsOneWidget);
      expect(find.textContaining('9h'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('double-booked time is called out', (tester) async {
      final h = await _plan(tester);
      await seedBlock(h, 'One', calMon, 9 * 60, minutes: 60);
      await seedBlock(h, 'Two', calMon, 9 * 60 + 30, minutes: 60);
      await h.settle();
      expect(find.textContaining('double-booked'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('more peak work than peak time exists says so', (tester) async {
      final h = await _plan(tester);
      // Peak is 06:00 to 12:00 by default; fill the 09:00 to 12:00 part of
      // it twice over.
      await seedBlock(h, 'Peak A', calMon, 9 * 60, minutes: 180);
      await seedBlock(h, 'Peak B', calMon, 9 * 60, minutes: 180);
      await h.settle();
      expect(find.textContaining('peak'), findsWidgets);
      await _unmount(tester);
    });
  });

  group('the day', () {
    testWidgets('an empty day shows the grid, the zones and a teaching line',
        (tester) async {
      await _plan(tester, seed: (s) async {
        await s.task('Plan launch', dueInDays: 1);
      });
      expect(find.byType(TfTimeGrid), findsOneWidget);
      expect(find.byType(TfEnergyBand), findsNWidgets(3));
      expect(find.textContaining('Drag a task'), findsOneWidget);
      expect(find.text('Plan launch'), findsOneWidget,
          reason: 'the candidate is listed');
      await _unmount(tester);
    });

    testWidgets('the zone the clock is in is the current one', (tester) async {
      await _plan(tester);
      final bands =
          tester.widgetList<TfEnergyBand>(find.byType(TfEnergyBand)).toList();
      expect(bands.where((b) => b.current), hasLength(1));
      expect(bands.singleWhere((b) => b.current).level, TfEnergyLevel.peak);
      await _unmount(tester);
    });

    testWidgets('the now line sits at the injected clock', (tester) async {
      final h = await _plan(tester, now: DateTime(2026, 11, 2, 9, 30));
      await seedBlock(h, 'Anchor', calMon, 9 * 60);
      await h.settle();
      final anchor = tester.getRect(blockChip('Anchor'));
      final line = tester.getRect(find.byType(TfNowLine));
      expect(line.center.dy - anchor.top, closeTo(30 * _ppm, 3));
      await _unmount(tester);
    });

    testWidgets('change the day with previous, next and Today', (tester) async {
      final h = await _plan(tester);
      expect(find.text('Monday, November 2, 2026'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next day'));
      await tester.pumpAndSettle();
      expect(find.text('Tuesday, November 3, 2026'), findsOneWidget);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Monday, November 2, 2026'), findsOneWidget);
      expect(h.container.read(planDateProvider), calMon);
      await _unmount(tester);
    });

    testWidgets('candidates are grouped under priority tabs', (tester) async {
      await _plan(tester, seed: (s) async {
        await s.task('Urgent', dueInDays: 1, priority: Priority.high);
        await s.task('Normal', dueInDays: 1);
        await s.task('Someday-ish', dueInDays: 1, priority: Priority.low);
      });
      expect(find.text('Urgent'), findsOneWidget);
      final low = find
          .descendant(
            of: find.byType(TfTabs),
            matching: find.textContaining('Low', findRichText: true),
          )
          .first;
      // The tabs scroll sideways when they do not fit; bring Low into view.
      await tester.ensureVisible(low);
      await tester.pumpAndSettle();
      await tester.tap(low);
      await tester.pumpAndSettle();
      expect(find.text('Someday-ish'), findsOneWidget);
      expect(find.text('Urgent'), findsNothing);
      await _unmount(tester);
    });
  });

  group('placing', () {
    testWidgets('dragging a candidate onto the grid schedules it there',
        (tester) async {
      final h = await _plan(tester);
      final task = await _candidate(h, 'Write report', estimate: 90);
      await h.settle();
      final from =
          tester.getCenter(find.byKey(ValueKey('unscheduled-${task.id}')));
      final grid = tester.getRect(find.byType(TfTimeGrid));
      final to = Offset(grid.center.dx - 60, _yOf(tester, '11'));
      await tester.timedDragFrom(
          from, to - from, const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await h.settle();

      final row = await readTask(h, task.id);
      expect(row.scheduledDate, calMon);
      expect(row.scheduledStartMinute, closeTo(11 * 60, 15));
      expect(row.estimateMinutes, 90, reason: 'the estimate sizes the block');
      expectToast('Scheduled Write report.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, isNull);
      await _unmount(tester);
    });

    testWidgets('select a candidate, then pick a slot (keyboard friendly)',
        (tester) async {
      final h = await _plan(tester);
      final task = await _candidate(h, 'Write report');
      await h.settle();
      await tester.tap(find.byKey(ValueKey('unscheduled-${task.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a time for Write report.'), findsOneWidget);
      await tester.tap(_slot('10:30'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 10 * 60 + 30);
      expect(find.text('Choose a time for Write report.'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('Cancel leaves placing without writing', (tester) async {
      final h = await _plan(tester);
      final task = await _candidate(h, 'Write report');
      await h.settle();
      await tester.tap(find.byKey(ValueKey('unscheduled-${task.id}')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Choose a time for Write report.'), findsNothing);
      expect((await readTask(h, task.id)).scheduledStartMinute, isNull);
      await _unmount(tester);
    });

    testWidgets('a failed placement says so and leaves the list as it was',
        (tester) async {
      final h = await _plan(tester);
      final task = await _candidate(h, 'Write report');
      await h.settle();
      await breakTaskWrites(h);
      await tester.tap(find.byKey(ValueKey('unscheduled-${task.id}')));
      await tester.pumpAndSettle();
      await tester.tap(_slot('10:30'));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(find.byKey(ValueKey('unscheduled-${task.id}')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('blocks', () {
    testWidgets('dragging the lower edge resizes: the estimate changes',
        (tester) async {
      final h = await _plan(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await h.settle();
      expect((await readTask(h, task.id)).estimateMinutes, 75);
      expect(find.text('Planned 1h 15m of 8h'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('Arrow Down moves a block; a failed move is put back',
        (tester) async {
      final h = await _plan(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60 + 15);

      await letToastsExpire(tester);
      await breakTaskWrites(h);
      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60 + 15);
      await _unmount(tester);
    });

    testWidgets('a block opens an editor that returns it to the list',
        (tester) async {
      final h = await _plan(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await tester.tap(blockChip('Standup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to the list'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await readTask(h, task.id);
      expect(row.scheduledStartMinute, isNull);
      expect(row.scheduledDate, calMon, reason: 'the day stays');
      expect(find.byKey(ValueKey('unscheduled-${task.id}')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('states', () {
    testWidgets('loading keeps the grid frame and shows progress',
        (tester) async {
      await pumpApp(
        tester,
        home: const PlanScreen(),
        now: calNow,
        today: calMon,
        overrides: [
          calendarTasksProvider.overrideWith(
            (ref, window) => const Stream<List<TaskRow>>.empty(),
          ),
        ],
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(TfTimeGrid), findsOneWidget);
      expect(find.byType(TfProgressBar), findsWidgets);
      await _unmount(tester);
    });
  });

  group('routes', () {
    testWidgets('/plan opens a given day and links to the energy zones',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/plan?date=2026-11-04');
      addTearDown(router.dispose);
      await pumpApp(tester, router: router, now: calNow, today: calMon);
      await tester.pumpAndSettle();
      expect(find.text('Wednesday, November 4, 2026'), findsWidgets);
      await tester.tap(find.text('Energy zones').first);
      await tester.pumpAndSettle();
      expect(find.text('Energy zones'), findsWidgets);
      expect(find.byKey(const ValueKey('energy-zones')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('Android', () {
    testWidgets('candidates live in a sheet; picking one asks for a time',
        (tester) async {
      final h = await _plan(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      final task = await _candidate(h, 'Write report');
      await h.settle();
      await tester.tap(find.text('Unscheduled (1)'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('unscheduled-${task.id}')));
      await tester.pumpAndSettle();
      expect(find.text('Choose a time for Write report.'), findsOneWidget);
      await tester.tap(_slot('10:30'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 10 * 60 + 30);
      await _unmount(tester);
    });
  });

  group('narrow and large text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          final h = await _plan(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (s) async {
              await s.task('A rather long candidate title that wraps',
                  dueInDays: 1);
            },
          );
          await seedBlock(
              h, 'A long block title for a narrow screen', calMon, 9 * 60,
              minutes: 600);
          await h.settle();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TfTimeGrid), findsOneWidget);
          await _unmount(tester);
        });
      }
    }
  });
}
