/// The habits screen (S-36) on real data: the list with derived streaks and
/// rates, checking off today, backfill, skip with a reason, archive, delete
/// and the guarded Undo of each, the form, the empty, loading and error
/// states, a failed check-off that reverts, keyboard operation, and the layout
/// at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/habits/habit_model.dart';
import 'package:taskflow/src/features/habits/habit_widgets.dart';
import 'package:taskflow/src/features/habits/habits_providers.dart';
import 'package:taskflow/src/features/habits/habits_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(HabitRepository repo)? seed,
  List<Override> overrides = const [],
}) async {
  final h = await pumpApp(
    tester,
    home: const HabitsScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
    seed: seed == null
        ? null
        : (s) => seed(s.container.read(habitRepositoryProvider)),
  );
  for (var i = 0; i < 6; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

HabitRepository _repo(AppHarness h) =>
    h.container.read(habitRepositoryProvider);

LocalDate _day(int fromToday) => testToday.addDays(fromToday);

/// A daily habit "Read" that started ten days ago, done on [done] (days back
/// from today).
Future<void> _seedRead(HabitRepository repo,
    {Iterable<int> done = const []}) async {
  final habit = await repo.create(name: 'Read', startDate: _day(-10));
  for (final back in done) {
    await repo.complete(habit.id, _day(-back));
  }
}

Future<List<HabitCompletionRow>> _completions(AppHarness h, String id) =>
    h.write(() => _repo(h).completionsBetween(id, _day(-60), _day(0)));

Future<HabitRow> _read(AppHarness h) async =>
    (await h.write(() => _repo(h).list(includeArchived: true))).first;

Finder _check(String name) => find.bySemanticsLabel('Done today: $name');

Finder _menuButton(String name) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == 'Actions for $name',
    );

Future<void> _menu(WidgetTester tester, String name, String item) async {
  final button = _menuButton(name);
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  await tester.tap(button.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(
    find.descendant(of: field, matching: find.byType(EditableText)).first,
    text,
  );
  await tester.pump();
}

void main() {
  group('the list', () {
    testWidgets('shows streak, best and rate derived from the history',
        (tester) async {
      await _open(
        tester,
        seed: (repo) => _seedRead(repo, done: [0, 1, 2, 4]),
      );
      expect(find.text('Read'), findsOneWidget);
      // P13-T02: the current streak is a day number (it starts at Day 1);
      // the best run stays a length.
      expect(find.text('Day 3'), findsWidgets); // current streak
      expect(find.text('3 days'), findsWidgets); // best
      expect(find.text('Habits'), findsWidgets);
      expect(find.text('1 of 1 due today are done'), findsOneWidget);
      expect(find.text('1 active streak'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a habit not done today and with a streak is at risk',
        (tester) async {
      await _open(tester, seed: (repo) => _seedRead(repo, done: [1, 2]));
      expect(find.text('At risk'), findsOneWidget);
      expect(find.text('0 of 1 due today are done'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('the at-risk nudge says what checking off does, and hides',
        (tester) async {
      // P13-T03: the next day number, no countdown, no guilt.
      await _open(tester, seed: (repo) => _seedRead(repo, done: [1, 2]));
      const nudge =
          'Read is due today. Checking it off makes it day 3 of its streak.';
      expect(find.text(nudge), findsOneWidget);
      for (final word in ['lose', 'break', 'hurry', 'left', '!']) {
        expect(
            find.descendant(
              of: find.byKey(const ValueKey('habits-streak-nudge')),
              matching: find.textContaining(word),
            ),
            findsNothing,
            reason: word);
      }
      await tester.tap(find.bySemanticsLabel('Hide for today'));
      await tester.pumpAndSettle();
      expect(find.text(nudge), findsNothing);
      expect(find.text('At risk'), findsOneWidget,
          reason: 'the row badge stays');
      await _unmount(tester);
    });

    testWidgets('no nudge without a run going', (tester) async {
      await _open(tester, seed: (repo) => _seedRead(repo, done: [3, 4]));
      expect(find.byKey(const ValueKey('habits-streak-nudge')), findsNothing);
      await _unmount(tester);
    });

    testWidgets(
        'the strip shows 14 days wide, 7 on a phone, 30 on a very wide'
        ' window', (tester) async {
      Future<int> cells(Size size, TfPlatformKind kind) async {
        await _open(
          tester,
          size: size,
          platform: kind,
          seed: (repo) => _seedRead(repo, done: [0]),
        );
        final n =
            tester.widget<DayStrip>(find.byType(DayStrip).first).cells.length;
        await _unmount(tester);
        return n;
      }

      expect(await cells(const Size(1280, 800), TfPlatformKind.desktop), 14);
      expect(await cells(const Size(360, 740), TfPlatformKind.android), 7);
      expect(await cells(const Size(1600, 900), TfPlatformKind.desktop), 30);
      expect(await cells(const Size(800, 900), TfPlatformKind.desktop), 7);
    });

    testWidgets('an archived habit leaves the list and shows in the archive',
        (tester) async {
      final h = await _open(tester, seed: (repo) async {
        await _seedRead(repo);
        await repo.create(name: 'Stretch', startDate: _day(-3));
      });
      await _menu(tester, 'Stretch', 'Archive');
      await h.settle();
      expect(find.text('Archived Stretch'), findsOneWidget);
      expect(find.text('Show 1 archived habit'), findsOneWidget);
      await tester.tap(find.text('Show 1 archived habit'));
      await tester.pumpAndSettle();
      expect(find.text('Restore to the list'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('moving a habit down changes its position', (tester) async {
      final h = await _open(tester, seed: (repo) async {
        await repo.create(name: 'A', startDate: _day(-3));
        await repo.create(name: 'B', startDate: _day(-3));
      });
      await _menu(tester, 'A', 'Move down');
      await h.settle();
      final names = [
        for (final r in await h.write(() => _repo(h).list())) r.name,
      ];
      expect(names, ['B', 'A']);
      await _unmount(tester);
    });
  });

  group('checking off', () {
    testWidgets('today is written once, even on a double tap', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await tester.tap(_check('Read'));
      await tester.tap(_check('Read'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), hasLength(1));
      expect(find.text('1 of 1 due today are done'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('tapping again takes today back', (tester) async {
      final h = await _open(
        tester,
        seed: (repo) => _seedRead(repo, done: [0]),
      );
      final habit = await _read(h);
      await tester.tap(_check('Read'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), isEmpty);
      await _unmount(tester);
    });

    testWidgets('a failed write puts the check back and says so',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await tester.runAsync(
        () => h.db.customStatement(
          'CREATE TRIGGER boom BEFORE INSERT ON habit_completions '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        ),
      );
      await tester.tap(_check('Read'));
      await tester.pump();
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(await _completions(h, habit.id), isEmpty);
      expect(find.text('0 of 1 due today are done'), findsOneWidget);
      final board = h.container.read(habitBoardProvider).requireValue;
      expect(board.active.single.doneToday, isFalse);
      expect(h.container.read(pendingChecksProvider), isEmpty);
      await _unmount(tester);
    });

    testWidgets('Tab reaches the check and Space toggles it', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<RoundCheck>() != null) break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), hasLength(1));
      await _unmount(tester);
    });
  });

  group('backfill', () {
    testWidgets('a past day checked in the strip is logged with an Undo',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await tester.tap(find.bySemanticsLabel('Sat, Oct 31, missed'));
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await _completions(h, habit.id);
      expect([for (final r in rows) r.date], [_day(-1)]);
      expectToast('Marked Read done on Oct 31', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await _completions(h, habit.id), isEmpty);
      await _unmount(tester);
    });

    testWidgets('removing a past completion offers Undo that puts it back',
        (tester) async {
      final h = await _open(
        tester,
        seed: (repo) => _seedRead(repo, done: [1]),
      );
      final habit = await _read(h);
      await tester.tap(find.bySemanticsLabel('Sat, Oct 31, done'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), isEmpty);
      expectToast('Removed the completion of Read on Oct 31');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await _completions(h, habit.id), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('Undo declines when the day changed since', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await tester.tap(find.bySemanticsLabel('Sat, Oct 31, missed'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), hasLength(1));
      // Another edit of the same day: remove it and log it again (a new hlc).
      await h.write(() => _repo(h).uncomplete(habit.id, _day(-1)));
      await h.write(() => _repo(h).complete(habit.id, _day(-1)));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect(await _completions(h, habit.id), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('the day dialog logs a past day by keyboard-reachable buttons',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await _menu(tester, 'Read', 'Log or skip a day');
      expect(find.text('Log a day for Read'), findsOneWidget);
      await tester.tap(find.text('Mark done'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _completions(h, habit.id), hasLength(1));
      await _unmount(tester);
    });
  });

  group('skipping', () {
    testWidgets('a skip with a reason is stored and Undo removes it',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await _menu(tester, 'Read', 'Log or skip a day');
      await _type(tester, find.byType(TfTextField), 'Travelling');
      await tester.tap(find.text('Skip this day'));
      await tester.pumpAndSettle();
      await h.settle();
      final skips = await h.write(
        () => _repo(h).skipsBetween(habit.id, _day(-5), _day(0)),
      );
      expect(skips, hasLength(1));
      expect(skips.single.reason, 'Travelling');
      expect(skips.single.date, _day(0));
      expectToast('Skipped Read on Nov 1', action: 'Undo');
      // A skipped day is not due.
      expect(find.text('Nothing is due today'), findsOneWidget);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        await h.write(() => _repo(h).skipsBetween(habit.id, _day(-5), _day(0))),
        isEmpty,
      );
      await _unmount(tester);
    });

    testWidgets('Undo of a skip declines when its reason was edited since',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await _menu(tester, 'Read', 'Log or skip a day');
      await tester.tap(find.text('Skip this day'));
      await tester.pumpAndSettle();
      await h.settle();
      await h.write(
        () => _repo(h).skip(habit.id, _day(0), reason: 'Edited elsewhere'),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      final skips = await h.write(
        () => _repo(h).skipsBetween(habit.id, _day(-5), _day(0)),
      );
      expect(skips.single.reason, 'Edited elsewhere');
      await _unmount(tester);
    });
  });

  group('delete', () {
    testWidgets('confirms with counts, deletes softly and Undo restores',
        (tester) async {
      final h = await _open(
        tester,
        seed: (repo) => _seedRead(repo, done: [0, 1]),
      );
      final habit = await _read(h);
      await _menu(tester, 'Read', 'Delete');
      expect(find.text('Delete Read?'), findsOneWidget);
      expect(find.text('Completed days'), findsOneWidget);
      await tester.tap(find.text('Delete habit'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => _repo(h).find(habit.id)), isNull);
      expect(find.text('Track habits you repeat'), findsOneWidget);
      expectToast('Deleted Read', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _repo(h).find(habit.id)), isNotNull);
      expect(await _completions(h, habit.id), hasLength(2));
      await _unmount(tester);
    });

    testWidgets('Cancel keeps the habit', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      final habit = await _read(h);
      await _menu(tester, 'Read', 'Delete');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _repo(h).find(habit.id)), isNotNull);
      await _unmount(tester);
    });
  });

  group('the form', () {
    testWidgets('shows the few fields first, the rest under More options',
        (tester) async {
      // P13-T01: nothing is removed, only the first view is simpler.
      await _open(tester, seed: (repo) => _seedRead(repo));
      await tester.tap(find.text('Add habit').first);
      await tester.pumpAndSettle();
      for (final shown in ['Name', 'Repeat on', 'Reminder time']) {
        expect(find.textContaining(shown, findRichText: true), findsOneWidget,
            reason: shown);
      }
      for (final later in ['Description', 'Colour', 'Icon', 'Shields']) {
        expect(find.textContaining(later, findRichText: true), findsNothing,
            reason: later);
      }
      await tester.ensureVisible(find.byKey(const ValueKey('habit-more')));
      await tester.tap(find.byKey(const ValueKey('habit-more')));
      await tester.pumpAndSettle();
      for (final later in ['Description', 'Colour', 'Icon']) {
        expect(find.textContaining(later, findRichText: true), findsOneWidget,
            reason: later);
      }
      expect(find.text('Fewer options'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('adds a habit from the header', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      await tester.tap(find.text('Add habit').first);
      await tester.pumpAndSettle();
      expect(find.text('New habit'), findsOneWidget);
      await _type(tester, find.byType(TfTextField).first, 'Meditate');
      await tester.tap(find.text('Add habit').last);
      await tester.pumpAndSettle();
      await h.settle();
      final names = [
        for (final r in await h.write(() => _repo(h).list())) r.name,
      ];
      expect(names, containsAll(['Read', 'Meditate']));
      expect(find.text('Meditate'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a blank name is refused with a message', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      await tester.tap(find.text('Add habit').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add habit').last);
      await tester.pumpAndSettle();
      expect(find.text('Give the habit a name.'), findsOneWidget);
      expect(await h.write(() => _repo(h).list()), hasLength(1));
      await _unmount(tester);
    });

    testWidgets('editing saves the new name', (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      await _menu(tester, 'Read', 'Edit');
      expect(find.text('Edit habit'), findsOneWidget);
      await _type(tester, find.byType(TfTextField).first, 'Read more');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _read(h)).name, 'Read more');
      await _unmount(tester);
    });

    testWidgets('weekdays are chosen as chips and saved as digits',
        (tester) async {
      final h = await _open(tester, seed: (repo) => _seedRead(repo));
      await tester.tap(find.text('Add habit').first);
      await tester.pumpAndSettle();
      await _type(tester, find.byType(TfTextField).first, 'Gym');
      for (final day in ['Tue', 'Thu', 'Sat', 'Sun']) {
        await tester.tap(find.text(day));
        await tester.pump();
      }
      await tester.tap(find.text('Add habit').last);
      await tester.pumpAndSettle();
      await h.settle();
      final gym = (await h.write(() => _repo(h).list()))
          .firstWhere((r) => r.name == 'Gym');
      expect(gym.scheduleDays, '135');
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('empty explains habits and offers starters', (tester) async {
      // 900 px tall: the header grew by the Progress link and wraps, which
      // pushed the starters below the fold of an 800 px window.
      final h = await _open(tester, size: const Size(1280, 900));
      expect(find.text('Track habits you repeat'), findsOneWidget);
      // P13-T06: the starter shows the bare name with a plus; a screen
      // reader still hears "Add Read".
      expect(find.text('Add Read'), findsNothing);
      expect(find.bySemanticsLabel('Add Read'), findsOneWidget);
      await tester.tap(find.text('Read'));
      await tester.pumpAndSettle();
      await h.settle();
      final rows = await h.write(() => _repo(h).list());
      expect(rows.map((r) => r.name), ['Read']);
      expect(rows.single.scheduleDays, '1234567');
      expect(find.byKey(const ValueKey('habits-empty')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('loading shows a skeleton with the loading label',
        (tester) async {
      final never = Completer<HabitBoard>();
      await pumpApp(
        tester,
        home: const HabitsScreen(),
        overrides: [
          habitBoardProvider.overrideWith(
            (ref) => Stream<HabitBoard>.fromFuture(never.future),
          ),
        ],
      );
      expect(find.bySemanticsLabel('Loading'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('an error offers a retry and no exception text',
        (tester) async {
      var attempts = 0;
      await pumpApp(
        tester,
        home: const HabitsScreen(),
        overrides: [
          habitBoardProvider.overrideWith((ref) {
            attempts++;
            return Stream<HabitBoard>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Your habits could not be loaded'), findsOneWidget);
      expect(find.textContaining('db is gone'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(attempts, greaterThan(1));
      await _unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
            seed: (repo) async {
              final a = await repo.create(
                name: 'Read a long book about the history of everything',
                startDate: _day(-10),
                description: 'Twenty pages before bed, every single night.',
              );
              for (final back in [1, 2, 3]) {
                await repo.complete(a.id, _day(-back));
              }
              await repo.createChallenge(
                habitId: a.id,
                title: 'Thirty',
                targetDays: 30,
                startDate: _day(-3),
                endDate: _day(26),
              );
              await repo.create(name: 'Stretch', startDate: _day(-10));
            },
          );
          for (var i = 0; i < 4; i++) {
            await tester.drag(
                find.byType(ListView).first, const Offset(0, -400));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          expect(find.byType(DayStrip), findsWidgets);
          await _unmount(tester);
        });
      }
    }

    testWidgets('a touch row keeps 48 px targets on a phone', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        seed: (repo) => _seedRead(repo),
      );
      final size = tester.getSize(_menuButton('Read').first);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      await _unmount(tester);
    });
  });
}
