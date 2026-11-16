/// The week view on real data (P3-T05): blocks at the right rows, overlaps
/// side by side, the keyboard, drag, guarded writes with Undo, the states, and
/// the layout at 7, 3 and 1 columns. Every test unmounts the tree at the end,
/// so no live stream or timer outlives it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart';
import 'package:taskflow/src/router/app_routes.dart' show CalendarView;
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import 'calendar_harness.dart';

/// Pixels per minute of the grid at 100% text size (56 px per hour).
const double _ppm = 56 / 60;

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

void main() {
  group('layout', () {
    testWidgets('an empty week still draws the whole grid and a hint',
        (tester) async {
      await pumpCalendar(tester);
      expect(find.byType(TfTimeGrid), findsOneWidget);
      for (final day in [
        'Mon 2',
        'Tue 3',
        'Wed 4',
        'Thu 5',
        'Fri 6',
        'Sat 7',
        'Sun 8'
      ]) {
        expect(find.text(day), findsOneWidget, reason: day);
      }
      expect(find.textContaining('Drag across a day'), findsOneWidget);
      expect(find.text('Week 45'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('blocks land on the rows their start and length say',
        (tester) async {
      final h = await pumpCalendar(tester);
      await seedBlock(h, 'Standup', calMon, 9 * 60);
      await seedBlock(h, 'Review', calMon, 11 * 60, minutes: 90);
      await h.settle();

      final a = tester.getRect(blockChip('Standup'));
      final b = tester.getRect(blockChip('Review'));
      expect(b.top - a.top, closeTo(120 * _ppm, 1), reason: 'two hours apart');
      expect(a.height, closeTo(60 * _ppm, 3));
      expect(b.height, closeTo(90 * _ppm, 3));
      expect(b.height / a.height, closeTo(1.5, 0.1));
      // Both are in Monday's column, left of Tuesday's header.
      final tueX = tester.getTopLeft(find.text('Tue 3')).dx;
      expect(a.right, lessThanOrEqualTo(tueX));
      await _unmount(tester);
    });

    testWidgets('overlapping blocks sit side by side and none is hidden',
        (tester) async {
      final h = await pumpCalendar(tester);
      await seedBlock(h, 'Alpha', calMon, 9 * 60);
      await seedBlock(h, 'Bravo', calMon, 9 * 60 + 30);
      await seedBlock(h, 'Later', calMon, 14 * 60);
      await h.settle();

      final a = tester.getRect(blockChip('Alpha'));
      final b = tester.getRect(blockChip('Bravo'));
      expect(a.overlaps(b), isFalse, reason: 'different columns');
      expect(a.width, closeTo(b.width, 1));
      final later = tester.getRect(blockChip('Later'));
      expect(later.width, greaterThan(a.width * 1.5),
          reason: 'a lone block uses the whole column');
      await _unmount(tester);
    });

    testWidgets('dated tasks without a time sit in the all-day row',
        (tester) async {
      final h = await pumpCalendar(tester, seed: (s) async {
        await s.task('Pay rent', dueInDays: 1);
      });
      expect(find.text('All day'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
      expect(h.container.read(calendarViewProvider).mode, CalendarView.week);
      await _unmount(tester);
    });

    testWidgets('repeating tasks show on their days and the filter hides them',
        (tester) async {
      await pumpCalendar(tester, seed: (s) async {
        await s.series('Water plants');
      });
      expect(find.text('Water plants'), findsNWidgets(7));
      await tester.tap(find.text('Repeating'));
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a block takes its project colour', (tester) async {
      final h = await pumpCalendar(tester);
      final created = await h.write(() => h.projects.create(name: 'Launch'));
      final launch = await h.write(
        () => h.projects.update(created.id, colour: const Value('green')),
      );
      await seedBlock(h, 'Ship it', calMon, 10 * 60, project: launch);
      await seedBlock(h, 'Loose', calMon, 12 * 60);
      await h.settle();
      expect(
        tester.widget<TfBlockChip>(blockChip('Ship it')).block.color,
        TfPaletteColour.green.color,
      );
      expect(tester.widget<TfBlockChip>(blockChip('Loose')).block.color, isNull,
          reason: 'no project, neutral');
      await _unmount(tester);
    });
  });

  group('columns by width', () {
    for (final (width, columns) in [(1280.0, 7), (700.0, 3), (390.0, 1)]) {
      testWidgets('$width px shows $columns column(s)', (tester) async {
        await pumpCalendar(tester, size: Size(width, 800));
        final headers = [
          'Mon 2',
          'Tue 3',
          'Wed 4',
          'Thu 5',
          'Fri 6',
          'Sat 7',
          'Sun 8'
        ].where((d) => find.text(d).evaluate().isNotEmpty).length;
        if (columns == 1) {
          // One day in the grid, the week under a strip.
          expect(find.byType(TfWeekStrip), findsOneWidget);
          expect(find.text('Mon 2'), findsOneWidget);
          expect(headers, 1);
        } else {
          expect(find.byType(TfWeekStrip), findsNothing);
          expect(headers, columns);
        }
        await _unmount(tester);
      });
    }
  });

  group('the phone header (P17-P)', () {
    testWidgets('one row of controls; the rest sits behind one button',
        (tester) async {
      await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 800),
      );
      // The view switch, Today and the button share a row.
      final switcher = tester.getTopLeft(find.text('Week').first).dy;
      expect(
        tester.getTopLeft(find.byKey(const ValueKey('calendar-more'))).dy,
        closeTo(switcher, 24),
      );
      // Plan this day, the year view and the chips are not drawn up front.
      expect(find.text('Plan this day'), findsNothing);
      expect(find.byKey(const ValueKey('calendar-heatmap-link')), findsNothing);
      expect(find.text('Tasks'), findsNothing);
      // The grid starts in the upper third of the phone.
      expect(
        tester.getTopLeft(find.byType(TfWeekStrip)).dy,
        lessThan(200),
      );
      await tester.tap(find.byKey(const ValueKey('calendar-more')));
      await tester.pumpAndSettle();
      expect(find.text('Plan this day'), findsOneWidget);
      expect(find.text('Year view'), findsOneWidget);
      expect(find.text('Repeating'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a filter chosen in the sheet hides its items and is marked',
        (tester) async {
      await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 800),
        seed: (s) async {
          await s.series('Water plants');
        },
      );
      expect(find.text('Water plants'), findsWidgets);
      await tester.tap(find.byKey(const ValueKey('calendar-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Repeating'));
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('large text stacks the switch instead of overflowing',
        (tester) async {
      await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 800),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('calendar-more')), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('navigation', () {
    testWidgets('previous, next and Today move the window', (tester) async {
      final h = await pumpCalendar(tester);
      expect(find.text('Nov 2 to Nov 8, 2026'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next week'));
      await tester.pumpAndSettle();
      expect(find.text('Nov 9 to Nov 15, 2026'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Previous week'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Previous week'));
      await tester.pumpAndSettle();
      expect(find.text('Oct 26 to Nov 1, 2026'), findsOneWidget);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      expect(find.text('Nov 2 to Nov 8, 2026'), findsOneWidget);
      expect(h.container.read(calendarViewProvider).anchor, calMon);
      await _unmount(tester);
    });

    testWidgets('the current-time line sits at the injected clock',
        (tester) async {
      final h = await pumpCalendar(tester, now: DateTime(2026, 11, 2, 9, 30));
      await seedBlock(h, 'Anchor', calMon, 9 * 60);
      await h.settle();
      final anchor = tester.getRect(blockChip('Anchor'));
      final line = tester.getRect(find.byType(TfNowLine));
      // 09:30 is half an hour below the top of a 09:00 block.
      expect(line.center.dy - anchor.top, closeTo(30 * _ppm, 3));
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Arrow Down moves a block 15 minutes; Undo puts it back',
        (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();

      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();

      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60 + 15);
      expectToast('Moved Standup.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60);
      await _unmount(tester);
    });

    testWidgets('Arrow Right moves a block to the next day', (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await h.settle();
      final row = await readTask(h, task.id);
      expect(row.scheduledDate, calTue);
      expect(row.scheduledStartMinute, 9 * 60);
      await _unmount(tester);
    });

    testWidgets('Shift and Arrow Down lengthens a block by 15 minutes',
        (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await h.settle();
      expect((await readTask(h, task.id)).estimateMinutes, 75);
      expectToast('Changed the length of Standup.', action: 'Undo');
      await _unmount(tester);
    });
  });

  group('pointer', () {
    testWidgets('dragging a block down an hour moves it an hour',
        (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      final drag = await tester.startGesture(
        tester.getCenter(blockChip('Standup')),
      );
      await drag.moveBy(const Offset(0, 8));
      await tester.pump();
      await drag.moveBy(const Offset(0, 60 * _ppm - 8));
      await tester.pump();
      await drag.up();
      await tester.pump();
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 10 * 60);
      await _unmount(tester);
    });

    testWidgets('dragging across empty space makes a task there',
        (tester) async {
      final h = await pumpCalendar(tester);
      final grid = tester.getRect(find.byType(TfTimeGrid));
      final x = tester.getTopLeft(find.text('Wed 4')).dx + 12;
      await tester.dragFrom(
        Offset(x, grid.center.dy - 60),
        const Offset(0, 60 * _ppm),
      );
      await tester.pumpAndSettle();

      expect(find.text('New task'), findsOneWidget);
      // The dialog names the span it will fill.
      expect(find.textContaining(' to '), findsWidgets);
      await tester.enterText(find.byType(EditableText).last, 'Write report');
      await tester.pump();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await h.settle();

      final rows = await h.write(() => h.tasks.listForProject(null));
      final created = rows.singleWhere((t) => t.title == 'Write report');
      expect(created.scheduledDate, calWed);
      expect(created.scheduledStartMinute, isNotNull);
      expect(created.estimateMinutes, 60);
      expectToast('Added Write report.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        (await h.write(() => h.tasks.listForProject(null)))
            .where((t) => t.title == 'Write report'),
        isEmpty,
        reason: 'Undo removes the task it made',
      );
      await _unmount(tester);
    });

    testWidgets('Add task needs a title, Escape cancels', (tester) async {
      final h = await pumpCalendar(tester);
      final grid = tester.getRect(find.byType(TfTimeGrid));
      final x = tester.getTopLeft(find.text('Wed 4')).dx + 12;
      await tester.dragFrom(
        Offset(x, grid.center.dy - 60),
        const Offset(0, 60 * _ppm),
      );
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      await pressEscape(tester);
      expect(find.text('New task'), findsNothing);
      expect(await h.write(() => h.tasks.listForProject(null)), isEmpty);
      await _unmount(tester);
    });
  });

  group('guarded writes', () {
    testWidgets('a failed move leaves the block where it was and says so',
        (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      final before = tester.getRect(blockChip('Standup'));
      await breakTaskWrites(h);

      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();

      expectToast('That change could not be saved. It was put back.');
      expectNoToast('Moved Standup.');
      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60);
      expect(tester.getRect(blockChip('Standup')), before);
      await _unmount(tester);
    });

    testWidgets('Undo declines when the task changed since', (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();
      // Someone renames it before the Undo is pressed.
      await h.write(() => h.tasks.update(task.id, title: const Value('Daily')));

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await readTask(h, task.id)).scheduledStartMinute, 9 * 60 + 15);
      expectToast('That item was changed since, so the undo was skipped.');
      await _unmount(tester);
    });

    testWidgets('moves are stamped through the repository (hlc advances)',
        (tester) async {
      final h = await pumpCalendar(tester);
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await focusBlock(tester, 'Standup');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await h.settle();
      final after = await readTask(h, task.id);
      expect(after.hlc.compareTo(task.hlc), greaterThan(0));
      await _unmount(tester);
    });
  });

  group('states', () {
    testWidgets('loading keeps the grid frame and shows progress',
        (tester) async {
      await pumpCalendar(tester, settle: false, overrides: [
        calendarTasksProvider.overrideWith(
          (ref, window) => const Stream<List<TaskRow>>.empty(),
        ),
      ]);
      await tester.pump(const Duration(milliseconds: 300));
      // An open, never-completing stream: the frame is there, no false zero.
      expect(find.byType(TfTimeGrid), findsOneWidget);
      expect(find.byType(TfProgressBar), findsOneWidget);
      expect(find.textContaining('Nothing is planned'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('an error says so calmly and Try again retries',
        (tester) async {
      var fail = true;
      await pumpCalendar(tester, overrides: [
        calendarTasksProvider.overrideWith((ref, window) async* {
          if (fail) throw StateError('disk');
          yield const <TaskRow>[];
        }),
      ]);
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.text('The calendar could not be loaded'), findsOneWidget);
      expect(find.textContaining('disk'), findsNothing);
      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(find.byType(TfTimeGrid), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('Android', () {
    testWidgets('one day under a week strip; the strip changes the day',
        (tester) async {
      final h = await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      expect(find.text('Mon 2'), findsOneWidget);
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(find.text('Wed 4'), findsOneWidget);
      expect(h.container.read(calendarViewProvider).anchor, calWed);
      await _unmount(tester);
    });

    testWidgets('tapping an empty slot asks for a title and adds the block',
        (tester) async {
      final h = await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      expect(find.textContaining('Tap a time'), findsOneWidget);
      final grid = tester.getRect(find.byType(TfTimeGrid));
      await tester.tapAt(Offset(grid.left + 200, grid.center.dy));
      await tester.pumpAndSettle();
      expect(find.text('New task'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).last, 'Call mum');
      await tester.pump();
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await h.write(() => h.tasks.listForProject(null));
      expect(rows.single.title, 'Call mum');
      expect(rows.single.scheduledDate, calMon);
      expect(rows.single.estimateMinutes, 60);
      await _unmount(tester);
    });

    testWidgets('tapping a block opens the editor; Mark done completes it',
        (tester) async {
      final h = await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await tester.tap(blockChip('Standup'));
      await tester.pumpAndSettle();
      expect(find.text('Starts at'), findsOneWidget);
      expect(find.text('Length'), findsOneWidget);
      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await readTask(h, task.id)).status, TaskStatus.completed);
      expectToast('Marked Standup done.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await readTask(h, task.id)).status, isNot(TaskStatus.completed));
      await _unmount(tester);
    });

    testWidgets('the editor can take a block off the calendar', (tester) async {
      final h = await pumpCalendar(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
      await h.settle();
      await tester.tap(blockChip('Standup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take off calendar'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await readTask(h, task.id);
      expect(row.scheduledDate, isNull);
      expect(row.scheduledStartMinute, isNull);
      await _unmount(tester);
    });
  });

  group('narrow and large text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          final h = await pumpCalendar(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (s) async {
              await s.task('A rather long task title that has to wrap',
                  dueInDays: 1);
            },
          );
          await seedBlock(
              h, 'A long block title for a narrow screen', calMon, 9 * 60);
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
