/// The guarded Undo of bulk writes (per row, never all or nothing), the race
/// between reading previous values and writing, the toolbar's Select all, and
/// the behaviours the audit could not verify: the Delete key's confirm,
/// selection lifetime, Undo expiry and restart, and a 10,000-task list.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/selection/selection_controller.dart';
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/task_list_state.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  TaskFlowDatabase? db,
  DateTime Function()? clock,
  List<Override> overrides = const [],
}) =>
    pumpApp(
      tester,
      router: _router(),
      seed: seed ?? (s) async => s.world(),
      db: db,
      clock: clock,
      overrides: overrides,
    );

Future<void> three(Seeder s) async {
  for (final n in ['A', 'B', 'C']) {
    await s.task('Task $n', dueInDays: 0);
  }
}

Future<void> tapTitle(WidgetTester tester, String title) async {
  await tester.tap(find.text(title));
  await tester.pump();
}

Future<void> ctrlClick(WidgetTester tester, String title) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tapTitle(tester, title);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
}

Future<void> selectThree(WidgetTester t) async {
  await ctrlClick(t, 'Task A');
  await tapTitle(t, 'Task B');
  await tapTitle(t, 'Task C');
}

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

Future<Map<String, TaskRow>> byTitle(AppHarness app) async {
  final rows = await app.write(() => app.tasks.listForProject(null));
  return {for (final r in rows) r.title: r};
}

void main() {
  group('bulk update Undo is per row', () {
    tw('a task edited elsewhere is skipped and named, the rest revert',
        (t) async {
      final app = await open(t, seed: three);
      await selectThree(t);
      await t.tap(find.widgetWithText(TfButton, 'Priority'));
      await t.pumpAndSettle();
      await t.tap(find.text('Very high').last);
      await app.settle();
      var rows = await byTitle(app);
      expect(rows.values.every((r) => r.priority == Priority.veryHigh), isTrue);

      // Task B is edited on another screen after the bulk write.
      await app.write(
        () => app.tasks
            .update(rows['Task B']!.id, priority: const Value(Priority.low)),
      );
      await tapToastAction(t, 'Undo');
      await app.settle();

      rows = await byTitle(app);
      expect(rows['Task A']!.priority, Priority.medium);
      expect(rows['Task C']!.priority, Priority.medium);
      expect(rows['Task B']!.priority, Priority.low);
      expect(find.text('2 reverted, 1 skipped: Task B'), findsOneWidget);
    });

    tw('values are captured inside the write, not before it', (t) async {
      final app = await open(t, seed: three);
      final before = await byTitle(app);
      final a = before['Task A']!.id;
      // Lands between the screen's decision and the write's transaction.
      app.tasks.debugBeforeBulkUpdate = () async {
        app.tasks.debugBeforeBulkUpdate = null;
        await app.tasks.update(a, priority: const Value(Priority.low));
      };

      await selectThree(t);
      await t.tap(find.widgetWithText(TfButton, 'Priority'));
      await t.pumpAndSettle();
      await t.tap(find.text('Very high').last);
      await app.settle();
      await tapToastAction(t, 'Undo');
      await app.settle();

      final after = await byTitle(app);
      // A is put back to what it was INSIDE the write (low), not the stale
      // medium read earlier; the others to medium.
      expect(after['Task A']!.priority, Priority.low);
      expect(after['Task B']!.priority, Priority.medium);
      expect(after['Task C']!.priority, Priority.medium);
      expect(find.textContaining('skipped'), findsNothing);
    });

    tw('tag Undo skips a task whose tags changed since and names it',
        (t) async {
      final app = await open(t, seed: (s) async {
        await three(s);
        await s.tag('urgent');
        await s.tag('later');
      });
      await ctrlClick(t, 'Task A');
      await tapTitle(t, 'Task B');
      await t.tap(find.widgetWithText(TfButton, 'Add tag'));
      await app.settle();
      await t.pumpAndSettle();
      await t.tap(find.text('urgent').last);
      await app.settle();
      expectToast('Tag added for 2 tasks.', action: 'Undo');

      final rows = await byTitle(app);
      final later = (await app.write(() => app.tags.list()))
          .firstWhere((x) => x.name == 'later');
      final links0 = app.container.read(taskTagRepositoryProvider);
      final urgent = (await app.write(() => app.tags.list()))
          .firstWhere((x) => x.name == 'urgent');
      await app.write(() => links0.setTagsForTask(
            rows['Task B']!.id,
            {urgent.id, later.id},
          ));
      await tapToastAction(t, 'Undo');
      await app.settle();

      final links = app.container.read(taskTagRepositoryProvider);
      expect(
        await app.write(() => links.tagIdsForTask(rows['Task A']!.id)),
        isEmpty,
      );
      expect(
        await app.write(() => links.tagIdsForTask(rows['Task B']!.id)),
        hasLength(2),
      );
      expect(find.text('1 reverted, 1 skipped: Task B'), findsOneWidget);
    });
  });

  group('delete Undo is per row', () {
    tw('revives the matching tasks, names the changed one, double undo is safe',
        (t) async {
      final app = await open(t, seed: three);
      final rows = await byTitle(app);
      await selectThree(t);
      await t.tap(find.widgetWithText(TfButton, 'Delete'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(TfButton, 'Delete').last);
      await app.settle();
      expect(find.text('Task A'), findsNothing);

      // Another device touched Task B's tombstone: its stamp moved.
      await app.write(() => app.db.customStatement(
          "UPDATE tasks SET hlc = 'zzzz-edited' WHERE id = '${rows['Task B']!.id}'"));
      await tapToastAction(t, 'Undo');
      await app.settle();

      expect(find.text('Task A'), findsOneWidget);
      expect(find.text('Task C'), findsOneWidget);
      expect(find.text('Task B'), findsNothing);
      expect(find.text('2 reverted, 1 skipped: Task B'), findsOneWidget);

      // A second undo of the same entry changes nothing.
      final service = app.container.read(undoServiceProvider);
      expect(await service.undoLast(), UndoResult.gone);
      expect(find.text('Task B'), findsNothing);
    });
  });

  group('Select all uses the visible rows', () {
    tw('collapsed groups are excluded, and the bar says how many are shown',
        (t) async {
      final app = await open(t, seed: (s) async {
        final launch = await s.project('Launch');
        final garden = await s.project('Garden');
        await s.task('L1', project: launch, dueInDays: 0);
        await s.task('L2', project: launch, dueInDays: 0);
        await s.task('G1', project: garden, dueInDays: 0);
        await s.task('G2', project: garden, dueInDays: 0);
      });
      await t.tap(find.text('Group: None'));
      await t.pumpAndSettle();
      await t.tap(find.text('Project').last);
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel('Collapse Launch'));
      await t.pumpAndSettle();
      await app.settle();

      await ctrlClick(t, 'G1');
      await app.settle();
      expect(find.text('1 selected of 2 shown'), findsOneWidget);

      await t.tap(find.text('Select'));
      await t.pumpAndSettle();
      await t.tap(find.text('Select all shown'));
      await t.pumpAndSettle();
      expect(find.text('2 selected of 2 shown'), findsOneWidget);
    });
  });

  group('Delete key', () {
    tw('opens the confirm with counts; Cancel has focus; Enter keeps the task',
        (t) async {
      final app = await open(t, seed: (s) async {
        final task = await s.task('Has parts', dueInDays: 0);
        await s.subtask(task, 'one');
        await s.subtask(task, 'two');
      });
      await focusRow(t, 'Has parts');
      await t.sendKeyEvent(LogicalKeyboardKey.delete);
      await t.pumpAndSettle();

      expect(find.text('Delete this task?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(TfDialog),
          matching: find.text('Tasks'),
        ),
        findsOneWidget,
      );
      expect(find.text('Subtasks'), findsOneWidget);
      expect(find.text('2'), findsWidgets);

      final focus = FocusManager.instance.primaryFocus!.context!;
      expect(
        find.descendant(
          of: find.widgetWithText(TfButton, 'Cancel'),
          matching: find.byElementPredicate((e) => identical(e, focus)),
        ),
        findsOneWidget,
        reason: 'Cancel is the default-focused action',
      );

      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await app.settle();
      await t.pumpAndSettle();
      expect(find.text('Delete this task?'), findsNothing);
      expect(find.text('Has parts'), findsOneWidget);
      expect((await byTitle(app)).containsKey('Has parts'), isTrue);
    });
  });

  group('selection lifetime', () {
    tw('clears on a route change', (t) async {
      final app = await pumpApp(t, useApp: true, seed: three);
      final router = app.container.read(appRouterProvider);
      router.go('/tasks');
      await app.settle();
      final selection = app.container.listen(
        selectionControllerProvider('tasks'),
        (_, __) {},
      );
      addTearDown(selection.close);
      final controller = selection.read();
      await ctrlClick(t, 'Task A');
      expect(controller.count, 1);
      router.go('/projects');
      await app.settle();
      expect(controller.isActive, isFalse);
    });

    tw('drops tasks deleted elsewhere and ends the mode with the last one',
        (t) async {
      final app = await open(t, seed: three);
      final rows = await byTitle(app);
      await ctrlClick(t, 'Task A');
      await tapTitle(t, 'Task B');
      expect(find.textContaining('2 selected'), findsOneWidget);
      await app.write(() => app.tasks.delete(rows['Task A']!.id));
      await t.pumpAndSettle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      await app.write(() => app.tasks.delete(rows['Task B']!.id));
      await t.pumpAndSettle();
      expect(find.textContaining('selected'), findsNothing);
    });

    tw('a filter change leaves a bulk action only the selected, visible rows',
        (t) async {
      final app = await open(t, seed: three);
      await ctrlClick(t, 'Task A');
      await tapTitle(t, 'Task B');
      expect(find.textContaining('2 selected'), findsOneWidget);

      // Filter down to Task B (debounced 200 ms).
      await t.enterText(find.byType(EditableText).first, 'Task B');
      await t.pump(const Duration(milliseconds: 300));
      await app.settle();
      await t.pumpAndSettle();
      expect(find.text('Task A'), findsNothing);
      expect(find.textContaining('1 selected'), findsOneWidget);

      await t.tap(find.widgetWithText(TfButton, 'Complete'));
      await app.settle();
      final rows = await app.write(() => app.tasks.listForProject(null));
      final done = {
        for (final r in rows)
          if (r.status == TaskStatus.completed) r.title,
      };
      expect(done, {'Task B'});
    });
  });

  group('Undo lifetime', () {
    tw('is refused after the 10 minute expiry', (t) async {
      var now = testNow;
      final app = await open(t, seed: three, clock: () => now);
      await ctrlClick(t, 'Task A');
      await t.tap(find.widgetWithText(TfButton, 'Delete'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(TfButton, 'Delete').last);
      await app.settle();
      // The row's exit (collapse) runs for `fast` before it is gone.
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Task A'), findsNothing);

      now = testNow.add(const Duration(minutes: 11));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(find.text('Task A'), findsNothing);
      expect(find.text('It is too late to undo that.'), findsOneWidget);
      await app.dispose(); // cancels the midnight timer a real clock starts
    });

    tw('is gone after an app restart', (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(t, seed: three, db: db);
      await ctrlClick(t, 'Task A');
      await t.tap(find.widgetWithText(TfButton, 'Delete'));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(TfButton, 'Delete').last);
      await app.settle();
      expect(app.container.read(undoServiceProvider).canUndo, isTrue);
      await app.dispose();

      app = await open(t, seed: (_) async {}, db: db);
      final service = app.container.read(undoServiceProvider);
      expect(service.canUndo, isFalse);
      expect(await service.undoLast(), UndoResult.gone);
      expect(find.text('Task A'), findsNothing);
    });
  });

  group('ten thousand tasks', () {
    tw('build stays bounded, select all is linear, the filter is debounced',
        (t) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final seeded = await open(t, db: db, seed: (s) async {
        await s.task('Bulk seed', dueInDays: 0);
      });
      await seeded.write(() async {
        final cols = [
          for (final r
              in await db.customSelect('PRAGMA table_info(tasks)').get())
            r.read<String>('name'),
        ];
        final select = [
          for (final c in cols)
            switch (c) {
              'id' => "t.id || '-' || n.i",
              'task_number' => "t.task_number || '-' || n.i",
              'title' => "'Bulk ' || n.i",
              'position' => 'n.i',
              _ => 't.$c',
            },
        ];
        await db.customStatement(
          'WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i + 1 FROM n '
          'WHERE i < 10000) '
          'INSERT INTO tasks (${cols.join(',')}) '
          'SELECT ${select.join(',')} FROM tasks t, n '
          "WHERE t.title = 'Bulk seed'",
        );
      });
      await seeded.dispose();

      // Build time: best of three mounts of the full list.
      var best = const Duration(days: 1);
      late AppHarness app;
      for (var i = 0; i < 3; i++) {
        final sw = Stopwatch()..start();
        app = await open(t, db: db, seed: (_) async {});
        sw.stop();
        if (sw.elapsed < best) best = sw.elapsed;
        expect(find.byType(TfTaskRow).evaluate().length, lessThan(40));
        if (i < 2) await app.dispose();
      }
      expect(best, lessThan(const Duration(seconds: 20)),
          reason: 'best of three mounts: $best');

      // Select all through the list's own shortcut covers every row.
      await focusRow(t, 'Bulk 1');
      final sw = Stopwatch()..start();
      await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.keyA);
      await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await app.settle();
      sw.stop();
      expect(find.text('10001 selected of 10001 shown'), findsOneWidget);
      expect(sw.elapsed, lessThan(const Duration(seconds: 10)));

      // Typing five characters inside the debounce window applies one filter.
      var changes = 0;
      final sub =
          app.container.listen(taskListFiltersProvider, (_, __) => changes++);
      addTearDown(sub.close);
      final field = find.byType(EditableText).first;
      for (final text in ['B', 'Bu', 'Bul', 'Bulk', 'Bulk 9']) {
        await t.enterText(field, text);
        await t.pump(const Duration(milliseconds: 40));
      }
      expect(changes, 0, reason: 'nothing applied while still typing');
      await t.pump(const Duration(milliseconds: 300));
      expect(changes, 1);
    });

    test('SelectionController.selectAll scales linearly', () {
      Duration time(int n) {
        final ids = [for (var i = 0; i < n; i++) 'id-$i'];
        var best = const Duration(days: 1);
        // Best of many, so a busy machine cannot fail it on one slow sample.
        for (var k = 0; k < 9; k++) {
          final c = SelectionController();
          final sw = Stopwatch()..start();
          c.selectAll(ids);
          sw.stop();
          c.dispose();
          if (sw.elapsed < best) best = sw.elapsed;
        }
        return best;
      }

      final small = time(50000).inMicroseconds + 1;
      final large = time(200000).inMicroseconds + 1;
      // 4x the rows: linear is about 4x, quadratic about 16x.
      expect(large / small, lessThan(12));
    });
  });
}
