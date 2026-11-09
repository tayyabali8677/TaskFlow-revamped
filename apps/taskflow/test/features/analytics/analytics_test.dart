/// Analytics (P7-T24, S-77): charts from stored data, a plain "not enough
/// data" statement per chart, one failing read leaving the others alone, the
/// period picker, choosing charts, the spoken summary and the same numbers as
/// text, phone size at 2x text on both platform kinds, keyboard operation.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/analytics/analytics_providers.dart';
import 'package:taskflow/src/features/analytics/analytics_screen.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      // Unmount the live streams before the test ends.
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

class _CelebrationsOff extends CelebrationsEnabledNotifier {
  @override
  Future<bool> build() async => false;
}

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 1400),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: const Scaffold(body: AnalyticsScreen()),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: [
      // Completing a task earns XP now; no card over the screen.
      celebrationsEnabledProvider.overrideWith(_CelebrationsOff.new),
      ...overrides,
    ],
  );
  await app.settle();
  return app;
}

/// A task that was created on [created] and, when [done] is given, completed
/// at that local time (the id carries the creation time, as a native task's).
Future<TaskRow> oldTask(
  Seeder s,
  String title, {
  required DateTime created,
  DateTime? done,
  Priority priority = Priority.medium,
  int? estimate,
}) async {
  final repo = s.container.read(taskRepositoryProvider);
  final row = await repo.create(
    id: Uuid.v7(at: created).toString(),
    title: title,
    priority: priority,
    estimateMinutes: estimate,
  );
  if (done != null) {
    await repo.update(
      row.id,
      status: const Value(TaskStatus.completed),
      completedAt: Value(done.millisecondsSinceEpoch),
    );
  }
  return row;
}

FocusRecord session(String id, DateTime at,
        {String? taskId, int minutes = 25}) =>
    FocusRecord(
      id: id,
      kind: FocusPhase.work,
      taskId: taskId,
      taskTitle: null,
      startedAtMs: at.millisecondsSinceEpoch,
      endedAtMs: at.millisecondsSinceEpoch + minutes * 60000,
      plannedSeconds: minutes * 60,
      actualSeconds: minutes * 60,
      completed: true,
      localDate: LocalDate(at.year, at.month, at.day),
    );

/// A month of activity ending on the test's today (2026-11-01).
Future<void> richWorld(Seeder s) async {
  final a = await oldTask(s, 'A',
      created: DateTime(2026, 10, 5),
      done: DateTime(2026, 10, 6, 9, 10),
      priority: Priority.high,
      estimate: 30);
  await oldTask(s, 'B',
      created: DateTime(2026, 10, 6),
      done: DateTime(2026, 10, 7, 9, 40),
      priority: Priority.high);
  final c = await oldTask(s, 'C',
      created: DateTime(2026, 10, 12),
      done: DateTime(2026, 10, 13, 14, 5),
      priority: Priority.medium,
      estimate: 20);
  await oldTask(s, 'D',
      created: DateTime(2026, 10, 13),
      done: DateTime(2026, 10, 14, 14, 30),
      priority: Priority.low);
  await oldTask(s, 'E',
      created: DateTime(2026, 10, 19),
      done: DateTime(2026, 10, 20, 9, 50),
      priority: Priority.veryHigh);
  await oldTask(s, 'F',
      created: DateTime(2026, 10, 20), done: DateTime(2026, 10, 21, 22, 15));
  // The monthly report is for the month the period ends in: today is 1 Nov.
  await oldTask(s, 'G',
      created: DateTime(2026, 11, 1, 8),
      done: DateTime(2026, 11, 1, 8, 30),
      priority: Priority.low);
  await oldTask(s, 'Open 1', created: DateTime(2026, 10, 25));
  await oldTask(s, 'Open 2', created: DateTime(2026, 10, 26));
  final focus = s.container.read(focusSessionRepositoryProvider);
  await focus.append(session('f1', DateTime(2026, 10, 6, 9), taskId: a.id));
  await focus.append(session('f2', DateTime(2026, 10, 7, 10)));
  await focus.append(session('f3', DateTime(2026, 10, 13, 14), taskId: c.id));
  await focus.append(session('f4', DateTime(2026, 10, 14, 15)));
  await focus.append(session('f5', DateTime(2026, 10, 20, 9)));
  final moods = s.container.read(moodRepositoryProvider);
  await moods.log(LocalDate(2026, 10, 6), 2);
  await moods.log(LocalDate(2026, 10, 7), 4);
  await moods.log(LocalDate(2026, 10, 13), 3);
  await moods.log(LocalDate(2026, 10, 14), 5);
  final habits = s.container.read(habitRepositoryProvider);
  final h =
      await habits.create(name: 'Read', startDate: LocalDate(2026, 10, 1));
  for (var d = 1; d <= 20; d += 2) {
    await habits.complete(h.id, LocalDate(2026, 10, d));
  }
  final goals = s.container.read(goalRepositoryProvider);
  final g = await goals.create(title: 'Ship it', quarter: '2026-Q4');
  await goals.addKeyResult(g.id, title: 'Pages', target: 10, current: 3);
}

Finder chart(String key) => find.byKey(ValueKey('chart-$key'));
Finder needs(String key) => find.byKey(ValueKey('chart-$key-needs'));
Finder summary(String key) => find.byKey(ValueKey('chart-$key-summary'));

const List<String> allCharts = [
  'trend',
  'velocity',
  'status',
  'priority',
  'timePerPriority',
  'estimates',
  'heatmap',
  'burndown',
  'timePerProject',
  'timePerArea',
  'focus',
  'habits',
  'mood',
  'goals',
  'monthly',
];

String textOf(WidgetTester t, Finder f) =>
    (t.widget(f) as Text).data ?? (t.widget(f) as Text).textSpan!.toPlainText();

void main() {
  tw('with data, the charts render with a summary and the lead tile',
      (t) async {
    await open(t, seed: richWorld);
    for (final k in [
      'trend',
      'status',
      'priority',
      'heatmap',
      'burndown',
      'focus',
      'habits',
      'mood',
      'goals',
      'monthly',
    ]) {
      expect(chart(k), findsOneWidget, reason: k);
      expect(needs(k), findsNothing, reason: '$k should have data');
      expect(summary(k), findsOneWidget, reason: k);
    }
    expect(textOf(t, find.byKey(const ValueKey('analytics-score'))),
        matches(RegExp(r'^\d+ out of 100$')));
    expect(find.byKey(const ValueKey('figure-completed')), findsOneWidget);
    expect(find.byKey(const ValueKey('analytics-range')), findsOneWidget);
    // 7 completions in the last 30 days.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('figure-completed')),
        matching: find.text('7'),
      ),
      findsOneWidget,
    );
    // The trend summary carries the headline numbers as text.
    expect(textOf(t, summary('trend')), contains('completed 7 tasks'));
    expect(textOf(t, summary('focus')), contains('2 h 5 min'));
    expect(textOf(t, summary('heatmap')), contains('7 tasks completed'));
  });

  tw('the same numbers are available as text rows', (t) async {
    await open(t, seed: richWorld);
    final toggle = find.byKey(const ValueKey('chart-status-numbers'));
    await t.ensureVisible(toggle);
    expect(find.byKey(const ValueKey('chart-status-table')), findsNothing);
    await t.tap(toggle);
    await t.pump();
    final table = find.byKey(const ValueKey('chart-status-table'));
    expect(table, findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('Completed')),
        findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('7 (78%)')),
        findsOneWidget);
    await t.tap(toggle);
    await t.pump();
    expect(find.byKey(const ValueKey('chart-status-table')), findsNothing);
  });

  tw('the chart is one labelled image for a screen reader', (t) async {
    final handle = t.ensureSemantics();
    await open(t, seed: richWorld);
    final spoken = textOf(t, summary('trend'));
    expect(find.bySemanticsLabel(spoken), findsWidgets);
    handle.dispose();
  });

  tw('no data: every chart says what it needs and draws no axes', (t) async {
    await open(t);
    for (final k in allCharts) {
      expect(needs(k), findsOneWidget, reason: k);
      expect(summary(k), findsNothing, reason: k);
    }
    // Every chart, and the lead tile.
    expect(
        find.text('Not enough data yet'), findsNWidgets(allCharts.length + 1));
    expect(
      find.text(
          'This needs at least one task created, due or completed in this period.'),
      findsOneWidget,
    );
    expect(
      find.text(
          'This needs at least 5 completed tasks with a recorded time of day.'),
      findsOneWidget,
    );
    expect(
      find.text('This needs some activity in November 2026.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('analytics-lead-needs')), findsOneWidget);
    // Nothing is painted for a chart that has nothing to say.
    for (final k in allCharts) {
      expect(
        find.descendant(of: chart(k), matching: find.byType(CustomPaint)),
        findsNothing,
        reason: k,
      );
    }
  });

  tw('too few days of mood says so, naming the threshold', (t) async {
    await open(t, seed: (s) async {
      await richWorld(s);
      // Only two mood days: the correlation needs three.
      final moods = s.container.read(moodRepositoryProvider);
      await moods.clear(LocalDate(2026, 10, 13));
      await moods.clear(LocalDate(2026, 10, 14));
    });
    expect(needs('mood'), findsOneWidget);
    expect(
      find.text(
          'This needs at least 3 days with a mood log and either focus time or a completed task.'),
      findsOneWidget,
    );
    expect(chart('trend'), findsOneWidget);
    expect(needs('trend'), findsNothing);
  });

  tw('one failing read breaks only the charts that use it', (t) async {
    await open(
      t,
      seed: richWorld,
      overrides: [
        analyticsMoodsProvider.overrideWith(
          (ref) => Stream<List<AnalyticsMood>>.error(StateError('boom')),
        ),
      ],
    );
    expect(
        find.text('Mood and productivity could not be loaded'), findsOneWidget);
    expect(find.text('Try again'), findsWidgets);
    // Charts that do not read moods still render.
    for (final k in ['trend', 'status', 'focus', 'habits', 'heatmap']) {
      expect(summary(k), findsOneWidget, reason: k);
    }
    expect(find.byKey(const ValueKey('analytics-score')), findsOneWidget);
  });

  tw('a slow section shows a skeleton of its own, not a false zero', (t) async {
    await open(
      t,
      seed: richWorld,
      overrides: [
        analyticsGoalsProvider.overrideWith(
          (ref) => const Stream<List<AnalyticsGoal>>.empty(),
        ),
      ],
    );
    expect(
        find.descendant(of: chart('goals'), matching: find.byType(TfSkeleton)),
        findsOneWidget);
    expect(summary('trend'), findsOneWidget);
  });

  tw('period picker: presets change the range, custom applies a range',
      (t) async {
    await open(t, seed: richWorld);
    String range() => textOf(t, find.byKey(const ValueKey('analytics-range')));
    expect(range(), 'Oct 3, 2026 to Nov 1, 2026');
    await t.tap(find.text('7D'));
    await t.pumpAndSettle();
    expect(range(), 'Oct 26, 2026 to Nov 1, 2026');
    await t.tap(find.text('90D'));
    await t.pumpAndSettle();
    expect(range(), 'Aug 4, 2026 to Nov 1, 2026');
    await t.tap(find.text('1Y'));
    await t.pumpAndSettle();
    expect(range(), 'Nov 2, 2025 to Nov 1, 2026');

    await t.tap(find.text('Custom'));
    await t.pumpAndSettle();
    expect(find.text('Custom period'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('analytics-custom-apply')));
    await t.pumpAndSettle();
    expect(find.text('Custom period'), findsNothing);
    expect(range(), 'Nov 2, 2025 to Nov 1, 2026');
  });

  test('a custom range typed backwards is put in order', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    c.read(periodChoiceProvider.notifier).custom(
          LocalDate(2026, 11, 1),
          LocalDate(2026, 10, 1),
        );
    final choice = c.read(periodChoiceProvider);
    expect(choice.kind, PeriodKind.custom);
    expect(choice.start, LocalDate(2026, 10, 1));
    expect(choice.end, LocalDate(2026, 11, 1));
  });

  test('mood and habit reads start early enough for the monthly report', () {
    // 7 days ending late in the month: the previous period starts mid-month,
    // the report needs the first of the month.
    final late = AnalyticsPeriod.preset(
      PeriodKind.last7,
      today: LocalDate(2026, 11, 28),
    );
    expect(reportFrom(late), LocalDate(2026, 11, 1));
    // A long period reaches further back than its month.
    final long = AnalyticsPeriod.preset(
      PeriodKind.last90,
      today: LocalDate(2026, 11, 28),
    );
    expect(reportFrom(long), long.previous.start);
  });

  tw('a shorter period leaves data out', (t) async {
    await open(t, seed: richWorld);
    await t.tap(find.text('7D'));
    await t.pumpAndSettle();
    // One task was completed in the last 7 days: the heat map has too little.
    expect(needs('heatmap'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('figure-completed')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );
  });

  tw('choose charts: switching one off hides it and is kept', (t) async {
    final app = await open(t, seed: richWorld);
    expect(chart('trend'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('analytics-choose')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('choose-trend')));
    await t.pumpAndSettle();
    await app.settle();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(chart('trend'), findsNothing);
    expect(chart('status'), findsOneWidget);
    final stored = await app.write(
      () => app.container.read(localPreferencesProvider).get(hiddenChartsKey),
    );
    expect(stored, 'trend');

    await t.tap(find.byKey(const ValueKey('analytics-choose')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('choose-all')));
    await t.pumpAndSettle();
    await app.settle();
    await t.tap(find.text('Done'));
    await t.pumpAndSettle();
    expect(chart('trend'), findsOneWidget);
  });

  tw('every chart hidden: a plain state with the way back', (t) async {
    final app = await open(t);
    await app.write(() async {
      final prefs = app.container.read(localPreferencesProvider);
      await prefs.set(
          hiddenChartsKey,
          [
            for (final c in AnalyticsChart.values) c.name,
          ].join(','));
    });
    app.container.invalidate(hiddenChartsProvider);
    await app.settle();
    await t.pumpAndSettle();
    expect(find.text('Every chart is hidden'), findsOneWidget);
    await t.tap(find.text('Show all'));
    await t.pumpAndSettle();
    await app.settle();
    expect(find.text('Every chart is hidden'), findsNothing);
    expect(chart('trend'), findsOneWidget);
  });

  tw('an unknown stored chart name is ignored', (t) async {
    final app = await open(t);
    await app.write(() => app.container
        .read(localPreferencesProvider)
        .set(hiddenChartsKey, 'nonsense,status'));
    app.container.invalidate(hiddenChartsProvider);
    await app.settle();
    await t.pumpAndSettle();
    expect(chart('status'), findsNothing);
    expect(chart('trend'), findsOneWidget);
  });

  tw('desktop uses two columns, a phone one', (t) async {
    await open(t, seed: richWorld);
    expect(find.byKey(const ValueKey('analytics-grid-2')), findsOneWidget);
    expect(find.byKey(const ValueKey('analytics-grid-1')), findsNothing);
  });

  for (final kind in TfPlatformKind.values) {
    tw('360 px at 2x text on ${kind.name}: one column, no overflow, scrollable',
        (t) async {
      await open(
        t,
        seed: richWorld,
        platform: kind,
        size: const Size(360, 780),
        textScale: 2,
      );
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('analytics-grid-1')), findsOneWidget);
      // A chart with many points scrolls sideways instead of shrinking.
      expect(find.byKey(const ValueKey('chart-trend-scroll')), findsOneWidget);
      // Reach the end of the page.
      await t.drag(find.byKey(const ValueKey('analytics-scroll')),
          const Offset(0, -20000));
      await t.pump();
      expect(t.takeException(), isNull);
      // The controls stay reachable.
      await t.drag(find.byKey(const ValueKey('analytics-scroll')),
          const Offset(0, 40000));
      await t.pump();
      expect(find.byKey(const ValueKey('analytics-period')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    tw('360 px at 2x text on ${kind.name}: empty and error states fit',
        (t) async {
      await open(
        t,
        platform: kind,
        size: const Size(360, 780),
        textScale: 2,
        overrides: [
          analyticsGoalsProvider.overrideWith(
            (ref) => Stream<List<AnalyticsGoal>>.error(StateError('boom')),
          ),
        ],
      );
      expect(t.takeException(), isNull);
      expect(needs('trend'), findsOneWidget);
      await t.drag(find.byKey(const ValueKey('analytics-scroll')),
          const Offset(0, -20000));
      await t.pump();
      expect(t.takeException(), isNull);
    });
  }

  tw('keyboard: Tab reaches Choose charts and Enter opens it', (t) async {
    await open(t, seed: richWorld);
    await focusButton(t, 'analytics-choose');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Charts to show'), findsOneWidget);
    // Tab moves into the dialog; Escape closes it.
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.text('Charts to show'), findsNothing);
  });

  tw('keyboard: the numbers toggle works from the keyboard', (t) async {
    await open(t, seed: richWorld);
    await focusButton(t, 'chart-trend-numbers');
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await t.pump();
    expect(find.byKey(const ValueKey('chart-trend-table')), findsOneWidget);
  });
}

/// Tabs until the button with [key] has focus.
Future<void> focusButton(WidgetTester t, String key) async {
  for (var i = 0; i < 80; i++) {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx?.findAncestorWidgetOfExactType<TfButton>()?.key == ValueKey(key)) {
      return;
    }
    await t.sendKeyEvent(LogicalKeyboardKey.tab);
    await t.pump();
  }
  fail('never focused $key');
}
