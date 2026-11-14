/// The Tasks workspace in board mode (P3-T09): columns by status, the same
/// filters and selection as the list, drag and keyboard moves through the
/// repository with guarded writes and Undo, the Done column, persistence,
/// states, and the phone-size layout on both platform kinds.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart'
    show AsyncError, AsyncLoading;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/tasks/task_list_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

import 'tasks_mode_support.dart';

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

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  TaskFlowDatabase? db,
  Size size = const Size(1900, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
  bool board = true,
}) async {
  final app = await pumpApp(
    tester,
    router: _router(),
    seed: seed ?? (s) async => s.world(),
    db: db,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: overrides,
  );
  if (board) {
    await chooseTasksMode(tester, 'Board');
    await tester.pump();
    await app.settle();
    await tab(tester, 'All');
    await app.settle();
  }
  return app;
}

Future<void> tab(WidgetTester tester, String name) async {
  await tester.tap(find.descendant(
    of: find.byType(TfTabs),
    matching: find.textContaining(name),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

/// Ends the test with the tree unmounted, so no live Drift stream or timer is
/// left running, and lets the view-state debounce and toast timers run out.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

Finder card(TaskRow t) => find.byKey(ValueKey('board-card-${t.id}'));

Future<TaskRow> byTitle(AppHarness app, String title) async {
  final all = await app.write(() async {
    final out = <TaskRow>[];
    out.addAll(await app.tasks.listForProject(null));
    for (final p in await app.projects.watchAll().first) {
      out.addAll(await app.tasks.listForProject(p.id));
    }
    out.addAll(await app.tasks.watchRecentlyClosed(sinceMillis: 0).first);
    return out;
  });
  return all.firstWhere((t) => t.title == title);
}

Future<TaskRow> reread(AppHarness app, TaskRow t) async =>
    (await app.write<TaskRow?>(() => app.tasks.find(t.id)))!;

/// Drags [from] to [to] in small steps, as a mouse does.
Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
  final g = await tester.startGesture(from);
  await g.moveBy(const Offset(0, 12));
  await tester.pump();
  const steps = 8;
  final d = to - from;
  for (var i = 1; i <= steps; i++) {
    await g.moveTo(from + d * (i / steps));
    await tester.pump();
  }
  await g.up();
  await tester.pump();
}

/// The point inside the column titled [title], [below] pixels under its title.
Offset inColumn(WidgetTester tester, String title, {double below = 160}) {
  final t = tester.getCenter(find
      .descendant(
        of: find.byType(TfKanbanBoard),
        matching: find.text(title),
      )
      .first);
  return t + Offset(0, below);
}

void main() {
  group('the board', () {
    tw('shows the six status columns with counts and the tasks in them',
        (tester) async {
      final app = await open(tester);
      for (final name in [
        'Not started',
        'Pending',
        'In progress',
        'On hold',
        'Completed',
        'Cancelled',
      ]) {
        expect(
          find.descendant(
              of: find.byType(TfKanbanBoard), matching: find.text(name)),
          findsOneWidget,
          reason: name,
        );
      }
      // Seven open tasks, all not started, and Pay rent in Completed.
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Learn the cello'), findsOneWidget);
      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.bySemanticsLabel('Not started, 7'), findsOneWidget);
      expect(find.bySemanticsLabel('Completed, 1'), findsOneWidget);
      expect(find.bySemanticsLabel('In progress, 0'), findsOneWidget);
      expect(find.text('Done and Cancelled show the last 14 days.'),
          findsOneWidget);
      await app.dispose();
    });

    tw('the mode and the smart view are remembered across a restart',
        (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(tester, db: db);
      await tab(tester, 'Upcoming');
      await app.dispose();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      app = await open(tester, db: db, seed: (_) async {}, board: false);
      expect(find.byType(TfKanbanBoard), findsOneWidget);
      final tabs = tester.widget<TfTabs>(find.byType(TfTabs));
      expect(tabs.tabs[tabs.selectedIndex].label, 'Upcoming');
      await app.dispose();
    });

    tw('the smart view narrows the board like the list', (tester) async {
      final app = await open(tester);
      await tab(tester, 'Today');
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Book dentist'), findsNothing);
      await app.dispose();
    });

    tw('search and priority filters apply to every column', (tester) async {
      final app = await open(tester);
      await tester.enterText(find.byType(EditableText).first, 'invoice');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Book dentist'), findsNothing);
      // The closed column obeys the same text filter.
      expect(find.text('Pay rent'), findsNothing);
      await tester.enterText(find.byType(EditableText).first, '');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(find.text('Pay rent'), findsOneWidget);
      expect(find.text('Book dentist'), findsOneWidget);
      await app.dispose();
    });

    tw('a task written elsewhere appears without a refresh', (tester) async {
      final app = await open(tester);
      await app.write(() => app.tasks.create(
            title: 'Fresh',
            status: TaskStatus.inProgress,
          ));
      expect(find.text('Fresh'), findsOneWidget);
      expect(find.bySemanticsLabel('In progress, 1'), findsOneWidget);
      await app.dispose();
    });

    tw('inline add at the foot of a column creates a task in that status',
        (tester) async {
      final app = await open(tester);
      final add = find.descendant(
        of: find.byKey(const ValueKey('board-add-in_progress')),
        matching: find.text('Add task'),
      );
      await tester.ensureVisible(add);
      await tester.pump();
      await tester.tap(add);
      await tester.pump();
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('board-add-in_progress')),
          matching: find.byType(EditableText),
        ),
        'Pour concrete',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.settle();
      final t = await byTitle(app, 'Pour concrete');
      expect(t.status, TaskStatus.inProgress);
      expect(find.text('Pour concrete'), findsOneWidget);
      await app.dispose();
    });
  });

  group('moving cards', () {
    tw('dragging a card to another column changes its status; Undo puts it back',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await drag(
        tester,
        tester.getCenter(card(t)),
        inColumn(tester, 'In progress', below: 300),
      );
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.inProgress);
      expect(find.bySemanticsLabel('In progress, 1'), findsOneWidget);
      expectToast('Send invoice moved to In progress.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      expect(find.bySemanticsLabel('In progress, 0'), findsOneWidget);
      await app.dispose();
    });

    tw('dropping on Completed sets completed_at; reopening clears it',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Write release notes');
      await drag(
        tester,
        tester.getCenter(card(t)),
        inColumn(tester, 'Completed', below: 200),
      );
      await app.settle();
      final done = await reread(app, t);
      expect(done.status, TaskStatus.completed);
      expect(done.completedAt, isNotNull);
      expect(find.bySemanticsLabel('Completed, 2'), findsOneWidget);

      await drag(
        tester,
        tester.getCenter(card(done)),
        inColumn(tester, 'Pending', below: 200),
      );
      await app.settle();
      final back = await reread(app, t);
      expect(back.status, TaskStatus.pending);
      expect(back.completedAt, isNull);
      await app.dispose();
    });

    tw('Undo is refused when the task changed since', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await drag(
        tester,
        tester.getCenter(card(t)),
        inColumn(tester, 'On hold', below: 300),
      );
      await app.settle();
      await app
          .write(() => app.tasks.update(t.id, title: const Value('Edited')));
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.onHold);
      await app.dispose();
    });

    tw('a card that changed elsewhere since it was drawn is not moved',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      final from = tester.getCenter(card(t));
      final to = inColumn(tester, 'In progress', below: 300);
      final g = await tester.startGesture(from);
      await g.moveBy(const Offset(0, 12));
      await tester.pump();
      await g.moveTo(to);
      await tester.pump();
      // Written behind the board's back: the drop below still holds the card
      // as it was drawn, because no frame has shown the edit yet.
      await tester.runAsync(
        () => app.tasks.update(t.id, notes: const Value('edited elsewhere')),
      );
      await g.up();
      await tester.pump();
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      expectToast(
        'That task changed somewhere else, so it was not moved. '
        'The board shows how it is now.',
      );
      await app.dispose();
    });

    tw('a failed write leaves the card where it was and says so',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await tester.runAsync(() => app.db.customStatement(
            "CREATE TRIGGER boom BEFORE UPDATE ON tasks "
            "WHEN NEW.id = '${t.id}' "
            "BEGIN SELECT RAISE(ABORT, 'injected'); END",
          ));
      await drag(
        tester,
        tester.getCenter(card(t)),
        inColumn(tester, 'In progress', below: 300),
      );
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      expectToast('The task could not be moved. It stays where it was.');
      expect(find.bySemanticsLabel('Not started, 7'), findsOneWidget);
      await app.dispose();
    });

    tw('dropping between two cards of a project reorders by position',
        (tester) async {
      final app = await open(tester, seed: (s) async {
        await s.task('First', position: 1000);
        await s.task('Second', position: 2000);
        await s.task('Third', position: 3000);
      });
      final third = await byTitle(app, 'Third');
      final first = await byTitle(app, 'First');
      // Onto the first card: goes before it.
      await drag(
        tester,
        tester.getCenter(card(third)),
        tester.getTopLeft(card(first)) + const Offset(40, 6),
      );
      await app.settle();
      final order = (await app.write(() => app.tasks.listForProject(null)))
          .map((t) => t.title)
          .toList();
      expect(order, ['Third', 'First', 'Second']);
      expect((await reread(app, third)).status, TaskStatus.notStarted);
      await app.dispose();
    });
  });

  group('without a pointer', () {
    tw('Alt+Right moves a focused card to the next column, Alt+Left back',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      final el = tester.element(find
          .descendant(
            of: card(t),
            matching: find.byType(Text),
          )
          .first);
      Focus.of(el).requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.pending);
      expectToast('Send invoice moved to Pending.', action: 'Undo');
      await app.dispose();
    });

    tw('x selects a focused card and the bulk bar counts it', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      final el = tester.element(find
          .descendant(
            of: card(t),
            matching: find.byType(Text),
          )
          .first);
      Focus.of(el).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyX);
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      await app.dispose();
    });

    tw('clicking a card opens the task', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await tester.tap(card(t));
      await tester.pumpAndSettle();
      expect(find.text('detail ${t.id}'), findsOneWidget);
      await app.dispose();
    });

    tw('the card menu moves it to any column', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await tester.tap(find.bySemanticsLabel('Actions for Send invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Move to column'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('On hold').last);
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.onHold);
      await app.dispose();
    });
  });

  group('selection and bulk actions', () {
    tw('the bulk bar works on cards from different columns', (tester) async {
      final app = await open(tester);
      final a = await byTitle(app, 'Send invoice');
      final done = await byTitle(app, 'Pay rent');
      await tester.tap(find.bySemanticsLabel('Actions for Send invoice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Select').last);
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      // Shift is not available in a test tap; toggle the second with Ctrl.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.tap(card(done));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await app.settle();
      expect(find.textContaining('2 selected'), findsOneWidget);
      await tester.tap(find.text('Complete').last);
      await app.settle();
      expect((await reread(app, a)).status, TaskStatus.completed);
      await app.dispose();
    });
  });

  group('states', () {
    tw('first use shows the empty state, not empty columns', (tester) async {
      final app = await open(tester, seed: (_) async {});
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.byType(TfKanbanBoard), findsNothing);
      await app.dispose();
    });

    tw('filters that match nothing offer to clear them', (tester) async {
      final app = await open(tester);
      await tester.enterText(find.byType(EditableText).first, 'zzzz');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(find.text('No tasks match'), findsOneWidget);
      await tester.tap(find.text('Clear filters'));
      await app.settle();
      expect(find.text('Send invoice'), findsOneWidget);
      await app.dispose();
    });

    tw('loading shows a skeleton, never a false empty board', (tester) async {
      final app = await open(
        tester,
        board: false,
        overrides: [
          taskListTasksProvider.overrideWithValue(const AsyncLoading()),
        ],
      );
      await tester.tap(find.text('Board'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No tasks yet'), findsNothing);
      expect(find.byType(TfKanbanBoard), findsNothing);
      await app.dispose();
    });

    tw('an error shows a calm message with a retry', (tester) async {
      // Board is the remembered mode of this database.
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(tester, db: db);
      await app.dispose();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      app = await open(
        tester,
        db: db,
        seed: (_) async {},
        board: false,
        overrides: [
          taskListTasksProvider.overrideWithValue(
            AsyncError(StateError('boom'), StackTrace.empty),
          ),
        ],
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TfErrorState), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
      await app.dispose();
    });
  });

  group('phone size, 360 px at 2x text', () {
    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: one column at a time, no overflow, cards reachable',
          (tester) async {
        final app = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(TfKanbanBoard), findsOneWidget);
        // The first column is on screen with its cards.
        expect(find.text('Send invoice'), findsOneWidget);
        expect(find.bySemanticsLabel('Not started, 7'), findsOneWidget);
        // Snap scroll: the board pages sideways.
        expect(find.byType(PageView), findsOneWidget);
        // The page scrolls to the board; the card menu offers the move.
        await tester
            .ensureVisible(find.bySemanticsLabel('Actions for Send invoice'));
        await tester.pump();
        await tester.tap(find.bySemanticsLabel('Actions for Send invoice'));
        await tester.pumpAndSettle();
        expect(find.text('Move to column'), findsOneWidget);
        await tester.tap(find.text('Move to column'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('On hold').last);
        await app.settle();
        expect(
          (await reread(app, await byTitle(app, 'Send invoice'))).status,
          TaskStatus.onHold,
        );
        expect(tester.takeException(), isNull);
        await app.dispose();
      });
    }
  });
}
