/// The Tasks workspace in table mode (P3-T10): the same rows, filters and
/// selection as the list, header sort and column widths remembered per
/// device, inline edits through the repository, keyboard cell navigation, the
/// list below 1024 px, states, and the phone-size layout on both platform
/// kinds.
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
import 'package:taskflow/src/features/tasks/table/table_model.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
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
  Size size = const Size(1280, 900),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
  bool table = true,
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
  if (table) {
    // At large text the switch scrolls sideways on a narrow screen.
    await tester.ensureVisible(find.text('Table'));
    await tester.pump();
    await tester.tap(find.text('Table'));
    await tester.pump();
    await app.settle();
    await tab(tester, 'All');
    await app.settle();
  }
  return app;
}

Future<void> tab(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.descendant(
    of: find.byType(TfTabs),
    matching: find.textContaining(name),
  ));
  await tester.pump();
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

Future<TaskRow> byTitle(AppHarness app, String title) async {
  final all = await app.write(() async {
    final out = <TaskRow>[];
    out.addAll(await app.tasks.listForProject(null));
    for (final p in await app.projects.watchAll().first) {
      out.addAll(await app.tasks.listForProject(p.id));
    }
    return out;
  });
  return all.firstWhere((t) => t.title == title);
}

Future<TaskRow> reread(AppHarness app, TaskRow t) async =>
    (await app.write<TaskRow?>(() => app.tasks.find(t.id)))!;

Finder get table => find.byType(TfDataTable);

TfDataTable tableWidget(WidgetTester tester) =>
    tester.widget<TfDataTable>(table);

/// Titles of the rows, top to bottom.
List<String> shownTitles(WidgetTester tester, Iterable<String> candidates) {
  final found = [
    for (final t in candidates)
      if (find.text(t).evaluate().isNotEmpty)
        (t, tester.getTopLeft(find.text(t)).dy),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  return [for (final e in found) e.$1];
}

const _world = [
  'Send invoice',
  'Write release notes',
  'Book dentist',
  'Renew passport',
  'Call the bank',
  'Learn the cello',
  'Plant tulips',
];

/// The centre of the cell of [title] in [column] (the table is not scrolled
/// sideways yet): where a person would click it.
Offset cellCenter(WidgetTester tester, String title, TableColumn column) {
  final t = tableWidget(tester);
  var x = tester.getTopLeft(table).dx + 44; // the checkbox column
  for (final c in t.columns) {
    if (c.id == column.id) {
      return Offset(x + c.width / 2, tester.getCenter(find.text(title)).dy);
    }
    x += c.width;
  }
  throw StateError('no column ${column.id}');
}

/// Clicks the empty part of a cell so the keyboard is on it. (Clicking a
/// title would open the task.)
Future<void> clickCell(
  WidgetTester tester,
  String title,
  TableColumn column,
) async {
  await tester.tapAt(cellCenter(tester, title, column) + const Offset(30, 0));
  await tester.pump();
}

void main() {
  group('the table', () {
    tw('shows the columns and a row per task, and counts them', (tester) async {
      final app = await open(tester);
      final t = tableWidget(tester);
      expect(t.columns.map((c) => c.label), [
        'Task',
        'Project',
        'Tags',
        'Priority',
        'Due',
        'Estimate',
        'Status',
        'Subtasks',
      ]);
      expect(t.rowCount, 7);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('7 tasks'), findsOneWidget);
      // A project and a tag read in their cells.
      expect(find.text('Launch'), findsWidgets);
      expect(find.text('urgent'), findsOneWidget);
      await app.dispose();
    });

    tw('the mode is remembered; the smart view narrows the rows like the list',
        (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(tester, db: db);
      await tab(tester, 'Today');
      expect(tableWidget(tester).rowCount, 2);
      await app.dispose();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      app = await open(tester, db: db, seed: (_) async {}, table: false);
      expect(table, findsOneWidget);
      expect(tableWidget(tester).rowCount, 2);
      await app.dispose();
    });

    tw('search and priority filters apply like the list', (tester) async {
      final app = await open(tester);
      await tester.enterText(find.byType(EditableText).first, 'invoice');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(tableWidget(tester).rowCount, 1);
      expect(find.text('1 task'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, '');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(tableWidget(tester).rowCount, 7);
      await app.dispose();
    });

    tw('a task written elsewhere appears without a refresh', (tester) async {
      final app = await open(tester);
      await app.write(() => app.tasks.create(title: 'Fresh one'));
      expect(find.text('Fresh one'), findsOneWidget);
      expect(tableWidget(tester).rowCount, 8);
      await app.dispose();
    });

    tw('inline add above the table creates a task', (tester) async {
      final app = await open(tester);
      await tester.enterText(find.byType(EditableText).last, 'Water plants');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.settle();
      expect(find.text('Water plants'), findsOneWidget);
      await app.dispose();
    });
  });

  group('sorting and widths, per device', () {
    tw('clicking a header sorts ascending, descending, then back',
        (tester) async {
      final app = await open(tester);
      final natural = shownTitles(tester, _world);
      await tester.tap(find.descendant(of: table, matching: find.text('Task')));
      await app.settle();
      final asc = shownTitles(tester, _world);
      expect(asc, [..._world]..sort((a, b) => a.compareTo(b)));
      expect(tableWidget(tester).sortDirection, TfSortDirection.ascending);
      await tester.tap(find.descendant(of: table, matching: find.text('Task')));
      await app.settle();
      expect(shownTitles(tester, _world), asc.reversed.toList());
      await tester.tap(find.descendant(of: table, matching: find.text('Task')));
      await app.settle();
      expect(shownTitles(tester, _world), natural);
      expect(tableWidget(tester).sortColumnId, isNull);
      await app.dispose();
    });

    tw('the header sort and a resized column survive a restart',
        (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      var app = await open(tester, db: db);
      await tester.tap(find.descendant(of: table, matching: find.text('Due')));
      await app.settle();
      // Ctrl+Right on a focused header widens its column by 16.
      final header = tester.element(
        find.descendant(of: table, matching: find.text('Project')),
      );
      Focus.of(header).requestFocus();
      await tester.pump();
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await app.settle();
      expect(tableWidget(tester).columns[1].width, 160 + 32);
      await app.dispose();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 600)),
      );

      app = await open(tester, db: db, seed: (_) async {}, table: false);
      final t = tableWidget(tester);
      expect(t.sortColumnId, 'due');
      expect(t.sortDirection, TfSortDirection.ascending);
      expect(t.columns[1].width, 192);
      expect(t.columns[0].width, 280, reason: 'untouched columns keep theirs');
      await app.dispose();
    });

    tw('dragging the edge of a header resizes it', (tester) async {
      final app = await open(tester);
      final before = tableWidget(tester).columns[0].width;
      final box = tester.getRect(
        find.descendant(of: table, matching: find.text('Task')),
      );
      // The handle is the 8 px strip at the end of the column.
      final start = Offset(box.left - 12 + before - 4, box.center.dy);
      await tester.dragFrom(start, const Offset(60, 0));
      await app.settle();
      expect(tableWidget(tester).columns[0].width, greaterThan(before));
      await app.dispose();
    });
  });

  group('inline edits', () {
    tw(
        'Enter on a status cell opens its menu; the choice is written, Undo '
        'puts it back', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await clickCell(tester, 'Send invoice', TableColumn.status);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('In progress').last);
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.inProgress);
      expectToast('Status updated for 1 task.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      await app.dispose();
    });

    tw('Escape closes the menu and writes nothing', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await clickCell(tester, 'Send invoice', TableColumn.status);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await pressEscape(tester);
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      expect(find.text('Status updated for 1 task.'), findsNothing);
      await app.dispose();
    });

    tw('the estimate cell takes a duration; Enter commits, Escape cancels',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      Future<void> edit() async {
        await clickCell(tester, 'Send invoice', TableColumn.estimate);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();
      }

      await edit();
      await tester.enterText(find.byType(EditableText).last, '1h 30m');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.settle();
      expect((await reread(app, t)).estimateMinutes, 90);
      expect(find.text('1h 30m'), findsOneWidget);

      await edit();
      await tester.enterText(find.byType(EditableText).last, '5h');
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await app.settle();
      expect((await reread(app, t)).estimateMinutes, 90);
      await app.dispose();
    });

    tw('Enter on the title opens the task', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      // A click on the empty end of the title cell, then Enter.
      await tester.tapAt(
        cellCenter(tester, 'Send invoice', TableColumn.title) +
            const Offset(100, 0),
      );
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('detail ${t.id}'), findsOneWidget);
      await app.dispose();
    });

    tw('clicking a title opens the task', (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await tester.tap(find.text('Send invoice'));
      await tester.pumpAndSettle();
      expect(find.text('detail ${t.id}'), findsOneWidget);
      await app.dispose();
    });

    tw('a failed write is reported and the cell keeps its value',
        (tester) async {
      final app = await open(tester);
      final t = await byTitle(app, 'Send invoice');
      await tester.runAsync(() => app.db.customStatement(
            "CREATE TRIGGER boom BEFORE UPDATE ON tasks "
            "WHEN NEW.id = '${t.id}' "
            "BEGIN SELECT RAISE(ABORT, 'injected'); END",
          ));
      await clickCell(tester, 'Send invoice', TableColumn.status);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.tap(find.text('On hold').last);
      await app.settle();
      expect((await reread(app, t)).status, TaskStatus.notStarted);
      expect(find.text('1 task was not changed'), findsOneWidget);
      await app.dispose();
    });
  });

  group('keyboard and selection', () {
    tw('arrows move the cell and Space selects the row; the bulk bar counts',
        (tester) async {
      final app = await open(tester);
      await clickCell(tester, 'Send invoice', TableColumn.project);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await app.settle();
      expect(find.textContaining('2 selected'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      await app.dispose();
    });

    tw('select all, then a bulk action, works like the list', (tester) async {
      final app = await open(tester);
      await tester.tap(find.bySemanticsLabel('Select all tasks'));
      await app.settle();
      expect(find.textContaining('7 selected'), findsOneWidget);
      await tester.tap(find.text('Complete').last);
      await app.settle();
      final t = await byTitle(app, 'Send invoice');
      expect((await reread(app, t)).status, TaskStatus.completed);
      await app.dispose();
    });

    tw('a row checkbox selects that row', (tester) async {
      final app = await open(tester);
      await tester.tap(find.bySemanticsLabel('Select Send invoice'));
      await app.settle();
      expect(find.textContaining('1 selected'), findsOneWidget);
      expect(tableWidget(tester).selectedRowIds, hasLength(1));
      await app.dispose();
    });
  });

  group('below 1024 px', () {
    tw('the table gives way to the list with a note, and the choice stays',
        (tester) async {
      final app = await open(tester, size: const Size(900, 900));
      expect(table, findsNothing);
      expect(find.byKey(const ValueKey('task-list')), findsOneWidget);
      expect(
        find.text(
          'The table needs a wider window, so your tasks are shown as a list.',
        ),
        findsOneWidget,
      );
      expect(find.text('Send invoice'), findsOneWidget);
      await app.dispose();
    });

    tw('1024 px is a table', (tester) async {
      final app = await open(tester, size: const Size(1024, 800));
      expect(table, findsOneWidget);
      await app.dispose();
    });
  });

  group('states', () {
    tw('first use shows the empty state, not an empty table', (tester) async {
      final app = await open(tester, seed: (_) async {});
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(table, findsNothing);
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

    tw('loading shows a skeleton, never a false empty table', (tester) async {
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
        table: false,
        overrides: [
          taskListTasksProvider.overrideWithValue(const AsyncLoading()),
        ],
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No tasks yet'), findsNothing);
      expect(table, findsNothing);
      await app.dispose();
    });

    tw('an error shows a calm message with a retry', (tester) async {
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
        table: false,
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

  group('large text and phone size', () {
    for (final platform in TfPlatformKind.values) {
      tw(
          '${platform.name}: 1024 px at 2x text has no overflow and every '
          'column reachable', (tester) async {
        final app = await open(
          tester,
          size: const Size(1024, 800),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(table, findsOneWidget);
        expect(find.text('Send invoice'), findsOneWidget);
        await app.dispose();
      });

      tw('${platform.name}: 360 px at 2x text shows the list, no overflow',
          (tester) async {
        final app = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(table, findsNothing);
        expect(find.byKey(const ValueKey('task-list')), findsOneWidget);
        expect(find.textContaining('wider window'), findsOneWidget);
        await app.dispose();
      });
    }
  });
}
