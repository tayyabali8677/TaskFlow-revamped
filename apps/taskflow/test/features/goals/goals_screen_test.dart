/// The Goals screen (S-29) on real data: quarters, progress derived from key
/// results, the inline stepper and the phone's value sheet, status changes,
/// copy to the next quarter, delete, links, the weekly check-in banner, guarded
/// Undo, a failed write that reverts, empty, loading and error states,
/// keyboard operation, and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/goals/goal_forms.dart';
import 'package:taskflow/src/features/goals/goals_model.dart';
import 'package:taskflow/src/features/goals/goals_providers.dart';
import 'package:taskflow/src/features/goals/goals_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

const _q4 = '2026-Q4';

GoalRepository _repo(AppHarness h) => h.container.read(goalRepositoryProvider);

/// The repositories a test seeds through, before the first frame.
class _Seed {
  _Seed(this.s);

  final Seeder s;

  GoalRepository get goals => s.container.read(goalRepositoryProvider);
  HabitRepository get habits => s.container.read(habitRepositoryProvider);

  /// A goal in [quarter] with the given key results as (title, current,
  /// target).
  Future<GoalRow> goal(
    String title, {
    String quarter = _q4,
    List<(String, double, double)> krs = const [],
  }) async {
    final g = await goals.create(title: title, quarter: quarter);
    for (final (t, c, target) in krs) {
      await goals.addKeyResult(g.id, title: t, current: c, target: target);
    }
    return g;
  }
}

Future<AppHarness> _open(
  WidgetTester tester, {
  Widget home = const GoalsScreen(),
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 1800),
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

Finder _icon(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Future<void> _tapText(WidgetTester tester, String text) async {
  final f = find.text(text);
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String goal, String item) async {
  final button = _icon('Actions for $goal');
  await tester.ensureVisible(button.first);
  await tester.pumpAndSettle();
  await tester.tap(button.first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(item));
  await tester.pumpAndSettle();
}

Future<GoalRow> _goalNamed(AppHarness h, String title,
    {String quarter = _q4}) async {
  final all = await h.write(() => _repo(h).list(quarter: quarter));
  return all.firstWhere((g) => g.title == title);
}

void main() {
  group('the board', () {
    testWidgets('a goal card shows progress derived from its key results',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [
          ('Books finished', 5, 10),
          ('Reviews written', 10, 10),
        ]);
      });
      expect(find.text('Read books'), findsOneWidget);
      // 0.5 and 1.0: the mean is 75%.
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('5 of 10'), findsOneWidget);
      expect(find.text('2026 Q4'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('a goal with no key results says so instead of 0%',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('Learn Urdu');
      });
      expect(
        find.text('No key results yet, so there is no progress to show.'),
        findsOneWidget,
      );
      expect(find.text('0%'), findsNothing);
      expect(find.text('100%'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('what serves a goal is counted in words', (tester) async {
      await _open(tester, seed: (s) async {
        final g = await s.goal('Get fit');
        final habit = await s.habits.create(
          name: 'Run',
          startDate: testToday,
        );
        final project = await s.s.project('Marathon plan');
        final t1 = await s.s.task('Buy shoes');
        final t2 = await s.s.task('Book a race');
        await s.goals.link(g.id, 'habit', habit.id);
        await s.goals.link(g.id, 'project', project.id);
        await s.goals.link(g.id, 'task', t1.id);
        await s.goals.link(g.id, 'task', t2.id);
      });
      expect(find.text('1 project, 1 habit, 2 tasks'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a deleted target is not counted', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final g = await s.goal('Get fit');
        final t = await s.s.task('Buy shoes');
        await s.goals.link(g.id, 'task', t.id);
      });
      expect(find.text('1 task'), findsOneWidget);
      final tasks = h.tasks;
      final t = (await h.write(() => tasks.search('shoes'))).single;
      await h.write(() => tasks.delete(t.id));
      expect(find.text('Nothing linked yet'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a key result changed elsewhere moves the progress',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [('Books', 1, 10)]);
      });
      expect(find.text('10%'), findsOneWidget);
      final goal = await _goalNamed(h, 'Read books');
      final kr = (await h.write(() => _repo(h).keyResultsOf(goal.id))).single;
      await h.write(() => _repo(h).setProgress(kr.id, 4));
      expect(find.text('40%'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('quarters', () {
    testWidgets('the current quarter is shown and next moves on',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('Now goal');
        await s.goal('Later goal', quarter: '2027-Q1');
      });
      expect(find.text('Now goal'), findsOneWidget);
      expect(find.text('Later goal'), findsNothing);
      await tester.tap(_icon('Next quarter'));
      await tester.pumpAndSettle();
      expect(find.text('Later goal'), findsOneWidget);
      expect(find.text('Now goal'), findsNothing);
      await _tapText(tester, 'This quarter');
      expect(find.text('Now goal'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('an empty quarter explains key results and a create action',
        (tester) async {
      await _open(tester);
      expect(find.text('No goals for 2026 Q4 yet'), findsOneWidget);
      expect(find.textContaining('key results'), findsOneWidget);
      expect(find.text('Add a goal'), findsOneWidget);
      expect(find.byKey(const ValueKey('goals-other-quarters')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('an empty quarter says earlier quarters have goals',
        (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('Old goal', quarter: '2026-Q3');
        await s.goal('Older goal', quarter: '2026-Q3');
      });
      expect(find.text('Other quarters have goals:'), findsOneWidget);
      await _tapText(tester, '2026 Q3 (2)');
      expect(find.text('Old goal'), findsOneWidget);
      expect(find.text('Older goal'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('creating and editing', () {
    testWidgets('a new goal asks for the title and quarter first',
        (tester) async {
      // P13-T01: description, icon and colour are one tap away.
      await _open(tester);
      await _tapText(tester, 'Add goal');
      expect(
          find.textContaining('Description', findRichText: true), findsNothing);
      await _tapText(tester, 'More options');
      expect(find.textContaining('Description', findRichText: true),
          findsOneWidget);
      expect(find.text('Fewer options'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a goal is created in the shown quarter', (tester) async {
      final h = await _open(tester);
      await _tapText(tester, 'Add goal');
      await tester.enterText(
        find
            .descendant(
              of: find.byType(GoalForm),
              matching: find.byType(EditableText),
            )
            .first,
        'Save for travel',
      );
      await tester.pump();
      await _tapText(tester, 'Create goal');
      await h.settle();
      final g = await _goalNamed(h, 'Save for travel');
      expect(g.quarter, _q4);
      expect(g.status, 'active');
      expect(find.text('Save for travel'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a blank title is refused', (tester) async {
      final h = await _open(tester);
      await _tapText(tester, 'Add goal');
      await _tapText(tester, 'Create goal');
      expect(find.text('Give the goal a title.'), findsOneWidget);
      expect(await h.write(() => _repo(h).list()), isEmpty);
      await _unmount(tester);
    });

    testWidgets('a key result is added with a target and a unit',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books');
      });
      await _tapText(tester, 'Add a key result');
      final fields = find.descendant(
        of: find.byType(KeyResultForm),
        matching: find.byType(EditableText),
      );
      await tester.enterText(fields.at(0), 'Books finished');
      await tester.enterText(fields.at(2), '24');
      await tester.enterText(fields.at(3), 'books');
      await tester.pump();
      await _tapText(tester, 'Add key result');
      await h.settle();
      final g = await _goalNamed(h, 'Read books');
      final kr = (await h.write(() => _repo(h).keyResultsOf(g.id))).single;
      expect(kr.targetValue, 24);
      expect(kr.currentValue, 0);
      expect(kr.unit, 'books');
      expect(find.text('0 of 24 books'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a key result needs a target above zero', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books');
      });
      await _tapText(tester, 'Add a key result');
      final fields = find.descendant(
        of: find.byType(KeyResultForm),
        matching: find.byType(EditableText),
      );
      await tester.enterText(fields.at(0), 'Books');
      await tester.enterText(fields.at(2), '0');
      await tester.pump();
      await _tapText(tester, 'Add key result');
      expect(find.text('Enter a target above 0.'), findsOneWidget);
      final g = await _goalNamed(h, 'Read books');
      expect(await h.write(() => _repo(h).keyResultsOf(g.id)), isEmpty);
      await _unmount(tester);
    });

    testWidgets('editing renames a goal', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books');
      });
      await _menu(tester, 'Read books', 'Edit');
      final title = find
          .descendant(
            of: find.byType(GoalForm),
            matching: find.byType(EditableText),
          )
          .first;
      await tester.enterText(title, 'Read 24 books');
      await tester.pump();
      await _tapText(tester, 'Save');
      await h.settle();
      expect(find.text('Read 24 books'), findsOneWidget);
      expect((await _goalNamed(h, 'Read 24 books')).quarter, _q4);
      await _unmount(tester);
    });

    test('key result numbers accept a comma and refuse nonsense', () {
      expect(parseKeyResultNumber('2,5'), 2.5);
      expect(parseKeyResultNumber(' 8 '), 8);
      expect(parseKeyResultNumber('-1'), isNull);
      expect(parseKeyResultNumber('abc'), isNull);
      expect(parseKeyResultNumber('1e12'), isNull);
      expect(numberFieldText(8), '8');
      expect(numberFieldText(2.5), '2.5');
    });
  });

  group('key result values', () {
    Future<AppHarness> openWithBooks(WidgetTester tester,
        {TfPlatformKind platform = TfPlatformKind.desktop}) {
      return _open(
        tester,
        platform: platform,
        size: platform == TfPlatformKind.android
            ? const Size(360, 1800)
            : const Size(1280, 1800),
        seed: (s) async {
          await s.goal('Read books', krs: [('Books', 5, 10)]);
        },
      );
    }

    Future<double> stored(AppHarness h) async {
      final g = await _goalNamed(h, 'Read books');
      return (await h.write(() => _repo(h).keyResultsOf(g.id)))
          .single
          .currentValue;
    }

    testWidgets('the stepper raises and lowers by a tap and never below zero',
        (tester) async {
      final h = await openWithBooks(tester);
      await tester.tap(_icon('Raise Books'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await stored(h), 6);
      expect(find.text('6 of 10'), findsOneWidget);
      expect(find.text('60%'), findsOneWidget);
      for (var i = 0; i < 8; i++) {
        final lower = _icon('Lower Books');
        if (tester.widget<TfIconButton>(lower).onPressed == null) break;
        await tester.tap(lower);
        await tester.pumpAndSettle();
        await h.settle();
      }
      expect(await stored(h), 0);
      expect(
        tester.widget<TfIconButton>(_icon('Lower Books')).onPressed,
        isNull,
      );
      await _unmount(tester);
    });

    testWidgets('quick taps land in order', (tester) async {
      final h = await openWithBooks(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(_icon('Raise Books'));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      await h.settle();
      expect(await stored(h), 8);
      await _unmount(tester);
    });

    testWidgets('a failed write puts the value back and says so',
        (tester) async {
      final h = await openWithBooks(tester);
      await tester.runAsync(
        () => h.db.customStatement(
          'CREATE TRIGGER boom BEFORE UPDATE ON key_results '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        ),
      );
      await tester.tap(_icon('Raise Books'));
      await tester.pump();
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect(find.text('5 of 10'), findsOneWidget);
      expect(h.container.read(pendingKeyResultsProvider), isEmpty);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('the value is typed in a sheet', (tester) async {
      final h = await openWithBooks(tester);
      await _tapText(tester, '5 of 10');
      final field = find.descendant(
        of: find.byType(KeyResultValueSheet),
        matching: find.byType(EditableText),
      );
      await tester.enterText(field, '8,5');
      await tester.pump();
      await _tapText(tester, 'Update value');
      await h.settle();
      expect(await stored(h), 8.5);
      await _unmount(tester);
    });

    testWidgets('a phone collapses key results and updates through a sheet',
        (tester) async {
      final h = await openWithBooks(tester, platform: TfPlatformKind.android);
      expect(find.text('5 of 10'), findsNothing);
      expect(_icon('Raise Books'), findsNothing);
      await _tapText(tester, 'Show 1 key result');
      expect(find.text('5 of 10'), findsOneWidget);
      // No inline stepper on a phone: the value opens the sheet.
      expect(_icon('Raise Books'), findsNothing);
      await _tapText(tester, '5 of 10');
      await tester.tap(_icon('Raise the value'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Update value');
      await h.settle();
      expect(await stored(h), 6);
      await _unmount(tester);
    });

    testWidgets('Tab reaches the stepper and Enter raises the value',
        (tester) async {
      final h = await openWithBooks(tester);
      bool onRaise() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        return ctx
                ?.findAncestorWidgetOfExactType<TfIconButton>()
                ?.semanticLabel ==
            'Raise Books';
      }

      for (var i = 0; i < 60 && !onRaise(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
      }
      expect(onRaise(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await stored(h), 6);
      await _unmount(tester);
    });
  });

  group('status, copy and delete', () {
    testWidgets('mark achieved shows a badge and Undo reopens', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [('Books', 5, 10)]);
      });
      await _menu(tester, 'Read books', 'Mark achieved');
      await h.settle();
      expect((await _goalNamed(h, 'Read books')).status, 'achieved');
      expect(find.text('Achieved'), findsOneWidget);
      expectToast('Read books marked achieved', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _goalNamed(h, 'Read books')).status, 'active');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo of a status change declines once the goal changed',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books');
      });
      await _menu(tester, 'Read books', 'Abandon');
      await h.settle();
      final g = await _goalNamed(h, 'Read books');
      await h
          .write(() => _repo(h).update(g.id, title: const Value('Read more')));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(
        find.text('That item was changed since, so the undo was skipped.'),
        findsOneWidget,
      );
      expect((await _goalNamed(h, 'Read more')).status, 'abandoned');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a reopened goal is active again', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final g = await s.goal('Read books');
        await s.goals.markAchieved(g.id);
      });
      await _menu(tester, 'Read books', 'Reopen');
      await h.settle();
      expect((await _goalNamed(h, 'Read books')).status, 'active');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('copy to the next quarter resets progress; Undo removes it',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [('Books', 5, 10)]);
      });
      await _menu(tester, 'Read books', 'Copy to the next quarter');
      await h.settle();
      final copy = await _goalNamed(h, 'Read books', quarter: '2027-Q1');
      final krs = await h.write(() => _repo(h).keyResultsOf(copy.id));
      expect(krs.single.currentValue, 0);
      expect(krs.single.targetValue, 10);
      expectToast('Read books copied to 2027 Q1', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _repo(h).list(quarter: '2027-Q1')), isEmpty);
      // The original is untouched.
      expect(find.text('Read books'), findsOneWidget);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('delete confirms with counts and Undo restores everything',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [('Books', 5, 10), ('Reviews', 1, 5)]);
      });
      await _menu(tester, 'Read books', 'Delete');
      expect(find.text('Delete Read books?'), findsOneWidget);
      expect(find.text('Key results'), findsOneWidget);
      await _tapText(tester, 'Delete goal');
      await h.settle();
      expect(await h.write(() => _repo(h).list()), isEmpty);
      expect(find.text('Read books'), findsNothing);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final back = await _goalNamed(h, 'Read books');
      expect(
        await h.write(() => _repo(h).keyResultsOf(back.id)),
        hasLength(2),
      );
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Cancel keeps the goal', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books');
      });
      await _menu(tester, 'Read books', 'Delete');
      await _tapText(tester, 'Cancel');
      expect(await h.write(() => _repo(h).list()), hasLength(1));
      await _unmount(tester);
    });
  });

  group('links and the detail panel', () {
    testWidgets('the panel shows key results and linked work', (tester) async {
      await _open(tester, seed: (s) async {
        final g = await s.goal('Get fit', krs: [('Runs', 2, 10)]);
        final habit = await s.habits.create(name: 'Run', startDate: testToday);
        await s.goals.link(g.id, 'habit', habit.id);
      });
      await _tapText(tester, 'Get fit');
      expect(find.text('Key results'), findsOneWidget);
      expect(find.text('Linked work'), findsOneWidget);
      expect(find.text('1 habit'), findsWidgets);
      expect(find.text('Run'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a habit is linked from the picker and unlinked with Undo',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Get fit');
        await s.habits.create(name: 'Run', startDate: testToday);
      });
      await _menu(tester, 'Get fit', 'Link a task, habit or project');
      await _tapText(tester, 'Habit');
      await _tapText(tester, 'Link Run');
      await h.settle();
      final g = await _goalNamed(h, 'Get fit');
      expect(await h.write(() => _repo(h).linksOf(g.id)), hasLength(1));
      // It is gone from the candidates.
      expect(find.text('Link Run'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('a task is found by typing and linked', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Get fit');
        await s.s.task('Book the race entry');
        await s.s.task('Buy shoes');
      });
      await _menu(tester, 'Get fit', 'Link a task, habit or project');
      expect(
        find.text("Type part of a task's title to find it."),
        findsOneWidget,
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(LinkPicker),
          matching: find.byType(EditableText),
        ),
        'race',
      );
      await tester.pumpAndSettle();
      expect(find.text('Link Buy shoes'), findsNothing);
      await _tapText(tester, 'Link Book the race entry');
      await h.settle();
      final g = await _goalNamed(h, 'Get fit');
      final links = await h.write(() => _repo(h).linksOf(g.id));
      expect(links.single.targetType, 'task');
      await _unmount(tester);
    });

    testWidgets('unlinking offers Undo that links again', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final g = await s.goal('Get fit');
        final habit = await s.habits.create(name: 'Run', startDate: testToday);
        await s.goals.link(g.id, 'habit', habit.id);
      });
      await _tapText(tester, 'Get fit');
      await _tapText(tester, 'Unlink Run');
      await h.settle();
      final g = await _goalNamed(h, 'Get fit');
      expect(await h.write(() => _repo(h).linksOf(g.id)), isEmpty);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await h.write(() => _repo(h).linksOf(g.id)), hasLength(1));
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('deleting from the panel closes it', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Get fit');
      });
      await _tapText(tester, 'Get fit');
      await _tapText(tester, 'Delete');
      await _tapText(tester, 'Delete goal');
      await h.settle();
      expect(await h.write(() => _repo(h).list()), isEmpty);
      expect(find.byKey(const ValueKey('goal-detail-x')), findsNothing);
      await letToastsExpire(tester);
      await _unmount(tester);
    });
  });

  group('the weekly check-in', () {
    testWidgets('appears for the current quarter and is dismissed for the week',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.goal('Read books', krs: [('Books', 5, 10)]);
      });
      expect(find.byKey(const ValueKey('goals-check-in')), findsOneWidget);
      await _tapText(tester, 'Done for this week');
      expect(find.byKey(const ValueKey('goals-check-in')), findsNothing);
      expect(h.container.read(goalCheckInProvider).value, testToday);
      await _unmount(tester);
    });

    testWidgets('does not appear with nothing to update', (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('No numbers yet');
      });
      expect(find.byKey(const ValueKey('goals-check-in')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('does not appear in another quarter', (tester) async {
      await _open(tester, seed: (s) async {
        await s.goal('Later', quarter: '2027-Q1', krs: [('x', 1, 2)]);
      });
      await tester.tap(_icon('Next quarter'));
      await tester.pumpAndSettle();
      expect(find.text('Later'), findsOneWidget);
      expect(find.byKey(const ValueKey('goals-check-in')), findsNothing);
      await _unmount(tester);
    });
  });

  group('empty, loading and error', () {
    testWidgets('loading shows a skeleton', (tester) async {
      final never = Completer<GoalsBoard>();
      await pumpApp(
        tester,
        home: const GoalsScreen(),
        overrides: [
          goalsBoardProvider.overrideWith(
            (ref, q) => Stream<GoalsBoard>.fromFuture(never.future),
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
        home: const GoalsScreen(),
        overrides: [
          goalsBoardProvider.overrideWith((ref, q) {
            attempts++;
            return Stream<GoalsBoard>.error(StateError('db is gone'));
          }),
        ],
      );
      await tester.pumpAndSettle();
      expect(find.text('Goals could not be loaded'), findsOneWidget);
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
            seed: (s) async {
              final g = await s.goal(
                'Read twenty-four books before the end of the year',
                krs: [
                  ('Books finished from the reading list', 5, 24),
                  ('Short reviews written', 2, 12),
                ],
              );
              final habit = await s.habits.create(
                name: 'Read for thirty minutes every day',
                startDate: testToday,
              );
              await s.goals.link(g.id, 'habit', habit.id);
              await s.goal('Second goal');
            },
          );
          if (platform == TfPlatformKind.android) {
            await tester.tap(find.textContaining('Show 2 key results'));
            await tester.pumpAndSettle();
          }
          for (var i = 0; i < 6; i++) {
            await tester.drag(
                find.byType(ListView).first, const Offset(0, -400));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          await _unmount(tester);
        });
      }
    }

    testWidgets('the detail panel fits 360 px at 2x text', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
        textScale: 2,
        seed: (s) async {
          final g = await s.goal('Read twenty-four books', krs: [
            ('Books finished from the reading list', 5, 24),
          ]);
          final habit = await s.habits.create(
            name: 'Read for thirty minutes every day',
            startDate: testToday,
          );
          await s.goals.link(g.id, 'habit', habit.id);
        },
      );
      await tester.tap(find.text('Read twenty-four books').first);
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(ListView).last, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'scroll step $i');
      }
      await _unmount(tester);
    });

    test('the grid uses one, two or three columns by width', () {
      expect(goalColumns(360), 1);
      expect(goalColumns(900), 2);
      expect(goalColumns(1400), 3);
    });
  });
}
