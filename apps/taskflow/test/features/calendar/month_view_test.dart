/// The month view on real data (P3-T06): cells degrade from titles to counts
/// to dots, selecting a day lists its tasks, moving a task to another day
/// (drag, and the tap alternative) follows D19, the overdue marker, the
/// states, and the layout at 360 px and 2x text on both platforms.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart' show CalendarView;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';
import 'calendar_harness.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

/// The calendar in month mode.
Future<AppHarness> _month(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder seed)? seed,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  final h = await pumpCalendar(
    settle: settle,
    tester,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    seed: seed,
    overrides: overrides,
  );
  h.container.read(calendarViewProvider.notifier).setMode(CalendarView.month);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 300));
  }
  return h;
}

/// The cell of a day, by its spoken date ("Monday, November 2"); anchored so
/// the 2nd does not match the 23rd.
Finder _cell(String date) =>
    find.bySemanticsLabel(RegExp('^$date(,|\$)')).first;

void main() {
  group('grid', () {
    testWidgets('an empty month still draws every week', (tester) async {
      await _month(tester);
      expect(find.byType(TfMonthGrid), findsOneWidget);
      expect(find.text('November 2026'), findsOneWidget);
      expect(
          find.textContaining('Nothing is planned this month'), findsOneWidget);
      // 2 Nov 2026 is a Monday: the grid starts on 26 October.
      expect(_cell('Monday, October 26'), findsOneWidget);
      expect(_cell('Sunday, December 6'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('wide cells list titles and an overflow count', (tester) async {
      await _month(tester, seed: (s) async {
        for (var i = 1; i <= 5; i++) {
          await s.task('Chore $i', dueInDays: 2);
        }
      });
      expect(find.text('Chore 1'), findsWidgets);
      expect(find.text('+2 more'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('medium cells show a count, narrow cells dots', (tester) async {
      await _month(tester, size: const Size(700, 800), seed: (s) async {
        await s.task('One', dueInDays: 2);
        await s.task('Two', dueInDays: 2);
      });
      expect(find.text('2 tasks'), findsWidgets);
      expect(find.text('One'), findsNothing,
          reason: 'titles only in the day panel when cells are small');
      await _unmount(tester);
    });

    testWidgets('a day with open work in the past carries the overdue marker',
        (tester) async {
      await _month(tester, seed: (s) async {
        await s.task('Late', dueInDays: -2);
        await s.task('On time', dueInDays: 2);
      });
      // The seeder counts days from 1 November: 2 days before is 30 October.
      expect(find.bySemanticsLabel(RegExp(r'^Friday, October 30.*overdue')),
          findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Tuesday, November 3.*overdue')),
          findsNothing);
      await _unmount(tester);
    });

    testWidgets('density is spoken, not colour alone', (tester) async {
      await _month(tester, seed: (s) async {
        for (var i = 0; i < 6; i++) {
          await s.task('Heavy $i', dueInDays: 3, priority: Priority.veryHigh);
        }
        await s.task('Light', dueInDays: 4, priority: Priority.low);
      });
      expect(
          find.bySemanticsLabel(
              RegExp(r'^Wednesday, November 4.*6 tasks.*load')),
          findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Thursday, November 5.*1 task')),
          findsOneWidget);
      await _unmount(tester);
    });
  });

  group('selecting a day', () {
    testWidgets('lists that day\'s tasks and their times', (tester) async {
      final h = await _month(tester);
      await seedBlock(h, 'Standup', calTue, 9 * 60);
      await h.write(
          () async => h.tasks.create(title: 'Pay rent', dueDate: calTue));
      await h.settle();
      await tester.tap(_cell('Tuesday, November 3'));
      await tester.pumpAndSettle();

      final panel = find.byKey(const ValueKey('day-detail'));
      expect(panel, findsOneWidget);
      expect(find.descendant(of: panel, matching: find.text('Standup')),
          findsOneWidget);
      expect(find.descendant(of: panel, matching: find.text('Pay rent')),
          findsOneWidget);
      expect(find.descendant(of: panel, matching: find.textContaining('9:00')),
          findsOneWidget);
      expect(h.container.read(calendarViewProvider).anchor, calTue);
      await _unmount(tester);
    });

    testWidgets('an empty day says so and offers Add task', (tester) async {
      await _month(tester);
      expect(find.text('Nothing on this day.'), findsOneWidget);
      expect(find.text('Add task'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('arrow keys move the focus and Enter selects', (tester) async {
      final h = await _month(tester);
      await tester.tap(_cell('Monday, November 2'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(h.container.read(calendarViewProvider).anchor,
          LocalDate(2026, 11, 10));
      await _unmount(tester);
    });

    testWidgets('Page Down shows the next month', (tester) async {
      await _month(tester);
      await tester.tap(_cell('Monday, November 2'));
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('moving a task to another day', () {
    testWidgets('dragging from the day list onto a cell moves the due date',
        (tester) async {
      final h = await _month(tester);
      final task = await h.write(
        () => h.tasks.create(title: 'Pay rent', dueDate: calMon),
      );
      await h.settle();
      final from = tester.getCenter(find.byKey(ValueKey('day-row-${task.id}')));
      final to = tester.getCenter(_cell('Thursday, November 5'));
      await tester.timedDragFrom(
        from,
        to - from,
        const Duration(milliseconds: 400),
      );
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() async => (await h.tasks.find(task.id))!);
      expect(row.dueDate, LocalDate(2026, 11, 5));
      expect(row.scheduledDate, isNull, reason: 'D19: no scheduled date set');
      expectToast('Moved Pay rent to another day.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
          (await h.write(() async => (await h.tasks.find(task.id))!)).dueDate,
          calMon);
      await _unmount(tester);
    });

    testWidgets('a scheduled task moves its scheduled date, keeping the time',
        (tester) async {
      final h = await _month(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await tester.tap(find.bySemanticsLabel('Move Standup to another day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() async => (await h.tasks.find(task.id))!);
      expect(row.scheduledDate, calTue);
      expect(row.scheduledStartMinute, 9 * 60);
      await _unmount(tester);
    });

    testWidgets('a failed move changes nothing and says so', (tester) async {
      final h = await _month(tester);
      final task = await h.write(
        () => h.tasks.create(title: 'Pay rent', dueDate: calMon),
      );
      await h.settle();
      await breakTaskWrites(h);
      await tester.tap(find.bySemanticsLabel('Move Pay rent to another day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(
          (await h.write(() async => (await h.tasks.find(task.id))!)).dueDate,
          calMon);
      await _unmount(tester);
    });
  });

  group('mode and navigation', () {
    testWidgets('the segmented control switches between week and month',
        (tester) async {
      final h = await pumpCalendar(tester);
      expect(find.byType(TfTimeGrid), findsOneWidget);
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(find.byType(TfMonthGrid), findsOneWidget);
      expect(h.container.read(calendarViewProvider).mode, CalendarView.month);
      await tester.tap(find.text('Week'));
      await tester.pumpAndSettle();
      expect(find.byType(TfTimeGrid), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('previous and next step by month', (tester) async {
      await _month(tester);
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Previous month'));
      await tester.pumpAndSettle();
      expect(find.text('October 2026'), findsOneWidget);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the mode and month survive a tab switch', (tester) async {
      final router = buildAppRouter(initialLocation: '/calendar');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        now: calNow,
        today: calMon,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Month').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Next month'));
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsWidgets);

      router.go('/today');
      await tester.pumpAndSettle();
      router.go('/calendar');
      await tester.pumpAndSettle();
      expect(find.text('December 2026'), findsWidgets);
      expect(h.container.read(calendarViewProvider).mode, CalendarView.month);
      await _unmount(tester);
    });

    testWidgets('the calendar route can open a given month', (tester) async {
      final router = buildAppRouter(
        initialLocation: '/calendar?view=month&date=2027-01-15',
      );
      addTearDown(router.dispose);
      await pumpApp(tester, router: router, now: calNow, today: calMon);
      await tester.pumpAndSettle();
      expect(find.text('January 2027'), findsWidgets);
      await _unmount(tester);
    });
  });

  group('states', () {
    testWidgets('loading keeps the grid and shows progress', (tester) async {
      await _month(tester, settle: false, overrides: [
        calendarTasksProvider.overrideWith(
          (ref, window) => const Stream<List<TaskRow>>.empty(),
        ),
      ]);
      expect(find.byType(TfMonthGrid), findsOneWidget);
      expect(find.byType(TfProgressBar), findsOneWidget);
      expect(
          find.textContaining('Nothing is planned this month'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('an error says so and Try again recovers', (tester) async {
      var fail = true;
      await _month(tester, overrides: [
        calendarTasksProvider.overrideWith((ref, window) async* {
          if (fail) throw StateError('disk');
          yield const <TaskRow>[];
        }),
      ]);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('The calendar could not be loaded'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(TfMonthGrid), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('narrow and large text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          final h = await _month(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (s) async {
              await s.task('A rather long task title that has to wrap',
                  dueInDays: 1);
              await s.task('Overdue thing', dueInDays: -3);
            },
          );
          await h.settle();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TfMonthGrid), findsOneWidget);
          await _unmount(tester);
        });
      }
    }
  });
}
