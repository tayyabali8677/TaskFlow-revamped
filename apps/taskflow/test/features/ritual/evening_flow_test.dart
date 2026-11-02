/// The evening ritual (S-05): wins, unfinished items with a guarded Undo,
/// reflection, the finished summary, resuming, and a step whose data cannot
/// load.
library;

import 'package:tf_data/tf_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/review/draft_text_area.dart';
import 'package:taskflow/src/features/ritual/ritual_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';

import '../../support/overlay_helpers.dart';
import 'ritual_harness.dart';

void main() {
  group('wins', () {
    testWidgets('lists what was completed today', (tester) async {
      await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      expect(stepOf(1, 4), findsOneWidget);
      expect(find.text('1 task completed today'), findsOneWidget);
      expect(find.text('Pay the rent'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('your own wins are saved as you type', (tester) async {
      final h = await openRitual(tester, kind: RitualKind.evening);
      expect(find.text('No task was completed today.'), findsOneWidget);
      await typeIn(tester, 'Called Mum.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('evening', today));
      expect(row?.wins, 'Called Mum.');
      await unmount(tester);
    });
  });

  group('unfinished', () {
    testWidgets('lists open tasks dated today', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      expect(stepOf(2, 4), findsOneWidget);
      expect(find.text('Call the plumber'), findsOneWidget);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Pay the rent'), findsNothing);
      await unmount(tester);
    });

    testWidgets('moves the chosen tasks to tomorrow and records them',
        (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      await tester.tap(find.text('Call the plumber'));
      await tester.pumpAndSettle();
      expect(find.text('Move 1 task to tomorrow'), findsOneWidget);
      await tapText(tester, h, 'Move 1 task to tomorrow');
      final open = await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: tomorrow, to: tomorrow),
      );
      expect(open.map((t) => t.title), ['Call the plumber']);
      final row = await h.write(() => rituals(h).find('evening', today));
      expect(row?.taskIds, hasLength(1));
      expectToast('Moved 1 task to Mon, Nov 2.', action: 'Undo');
      expect(find.text('1 task moved to tomorrow'), findsOneWidget);
      expect(find.text('Call the plumber'), findsNothing,
          reason: 'it left the list');
      await letToastsExpire(tester);
      await unmount(tester);
    });

    testWidgets('Undo puts the date and the record back', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      await tester.tap(find.text('Select all'));
      await tester.pumpAndSettle();
      await tapText(tester, h, 'Move 2 tasks to tomorrow');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      await tester.pumpAndSettle();
      await waitLoaded(tester, h);
      final back = await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: today, to: today),
      );
      expect(back.map((t) => t.title).toSet(), {
        'Call the plumber',
        'Buy milk',
      });
      final row = await h.write(() => rituals(h).find('evening', today));
      expect(row?.taskIds, isEmpty);
      expect(find.text('Buy milk'), findsOneWidget);
      await letToastsExpire(tester);
      await unmount(tester);
    });

    testWidgets('Undo declines when a task changed since', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      await tapText(tester, h, 'Move 1 task to tomorrow');
      final moved = (await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: tomorrow, to: tomorrow),
      ))
          .single;
      await h.write(
        () => tasksOf(h).update(moved.id, title: const Value('Buy oat milk')),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      await tester.pumpAndSettle();
      expectToast('That item was changed since, so the undo was skipped.');
      final still = await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: tomorrow, to: tomorrow),
      );
      expect(still, hasLength(1));
      await letToastsExpire(tester);
      await unmount(tester);
    });

    testWidgets('nothing open says so', (tester) async {
      final h = await openRitual(tester, kind: RitualKind.evening);
      await tapText(tester, h, 'Continue');
      expect(find.byKey(const ValueKey('unfinished-empty')), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the button waits for a choice', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      expect(find.text('Move to tomorrow'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a task closed meanwhile is not moved', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await tapText(tester, h, 'Continue');
      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      final milk = (await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: today, to: today),
      ))
          .firstWhere((t) => t.title == 'Buy milk');
      await h.write(() => tasksOf(h).complete(milk.id));
      await tapText(tester, h, 'Move 1 task to tomorrow');
      final open = await h.write(
        () => tasksOf(h).listOpenWithDateIn(from: tomorrow, to: tomorrow),
      );
      expect(open, isEmpty);
      await letToastsExpire(tester);
      await unmount(tester);
    });

    testWidgets('degrades to a note when the tasks cannot load',
        (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        overrides: [
          unfinishedTodayProvider.overrideWith(
            (ref, d) => throw StateError('gone'),
          ),
        ],
      );
      await tapText(tester, h, 'Continue');
      expect(
          find.byKey(const ValueKey('ritual-step-degraded')), findsOneWidget);
      await typeIn(tester, 'Taxes, and the garage.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('evening', today));
      expect(row?.intention, 'Taxes, and the garage.');
      await tapText(tester, h, 'Continue');
      expect(stepOf(3, 4), findsOneWidget, reason: 'the flow is not blocked');
      await unmount(tester);
    });
  });

  group('finishing', () {
    testWidgets('reflection, summary and Finish the day', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        seed: seedEvening,
      );
      await typeIn(tester, 'Fixed the leak.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Continue');
      await tester.tap(find.text('Buy milk'));
      await tester.pumpAndSettle();
      await tapText(tester, h, 'Move 1 task to tomorrow');
      await letToastsExpire(tester);
      await tapText(tester, h, 'Continue');
      expect(stepOf(3, 4), findsOneWidget);
      await typeIn(tester, 'A day of small things.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Continue');
      expect(stepOf(4, 4), findsOneWidget);
      expect(find.text('A day of small things.'), findsOneWidget);
      await tapText(tester, h, 'Finish the day');
      final row = await h.write(() => rituals(h).find('evening', today));
      expect(row?.completedAt, isNotNull);
      expect(find.byKey(const ValueKey('ritual-done')), findsOneWidget);
      expect(find.text('Fixed the leak.'), findsOneWidget);
      expect(find.text('Moved to tomorrow'), findsOneWidget);
      expect(find.text('Buy milk'), findsOneWidget);
      expect(find.text('Evening, done'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a draft resumes on its step in a later session',
        (tester) async {
      final h = await openRitual(tester, kind: RitualKind.evening);
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      await typeIn(tester, 'Half a reflection');
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(seconds: 12));
      final again = await openRitual(
        tester,
        kind: RitualKind.evening,
        db: h.db,
      );
      expect(stepOf(3, 4), findsOneWidget);
      expect(find.text('Half a reflection'), findsOneWidget);
      await again.dispose();
    });

    testWidgets('the explainer shows once on the first run', (tester) async {
      final h = await openRitual(
        tester,
        kind: RitualKind.evening,
        explained: false,
      );
      expect(find.textContaining('A short look back'), findsOneWidget);
      await tapText(tester, h, 'Start');
      expect(stepOf(1, 4), findsOneWidget);
      await unmount(tester);
    });
  });
}
