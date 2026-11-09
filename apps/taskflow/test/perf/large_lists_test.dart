/// P9-T09 / P7-T45-h (ST-11): the lists stay lazy on a very large database.
///
/// A 10,000-task, 20,000-ledger-row, 2,000-note database (the seeded
/// generator, `package:tf_data/large_data.dart`) is mounted in the real
/// screens. The tests assert what the user's phone would pay for: only the
/// rows near the viewport are built (a few dozen, not thousands), scrolling a
/// long way keeps it that way, and the first frame arrives inside a generous
/// budget. A list that built every row (a `ListView(children: [...])` or a
/// `Column` in a scroll view) fails the row cap at once.
///
/// Measured times are printed (`perf:` lines); see
/// `docs/handoff/P9-perf-budgets.md` for the reference run.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/features/finance/transactions/transactions_screen.dart';
import 'package:taskflow/src/features/notes/notes_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/large_data.dart';
import 'package:tf_data/tf_data.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/pump_app.dart';

/// No viewport at 1280x1600 shows more than this many rows.
const int maxBuiltRows = 120;

late TaskFlowDatabase _db;

GoRouter _tasksRouter() => GoRouter(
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

int _built(Finder rows) => rows.evaluate().length;

/// The most children any lazy list on screen has built right now: the rows
/// (and headings) a `ListView.builder` / `SliverList` holds. Independent of
/// the row widget, so it also covers the table.
int _builtItems(WidgetTester tester) {
  var most = 0;
  for (final r in tester.allRenderObjects) {
    if (r is RenderSliverMultiBoxAdaptor && r.childCount > most) {
      most = r.childCount;
    }
  }
  return most;
}

Future<int> _count(String table) async => (await _db
        .customSelect('SELECT COUNT(*) AS n FROM $table '
            'WHERE deleted_at IS NULL')
        .getSingle())
    .read<int>('n');

/// Scrolls the first [Scrollable] a long way and settles.
Future<void> _scrollFar(WidgetTester tester, {required double pixels}) async {
  final scrollable = find.byType(Scrollable).first;
  for (var i = 0; i < 8; i++) {
    await tester.drag(scrollable, Offset(0, -pixels / 8));
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    _db = TaskFlowDatabase(NativeDatabase.memory());
    // "Today" of the pumped app, so Today and overdue are populated.
    await LargeDataGenerator(today: testToday).populate(_db);
  });
  tearDownAll(() => _db.close());

  testWidgets('Tasks: 10,000 tasks build only the visible rows',
      (tester) async {
    final watch = Stopwatch()..start();
    await pumpApp(
      tester,
      router: _tasksRouter(),
      db: _db,
      size: const Size(1280, 1600),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    watch.stop();
    // ignore: avoid_print
    print('perf: Tasks first frames on 10k tasks ${watch.elapsedMilliseconds} '
        'ms (budget 30000 ms)');
    expect(watch.elapsed, lessThanOrEqualTo(const Duration(seconds: 30)));

    // The tab counts come from SQL and show the size of the data set.
    final tabs = tester.widget<TfTabs>(find.byType(TfTabs)).tabs;
    final all = int.parse(tabs.firstWhere((t) => t.label == 'All').count!);
    expect(all, greaterThan(3000));

    // All tab: thousands of rows, a screenful built.
    await tester.tap(find.descendant(
      of: find.byType(TfTabs),
      matching: find.textContaining('All'),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final rows = find.byType(TfTaskRow);
    expect(_built(rows), greaterThan(5));
    expect(_built(rows), lessThan(maxBuiltRows),
        reason: 'only the visible rows of $all tasks may be built');
    expect(_builtItems(tester), lessThan(maxBuiltRows));

    final first = tester.widget<TfTaskRow>(rows.first).title;
    await _scrollFar(tester, pixels: 60000);
    expect(_built(rows), lessThan(maxBuiltRows),
        reason: 'after a long scroll still only the visible rows');
    expect(tester.widget<TfTaskRow>(rows.first).title, isNot(first),
        reason: 'the list really moved');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('Notes: 2,000 notes build only the visible tiles',
      (tester) async {
    final watch = Stopwatch()..start();
    await pumpApp(tester, home: const NotesScreen(), db: _db);
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    watch.stop();
    // ignore: avoid_print
    print('perf: Notes first frames on 2k notes ${watch.elapsedMilliseconds} '
        'ms (budget 20000 ms)');
    expect(watch.elapsed, lessThanOrEqualTo(const Duration(seconds: 20)));
    expect(await _count('notes'), 2000);
    expect(_builtItems(tester), inInclusiveRange(4, maxBuiltRows));
    await _scrollFar(tester, pixels: 40000);
    expect(_builtItems(tester), inInclusiveRange(4, maxBuiltRows));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 12));
  });

  for (final (name, platform, size) in [
    ('table', TfPlatformKind.desktop, const Size(1280, 1600)),
    ('grouped list', TfPlatformKind.android, const Size(480, 1600)),
  ]) {
    testWidgets(
        'Transactions $name: 20,000 ledger rows build only the visible '
        'rows', (tester) async {
      final watch = Stopwatch()..start();
      await pumpApp(
        tester,
        home: const TransactionsScreen(),
        db: _db,
        platform: platform,
        size: size,
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      watch.stop();
      // ignore: avoid_print
      print('perf: Transactions $name first frames on 20k rows '
          '${watch.elapsedMilliseconds} ms (budget 60000 ms)');
      expect(watch.elapsed, lessThanOrEqualTo(const Duration(seconds: 60)));
      expect(await _count('transactions'), greaterThan(19000));
      expect(_builtItems(tester), inInclusiveRange(4, maxBuiltRows));
      await _scrollFar(tester, pixels: 80000);
      expect(_builtItems(tester), inInclusiveRange(4, maxBuiltRows));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}
