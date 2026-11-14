/// The Tasks workspace, list mode (P1-T09): every smart view, live updates,
/// persistence, complete and undo, delete with counts, keyboard, empty and
/// error states, sizes, themes. Seeded through the real repositories.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';
import '../../support/overlay_helpers.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
          ],
        ),
      ],
    );

/// Gives the row titled [title] keyboard focus without opening it.
Future<void> focusRow(WidgetTester tester, String title) async {
  final el = tester.element(find
      .descendant(
        of: find.widgetWithText(TfTaskRow, title),
        matching: find.byType(Text),
      )
      .first);
  Focus.of(el).requestFocus();
  await tester.pump();
}

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  TaskFlowDatabase? db,
  Size size = const Size(1280, 800),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) =>
    pumpApp(
      tester,
      router: _router(),
      seed: seed ?? (s) async => s.world(),
      db: db,
      size: size,
      platform: platform,
      textScale: textScale,
      brightness: brightness,
    );

Future<void> tab(WidgetTester tester, String name) async {
  await tester.tap(find.descendant(
    of: find.byType(TfTabs),
    matching: find.textContaining(name),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// `testWidgets` that lets the view-state debounce and toast timers run out
/// before the framework checks for pending timers.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 12));
    });

void main() {
  group('smart view tabs', () {
    tw('Today lists overdue and due today, with counts on the tabs',
        (tester) async {
      await open(tester);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Write release notes'), findsOneWidget);
      expect(find.text('Book dentist'), findsNothing);
      // Counts are live and come from SQL.
      final tabs = tester.widget<TfTabs>(find.byType(TfTabs)).tabs;
      expect(
        {for (final t in tabs) t.label: t.count},
        {
          'All': '7',
          'Inbox': '1',
          'Today': '2',
          'Upcoming': '2',
          'Anytime': '1',
          'Someday': '1',
        },
      );
    });

    for (final (name, shown, hidden) in [
      ('Upcoming', 'Book dentist', 'Renew passport'),
      ('Anytime', 'Renew passport', 'Book dentist'),
      ('Someday', 'Learn the cello', 'Call the bank'),
      ('Inbox', 'Call the bank', 'Learn the cello'),
    ]) {
      tw('$name shows its tasks', (tester) async {
        await open(tester);
        await tab(tester, name);
        expect(find.text(shown), findsOneWidget);
        expect(find.text(hidden), findsNothing);
      });
    }

    tw('All shows every open task, never a completed one', (tester) async {
      await open(tester);
      await tab(tester, 'All');
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Learn the cello'), findsOneWidget);
      expect(find.text('Pay rent'), findsNothing);
    });
  });

  tw('a write from elsewhere shows up without a refresh', (tester) async {
    final app = await open(tester);
    expect(find.text('Brand new'), findsNothing);
    await app.write(
      () => app.tasks.create(title: 'Brand new', dueDate: testToday),
    );
    expect(find.text('Brand new'), findsOneWidget);
    final row = (await app.write(() => app.tasks.listForProject(null)))
        .firstWhere((t) => t.title == 'Brand new');
    await app.write(() => app.tasks.complete(row.id));
    // The row's exit (collapse) runs for `fast` before it is gone.
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.text('Brand new'), findsNothing);
  });

  group('grouping and sorting', () {
    tw('group by project shows named sections', (tester) async {
      await open(tester);
      await tab(tester, 'All');
      await tester.tap(find.text('Group: None'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Project').last);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Collapse Launch'), findsOneWidget);
      expect(find.bySemanticsLabel('Collapse Garden'), findsOneWidget);
      expect(find.bySemanticsLabel('Collapse No project'), findsOneWidget);
    });

    tw('view, sort and grouping survive a restart', (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(tester, db: db);
      await tab(tester, 'Upcoming');
      await tester.tap(find.text('Sort: Due date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Title'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Group: None'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Priority').last);
      await tester.pumpAndSettle();
      await app.dispose();
      await tester.runAsync(() => Future<void>.delayed(
            const Duration(milliseconds: 100),
          ));

      app = await open(tester, db: db, seed: (_) async {});
      expect(find.text('Sort: Title'), findsOneWidget);
      expect(find.text('Group: Priority'), findsOneWidget);
      final tabs = tester.widget<TfTabs>(find.byType(TfTabs));
      expect(tabs.tabs[tabs.selectedIndex].label, 'Upcoming');
    });
  });

  group('complete and undo', () {
    tw('completing removes the task and Undo brings it back', (tester) async {
      final app = await open(tester);
      await tester.tap(find.bySemanticsLabel('Complete Send invoice'));
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Send invoice'), findsNothing);
      expectToast('Task completed.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(find.text('Send invoice'), findsOneWidget);
    });

    tw('Space on a focused row completes it', (tester) async {
      final app = await open(tester);
      await focusRow(tester, 'Send invoice');
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Send invoice'), findsNothing);
    });
  });

  group('delete', () {
    tw('confirms with real counts, deletes, and Undo restores', (tester) async {
      final app = await open(tester, seed: (s) async {
        final t = await s.task('Has parts', dueInDays: 0);
        await s.subtask(t, 'one');
        await s.subtask(t, 'two');
      });
      await focusRow(tester, 'Has parts');
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      expect(find.text('Delete this task?'), findsOneWidget);
      expect(find.text('Subtasks'), findsOneWidget);
      expect(find.text('2'), findsWidgets);
      await tester.tap(find.widgetWithText(TfButton, 'Delete'));
      await app.settle();
      expect(find.text('Has parts'), findsNothing);
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect(find.text('Has parts'), findsOneWidget);
    });

    tw('cancel keeps the task', (tester) async {
      final app = await open(tester);
      await focusRow(tester, 'Send invoice');
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await app.settle();
      expect(find.text('Send invoice'), findsOneWidget);
    });
  });

  group('keyboard', () {
    tw('arrows and j/k move row focus; x selects', (tester) async {
      final app = await open(tester);
      await focusRow(tester, 'Send invoice');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await app.settle();
      expect(find.textContaining('2 selected'), findsOneWidget);
    });

    tw('Ctrl+A selects everything shown', (tester) async {
      final app = await open(tester);
      await focusRow(tester, 'Send invoice');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await app.settle();
      expect(find.textContaining('2 selected'), findsOneWidget);
    });
  });

  group('states', () {
    tw('first use', (tester) async {
      await open(tester, seed: (_) async {});
      expect(find.text('No tasks yet'), findsOneWidget);
    });

    tw('Today all done', (tester) async {
      await open(tester, seed: (s) async {
        await s.task('Done thing', dueInDays: 0, completed: true);
      });
      expect(find.text('All done for today'), findsOneWidget);
    });

    tw('Today with nothing due', (tester) async {
      await open(tester, seed: (s) async {
        await s.task('Later thing', dueInDays: 5);
      });
      expect(find.text('Nothing is due today'), findsOneWidget);
    });

    tw('no results offers to clear and states how many are hidden',
        (tester) async {
      await open(tester);
      await tester.enterText(find.byType(EditableText).first, 'zzzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('No tasks match'), findsOneWidget);
      expect(find.text('2 tasks are hidden by your filters.'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Send invoice'), findsOneWidget);
    });

    tw('filter by priority shows a removable chip', (tester) async {
      await open(tester);
      await tester.tap(find.widgetWithText(TfChip, 'Priority'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('High').last);
      await tester.pump();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Priority: High'), findsOneWidget);
      expect(find.text('Send invoice'), findsNothing);
      expect(find.text('Write release notes'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Remove Priority filter'));
      await tester.pumpAndSettle();
      expect(find.text('Send invoice'), findsOneWidget);
    });
  });

  tw('inline add creates a task due today in Today', (tester) async {
    final app = await open(tester);
    await tester.enterText(find.byType(EditableText).last, 'Water plants');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    expect(find.text('Water plants'), findsOneWidget);
  });

  tw('300 rows build only what is visible', (tester) async {
    final app = await open(tester, seed: (s) async {
      for (var i = 0; i < 300; i++) {
        await s.task('Bulk $i', dueInDays: 0, position: i);
      }
    });
    await app.settle();
    expect(find.byType(TfTaskRow).evaluate().length, lessThan(40));
    expect(find.byType(TfTaskRow), findsWidgets);
    expect(smartViewTasksProvider, isNotNull);
  });

  group('sizes, text scale and themes', () {
    for (final (label, size, platform) in [
      ('360x640 android', const Size(360, 640), TfPlatformKind.android),
      ('600 wide', const Size(600, 800), TfPlatformKind.desktop),
      ('1280x800', const Size(1280, 800), TfPlatformKind.desktop),
    ]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          tw('$label ${dark ? 'dark' : 'light'} x$scale', (tester) async {
            await open(
              tester,
              size: size,
              platform: platform,
              textScale: scale,
              brightness: dark ? Brightness.dark : Brightness.light,
            );
            expect(find.text('Tasks'), findsWidgets);
            if (scale == 1) {
              expect(find.text('Send invoice'), findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });

  group('phone header', () {
    tw('one Filters button and an overflow menu replace the chip rows', (
      tester,
    ) async {
      final app = await open(
        tester,
        size: const Size(412, 915),
        platform: TfPlatformKind.android,
      );
      await app.settle();
      expect(
          find.byKey(const ValueKey('tasks-filters-button')), findsOneWidget);
      expect(find.byKey(const ValueKey('tasks-more')), findsOneWidget);
      // No chip row, no link buttons, no seven-way view switch.
      expect(find.text('Priority'), findsNothing);
      expect(find.byType(TfSegmentedControl<Object?>), findsNothing);
      expect(find.byKey(const ValueKey('tasks-repeating-link')), findsNothing);
      // The first task starts in the top half of the screen.
      final firstRow = tester.getTopLeft(find.byType(TfTaskRow).first).dy;
      expect(firstRow, lessThan(915 * 0.42));
    });

    tw('the Filters sheet offers project, tag, priority, status, sort, group',
        (tester) async {
      final app = await open(
        tester,
        size: const Size(412, 915),
        platform: TfPlatformKind.android,
      );
      await app.settle();
      await tester.tap(find.byKey(const ValueKey('tasks-filters-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      for (final label in ['Project', 'Tag', 'Priority', 'Status']) {
        expect(find.text(label), findsWidgets, reason: label);
      }
      expect(find.textContaining('Sort:'), findsOneWidget);
      expect(find.textContaining('Group:'), findsOneWidget);
    });

    tw('a computer keeps the chip row and the view switch', (tester) async {
      final app = await open(tester);
      await app.settle();
      expect(find.byKey(const ValueKey('tasks-filters-button')), findsNothing);
      expect(
          find.byKey(const ValueKey('tasks-repeating-link')), findsOneWidget);
    });
  });
}
