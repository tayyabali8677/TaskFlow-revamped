/// The weekly review (S-31) on real data: the summary sections and their
/// isolation, an empty week, reflection autosave that survives leaving,
/// priorities, carry-forward with a guarded Undo, completing and discarding,
/// changing week and past reviews, keyboard operation, loading, error and
/// empty states, and the layout at 360 px and 2x text on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/calendar/calendar_providers.dart'
    show weekStartProvider;
import 'package:taskflow/src/features/review/draft_text_area.dart';
import 'package:taskflow/src/features/review/review_model.dart';
import 'package:taskflow/src/features/review/review_providers.dart';
import 'package:taskflow/src/features/review/weekly_review_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

final _week = WeekRange.containing(testToday); // Oct 26 to Nov 1
final _monday = _week.start;
final _nextMonday = _week.next.start;

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

WeeklyReviewRepository _reviews(AppHarness h) =>
    h.container.read(weeklyReviewRepositoryProvider);

TaskRepository _tasks(AppHarness h) => h.container.read(taskRepositoryProvider);

Future<AppHarness> _open(
  WidgetTester tester, {
  Widget home = const WeeklyReviewScreen(),
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2600),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  Future<void> Function(Seeder s)? seed,
  List<Override> overrides = const [],
  WeekStart weekStart = WeekStart.monday,
}) async {
  final h = await pumpApp(
    tester,
    home: home,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: [
      weekStartProvider.overrideWithValue(weekStart),
      ...overrides,
    ],
    seed: seed,
  );
  // Sections load on the real event loop; wait until none is a skeleton.
  for (var i = 0; i < 40; i++) {
    await h.settle();
    await tester.pumpAndSettle();
    if (find.byType(TfSkeleton).evaluate().isEmpty) break;
  }
  return h;
}

Finder _reflectionField() => find.descendant(
      of: find.byType(TfTextArea),
      matching: find.byType(EditableText),
    );

Finder _priorityField() => find.descendant(
      of: find.byKey(const ValueKey('review-priority-field')),
      matching: find.byType(EditableText),
    );

Finder _iconButton(String label) => find.byWidgetPredicate(
      (w) => w is TfIconButton && w.semanticLabel == label,
    );

Future<void> _seedActivity(Seeder s) async {
  final c = s.container;
  final tasks = c.read(taskRepositoryProvider);
  final done = await tasks.create(title: 'Finish the report');
  await tasks.complete(done.id);
  final done2 = await tasks.create(title: 'Book the flights');
  await tasks.complete(done2.id);
  await tasks.create(title: 'Write the plan', dueDate: LocalDate(2026, 10, 28));
  await tasks.create(
    title: 'Call the bank',
    scheduledDate: LocalDate(2026, 10, 29),
  );
  final habits = c.read(habitRepositoryProvider);
  final h =
      await habits.create(name: 'Read', startDate: LocalDate(2026, 10, 19));
  for (final d in _week.days.take(3)) {
    await habits.complete(h.id, d);
  }
  await c.read(moodRepositoryProvider).log(LocalDate(2026, 10, 27), 4);
  await c.read(moodRepositoryProvider).log(LocalDate(2026, 10, 28), 5);
  final goals = c.read(goalRepositoryProvider);
  final g = await goals.create(title: 'Run a 10k', quarter: '2026-Q4');
  await goals.addKeyResult(g.id, title: 'Long runs', target: 4, current: 1);
}

void main() {
  group('the summary', () {
    testWidgets('shows the week, its figures and its sections', (tester) async {
      await _open(tester, seed: _seedActivity);
      expect(find.text('Weekly review'), findsOneWidget);
      expect(find.text('Oct 26 to Nov 1'), findsWidgets);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('review-completed-count')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('review-slipped-count')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      // 3 of 6 eligible days.
      expect(find.text('50%'), findsOneWidget);
      expect(find.textContaining('3 of 6 days'), findsOneWidget);
      // Focus and sleep were not tracked.
      expect(find.text('Not tracked'), findsNWidgets(2)); // focus, sleep
      // Mood 4 and 5.
      expect(find.text('4.5 of 5'), findsOneWidget);
      expect(find.text('2 days logged'), findsOneWidget);
      // Goal with one of four.
      expect(find.text('Run a 10k'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      // Wins and gaps.
      expect(find.text('Finish the report'), findsOneWidget);
      expect(find.text('Book the flights'), findsOneWidget);
      expect(find.text('Write the plan'), findsOneWidget);
      expect(find.text('Call the bank'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a week with no activity still renders every section',
        (tester) async {
      await _open(tester);
      for (final title in [
        'Week at a glance',
        'Habits and focus',
        'Mood and sleep',
        'Goals this quarter',
        'What got done',
        'What slipped',
        'Reflection',
        'Next week\'s priorities',
      ]) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      expect(find.byKey(const ValueKey('review-quiet')), findsOneWidget);
      expect(find.text('Nothing was completed this week.'), findsOneWidget);
      expect(
          find.text('No mood or sleep was logged this week.'), findsOneWidget);
      expect(find.text('No goals are set for this quarter.'), findsOneWidget);
      expect(find.text('No habits yet.'), findsOneWidget);
      expect(find.text('Complete review'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('looking at a week writes nothing', (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      expect(await h.write(() => _reviews(h).find(_monday)), isNull);
      await _unmount(tester);
    });

    testWidgets('a figure is compared with last week', (tester) async {
      await _open(tester, seed: (s) async {
        final tasks = s.container.read(taskRepositoryProvider);
        for (final title in ['a', 'b']) {
          final t = await tasks.create(title: title);
          await tasks.complete(t.id);
        }
        final old = await tasks.create(title: 'old');
        await tasks.update(
          old.id,
          status: const Value(TaskStatus.completed),
          completedAt: Value(
            DateTime(2026, 10, 21, 12).millisecondsSinceEpoch,
          ),
        );
      });
      // 2 this week against 1 last week.
      expect(find.text('Up 100% on last week'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('section isolation', () {
    testWidgets('a section that fails leaves the others alone', (tester) async {
      await _open(
        tester,
        seed: _seedActivity,
        overrides: [
          weekFocusProvider.overrideWith(
            (ref, monday) => throw StateError('focus table gone'),
          ),
        ],
      );
      expect(find.text('This section could not be loaded'), findsOneWidget);
      expect(find.textContaining('focus table gone'), findsNothing);
      expect(find.text('50%'), findsOneWidget, reason: 'habits still show');
      expect(find.text('Finish the report'), findsOneWidget);
      expect(find.text('Run a 10k'), findsOneWidget);
      expect(find.byType(EditableText), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('retry re-reads only that section', (tester) async {
      var fail = true;
      await _open(
        tester,
        overrides: [
          weekGoalsProvider.overrideWith((ref, monday) async {
            if (fail) throw StateError('x');
            return const [];
          }),
        ],
      );
      expect(find.text('This section could not be loaded'), findsOneWidget);
      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('This section could not be loaded'), findsNothing);
      expect(find.text('No goals are set for this quarter.'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('a section that is loading shows a skeleton, not a zero',
        (tester) async {
      final never = Completer<WeekTasks>();
      await pumpApp(
        tester,
        home: const WeeklyReviewScreen(),
        size: const Size(1280, 2600),
        overrides: [
          weekTasksProvider.overrideWith((ref, monday) => never.future),
        ],
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(
          find.byKey(const ValueKey('review-completed-count')), findsNothing);
      await _unmount(tester);
    });

    testWidgets('the saved review failing to load blocks only the writing',
        (tester) async {
      await _open(
        tester,
        overrides: [
          reviewRowProvider.overrideWith(
            (ref, monday) => Stream<WeeklyReviewRow?>.error(StateError('x')),
          ),
        ],
      );
      expect(find.text('Your notes for this week could not be loaded'),
          findsOneWidget);
      expect(find.byType(TfTextArea), findsNothing,
          reason: 'typing could overwrite what is stored');
      expect(find.text('What got done'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('reflection', () {
    testWidgets('is saved a moment after typing', (tester) async {
      final h = await _open(tester);
      await tester.enterText(_reflectionField(), 'A steady week.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.reflection, 'A steady week.');
      expect(row?.completedAt, isNull);
      expect(find.text('Draft'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('typing is kept when the screen is left at once',
        (tester) async {
      final h = await _open(tester);
      await tester.enterText(_reflectionField(), 'Written, then gone.');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      final row = await tester.runAsync(() => _reviews(h).find(_monday));
      expect(row?.reflection, 'Written, then gone.');
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('a saved reflection is there when the screen opens again',
        (tester) async {
      await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(_monday);
        await r.saveDraft(_monday, reflection: const Value('From before.'));
      });
      expect(find.text('From before.'), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('typing is not overwritten by a change made elsewhere',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.container.read(weeklyReviewRepositoryProvider).start(_monday);
      });
      await tester.enterText(_reflectionField(), 'Mine, in progress');
      await h.write(
        () => _reviews(h)
            .saveDraft(_monday, reflection: const Value('Theirs, synced')),
      );
      expect(find.text('Mine, in progress'), findsOneWidget);
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.reflection, 'Mine, in progress');
      await _unmount(tester);
    });
  });

  group('priorities', () {
    testWidgets('are added, listed in order and removed', (tester) async {
      final h = await _open(tester);
      await tester.enterText(_priorityField(), 'Plan the launch');
      await tester.tap(find.text('Add priority'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.enterText(_priorityField(), 'Rest');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await h.settle();
      var row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.nextPriorities, ['Plan the launch', 'Rest']);
      expect(find.text('Plan the launch'), findsOneWidget);
      await tester.tap(_iconButton('Remove priority: Plan the launch'));
      await tester.pumpAndSettle();
      await h.settle();
      row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.nextPriorities, ['Rest']);
      await _unmount(tester);
    });

    testWidgets('three is the limit', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(_monday);
        await r.saveDraft(
          _monday,
          nextPriorities: const Value(['a', 'b', 'c']),
        );
      });
      expect(
        find.text('Three priorities is the limit. Remove one to add another.'),
        findsNothing,
        reason: 'shown only as the disabled reason',
      );
      final add = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Add priority'),
      );
      expect(add.onPressed, isNull);
      expect(add.disabledReason, isNotNull);
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.nextPriorities, hasLength(3));
      await _unmount(tester);
    });

    testWidgets('can be picked from open tasks', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.container.read(taskRepositoryProvider).create(
              title: 'Renew passport',
              dueDate: LocalDate(2026, 11, 4),
            );
      });
      await tester.tap(find.text('Pick from tasks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renew passport').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.nextPriorities, ['Renew passport']);
      await _unmount(tester);
    });
  });

  group('carry forward', () {
    testWidgets('moves the chosen tasks, records them, and offers Undo',
        (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      expect(find.text('Carry forward'), findsOneWidget);
      await tester.tap(find.text('Write the plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Call the bank'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carry 2 tasks forward'));
      await tester.pumpAndSettle();
      await h.settle();
      final open = await h.write(
        () => _tasks(h).listOpenWithDateIn(
          from: _nextMonday,
          to: _nextMonday,
        ),
      );
      expect(open.map((t) => t.title), containsAll(['Write the plan']));
      expect(open, hasLength(2));
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.carriedOver, hasLength(2));
      expectToast('Moved 2 tasks to Mon, Nov 2.', action: 'Undo');
      expect(find.text('Write the plan'), findsNothing,
          reason: 'it left the list of what slipped');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo puts the dates and the record back', (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carry 2 tasks forward'));
      await tester.pumpAndSettle();
      await h.settle();
      await tapToastAction(tester, 'Undo');
      await h.settle();
      await tester.pumpAndSettle();
      final back = await h.write(
        () => _tasks(h).listOpenWithDateIn(from: _monday, to: _week.end),
      );
      expect(back.map((t) => t.title).toSet(), {
        'Write the plan',
        'Call the bank',
      });
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.carriedOver, isEmpty);
      expect(find.text('Write the plan'), findsOneWidget);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('Undo declines when a task changed since', (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carry 2 tasks forward'));
      await tester.pumpAndSettle();
      await h.settle();
      final moved = await h.write(
        () => _tasks(h).listOpenWithDateIn(from: _nextMonday, to: _nextMonday),
      );
      await h.write(
        () => _tasks(h).update(moved.first.id, title: const Value('Edited')),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      await tester.pumpAndSettle();
      expectToast('That item was changed since, so the undo was skipped.');
      final still = await h.write(
        () => _tasks(h).listOpenWithDateIn(from: _nextMonday, to: _nextMonday),
      );
      expect(still, hasLength(2), reason: 'nothing was undone');
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a task closed meanwhile is skipped and reported',
        (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      final plan = (await h.write(
        () => _tasks(h).listOpenWithDateIn(to: _week.end),
      ))
          .firstWhere((t) => t.title == 'Write the plan');
      await h.write(() => _tasks(h).complete(plan.id));
      await tester.tap(find.text('Carry 2 tasks forward'));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast(
        'Moved 1 task to Mon, Nov 2. 1 was already closed.',
        action: 'Undo',
      );
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('the button is disabled until something is chosen',
        (tester) async {
      await _open(tester, seed: _seedActivity);
      final button = tester.widget<TfButton>(
        find.widgetWithText(TfButton, 'Carry forward'),
      );
      expect(button.onPressed, isNull);
      await _unmount(tester);
    });

    testWidgets('nothing slipped says so', (tester) async {
      await _open(tester);
      expect(
          find.text('Nothing slipped. Every task dated this week or '
              'earlier is done.'),
          findsOneWidget);
      expect(find.text('Select all'), findsNothing);
      await _unmount(tester);
    });
  });

  group('complete and discard', () {
    testWidgets('completing marks the week done and keeps the goals',
        (tester) async {
      final h = await _open(tester, seed: _seedActivity);
      await tester.enterText(_reflectionField(), 'Done and dusted.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tester.tap(find.text('Complete review'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.completedAt, isNotNull);
      expect(row?.reflection, 'Done and dusted.');
      expect(
        readGoalsSnapshot(row?.goalsSnapshot),
        [(title: 'Run a 10k', percent: 25)],
      );
      expectToast('Review saved.');
      expect(find.textContaining('Completed'), findsOneWidget);
      expect(find.text('Complete review'), findsNothing);
      expect(find.text('Discard draft'), findsNothing);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a completed review can still be edited', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(_monday);
        await r.complete(_monday);
      });
      await tester.enterText(_reflectionField(), 'A later thought.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.reflection, 'A later thought.');
      expect(row?.completedAt, isNotNull);
      await _unmount(tester);
    });

    testWidgets('discarding asks first, then drops the draft and its text',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(_monday);
        await r.saveDraft(_monday, reflection: const Value('Draft words'));
      });
      expect(find.text('Draft words'), findsOneWidget);
      await tester.tap(find.text('Discard draft'));
      await tester.pumpAndSettle();
      expect(find.text('Discard this draft?'), findsOneWidget);
      await tester.tap(find.text('Keep draft'));
      await tester.pumpAndSettle();
      expect(await h.write(() => _reviews(h).find(_monday)), isNotNull);
      await tester.tap(find.text('Discard draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard draft').last);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => _reviews(h).find(_monday)), isNull);
      expect(find.text('Draft words'), findsNothing);
      await _unmount(tester);
    });

    testWidgets(
        'typing waiting to be saved is not written back after a '
        'discard', (tester) async {
      final h = await _open(tester, seed: (s) async {
        await s.container.read(weeklyReviewRepositoryProvider).start(_monday);
      });
      await tester.enterText(_reflectionField(), 'Never mind this');
      await tester.tap(find.text('Discard draft'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard draft').last);
      await tester.pumpAndSettle();
      await tester.pump(draftSaveDelay * 2);
      await h.settle();
      expect(await h.write(() => _reviews(h).find(_monday)), isNull);
      await _unmount(tester);
    });
  });

  group('weeks', () {
    testWidgets('next and previous change the week and its draft',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(_monday.addDays(-7));
        await r.saveDraft(
          _monday.addDays(-7),
          reflection: const Value('The week before.'),
        );
      });
      expect(find.text('The week before.'), findsNothing);
      await tester.tap(_iconButton('Previous week'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Oct 19 to Oct 25'), findsWidgets);
      expect(find.text('The week before.'), findsOneWidget);
      await tester.tap(find.text('This week'));
      await tester.pumpAndSettle();
      expect(find.text('The week before.'), findsNothing);
      await _unmount(tester);
    });

    testWidgets('typing in one week is kept when moving to another',
        (tester) async {
      final h = await _open(tester);
      await tester.enterText(_reflectionField(), 'About this week');
      await tester.tap(_iconButton('Next week'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('About this week'), findsNothing);
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.reflection, 'About this week');
      await _unmount(tester);
    });

    testWidgets('a link opens on its week', (tester) async {
      await _open(
        tester,
        home: WeeklyReviewScreen(
          link: WeeklyReviewRoute(week: LocalDate(2026, 10, 14)),
        ),
      );
      expect(find.text('Oct 12 to Oct 18'), findsWidgets);
      await _unmount(tester);
    });

    testWidgets('past reviews list completed weeks and open one',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        final last = _monday.addDays(-7);
        await r.start(last);
        await r.saveDraft(last, reflection: const Value('A good week.'));
        await r.complete(last);
        await r.start(_monday); // a draft: not listed
      });
      await tester.tap(find.text('Past reviews'));
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('review-past-${_monday.addDays(-7)}')),
          findsOneWidget);
      expect(find.byKey(ValueKey('review-past-$_monday')), findsNothing);
      expect(find.text('A good week.'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Oct 19 to Oct 25'), findsWidgets);
      expect(find.byKey(ValueKey('review-past-${_monday.addDays(-7)}')),
          findsNothing,
          reason: 'the panel closes');
      await _unmount(tester);
    });

    testWidgets('no past reviews says so', (tester) async {
      await _open(tester);
      await tester.tap(find.text('Past reviews'));
      await tester.pumpAndSettle();
      expect(find.text('No completed reviews yet.'), findsOneWidget);
      await _unmount(tester);
    });
  });

  group('keyboard', () {
    testWidgets('Tab reaches Complete review and Enter completes',
        (tester) async {
      final h = await _open(tester);
      for (var i = 0; i < 60; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        final label = ctx?.findAncestorWidgetOfExactType<TfButton>()?.label;
        if (label == 'Complete review') break;
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() => _reviews(h).find(_monday));
      expect(row?.completedAt, isNotNull);
      await letToastsExpire(tester);
      await _unmount(tester);
    });

    testWidgets('a task to carry is chosen with Space', (tester) async {
      await _open(tester, seed: _seedActivity);
      for (var i = 0; i < 80; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<TfCheckbox>()?.label ==
            'Write the plan') {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('Carry 1 task forward'), findsOneWidget);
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
              await _seedActivity(s);
              final tasks = s.container.read(taskRepositoryProvider);
              await tasks.create(
                title: 'A deliberately long task title that has to wrap '
                    'across several lines at twice the text size',
                dueDate: LocalDate(2026, 10, 27),
              );
              final r = s.container.read(weeklyReviewRepositoryProvider);
              await r.start(_monday);
              await r.saveDraft(
                _monday,
                nextPriorities: const Value([
                  'Protect focus time and get back to the workouts',
                  'Plan the next quarter',
                ]),
              );
            },
          );
          for (var i = 0; i < 8; i++) {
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

    testWidgets('wide windows use two columns, narrow ones stack',
        (tester) async {
      await _open(tester, size: const Size(1280, 2600));
      final wide = tester.getTopLeft(find.text('What got done')).dx;
      final glance = tester.getTopLeft(find.text('Week at a glance')).dx;
      expect(wide, greaterThan(glance + 200));
      await _unmount(tester);
      await _open(tester, size: const Size(600, 3600));
      expect(
        tester.getTopLeft(find.text('What got done')).dx,
        tester.getTopLeft(find.text('Week at a glance')).dx,
      );
      await _unmount(tester);
    });

    testWidgets('a touch carry row keeps 48 px targets', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 2000),
        seed: _seedActivity,
      );
      final box = tester.getSize(find.byType(TfCheckbox).first);
      expect(box.height, greaterThanOrEqualTo(48));
      await _unmount(tester);
    });
  });

  // P17-N3: weeks start on the chosen first day; rows stay keyed by the
  // Monday inside the week, so old rows are found with no migration.
  group('first day of the week', () {
    final cases = <WeekStart, String>{
      WeekStart.monday: 'Oct 26 to Nov 1', // today is Sunday Nov 1
      WeekStart.sunday: 'Nov 1 to Nov 7',
      WeekStart.saturday: 'Oct 31 to Nov 6',
    };
    for (final entry in cases.entries) {
      testWidgets('${entry.key.name}: the week reads ${entry.value}', (
        tester,
      ) async {
        await _open(
          tester,
          weekStart: entry.key,
        );
        expect(find.text(entry.value), findsWidgets);
        await _unmount(tester);
      });
    }

    testWidgets('a review stored under a Monday is found in every setting', (
      tester,
    ) async {
      // The week of Monday Nov 2, written long before the setting existed.
      final stored = LocalDate(2026, 11, 2);
      for (final ws in [WeekStart.sunday, WeekStart.saturday]) {
        await _open(
          tester,
          weekStart: ws,
          seed: (s) async {
            final r = s.container.read(weeklyReviewRepositoryProvider);
            await r.start(stored);
            await r.saveDraft(stored, reflection: const Value('Old week.'));
          },
        );
        // Today (Sun Nov 1) is in the week that holds Monday Nov 2 only
        // when weeks start on Sunday or Saturday.
        expect(find.byKey(const ValueKey('review-status')), findsOneWidget,
            reason: '$ws');
        expect(find.text('Old week.'), findsOneWidget, reason: '$ws');
        await _unmount(tester);
      }
    });

    testWidgets('a review written on Sunday weeks is found on Monday weeks', (
      tester,
    ) async {
      // Under Sunday weeks the week of Sun Nov 8 is keyed Monday Nov 9; a
      // device that shows Monday weeks sees the same row for Nov 9.
      final key = LocalDate(2026, 11, 9);
      final h = await _open(
        tester,
        home: WeeklyReviewScreen(link: WeeklyReviewRoute(week: key)),
        seed: (s) async {
          final r = s.container.read(weeklyReviewRepositoryProvider);
          await r.start(key);
          await r.saveDraft(key, reflection: const Value('Sunday week.'));
        },
      );
      expect(find.text('Nov 9 to Nov 15'), findsWidgets);
      expect(find.text('Sunday week.'), findsOneWidget);
      expect(
        (await _reviews(h).find(key))!.weekStart,
        key,
        reason: 'the stored key never changes',
      );
      await _unmount(tester);
    });

    testWidgets('writing under Sunday weeks stores the Monday key', (
      tester,
    ) async {
      final h = await _open(
        tester,
        weekStart: WeekStart.sunday,
      );
      await tester.enterText(_reflectionField(), 'Written on a Sunday week.');
      await tester.pump(const Duration(seconds: 2));
      await h.settle();
      final row = await _reviews(h).find(LocalDate(2026, 11, 2));
      expect(row, isNotNull);
      expect(row!.reflection, 'Written on a Sunday week.');
      expect(row.weekStart.weekday, 1);
      await _unmount(tester);
    });
  });
}
