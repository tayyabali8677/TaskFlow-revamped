/// The wellness hub (S-40), the mood tracker (S-41) and the sleep tracker
/// (S-42) on real data: logging from the hub, editing instead of adding, a
/// night that crosses midnight, past days, goals, guarded Undo, a failed write
/// that reverts, per-card error isolation, empty and loading states, keyboard
/// operation, and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/wellness/goals_sheet.dart';
import 'package:taskflow/src/features/wellness/gratitude_lines.dart';
import 'package:taskflow/src/features/wellness/mood_screen.dart';
import 'package:taskflow/src/features/wellness/sleep_screen.dart';
import 'package:taskflow/src/features/wellness/water_steps_widgets.dart';
import 'package:taskflow/src/features/wellness/wellness_hub_screen.dart';
import 'package:taskflow/src/features/wellness/wellness_providers.dart';
import 'package:taskflow/src/features/wellness/wellness_widgets.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

LocalDate _day(int back) => testToday.addDays(-back);

MoodRepository _mood(AppHarness h) => h.container.read(moodRepositoryProvider);
SleepRepository _sleep(AppHarness h) =>
    h.container.read(sleepRepositoryProvider);
WellnessDayRepository _days(AppHarness h) =>
    h.container.read(wellnessDayRepositoryProvider);
GratitudeRepository _grat(AppHarness h) =>
    h.container.read(gratitudeRepositoryProvider);

/// The repositories a test seeds through, before the first frame.
class _Seed {
  _Seed(this._s);

  final Seeder _s;

  MoodRepository get mood => _s.container.read(moodRepositoryProvider);
  SleepRepository get sleep => _s.container.read(sleepRepositoryProvider);
  WellnessDayRepository get days =>
      _s.container.read(wellnessDayRepositoryProvider);
}

Future<AppHarness> _open(
  WidgetTester tester, {
  Widget home = const WellnessHubScreen(),
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2800),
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

Finder _level(String name) => find.bySemanticsLabel(name);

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

Future<void> _setTime(WidgetTester tester, String key, int minutes) async {
  tester.widget<TfTimeField>(find.byKey(ValueKey(key))).onChanged!(minutes);
  await tester.pumpAndSettle();
}

void main() {
  group('hub', () {
    testWidgets('every card shows its own prompt when nothing is logged',
        (tester) async {
      await _open(tester);
      expect(find.text('Wellness'), findsOneWidget);
      expect(find.text('Not logged yet. Choose how you feel.'), findsOneWidget);
      expect(find.text('Last night is not logged yet.'), findsOneWidget);
      expect(find.text('0 of 8 glasses'), findsOneWidget);
      expect(find.text('0 of 10,000 steps'), findsOneWidget);
      expect(
        find.text(
            'Nothing written today. Note up to three things you are glad of.'),
        findsOneWidget,
      );
      expect(find.text('Log mood'), findsOneWidget);
      expect(find.text('Log sleep'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a mood is logged from the hub without drilling in',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(_level('Good'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Log mood');
      await h.settle();
      final row = (await h.write(() => _mood(h).onDate(testToday)))!;
      expect(row.level, 4);
      expect(
        find.text('Logged as Good. Choose another level to change it.'),
        findsOneWidget,
      );
      expect(find.text('Update mood'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('logging again edits the day: one row, Undo puts it back',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.mood.log(testToday, 3, note: 'steady');
      });
      expect(find.text('Update mood'), findsOneWidget);
      await tester.tap(_level('Great'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Update mood');
      await h.settle();
      final rows = await h.write(() => _mood(h).between(_day(5), testToday));
      expect(rows, hasLength(1));
      expect(rows.single.level, 5);
      expect(rows.single.note, 'steady');
      expectToast('Mood updated', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final back = (await h.write(() => _mood(h).onDate(testToday)))!;
      expect(back.level, 3);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo declines when the mood changed since', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.mood.log(testToday, 3);
      });
      await tester.tap(_level('Great'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Update mood');
      await h.settle();
      // Another device (or screen) edits the day after our save.
      await h.write(() => _mood(h).log(testToday, 1));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      final now = (await h.write(() => _mood(h).onDate(testToday)))!;
      expect(now.level, 1);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('removing a mood offers Undo that restores it', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.mood.log(testToday, 4, note: 'good run');
      });
      await _tapText(tester, 'Remove entry');
      await h.settle();
      expect(await h.write(() => _mood(h).onDate(testToday)), isNull);
      expectToast('Mood removed', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final back = (await h.write(() => _mood(h).onDate(testToday)))!;
      expect(back.level, 4);
      expect(back.note, 'good run');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo of a removal declines once the day was logged again',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.mood.log(testToday, 4);
      });
      await _tapText(tester, 'Remove entry');
      await h.settle();
      await h.write(() => _mood(h).log(testToday, 2));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      expect((await h.write(() => _mood(h).onDate(testToday)))!.level, 2);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a night across midnight is computed, not rejected',
        (tester) async {
      final h = await _open(tester);
      await _setTime(tester, 'sleep-bed', 23 * 60 + 30);
      await _setTime(tester, 'sleep-wake', 7 * 60);
      expect(find.text('Slept 7h 30m'), findsOneWidget);
      expect(
        find.text('The night crossed midnight: you woke the next day.'),
        findsOneWidget,
      );
      expect(find.text('30m under the 8h goal.'), findsOneWidget);
      await _tapText(tester, 'Log sleep');
      await h.settle();
      final row = (await h.write(() => _sleep(h).onDate(testToday)))!;
      expect(row.bedtime, '23:30');
      expect(row.wakeTime, '07:00');
      expect(find.text('Update sleep'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the same time twice counts as 24 hours and says so',
        (tester) async {
      await _open(tester);
      await _setTime(tester, 'sleep-bed', 22 * 60);
      await _setTime(tester, 'sleep-wake', 22 * 60);
      expect(find.text('Slept 24h'), findsOneWidget);
      expect(
        find.text('Same time twice counts as a full 24 hours.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('sleep cannot be saved before both times are chosen',
        (tester) async {
      await _open(tester);
      final save = find.widgetWithText(TfButton, 'Log sleep');
      expect(tester.widget<TfButton>(save).onPressed, isNull);
      expect(
        tester.widget<TfButton>(save).disabledReason,
        'Choose a bedtime and a wake time first.',
      );
      await _unmount(tester);
    });

    testWidgets('water steps up and down and never below zero', (tester) async {
      final h = await _open(tester);
      await tester.tap(_button('One more glass'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.tap(_button('One more glass'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await h.write(() => _days(h).onDate(testToday)))!.waterCount, 2);
      expect(find.text('2 of 8 glasses'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_button('One less glass'), warnIfMissed: false);
        await tester.pumpAndSettle();
        await h.settle();
      }
      expect((await h.write(() => _days(h).onDate(testToday)))!.waterCount, 0);
      expect(
        tester.widget<TfIconButton>(_button('One less glass')).onPressed,
        isNull,
      );
      await _unmount(tester);
    });

    testWidgets('a failed water write puts the count back and says so',
        (tester) async {
      final h = await _open(tester);
      await tester.runAsync(
        () => h.db.customStatement(
          'CREATE TRIGGER boom BEFORE INSERT ON wellness_days '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        ),
      );
      await tester.tap(_button('One more glass'));
      await tester.pump();
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(find.text('0 of 8 glasses'), findsOneWidget);
      expect(h.container.read(pendingCountsProvider), isEmpty);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('steps are typed and saved, water is left alone',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.days.setWater(testToday, 3);
      });
      await tester.enterText(
        find.descendant(
          of: find.byType(StepsControl),
          matching: find.byType(EditableText),
        ),
        '7842',
      );
      await tester.pump();
      await _tapText(tester, 'Save steps');
      await h.settle();
      final row = (await h.write(() => _days(h).onDate(testToday)))!;
      expect(row.steps, 7842);
      expect(row.waterCount, 3);
      expect(find.text('7,842 of 10,000 steps'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('steps refuse text that is not a count', (tester) async {
      final h = await _open(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(StepsControl),
          matching: find.byType(EditableText),
        ),
        '999999',
      );
      await tester.pump();
      await _tapText(tester, 'Save steps');
      expect(
        find.text('Enter a whole number of steps, 0 or more.'),
        findsOneWidget,
      );
      expect(await h.write(() => _days(h).onDate(testToday)), isNull);
      await _unmount(tester);
    });

    testWidgets('the gratitude sheet writes up to three lines', (tester) async {
      final h = await _open(tester);
      await _tapText(tester, "Write today's gratitude");
      final fields = find.descendant(
        of: find.byType(GratitudeLines),
        matching: find.byType(EditableText),
      );
      expect(fields, findsNWidgets(3));
      await tester.enterText(fields.at(0), 'Morning light');
      await tester.enterText(fields.at(2), 'A quiet train');
      await tester.pump();
      await _tapText(tester, 'Save lines');
      await h.settle();
      final rows = await h.write(() => _grat(h).forDate(testToday));
      expect(rows.map((r) => r.body), ['Morning light', 'A quiet train']);
      expect(rows.map((r) => r.position), [0, 2]);
      expect(find.text('2 of 3 written today'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('one card failing does not blank the others', (tester) async {
      final calls = <int>[];
      await _open(
        tester,
        overrides: [
          sleepWindowProvider.overrideWith((ref) {
            calls.add(1);
            return Stream<List<SleepLogRow>>.error(StateError('db is gone'));
          }),
        ],
      );
      expect(find.text('Sleep could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      // The others still work.
      expect(find.text('Log mood'), findsOneWidget);
      expect(find.text('0 of 8 glasses'), findsOneWidget);
      await tester.ensureVisible(find.text('Try again'));
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(calls.length, greaterThan(1));
      await _unmount(tester);
    });

    testWidgets('a loading card shows a skeleton, not an empty prompt',
        (tester) async {
      final never = Completer<List<MoodLogRow>>();
      await pumpApp(
        tester,
        home: const WellnessHubScreen(),
        size: const Size(1280, 2800),
        overrides: [
          moodWindowProvider.overrideWith(
            (ref) => Stream<List<MoodLogRow>>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      expect(find.text('Log mood'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('Tab reaches a mood level and Enter picks it, then Log mood',
        (tester) async {
      final h = await _open(tester);
      bool onLevel() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        return ctx?.findAncestorWidgetOfExactType<LevelSelector>() != null;
      }

      for (var i = 0; i < 40 && !onLevel(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onLevel(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      bool onLog() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        return ctx?.findAncestorWidgetOfExactType<TfButton>()?.label ==
            'Log mood';
      }

      for (var i = 0; i < 40 && !onLog(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onLog(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() => _mood(h).onDate(testToday));
      expect(row, isNotNull);
      expect(row!.level, 1);
      await _unmount(tester);
    });

    testWidgets('the 7-day trend shows the logged days as text and a chart',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.mood.log(_day(2), 3);
        await s.mood.log(_day(1), 4);
        await s.mood.log(testToday, 5);
      });
      expect(find.text('4.0 of 5'), findsOneWidget);
      expect(find.text('3 days'), findsWidgets);
      expect(
        find.bySemanticsLabel(
          'Mood over the last 7 days: average 4.0 of 5 on 3 logged days.',
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });
  });

  group('mood screen', () {
    testWidgets('logs, then edits the same day, then a past day',
        (tester) async {
      final h = await _open(tester, home: const MoodScreen());
      expect(find.text('How do you feel today?'), findsOneWidget);
      await tester.tap(_level('Okay'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Log mood');
      await h.settle();
      expect((await h.write(() => _mood(h).onDate(testToday)))!.level, 3);
      // Change it: the button says Update and the day keeps one row.
      await tester.tap(_level('Good'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Update mood');
      await h.settle();
      final rows = await h.write(() => _mood(h).between(_day(3), testToday));
      expect(rows.map((r) => r.level), [4]);
      await letToastsExpire(tester);
      // Go to yesterday and log there.
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      expect(find.text('How did you feel on Sat, Oct 31?'), findsOneWidget);
      expect(find.text('Log mood'), findsOneWidget);
      await tester.tap(_level('Bad'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Log mood');
      await h.settle();
      expect((await h.write(() => _mood(h).onDate(_day(1))))!.level, 2);
      await _unmount(tester);
    });

    testWidgets('a note is kept and shown in the list', (tester) async {
      await _open(tester, home: const MoodScreen(), seed: (s) async {
        await s.mood.log(_day(1), 4, note: 'Long walk after lunch');
      });
      expect(find.textContaining('Long walk after lunch'), findsOneWidget);
      expect(find.text('Sat, Oct 31, Good'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a list row opens that day in the entry', (tester) async {
      await _open(tester, home: const MoodScreen(), seed: (s) async {
        await s.mood.log(_day(3), 2, note: 'rough day');
      });
      await tester.ensureVisible(find.byKey(ValueKey('mood-row-${_day(3)}')));
      await tester.tap(find.byKey(ValueKey('mood-row-${_day(3)}')));
      await tester.pumpAndSettle();
      expect(find.text('How did you feel on Thu, Oct 29?'), findsOneWidget);
      expect(
        find.text('Logged as Bad. Choose another level to change it.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('the chart has one spoken summary and a gap is not a zero',
        (tester) async {
      await _open(tester, home: const MoodScreen(), seed: (s) async {
        await s.mood.log(_day(10), 2);
        await s.mood.log(_day(2), 4);
      });
      expect(
        find.bySemanticsLabel(
          'Mood over the last 30 days: average 3.0 of 5 on 2 logged days.',
        ),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('empty: no entries says how to start', (tester) async {
      await _open(tester, home: const MoodScreen());
      expect(
        find.text(
            'No mood logged in the last 30 days. Log today\'s above to start.'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('No mood logged in the last 30 days.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await _open(
        tester,
        home: const MoodScreen(),
        overrides: [
          moodWindowProvider.overrideWith((ref) {
            attempts++;
            return Stream<List<MoodLogRow>>.error(StateError('db is gone'));
          }),
        ],
      );
      expect(find.text('Mood could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      // The entry above the chart still works.
      expect(find.text('Log mood'), findsOneWidget);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });
  });

  group('sleep screen', () {
    testWidgets('logs a night, edits it, and lists it with its times',
        (tester) async {
      final h = await _open(tester, home: const SleepScreen());
      await _setTime(tester, 'sleep-bed', 23 * 60);
      await _setTime(tester, 'sleep-wake', 6 * 60 + 30);
      await tester.tap(_level('4'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Log sleep');
      await h.settle();
      var row = (await h.write(() => _sleep(h).onDate(testToday)))!;
      expect(row.quality, 4);
      expect(find.text('Update sleep'), findsOneWidget);
      expect(find.text('23:00 to 06:30'), findsOneWidget);
      // Change the wake time: still one row, and Undo is offered.
      await _setTime(tester, 'sleep-wake', 7 * 60);
      await _tapText(tester, 'Update sleep');
      await h.settle();
      final rows = await h.write(() => _sleep(h).between(_day(3), testToday));
      expect(rows, hasLength(1));
      expect(rows.single.wakeTime, '07:00');
      expectToast('Sleep updated', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      row = (await h.write(() => _sleep(h).onDate(testToday)))!;
      expect(row.wakeTime, '06:30');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a past night is logged under the day it ended on',
        (tester) async {
      final h = await _open(tester, home: const SleepScreen());
      await tester.tap(_button('Previous day'));
      await tester.pumpAndSettle();
      expect(find.text('The night ending on Sat, Oct 31'), findsOneWidget);
      await _setTime(tester, 'sleep-bed', 23 * 60 + 45);
      await _setTime(tester, 'sleep-wake', 6 * 60 + 15);
      await _tapText(tester, 'Log sleep');
      await h.settle();
      final row = (await h.write(() => _sleep(h).onDate(_day(1))))!;
      expect(row.bedtime, '23:45');
      expect(await h.write(() => _sleep(h).onDate(testToday)), isNull);
      await _unmount(tester);
    });

    testWidgets('removing a night offers a guarded Undo', (tester) async {
      final h = await _open(tester, home: const SleepScreen(), seed: (s) async {
        await s.sleep.log(testToday, bedtime: '23:00', wakeTime: '07:00');
      });
      await _tapText(tester, 'Remove night');
      await h.settle();
      expect(await h.write(() => _sleep(h).onDate(testToday)), isNull);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _sleep(h).onDate(testToday)), isNotNull);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('the goal sheet sets the sleep goal and the screen uses it',
        (tester) async {
      await _open(tester, home: const SleepScreen());
      expect(find.text('Goal: 8h'), findsOneWidget);
      await _tapText(tester, 'Goal: 8h');
      final field = find.descendant(
        of: find.byType(GoalsSheet),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field.at(2), '7.5');
      await tester.pump();
      await _tapText(tester, 'Save goals');
      expect(find.text('Goal: 7h 30m'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the goal sheet refuses numbers it cannot use', (tester) async {
      await _open(tester, home: const SleepScreen());
      await _tapText(tester, 'Goal: 8h');
      final field = find.descendant(
        of: find.byType(GoalsSheet),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field.at(0), '0');
      await tester.enterText(field.at(2), 'lots');
      await tester.pump();
      await _tapText(tester, 'Save goals');
      expect(find.text('Enter a whole number from 1 to 99.'), findsOneWidget);
      expect(
        find.text('Enter hours from 1 minute to 16 hours, for example 7.5.'),
        findsOneWidget,
      );
      await _unmount(tester);
    });

    testWidgets('empty: nothing logged says how to start', (tester) async {
      await _open(tester, home: const SleepScreen());
      expect(
        find.text(
            'No sleep logged in the last 30 days. Log last night above to start.'),
        findsOneWidget,
      );
      expect(find.text('Needs 2 nights'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('goal parsing', () {
    test('sleep hours accept decimals and a comma', () {
      expect(parseSleepGoalMinutes('8'), 480);
      expect(parseSleepGoalMinutes('7.5'), 450);
      expect(parseSleepGoalMinutes('7,5'), 450);
      expect(parseSleepGoalMinutes('0'), isNull);
      expect(parseSleepGoalMinutes('17'), isNull);
      expect(parseSleepGoalMinutes('abc'), isNull);
      expect(sleepGoalHoursText(450), '7.5');
      expect(sleepGoalHoursText(480), '8');
    });

    test('goal numbers are whole and in range', () {
      expect(parseGoalNumber('8', 99), 8);
      expect(parseGoalNumber('100', 99), isNull);
      expect(parseGoalNumber('', 99), isNull);
      expect(parseGoalNumber('2.5', 99), isNull);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        for (final (name, home) in <(String, Widget)>[
          ('hub', const WellnessHubScreen()),
          ('mood', const MoodScreen()),
          ('sleep', const SleepScreen()),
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
                await s.mood.log(
                  testToday,
                  4,
                  note: 'A long note about a long and quite ordinary day',
                );
                await s.sleep.log(
                  testToday,
                  bedtime: '23:30',
                  wakeTime: '07:00',
                  quality: 4,
                );
                await s.days.setWater(testToday, 5);
              },
            );
            for (var i = 0; i < 10; i++) {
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

    testWidgets('the goals and gratitude sheets open on a phone',
        (tester) async {
      final h = await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 2800),
        textScale: 2,
      );
      await _tapText(tester, 'Daily goals');
      expect(find.text('Water, glasses a day'), findsOneWidget);
      await tester.enterText(
        find
            .descendant(
              of: find.byType(GoalsSheet),
              matching: find.byType(EditableText),
            )
            .first,
        '9',
      );
      await tester.pump();
      await _tapText(tester, 'Save goals');
      expect(find.text('0 of 9 glasses'), findsOneWidget);
      await _tapText(tester, "Write today's gratitude");
      final lines = find.descendant(
        of: find.byType(GratitudeLines),
        matching: find.byType(EditableText),
      );
      await tester.enterText(lines.first, 'Phone sheet');
      await tester.pump();
      await _tapText(tester, 'Save lines');
      await h.settle();
      expect(
        (await h.write(() => _grat(h).forDate(testToday))).single.body,
        'Phone sheet',
      );
      await _unmount(tester);
    });

    testWidgets('touch level tiles keep 48 px targets', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 2800),
      );
      final size = tester.getSize(_level('Good'));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await _unmount(tester);
    });

    test('the hub uses one, two or three columns by width', () {
      expect(hubColumns(360), 1);
      expect(hubColumns(800), 2);
      expect(hubColumns(1200), 3);
    });
  });
}
