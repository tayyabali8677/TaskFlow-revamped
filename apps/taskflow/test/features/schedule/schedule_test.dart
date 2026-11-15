/// The schedule (S-20, P15-T04): the next 30 days of repeating-task
/// occurrences, grouped by day, from the occurrence projector.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/recurrence/occurrence_model.dart';
import 'package:taskflow/src/features/schedule/schedule_model.dart';
import 'package:taskflow/src/features/schedule/schedule_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';
import '../recurrence/series_fixture.dart';

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed,
  bool android = false,
  double textScale = 1,
  Size? size,
}) =>
    pumpApp(
      tester,
      home: const ScheduleScreen(),
      seed: seed,
      textScale: textScale,
      size: size ?? (android ? const Size(412, 915) : const Size(1280, 800)),
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    );

void main() {
  group('the model agrees with the projector', () {
    late SeriesWorld w;
    final today = LocalDate(2026, 11, 2);

    setUp(() async => w = await SeriesWorld.open());
    tearDown(() => w.close());

    RecurrenceRule rule(Frequency f, LocalDate start, {int interval = 1}) =>
        RecurrenceRule(frequency: f, startDate: start, interval: interval);

    Future<List<ScheduleDay>> days(LocalDate on) async =>
        scheduleFor(series: await w.series(), today: on);

    test('the window is today and the 29 days after it', () {
      final window = scheduleWindow(today);
      expect(window.from, today);
      expect(window.to, today.addDays(29));
      expect(scheduleDays, 30);
    });

    test('a daily rule lists 30 days, one occurrence each, date order',
        () async {
      await w.add('Water plants', rule(Frequency.daily, today));
      final out = await days(today);
      expect(out, hasLength(30));
      expect(out.first.day, today);
      expect(out.last.day, today.addDays(29));
      expect(out.every((d) => d.items.length == 1), isTrue);
      for (var i = 1; i < out.length; i++) {
        expect(out[i].day > out[i - 1].day, isTrue);
      }
    });

    test('the same occurrences as the Today and Upcoming lists', () async {
      await w.add('Water plants', rule(Frequency.daily, today));
      await w.add('Review', rule(Frequency.weekly, today.addDays(2)));
      await w.add('Pay rent', rule(Frequency.monthly, today.addDays(10)));
      final series = await w.series();
      final fromLists = <String>{
        for (final i in occurrencesFor(
          series: series,
          view: SmartView.today,
          today: today,
        ).items)
          if (i.effectiveDate == today) i.key,
        for (final i in occurrencesFor(
          series: series,
          view: SmartView.upcoming,
          today: today,
        ).items)
          if (i.effectiveDate <= today.addDays(29)) i.key,
      };
      final fromSchedule = <String>{
        for (final d in scheduleFor(series: series, today: today))
          for (final i in d.items) i.key,
      };
      expect(fromSchedule, fromLists);
      expect(fromSchedule, isNotEmpty);
    });

    test('a weekly rule appears on its weekdays only', () async {
      await w.add('Review', rule(Frequency.weekly, today.addDays(1)));
      final out = await days(today);
      expect(
        out.map((d) => d.day),
        [1, 8, 15, 22, 29].map(today.addDays),
      );
    });

    test('two rules on one day share a header, ordered by time then title',
        () async {
      await w.add('Zebra', rule(Frequency.daily, today));
      await w.add('Apple', rule(Frequency.daily, today));
      final out = await days(today);
      expect(out.first.items.map((i) => i.title), ['Apple', 'Zebra']);
    });

    test('paused rules and finished rules are not listed', () async {
      final paused = await w.add('Paused', rule(Frequency.daily, today));
      await w.rules.pause(paused.id);
      await w.add(
        'Ends soon',
        RecurrenceRule(
          frequency: Frequency.daily,
          startDate: today,
          end: RecurrenceEnd.afterOccurrences(3),
        ),
      );
      final out = await days(today);
      expect(out, hasLength(3));
      expect(out.expand((d) => d.items).every((i) => i.title == 'Ends soon'),
          isTrue);
    });

    test('completed and skipped occurrences leave the list; moved ones follow',
        () async {
      final r = await w.add('Standup', rule(Frequency.daily, today));
      await w.overrides.apply(
        r.id,
        today,
        (c) => c.copyWith(status: const Value(TaskStatus.completed)),
      );
      await w.overrides.apply(
        r.id,
        today.addDays(1),
        (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
      );
      await w.overrides.apply(
        r.id,
        today.addDays(2),
        (c) => c.copyWith(rescheduledTo: Value(today.addDays(40))),
      );
      await w.overrides.apply(
        r.id,
        today.addDays(3),
        (c) => c.copyWith(rescheduledTo: Value(today.addDays(5))),
      );
      final out = await days(today);
      final listed = out.map((d) => d.day).toList();
      expect(listed.first, today.addDays(4));
      expect(listed, isNot(contains(today)));
      expect(listed, isNot(contains(today.addDays(1))));
      expect(listed, isNot(contains(today.addDays(2))));
      // Moved from the 3rd to the 5th: the 5th has two (its own and it).
      final fifth = out.firstWhere((d) => d.day == today.addDays(5));
      expect(fifth.items, hasLength(2));
      expect(fifth.items.any((i) => i.isRescheduled), isTrue);
    });

    test('crossing a year end and a leap day lists every real date', () async {
      final nearLeap = LocalDate(2028, 2, 20);
      await w.add('Daily', rule(Frequency.daily, nearLeap));
      final out = await days(nearLeap);
      expect(out.map((d) => d.day), contains(LocalDate(2028, 2, 29)));
      expect(out.map((d) => d.day), contains(LocalDate(2028, 3, 1)));
      expect(out, hasLength(30));

      final yearEnd = LocalDate(2026, 12, 20);
      final w2 = await SeriesWorld.open();
      addTearDown(w2.close);
      await w2.add('Daily', rule(Frequency.daily, yearEnd));
      final over = scheduleFor(series: await w2.series(), today: yearEnd);
      expect(over.map((d) => d.day), contains(LocalDate(2027, 1, 1)));
      expect(over.last.day, LocalDate(2027, 1, 18));
    });

    test('a window anchored on the local day: the same rule, two todays',
        () async {
      // The screen's day comes from todayProvider (the device zone). Two
      // different todays slide the window, they never change what a date
      // holds.
      await w.add('Daily', rule(Frequency.daily, today));
      final a = await days(today);
      final b = await days(today.addDays(1));
      expect(b.first.day, today.addDays(1));
      expect(
          a
              .map((d) => d.day)
              .toSet()
              .intersection(
                b.map((d) => d.day).toSet(),
              )
              .length,
          29);
    });
  });

  group('the screen', () {
    tw('no repeating tasks: an empty state with a way to create one',
        (tester) async {
      await open(tester);
      expect(find.text('No repeating tasks yet'), findsOneWidget);
      await tester
          .tap(find.widgetWithText(TfButton, 'New repeating task').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rule-title')), findsOneWidget);
    });

    tw('rules exist but nothing lands in 30 days: says so, not "no rules"',
        (tester) async {
      await open(
        tester,
        seed: (s) async => s.series(
          'Course',
          startInDays: -10,
          end: RecurrenceEnd.afterOccurrences(3),
        ),
      );
      expect(find.text('Nothing scheduled'), findsOneWidget);
      expect(find.text('No repeating tasks yet'), findsNothing);
    });

    tw('days are headed Today, Tomorrow and the date, with the rows under them',
        (tester) async {
      late RecurrenceRuleEntry water;
      await open(
        tester,
        seed: (s) async {
          water = await s.series('Water plants');
          await s.series('Review', frequency: Frequency.weekly, startInDays: 3);
        },
      );
      // The headers (rows also say "Today" in their due label).
      for (final (d, label) in [(0, 'Today'), (1, 'Tomorrow')]) {
        expect(
          find.descendant(
            of: find.byKey(ValueKey('schedule-day-${testToday.addDays(d)}')),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
      expect(find.text('Wed, Nov 4, 2026'), findsOneWidget);
      expect(find.text('2 tasks'), findsOneWidget); // Nov 4: both rules
      expect(
        find.byKey(ValueKey('occ-row-${water.id}|${testToday}')),
        findsOneWidget,
      );
      expect(find.text('Review'), findsWidgets);
    });

    tw('only the days that are on screen build rows (lazy list)',
        (tester) async {
      await open(
        tester,
        seed: (s) async {
          for (var i = 0; i < 6; i++) {
            await s.series('Habit $i');
          }
        },
      );
      final built = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey &&
            '${(w.key! as ValueKey).value}'.startsWith('schedule-occ-'),
      );
      // 6 rules x 30 days = 180 occurrences; far fewer are built.
      expect(tester.widgetList(built).length, lessThan(40));
      expect(tester.widgetList(built).length, greaterThan(0));
    });

    tw('complete removes only that day, with a guarded Undo', (tester) async {
      late RecurrenceRuleEntry rule;
      final h = await open(
        tester,
        seed: (s) async => rule = await s.series('Water plants'),
      );
      final todayRow = find.byKey(ValueKey('occ-row-${rule.id}|$testToday'));
      expect(todayRow, findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel('Complete Water plants for this day').first,
      );
      await h.settle();
      expect(todayRow, findsNothing);
      expectToast('Completed Water plants for this day.', action: 'Undo');
      final repo = h.container.read(recurrenceOverrideRepositoryProvider);
      final stored = await h.write(() => repo.forRule(rule.id));
      expect(stored.single.status, TaskStatus.completed);
      // The template task is untouched.
      final tomorrow = find.byKey(
        ValueKey('occ-row-${rule.id}|${testToday.addDays(1)}'),
      );
      expect(tomorrow, findsOneWidget);

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(todayRow, findsOneWidget);
    });

    tw('skip removes only that day', (tester) async {
      late RecurrenceRuleEntry rule;
      final h = await open(
        tester,
        android: true,
        seed: (s) async => rule = await s.series('Water plants'),
      );
      await tester.tap(find.bySemanticsLabel('Actions for Water plants').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Skip this one'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(
        find.byKey(ValueKey('occ-row-${rule.id}|$testToday')),
        findsNothing,
      );
      expectToast('Skipped Water plants for this day.', action: 'Undo');
    });

    tw('a completion elsewhere shows up without a refresh', (tester) async {
      late RecurrenceRuleEntry rule;
      final h = await open(
        tester,
        seed: (s) async => rule = await s.series('Water plants'),
      );
      await h.write(
        () => h.container.read(recurrenceOverrideRepositoryProvider).apply(
              rule.id,
              testToday,
              (c) => c.copyWith(status: const Value(TaskStatus.completed)),
            ),
      );
      expect(
        find.byKey(ValueKey('occ-row-${rule.id}|$testToday')),
        findsNothing,
      );
    });

    tw('360 px at 2x text, RTL and dark do not overflow', (tester) async {
      testLocale = const Locale('ur');
      addTearDown(() => testLocale = null);
      await pumpApp(
        tester,
        home: const ScheduleScreen(),
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        textScale: 2,
        brightness: Brightness.dark,
        seed: (s) async {
          await s.series('A rather long repeating task title for the row');
        },
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('schedule')), findsOneWidget);
    });
  });

  test('the route is /schedule', () {
    expect(const ScheduleRoute().location, '/schedule');
  });
}
