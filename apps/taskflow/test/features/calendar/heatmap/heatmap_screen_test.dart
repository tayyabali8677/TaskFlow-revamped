/// The year heatmap (P15-T05, S-23): counts equal the completions per local
/// day (in a zone that is not UTC), the theme's lead accent in lightness
/// steps, a labelled node per day, the text table, the readout, the keyboard,
/// the language's week start, the time axis in right-to-left, and the states.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/analytics_providers.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/calendar/heatmap/heatmap_grid.dart';
import 'package:taskflow/src/features/calendar/heatmap/heatmap_providers.dart';
import 'package:taskflow/src/features/calendar/heatmap/heatmap_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/seed.dart';

/// A device five hours ahead of UTC (Pakistan time).
DateTime _pkt(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true)
    .add(const Duration(hours: 5));

/// Three tasks completed at 20:00 to 22:00 UTC on 1 November (the 2nd in
/// Pakistan), one at 10:00 UTC the same day, and two habit days on the 2nd.
Future<void> _seed(Seeder s) async {
  final db = s.container.read(databaseProvider).requireValue;
  for (final (title, utc) in [
    ('d', DateTime.utc(2026, 11, 1, 10)),
    ('a', DateTime.utc(2026, 11, 1, 20)),
    ('b', DateTime.utc(2026, 11, 1, 20, 30)),
    ('c', DateTime.utc(2026, 11, 1, 22)),
  ]) {
    final t = await s.task(title, completed: true);
    // Move the completion to the instant under test; the hlc must move too.
    await db.customStatement(
      'UPDATE tasks SET completed_at = ?, hlc = hlc || ? WHERE id = ?',
      [utc.millisecondsSinceEpoch, 'z', t.id],
    );
  }
  final habits = s.container.read(habitRepositoryProvider);
  final run =
      await habits.create(name: 'Run', startDate: LocalDate(2026, 10, 1));
  final read =
      await habits.create(name: 'Read', startDate: LocalDate(2026, 10, 1));
  await habits.complete(run.id, LocalDate(2026, 11, 2));
  await habits.complete(read.id, LocalDate(2026, 11, 2));
  // Focus: 25 and 20 minutes on the 2nd (stored local day), a break that
  // does not count, and 50 minutes in December 2025.
  final sessions = s.container.read(focusSessionRepositoryProvider);
  for (final (day, utc, seconds, kind) in [
    (LocalDate(2026, 11, 2), DateTime.utc(2026, 11, 1, 20), 1500, 'work'),
    (LocalDate(2026, 11, 2), DateTime.utc(2026, 11, 2, 4), 1200, 'work'),
    (LocalDate(2026, 11, 2), DateTime.utc(2026, 11, 2, 5), 300, 'short_break'),
    (LocalDate(2025, 12, 10), DateTime.utc(2025, 12, 10, 4), 3000, 'work'),
  ]) {
    final start = utc.millisecondsSinceEpoch;
    final phase = FocusPhase.tryFromDb(kind)!;
    await sessions.append(
      FocusRecord(
        id: FocusRecord.idFor(start, null, phase),
        kind: phase,
        taskId: null,
        taskTitle: null,
        startedAtMs: start,
        endedAtMs: start + seconds * 1000,
        plannedSeconds: seconds,
        actualSeconds: seconds,
        completed: true,
        localDate: day,
      ),
    );
  }
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder s)? seed = _seed,
  bool zone = true,
  List<Override> overrides = const [],
  bool settle = true,
}) async {
  final h = await pumpApp(
    tester,
    home: const CalendarHeatmapScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    seed: seed,
    overrides: [
      if (zone)
        analyticsReaderProvider.overrideWith(
          (ref) => AnalyticsReader(
            ref.watch(databaseProvider).requireValue,
            toLocal: _pkt,
          ),
        ),
      ...overrides,
    ],
  );
  for (var i = 0; i < 4; i++) {
    await h.settle();
    if (settle) await tester.pumpAndSettle();
  }
  return h;
}

Finder _day(String text) => find.bySemanticsLabel(RegExp(text));

void main() {
  tearDown(() => testLocale = null);

  testWidgets('counts equal the sum of completions per local day (UTC+5)',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    // Three tasks at 20:00-22:00 UTC are on the 2nd in Pakistan, with the two
    // habit days: five. The 10:00 UTC task stays on the 1st.
    expect(_day(r'Mon, Nov 2, 2026: 5 completions'), findsOneWidget);
    expect(_day(r'Sun, Nov 1, 2026: 1 completion$'), findsOneWidget);
    expect(_day(r'Tue, Nov 3, 2026: nothing completed'), findsOneWidget);
    // The lead figure is the total of every day.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('heatmap-figures')),
        matching: find.text('6 completions'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the same data in UTC puts the three tasks on the 1st',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, zone: false);
    // Process zone is UTC in CI; the day of 20:00 UTC is then the 1st.
    final utc = DateTime.utc(2026, 11, 1, 20).toLocal().day;
    expect(
      _day(
        utc == 1
            ? r'Sun, Nov 1, 2026: 4 completions'
            // The gate runs in Asia/Karachi: same result as the zoned test.
            : r'Mon, Nov 2, 2026: 5 completions',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });

  testWidgets('the metric narrows what counts', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await tester.tap(find.text('Habits').first);
    await tester.pumpAndSettle();
    expect(_day(r'Mon, Nov 2, 2026: 2 completions'), findsOneWidget);
    expect(_day(r'Sun, Nov 1, 2026: nothing completed'), findsOneWidget);
    await tester.tap(find.text('Tasks').first);
    await tester.pumpAndSettle();
    expect(_day(r'Mon, Nov 2, 2026: 3 completions'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('focus minutes count per local day, in their own words',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await tester.tap(find.text('Focus minutes').first);
    await tester.pumpAndSettle();
    // 25 + 20 minutes of work on the 2nd; the break does not count, and no
    // task or habit is added to the minutes.
    expect(_day(r'Mon, Nov 2, 2026: 45 minutes of focus'), findsOneWidget);
    expect(_day(r'Sun, Nov 1, 2026: no focus time'), findsOneWidget);
    final figures = find.byKey(const ValueKey('heatmap-figures'));
    expect(find.descendant(of: figures, matching: find.text('Focused')),
        findsOneWidget);
    expect(find.descendant(of: figures, matching: find.text('45 minutes')),
        findsOneWidget);
    expect(
        find.descendant(
            of: figures, matching: find.text('Days with focus time')),
        findsOneWidget);
    // The readout says the minutes and nothing about tasks.
    await tester.tap(_day(r'Mon, Nov 2, 2026'));
    await tester.pumpAndSettle();
    final readout = tester
        .widget<Text>(find.byKey(const ValueKey('heatmap-readout')))
        .data!;
    expect(readout, 'Mon, Nov 2, 2026: 45 minutes of focus');
    // The table has one figure column, in minutes.
    await tester.tap(find.byKey(const ValueKey('heatmap-table-toggle')));
    await tester.pumpAndSettle();
    final table = find.byKey(const ValueKey('heatmap-table'));
    expect(find.descendant(of: table, matching: find.text('Focus minutes')),
        findsOneWidget);
    expect(find.descendant(of: table, matching: find.text('Habits')),
        findsNothing);
    expect(
        find.descendant(of: table, matching: find.text('45')), findsNWidgets(2),
        reason: 'November and the total');
    handle.dispose();
  });

  testWidgets('the period: last 12 months, a chosen year, back to this year',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    await tester.tap(find.text('Last 12 months'));
    await tester.pumpAndSettle();
    // Twelve whole months ending this month (today is 1 Nov 2026).
    expect(find.text('Dec 2025 to Nov 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('heatmap-year')), findsNothing);
    expect(_day(r'^Mon, Dec 1, 2025'), findsOneWidget);
    expect(_day(r'^Sun, Nov 30, 2025'), findsNothing);
    expect(_day(r'Mon, Nov 2, 2026: 5 completions'), findsOneWidget);
    // December 2025's focus is inside the window.
    await tester.tap(find.text('Focus minutes').first);
    await tester.pumpAndSettle();
    expect(_day(r'Wed, Dec 10, 2025: 50 minutes of focus'), findsOneWidget);
    // Pick a year starts on last year and steps with the arrows.
    await tester.tap(find.text('Pick a year'));
    await tester.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
    expect(_day(r'Wed, Dec 10, 2025: 50 minutes of focus'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('heatmap-previous-year')));
    await tester.pumpAndSettle();
    expect(find.text('2024'), findsOneWidget);
    expect(find.text('No focus time in 2024'), findsOneWidget);
    // Stepping forward to the current year is "this year" again.
    await tester.tap(find.byKey(const ValueKey('heatmap-next-year')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('heatmap-next-year')));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('heatmap-this-year')), findsNothing);
    handle.dispose();
  });

  testWidgets('a tap and the arrow keys select a day and read it out',
      (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    expect(
        find.text('Select a day to see what was completed. '
            'With the keyboard, use the arrow keys.'),
        findsOneWidget);
    await tester.tap(_day(r'Mon, Nov 2, 2026'));
    await tester.pumpAndSettle();
    String readout() => tester
        .widget<Text>(find.byKey(const ValueKey('heatmap-readout')))
        .data!;
    expect(readout(), contains('Mon, Nov 2, 2026: 5 completions'));
    expect(readout(), contains('3 tasks, 2 habit days'));
    // Up is the day before, Left a week before.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(
        find.textContaining('Sun, Nov 1, 2026: 1 completion'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(readout(), contains('Sun, Oct 25, 2026: nothing completed'));
    await tester.sendKeyEvent(LogicalKeyboardKey.home);
    await tester.pumpAndSettle();
    expect(readout(), contains('Thu, Jan 1, 2026'));
    handle.dispose();
  });

  testWidgets('the table gives the same numbers by month', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('heatmap-table-toggle')));
    await tester.pumpAndSettle();
    final table = find.byKey(const ValueKey('heatmap-table'));
    expect(table, findsOneWidget);
    // November row: tasks 4, habits 2, total 6; the closing row repeats it as
    // the year's total.
    expect(
      find.descendant(of: table, matching: find.text('November')),
      findsOneWidget,
    );
    expect(find.descendant(of: table, matching: find.text('4')), findsWidgets);
    expect(find.descendant(of: table, matching: find.text('6')), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('heatmap-table-toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('completion-heatmap')), findsOneWidget);
  });

  testWidgets('a year with nothing in it says what fills it', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const ValueKey('heatmap-previous-year')));
    await tester.pumpAndSettle();
    expect(find.text('2025'), findsOneWidget);
    expect(find.text('Nothing completed in 2025'), findsOneWidget);
    expect(
      find.text('Finish a task or tick a habit and its day fills in here.'),
      findsOneWidget,
    );
    // The grid is still there, as empty squares.
    expect(find.byKey(const ValueKey('completion-heatmap')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('heatmap-this-year')));
    await tester.pumpAndSettle();
    expect(find.text('2026'), findsOneWidget);
  });

  testWidgets('loading shows a skeleton, never an empty year', (tester) async {
    await _open(
      tester,
      seed: null,
      settle: false,
      overrides: [
        heatmapCountsProvider.overrideWith(
          (ref, range) => StreamController<HeatmapCounts>().stream,
        ),
      ],
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(TfSkeleton), findsOneWidget);
    expect(find.byKey(const ValueKey('heatmap-empty')), findsNothing);
    expect(find.byKey(const ValueKey('completion-heatmap')), findsNothing);
  });

  testWidgets('a failed read says so and offers a retry, not an empty year',
      (tester) async {
    await _open(
      tester,
      seed: null,
      overrides: [
        heatmapCountsProvider.overrideWith(
          (ref, range) => Stream.error(StateError('disk')),
        ),
      ],
    );
    expect(find.text('The heatmap could not be loaded'), findsOneWidget);
    expect(find.text('Your tasks and habits are safe. Try again.'),
        findsOneWidget);
    expect(find.byKey(const ValueKey('heatmap-empty')), findsNothing);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('with no completions the grid is empty squares and a sentence',
      (tester) async {
    await _open(tester, seed: null);
    expect(find.byKey(const ValueKey('heatmap-empty')), findsOneWidget);
    expect(find.byKey(const ValueKey('completion-heatmap')), findsOneWidget);
  });

  testWidgets('colour is the lead accent in lightness steps, never a hue',
      (tester) async {
    await _open(tester);
    final c = TfColorSet.of(tester.element(find.byType(CalendarHeatmapScreen)));
    final lead = c.chart[0];
    expect(heatmapLevelColour(c, 0), c.surfaceSubtle);
    final alphas = <int>[];
    for (var level = 1; level <= CompletionHeatmap.maxLevel; level++) {
      final step = heatmapLevelColour(c, level);
      expect((step.r, step.g, step.b), (lead.r, lead.g, lead.b),
          reason: 'level $level keeps the hue');
      alphas.add((step.a * 255).round());
    }
    expect(alphas, [...alphas]..sort(), reason: 'lighter to stronger');
    expect(alphas.toSet().length, alphas.length);
    expect(alphas.last, 255);
  });

  group('week start and direction', () {
    double top(WidgetTester tester, String label) =>
        tester.getTopLeft(_day(label)).dy;

    testWidgets('English starts the week on Sunday', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);
      // 1 January 2026 is a Thursday: four rows below the first row, where
      // Sunday 4 January starts the next column. One row is the distance
      // between two days of one column.
      final row =
          top(tester, r'^Fri, Jan 2, 2026') - top(tester, r'^Thu, Jan 1, 2026');
      final jan1 = top(tester, r'^Thu, Jan 1, 2026');
      final jan4 = top(tester, r'^Sun, Jan 4, 2026');
      expect((jan1 - jan4) / row, closeTo(4, 0.01));
      handle.dispose();
    });

    testWidgets('Spanish starts the week on Monday', (tester) async {
      final handle = tester.ensureSemantics();
      testLocale = const Locale('es');
      await _open(tester);
      final row =
          top(tester, r'^vie, 2 ene 2026') - top(tester, r'^jue, 1 ene 2026');
      final jan1 = top(tester, r'^jue, 1 ene 2026');
      final jan5 = top(tester, r'^lun, 5 ene 2026');
      expect((jan1 - jan5) / row, closeTo(3, 0.01),
          reason: 'Thursday is the fourth row');
      handle.dispose();
    });

    testWidgets('Arabic runs the year from the right, January first',
        (tester) async {
      testLocale = const Locale('ar');
      await _open(tester);
      final labels = tester
          .widgetList<Text>(find.descendant(
            of: find.byKey(const ValueKey('completion-heatmap')),
            matching: find.byType(Text),
          ))
          .toList();
      expect(labels, hasLength(12), reason: 'twelve month names');
      final first = tester.getTopRight(find.byWidget(labels.first));
      final last = tester.getTopRight(find.byWidget(labels.last));
      expect(first.dx, greaterThan(last.dx),
          reason: 'the time axis mirrors in a right-to-left language');
      // The grid itself starts at the right edge of its region.
      final region =
          tester.getRect(find.byKey(const ValueKey('completion-heatmap')));
      expect(first.dx, lessThanOrEqualTo(region.right + 1));
    });
  });

  for (final platform in TfPlatformKind.values) {
    for (final brightness in Brightness.values) {
      testWidgets(
          'at 360 px and 2x text (${platform.name}, ${brightness.name}) '
          'nothing overflows and the year scrolls inside its region',
          (tester) async {
        final handle = tester.ensureSemantics();
        await _open(
          tester,
          platform: platform,
          brightness: brightness,
          size: const Size(360, 800),
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        final scroll = tester.widget<SingleChildScrollView>(
          find.byKey(const ValueKey('completion-heatmap')),
        );
        expect(scroll.scrollDirection, Axis.horizontal);
        final position = tester
            .state<ScrollableState>(find.descendant(
              of: find.byKey(const ValueKey('completion-heatmap')),
              matching: find.byType(Scrollable),
            ))
            .position;
        expect(position.maxScrollExtent, greaterThan(0));
        handle.dispose();
      });
    }
  }

  testWidgets('a full year fits on a wide desktop window without scrolling',
      (tester) async {
    await _open(tester, size: const Size(1600, 900));
    final position = tester
        .state<ScrollableState>(find.descendant(
          of: find.byKey(const ValueKey('completion-heatmap')),
          matching: find.byType(Scrollable),
        ))
        .position;
    expect(position.maxScrollExtent, 0);
  });

  group('accessibility guidelines with data', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets('${platform.name}, ${brightness.name}', (tester) async {
          final handle = tester.ensureSemantics();
          await _open(
            tester,
            platform: platform,
            brightness: brightness,
            size: const Size(412, 900),
          );
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          if (platform == TfPlatformKind.android) {
            // Desktop controls are 40 px by design (density), a phone's 48.
            await expectLater(
                tester, meetsGuideline(androidTapTargetGuideline));
          }
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          handle.dispose();
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
        });
      }
    }
  });
}
