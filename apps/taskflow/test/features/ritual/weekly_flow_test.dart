/// The weekly ritual (S-05) as the weekly review (S-31) in five guided steps:
/// one flow persisted once (decision D-9), with the review's sections
/// embedded and isolated.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/providers.dart' hide today;
import 'package:taskflow/src/features/review/draft_text_area.dart';
import 'package:taskflow/src/features/review/review_model.dart';
import 'package:taskflow/src/features/review/review_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';
import 'ritual_harness.dart';

Future<void> _seed(Seeder s) async {
  final c = s.container;
  final tasks = c.read(taskRepositoryProvider);
  final done = await tasks.create(title: 'Finish the report');
  await tasks.complete(done.id);
  await tasks.create(title: 'Write the plan', dueDate: LocalDate(2026, 10, 28));
  await tasks.create(
    title: 'Call the bank',
    scheduledDate: LocalDate(2026, 10, 29),
  );
  final goals = c.read(goalRepositoryProvider);
  final g = await goals.create(title: 'Run a 10k', quarter: '2026-Q4');
  await goals.addKeyResult(g.id, title: 'Long runs', target: 4, current: 1);
}

Future<AppHarness> _open(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed,
  bool explained = true,
  List<Override> overrides = const [],
  TaskFlowDatabase? db,
}) =>
    openRitual(
      tester,
      kind: RitualKind.weekly,
      seed: seed ?? _seed,
      explained: explained,
      overrides: overrides,
      db: db,
    );

void main() {
  group('steps', () {
    testWidgets('step 1 is the summary of the week', (tester) async {
      await _open(tester);
      expect(stepOf(1, 5), findsOneWidget);
      expect(find.text('Week at a glance'), findsOneWidget);
      expect(find.text('Habits and focus'), findsOneWidget);
      expect(find.text('Mood and sleep'), findsOneWidget);
      expect(find.text('Oct 26 to Nov 1'), findsWidgets);
      await unmount(tester);
    });

    testWidgets('a failing section does not block the flow', (tester) async {
      final h = await _open(
        tester,
        overrides: [
          weekFocusProvider.overrideWith(
            (ref, m) => throw StateError('focus gone'),
          ),
        ],
      );
      expect(find.text('This section could not be loaded'), findsOneWidget);
      expect(find.text('Week at a glance'), findsOneWidget);
      await tapText(tester, h, 'Continue');
      expect(stepOf(2, 5), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('step 2 carries unfinished tasks forward with Undo',
        (tester) async {
      final h = await _open(tester);
      await tapText(tester, h, 'Continue');
      expect(find.text('What slipped'), findsOneWidget);
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tapText(tester, h, 'Carry 2 tasks forward');
      expectToast('Moved 2 tasks to Mon, Nov 2.', action: 'Undo');
      final row = await h.write(() => reviews(h).find(monday));
      expect(row?.carriedOver, hasLength(2));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      await tester.pumpAndSettle();
      final after = await h.write(() => reviews(h).find(monday));
      expect(after?.carriedOver, isEmpty);
      await letToastsExpire(tester);
      await unmount(tester);
    });

    testWidgets('step 3 shows the wins and keeps the reflection',
        (tester) async {
      final h = await _open(tester);
      await tapText(tester, h, 'Skip for now');
      await tapText(tester, h, 'Continue');
      expect(stepOf(3, 5), findsOneWidget);
      expect(find.text('Finish the report'), findsOneWidget);
      await typeIn(tester, 'A week of small wins.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => reviews(h).find(monday));
      expect(row?.reflection, 'A week of small wins.');
      expect(row?.step, 2);
      await unmount(tester);
    });

    testWidgets('step 4 holds the priorities and the goals', (tester) async {
      final h = await _open(tester);
      for (var i = 0; i < 3; i++) {
        await tapText(tester, h, 'Continue');
      }
      expect(stepOf(4, 5), findsOneWidget);
      expect(find.text('Run a 10k'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('review-priority-field')),
          matching: find.byType(EditableText),
        ),
        'Protect focus time',
      );
      await tester.tap(find.text('Add priority'));
      await tester.pumpAndSettle();
      await h.settle();
      final row = await h.write(() => reviews(h).find(monday));
      expect(row?.nextPriorities, ['Protect focus time']);
      await unmount(tester);
    });

    testWidgets('step 5 completes the review and keeps the goals',
        (tester) async {
      final h = await _open(tester);
      await tapText(tester, h, 'Skip for now');
      await tapText(tester, h, 'Skip for now');
      await typeIn(tester, 'Steady.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Skip for now');
      expect(stepOf(5, 5), findsOneWidget);
      expect(find.text('Steady.'), findsOneWidget);
      expect(find.text('Skip for now'), findsNothing);
      await tapText(tester, h, 'Finish the review');
      final row = await h.write(() => reviews(h).find(monday));
      expect(row?.completedAt, isNotNull);
      expect(readGoalsSnapshotOf(row), [(title: 'Run a 10k', percent: 25)]);
      expect(find.byKey(const ValueKey('ritual-done')), findsOneWidget);
      expect(find.text('Weekly, done'), findsOneWidget);
      expect(find.text('Open the weekly review'), findsWidgets);
      await letToastsExpire(tester);
      await unmount(tester);
    });
  });

  group('one flow, persisted once', () {
    testWidgets('a review begun on the review screen resumes here',
        (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(monday);
        await r.saveDraft(
          monday,
          reflection: const Value('Written on the review screen.'),
          step: const Value(2),
        );
      });
      expect(stepOf(3, 5), findsOneWidget);
      expect(find.text('Written on the review screen.'), findsOneWidget);
      await h.dispose();
    });

    testWidgets('leaving mid-flow keeps the draft and resumes on its step',
        (tester) async {
      final h = await _open(tester);
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      await typeIn(tester, 'Typed, then the app closed');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(seconds: 12));
      final again = await _open(tester, db: h.db);
      expect(stepOf(3, 5), findsOneWidget);
      expect(find.text('Typed, then the app closed'), findsOneWidget);
      await again.dispose();
    });

    testWidgets('discarding asks first and drops the draft', (tester) async {
      final h = await _open(tester, seed: (s) async {
        final r = s.container.read(weeklyReviewRepositoryProvider);
        await r.start(monday);
        await r.saveDraft(monday, reflection: const Value('to drop'));
      });
      await tapText(tester, h, 'Discard draft');
      expect(find.text('Discard this draft?'), findsOneWidget);
      await tapText(tester, h, 'Keep draft');
      expect(await h.write(() => reviews(h).find(monday)), isNotNull);
      await tapText(tester, h, 'Discard draft');
      await tester.tap(find.text('Discard draft').last);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => reviews(h).find(monday)), isNull);
      await unmount(tester);
    });

    testWidgets('the explainer shows once on the first run', (tester) async {
      final h = await _open(tester, explained: false);
      expect(find.textContaining('The weekly review in five steps'),
          findsOneWidget);
      await tapText(tester, h, 'Start');
      expect(stepOf(1, 5), findsOneWidget);
      await unmount(tester);
    });
  });
}

List<({String title, int? percent})> readGoalsSnapshotOf(WeeklyReviewRow? r) =>
    readGoalsSnapshot(r?.goalsSnapshot);
