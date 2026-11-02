/// The gratitude journal (S-43), water and steps (S-44) and the weekly
/// wellbeing report (S-45) with the burnout card, on real data: writing and
/// editing lines, search and a random entry, past days, goals, week navigation,
/// comparison with the previous week, "insufficient data" that names what is
/// missing, per-section error isolation, empty and loading states, keyboard
/// operation, and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/wellness/burnout_card.dart';
import 'package:taskflow/src/features/wellness/day_navigator.dart';
import 'package:taskflow/src/features/wellness/goals_sheet.dart';
import 'package:taskflow/src/features/wellness/gratitude_lines.dart';
import 'package:taskflow/src/features/wellness/gratitude_screen.dart';
import 'package:taskflow/src/features/wellness/water_steps_screen.dart';
import 'package:taskflow/src/features/wellness/water_steps_widgets.dart';
import 'package:taskflow/src/features/wellness/wellbeing_model.dart';
import 'package:taskflow/src/features/wellness/wellbeing_providers.dart';
import 'package:taskflow/src/features/wellness/wellbeing_report_screen.dart';
import 'package:taskflow/src/features/wellness/wellness_hub_screen.dart';
import 'package:taskflow/src/features/wellness/wellness_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

LocalDate _day(int back) => testToday.addDays(-back);

GratitudeRepository _grat(AppHarness h) =>
    h.container.read(gratitudeRepositoryProvider);
WellnessDayRepository _days(AppHarness h) =>
    h.container.read(wellnessDayRepositoryProvider);

/// The repositories a test seeds through, before the first frame.
class _Seed {
  _Seed(this.s);

  final Seeder s;

  MoodRepository get mood => s.container.read(moodRepositoryProvider);
  SleepRepository get sleep => s.container.read(sleepRepositoryProvider);
  WellnessDayRepository get days =>
      s.container.read(wellnessDayRepositoryProvider);
  GratitudeRepository get grat => s.container.read(gratitudeRepositoryProvider);
}

Future<AppHarness> _open(
  WidgetTester tester, {
  required Widget home,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2400),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(_Seed seed)? seed,
  List<Override> overrides = const [],
}) async {
  final harness = await pumpApp(
    tester,
    home: home,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
    seed: seed == null ? null : (s) => seed(_Seed(s)),
  );
  for (var i = 0; i < 6; i++) {
    await harness.settle();
    await tester.pumpAndSettle();
  }
  return harness;
}

Finder _button(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Finder _fields(Type inside) => find.descendant(
      of: find.byType(inside),
      matching: find.byType(EditableText),
    );

/// A random source that always picks [index].
class _Pick implements math.Random {
  _Pick(this.index);

  final int index;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0;

  @override
  int nextInt(int max) => index % max;
}

void main() {
  group('gratitude', () {
    testWidgets('an empty day says so and offers three lines', (tester) async {
      await _open(tester, home: const GratitudeScreen());
      expect(
        find.text(
          'Nothing written today yet. Note up to three things you are glad of.',
        ),
        findsOneWidget,
      );
      expect(_fields(GratitudeLines), findsNWidgets(3));
      await _unmount(tester);
    });

    testWidgets('writes lines, edits one and removes another', (tester) async {
      final h = await _open(tester, home: const GratitudeScreen());
      await tester.enterText(_fields(GratitudeLines).at(0), 'Warm coffee');
      await tester.enterText(_fields(GratitudeLines).at(1), 'A call from Sam');
      await tester.pump();
      await _tapText(tester, 'Save lines');
      await h.settle();
      var rows = await h.write(() => _grat(h).forDate(testToday));
      expect(rows.map((r) => r.body), ['Warm coffee', 'A call from Sam']);
      expect(find.text('2 of 3 lines written.'), findsOneWidget);
      // Edit the first, clear the second.
      await tester.enterText(_fields(GratitudeLines).at(0), 'Strong coffee');
      await tester.enterText(_fields(GratitudeLines).at(1), '');
      await tester.pump();
      await _tapText(tester, 'Save lines');
      await h.settle();
      rows = await h.write(() => _grat(h).forDate(testToday));
      expect(rows.map((r) => r.body), ['Strong coffee']);
      await _unmount(tester);
    });

    testWidgets('Save is off until a line changes', (tester) async {
      await _open(tester, home: const GratitudeScreen(), seed: (s) async {
        await s.grat.setEntry(testToday, 0, 'Sunlight');
      });
      final save = find.widgetWithText(TfButton, 'Save lines');
      expect(tester.widget<TfButton>(save).onPressed, isNull);
      await tester.enterText(_fields(GratitudeLines).at(1), 'Tea');
      await tester.pump();
      expect(tester.widget<TfButton>(save).onPressed, isNotNull);
      await _unmount(tester);
    });

    testWidgets('a past day is edited under its own date', (tester) async {
      final h = await _open(tester, home: const GratitudeScreen());
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      expect(find.text('Sat, Oct 31, 2026'), findsWidgets);
      expect(
        find.text('Nothing was written on this day. You can add lines now.'),
        findsOneWidget,
      );
      await tester.enterText(_fields(GratitudeLines).at(0), 'A long walk');
      await tester.pump();
      await _tapText(tester, 'Save lines');
      await h.settle();
      expect(
        (await h.write(() => _grat(h).forDate(_day(1)))).single.body,
        'A long walk',
      );
      expect(await h.write(() => _grat(h).forDate(testToday)), isEmpty);
      await _unmount(tester);
    });

    testWidgets('search finds a line and opens its day', (tester) async {
      await _open(tester, home: const GratitudeScreen(), seed: (s) async {
        await s.grat.setEntry(_day(4), 0, 'The garden in bloom');
        await s.grat.setEntry(_day(2), 1, 'A quiet evening');
      });
      await tester.enterText(
        find.descendant(
          of: find.byType(TfSearchField),
          matching: find.byType(EditableText),
        ),
        'garden',
      );
      await tester.pumpAndSettle();
      expect(find.text('1 line found'), findsOneWidget);
      await tester.tap(find
          .byKey(ValueKey('gratitude-hit-${gratitudeEntryId(_day(4), 0)}')));
      await tester.pumpAndSettle();
      expect(find.text('Wed, Oct 28, 2026'), findsWidgets);
      expect(find.text('The garden in bloom'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('a search with no hit says so', (tester) async {
      await _open(tester, home: const GratitudeScreen());
      await tester.enterText(
        find.descendant(
          of: find.byType(TfSearchField),
          matching: find.byType(EditableText),
        ),
        'zebra',
      );
      await tester.pumpAndSettle();
      expect(find.text('No line contains "zebra".'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a random past entry comes from earlier days only',
        (tester) async {
      await _open(
        tester,
        home: const GratitudeScreen(),
        overrides: [gratitudeRandomProvider.overrideWithValue(_Pick(0))],
        seed: (s) async {
          await s.grat.setEntry(_day(5), 0, 'Old friends');
          await s.grat.setEntry(testToday, 0, 'Today only');
        },
      );
      await _tapText(tester, 'Show a random past entry');
      expect(find.byKey(const ValueKey('gratitude-random')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('gratitude-random')),
          matching: find.text('Old friends'),
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('no earlier entry says there is none', (tester) async {
      await _open(tester, home: const GratitudeScreen(), seed: (s) async {
        await s.grat.setEntry(testToday, 0, 'Today only');
      });
      await _tapText(tester, 'Show a random past entry');
      expect(find.text('There are no earlier entries yet.'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('Tab reaches the random button and Enter shows an entry',
        (tester) async {
      await _open(tester, home: const GratitudeScreen(), seed: (s) async {
        await s.grat.setEntry(_day(3), 0, 'Fresh bread');
      });
      bool onRandom() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        return ctx?.findAncestorWidgetOfExactType<TfButton>()?.label ==
            'Show a random past entry';
      }

      for (var i = 0; i < 60 && !onRandom(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onRandom(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Fresh bread'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('wide: the date navigator is in a rail beside the lines',
        (tester) async {
      await _open(tester, home: const GratitudeScreen());
      final rail = tester.getTopLeft(find.byType(DayNavigator));
      final lines = tester.getTopLeft(find.byType(GratitudeLines));
      expect(rail.dx, lessThan(lines.dx));
      await _unmount(tester);
    });

    testWidgets('narrow: the date navigation comes first', (tester) async {
      await _open(
        tester,
        home: const GratitudeScreen(),
        platform: TfPlatformKind.android,
        size: const Size(360, 2400),
      );
      expect(
        tester.getTopLeft(find.byType(DayNavigator)).dy,
        lessThan(tester.getTopLeft(find.byType(GratitudeLines)).dy),
      );
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await _open(
        tester,
        home: const GratitudeScreen(),
        overrides: [
          gratitudeWindowProvider.overrideWith((ref) {
            attempts++;
            return Stream<List<GratitudeEntryRow>>.error(
              StateError('db is gone'),
            );
          }),
        ],
      );
      expect(find.text('Gratitude could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      // The lines for the day still work.
      expect(_fields(GratitudeLines), findsNWidgets(3));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });
  });

  group('water and steps', () {
    testWidgets('the zero state shows the goal and an empty ring',
        (tester) async {
      await _open(tester, home: const WaterStepsScreen());
      expect(find.text('0 of 8 glasses'), findsOneWidget);
      expect(find.text('0 of 10,000 steps'), findsOneWidget);
      expect(
        find.bySemanticsLabel('No water logged in the last 7 days.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('a past day is edited without touching today', (tester) async {
      final h = await _open(tester, home: const WaterStepsScreen());
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      await tester.tap(_button('One more glass'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await h.write(() => _days(h).onDate(_day(1))))!.waterCount, 1);
      expect(await h.write(() => _days(h).onDate(testToday)), isNull);
      await _unmount(tester);
    });

    testWidgets('steps are typed for a past day', (tester) async {
      final h = await _open(tester, home: const WaterStepsScreen());
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      await tester.enterText(_fields(StepsControl), '4200');
      await tester.pump();
      await _tapText(tester, 'Save steps');
      await h.settle();
      expect((await h.write(() => _days(h).onDate(_day(1))))!.steps, 4200);
      await _unmount(tester);
    });

    testWidgets('the 7-day bars are spoken as one summary', (tester) async {
      await _open(tester, home: const WaterStepsScreen(), seed: (s) async {
        await s.days.setWater(_day(1), 6);
        await s.days.setWater(testToday, 8);
        await s.days.setSteps(testToday, 9000);
      });
      expect(
        find.bySemanticsLabel(
          'Water over the last 7 days: 7.0 glasses a day on 2 logged days.',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          'Steps over the last 7 days: 9,000 a day on 1 logged days.',
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('the goals sheet changes the water goal', (tester) async {
      await _open(tester, home: const WaterStepsScreen());
      await _tapText(tester, 'Set goals');
      await tester.enterText(_fields(GoalsSheet).first, '10');
      await tester.pump();
      await _tapText(tester, 'Save goals');
      expect(find.text('0 of 10 glasses'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a failing window leaves the controls working', (tester) async {
      await _open(
        tester,
        home: const WaterStepsScreen(),
        overrides: [
          wellnessDaysWindowProvider.overrideWith(
            (ref) => Stream<List<WellnessDayRow>>.error(StateError('gone')),
          ),
        ],
      );
      expect(find.text('Water could not be loaded'), findsOneWidget);
      expect(find.text('Steps could not be loaded'), findsOneWidget);
      expect(_button('One more glass'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the hub cards open Water and steps and Gratitude',
        (tester) async {
      await _open(tester, home: const WellnessHubScreen());
      expect(find.text('Water history'), findsOneWidget);
      expect(find.text('Steps history'), findsOneWidget);
      expect(find.text('Gratitude journal'), findsOneWidget);
      expect(find.text('Weekly report'), findsOneWidget);
      // The burnout card is on the hub with its own state.
      expect(find.text('Burnout risk, as of today'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('weekly report', () {
    // The week of testToday (Sun 2026-11-01) is Mon Oct 26 to Sun Nov 1.
    Future<void> seedTwoWeeks(_Seed s) async {
      await s.mood.log(LocalDate(2026, 10, 27), 4);
      await s.mood.log(LocalDate(2026, 10, 29), 5);
      await s.mood.log(LocalDate(2026, 10, 20), 3);
      await s.mood.log(LocalDate(2026, 10, 21), 4);
      await s.sleep
          .log(LocalDate(2026, 10, 28), bedtime: '23:30', wakeTime: '07:00');
      await s.sleep
          .log(LocalDate(2026, 10, 29), bedtime: '00:30', wakeTime: '08:00');
      await s.days.setWater(LocalDate(2026, 10, 28), 8);
      await s.days.setSteps(LocalDate(2026, 10, 28), 9000);
      await s.grat.setEntry(LocalDate(2026, 10, 28), 0, 'x');
    }

    testWidgets('shows the week with its comparison to the week before',
        (tester) async {
      await _open(
        tester,
        home: const WellbeingReportScreen(),
        seed: seedTwoWeeks,
      );
      expect(find.text('Oct 26 to Nov 1, 2026'), findsOneWidget);
      expect(find.text('4.5 of 5'), findsOneWidget);
      expect(find.text('Up 1.0 on last week'), findsOneWidget);
      // Sleep: 7h 30m average, last week nothing.
      expect(find.text('7h 30m'), findsWidgets);
      expect(
        find.text('Nothing logged last week to compare with'),
        findsWidgets,
      );
      // Sleep consistency: bedtimes 23:30 and 00:30 are 30 minutes apart.
      expect(find.text('30m'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('a part with no logs says what is missing, not zero',
        (tester) async {
      await _open(tester, home: const WellbeingReportScreen(), seed: (s) async {
        await s.mood.log(LocalDate(2026, 10, 27), 4);
      });
      expect(find.text('Sleep: no nights logged this week.'), findsOneWidget);
      expect(
        find.text('Water: no glasses logged this week.'),
        findsOneWidget,
      );
      expect(
          find.text('Steps: no step counts logged this week.'), findsOneWidget);
      expect(
          find.text('Gratitude: no lines written this week.'), findsOneWidget);
      expect(find.text('0h'), findsNothing);
      expect(find.text('0.0 glasses'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('an empty week explains itself and lists what is missing',
        (tester) async {
      await _open(tester, home: const WellbeingReportScreen());
      expect(find.text('Nothing logged this week'), findsOneWidget);
      expect(find.text('What is missing'), findsOneWidget);
      expect(find.text('Mood: no entries this week.'), findsOneWidget);
      // The burnout card does not depend on the week's logs.
      expect(find.byType(BurnoutCard), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('week navigation: previous, next stops at this week, back',
        (tester) async {
      await _open(tester,
          home: const WellbeingReportScreen(), seed: seedTwoWeeks);
      expect(
          tester.widget<TfIconButton>(_button('Next week')).onPressed, isNull);
      await tester.tap(_button('Previous week'));
      await tester.pumpAndSettle();
      expect(find.text('Oct 19 to Oct 25, 2026'), findsOneWidget);
      expect(find.text('3.5 of 5'), findsOneWidget);
      expect(tester.widget<TfIconButton>(_button('Next week')).onPressed,
          isNotNull);
      await _tapText(tester, 'This week');
      expect(find.text('Oct 26 to Nov 1, 2026'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a report is computed from the logs and follows a new one',
        (tester) async {
      final h = await _open(
        tester,
        home: const WellbeingReportScreen(),
        seed: (s) async => s.mood.log(LocalDate(2026, 10, 27), 2),
      );
      expect(find.text('2.0 of 5'), findsOneWidget);
      await h.write(
        () => h.container
            .read(moodRepositoryProvider)
            .log(LocalDate(2026, 10, 28), 4),
      );
      expect(find.text('3.0 of 5'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('burnout: too little data names what it needs', (tester) async {
      await _open(tester, home: const WellbeingReportScreen());
      expect(find.text('Not enough data to tell yet.'), findsOneWidget);
      expect(find.text('Mood entries from the last 7 days.'), findsOneWidget);
      expect(find.text('Sleep logs from the last 7 days.'), findsOneWidget);
      expect(find.byKey(const ValueKey('burnout-level')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('burnout: a level, its percentage and the balance score',
        (tester) async {
      await _open(tester, home: const WellbeingReportScreen(), seed: (s) async {
        await s.mood.log(testToday, 2); // average 2 -> score 2
        await s.mood.log(_day(1), 3); // 2.5 -> score 2
        await s.sleep.log(testToday, bedtime: '23:30', wakeTime: '06:00');
        await s.s.task('Late report', dueInDays: -3); // 1 overdue -> score 1
      });
      // overdue 1 (score 1), mood 2.5 (2), sleep 6.5 h (1): 4 of 9 = 44%.
      expect(find.byKey(const ValueKey('burnout-level')), findsOneWidget);
      expect(find.text('Moderate risk'), findsOneWidget);
      expect(find.text('44% risk'), findsOneWidget);
      expect(find.text('Work-life balance: 7 of 10'), findsOneWidget);
      expect(find.text('1 task past due'), findsOneWidget);
      // Focus is not tracked: it says so and is left out of the total.
      expect(find.text('No data yet'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await _open(
        tester,
        home: const WellbeingReportScreen(),
        overrides: [
          wellbeingReportProvider.overrideWith((ref, week) {
            attempts++;
            return Stream<WellbeingReport>.error(StateError('db is gone'));
          }),
        ],
      );
      expect(find.text('The report could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<WellbeingReport>();
      await pumpApp(
        tester,
        home: const WellbeingReportScreen(),
        overrides: [
          wellbeingReportProvider.overrideWith(
            (ref, week) => Stream<WellbeingReport>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('the date field opens any day\'s week', (tester) async {
      await _open(tester, home: const WellbeingReportScreen());
      final field = tester.widget<TfDateField>(find.byType(TfDateField));
      field.onChanged!(const TfDate(2026, 10, 14));
      await tester.pumpAndSettle();
      expect(find.text('Oct 12 to Oct 18, 2026'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        for (final (name, home) in <(String, Widget)>[
          ('gratitude', const GratitudeScreen()),
          ('water and steps', const WaterStepsScreen()),
          ('report', const WellbeingReportScreen()),
          ('hub with burnout', const WellnessHubScreen()),
        ]) {
          testWidgets(
              '$name: 360 px wide at 2x text, ${platform.name}, ${brightness.name}',
              (tester) async {
            await _open(
              tester,
              home: home,
              platform: platform,
              size: const Size(360, 740),
              textScale: 2,
              brightness: brightness,
              seed: (s) async {
                await s.mood.log(LocalDate(2026, 10, 27), 4,
                    note: 'A long note about an ordinary day');
                await s.mood.log(LocalDate(2026, 10, 20), 3);
                await s.sleep.log(LocalDate(2026, 10, 28),
                    bedtime: '23:30', wakeTime: '07:00');
                await s.sleep.log(LocalDate(2026, 10, 29),
                    bedtime: '00:15', wakeTime: '07:30');
                await s.days.setWater(LocalDate(2026, 10, 28), 6);
                await s.days.setSteps(LocalDate(2026, 10, 28), 12345);
                await s.grat.setEntry(
                  testToday,
                  0,
                  'Something long that wraps over several lines of text',
                );
              },
            );
            for (var i = 0; i < 12; i++) {
              await tester.drag(
                find.byType(ListView).first,
                const Offset(0, -500),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull, reason: 'scroll step $i');
            }
            await _unmount(tester);
          });
        }
      }
    }

    test('the report uses one or two columns by width', () {
      expect(reportColumns(360), 1);
      expect(reportColumns(1100), 2);
    });
  });
}
