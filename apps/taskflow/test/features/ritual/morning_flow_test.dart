/// The morning ritual (S-05): the explainer, each of the four steps, the draft
/// that survives leaving, the finished summary, discarding, and a step whose
/// data cannot load.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/providers.dart' hide today;
import 'package:taskflow/src/features/review/draft_text_area.dart';
import 'package:taskflow/src/features/ritual/ritual_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';

import '../../support/pump_app.dart';
import 'ritual_harness.dart';

Future<void> _pick(
  WidgetTester tester,
  AppHarness h,
  List<String> titles,
) async {
  await tapText(tester, h, 'Choose tasks');
  for (final t in titles) {
    await tester.tap(find.text(t).last);
    await tester.pumpAndSettle();
  }
  await tester.tap(find.text('Done'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
}

void main() {
  group('first run', () {
    testWidgets('explains the ritual once, then starts', (tester) async {
      final h = await openRitual(tester, explained: false);
      expect(find.text('Morning ritual'), findsWidgets);
      expect(find.textContaining('A short plan for the day'), findsOneWidget);
      expect(find.text('Yesterday'), findsNothing,
          reason: 'the steps wait for Start');
      await tapText(tester, h, 'Start');
      expect(stepOf(1, 4), findsOneWidget);
      final store = await h.tester.runAsync(
        () => h.container.read(preferenceStoreProvider.future),
      );
      expect(
        await h.tester.runAsync(() => store!.get('ritual.explained.morning')),
        '1',
      );
      await unmount(tester);
    });

    testWidgets('a ritual that was started never shows it again',
        (tester) async {
      final h = await openRitual(tester, explained: false, seed: (s) async {
        await s.container
            .read(ritualRepositoryProvider)
            .start('morning', today);
      });
      expect(find.textContaining('A short plan for the day'), findsNothing);
      expect(stepOf(1, 4), findsOneWidget);
      await h.dispose();
    });
  });

  group('the steps', () {
    testWidgets('yesterday lists what was done and what was left',
        (tester) async {
      await openRitual(tester, seed: seedMorning);
      expect(stepOf(1, 4), findsOneWidget);
      expect(find.text('1 task completed'), findsOneWidget);
      expect(find.text('Send the invoice'), findsOneWidget);
      expect(find.text('1 task left open'), findsOneWidget);
      expect(find.text('Fix the footer'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('an empty yesterday says so', (tester) async {
      await openRitual(tester);
      expect(find.text('Nothing was completed or left open yesterday.'),
          findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a line about yesterday is saved as it is typed',
        (tester) async {
      final h = await openRitual(tester);
      await typeIn(tester, 'Slow start, strong finish.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.reflection, 'Slow start, strong finish.');
      expect(row?.completedAt, isNull);
      await unmount(tester);
    });

    testWidgets('Top 3 is chosen from open tasks and kept as ids',
        (tester) async {
      final h = await openRitual(tester, seed: seedMorning);
      await tapText(tester, h, 'Continue');
      expect(stepOf(2, 4), findsOneWidget);
      expect(find.text('No tasks chosen yet.'), findsOneWidget);
      await _pick(tester, h, ['Draft the proposal', 'Reply to Sam']);
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.taskIds, hasLength(2));
      expect(find.text('Draft the proposal'), findsOneWidget);
      await tester.tap(iconButton('Remove from Top 3: Draft the proposal'));
      await tester.pumpAndSettle();
      await h.settle();
      final after = await h.write(() => rituals(h).find('morning', today));
      expect(after?.taskIds, hasLength(1));
      expect(find.text('Draft the proposal'), findsNothing);
      expect(find.text('Reply to Sam'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('no open tasks offers a typed Top 3', (tester) async {
      final h = await openRitual(tester);
      await tapText(tester, h, 'Continue');
      expect(
        find.text('No open tasks are due today or earlier. Write what '
            'matters most instead.'),
        findsWidgets,
      );
      await typeIn(tester, 'Write the talk');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.wins, 'Write the talk');
      await unmount(tester);
    });

    testWidgets('the intention is saved and shown on the last step',
        (tester) async {
      final h = await openRitual(tester);
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      expect(stepOf(3, 4), findsOneWidget);
      await typeIn(tester, 'Stay calm and finish the proposal.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Continue');
      expect(stepOf(4, 4), findsOneWidget);
      expect(find.text('Stay calm and finish the proposal.'), findsOneWidget);
      expect(find.text('Begin my day'), findsOneWidget);
      expect(find.text('Skip for now'), findsNothing,
          reason: 'the last step cannot be skipped');
      await unmount(tester);
    });
  });

  group('moving through', () {
    testWidgets('Back and Skip move the step and store the cursor',
        (tester) async {
      final h = await openRitual(tester);
      expect(find.text('Back'), findsNothing, reason: 'nothing before step 1');
      await tapText(tester, h, 'Skip for now');
      expect(stepOf(2, 4), findsOneWidget);
      var row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.step, 1);
      await tapText(tester, h, 'Back');
      expect(stepOf(1, 4), findsOneWidget);
      row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.step, 0);
      await unmount(tester);
    });

    testWidgets('leaving mid-ritual keeps the draft and resumes on its step',
        (tester) async {
      final h = await openRitual(tester);
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      await typeIn(tester, 'Mid-sentence when the app dies');
      // Gone before the save delay ran out.
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      final row =
          await tester.runAsync(() => rituals(h).find('morning', today));
      expect(row?.step, 2);
      expect(row?.intention, 'Mid-sentence when the app dies');
      await tester.pump(const Duration(seconds: 12));

      // A later session opens on the same step with the text.
      final again = await openRitual(
        tester,
        db: h.db,
      );
      expect(stepOf(3, 4), findsOneWidget);
      expect(find.text('Mid-sentence when the app dies'), findsOneWidget);
      await again.dispose();
    });

    testWidgets('Alt+Right and Alt+Left move between steps', (tester) async {
      final h = await openRitual(tester);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      await h.settle();
      expect(stepOf(2, 4), findsOneWidget);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await tester.pumpAndSettle();
      await h.settle();
      expect(stepOf(1, 4), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the progress bar fills with the steps', (tester) async {
      final h = await openRitual(tester);
      double width() => tester
          .getSize(find.byKey(const ValueKey('ritual-progress-bar')))
          .width;
      final first = width();
      await tapText(tester, h, 'Continue');
      expect(width(), closeTo(first * 2, 1));
      await unmount(tester);
    });
  });

  group('finishing', () {
    testWidgets('Begin my day completes the ritual and shows what was written',
        (tester) async {
      final h = await openRitual(tester, seed: seedMorning);
      await tapText(tester, h, 'Continue');
      await _pick(tester, h, ['Draft the proposal']);
      await tapText(tester, h, 'Continue');
      await typeIn(tester, 'One thing at a time.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Begin my day');
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.completedAt, isNotNull);
      expect(find.byKey(const ValueKey('ritual-done')), findsOneWidget);
      expect(find.text('Top 3 for today'), findsOneWidget);
      expect(find.text('Draft the proposal'), findsOneWidget);
      expect(find.text('One thing at a time.'), findsOneWidget);
      expect(find.text('Morning, done'), findsOneWidget,
          reason: 'the selector shows the done mark');
      await unmount(tester);
    });

    testWidgets('Edit answers reopens the steps, with the answers kept',
        (tester) async {
      final h = await openRitual(tester, seed: (s) async {
        final r = s.container.read(ritualRepositoryProvider);
        await r.start('morning', today);
        await r.saveDraft('morning', today, intention: const Value('Kept'));
        await r.complete('morning', today);
      });
      expect(find.byKey(const ValueKey('ritual-done')), findsOneWidget);
      await tapText(tester, h, 'Edit answers');
      expect(stepOf(1, 4), findsOneWidget);
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      expect(find.text('Kept'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a deleted task in the Top 3 is counted, not shown',
        (tester) async {
      final h = await openRitual(tester, seed: (s) async {
        final tasks = s.container.read(taskRepositoryProvider);
        final keep = await tasks.create(title: 'Still here');
        final gone = await tasks.create(title: 'Soon gone');
        final r = s.container.read(ritualRepositoryProvider);
        await r.start('morning', today);
        await r.saveDraft(
          'morning',
          today,
          taskIds: Value([keep.id, gone.id]),
        );
        await r.complete('morning', today);
        await tasks.delete(gone.id);
      });
      expect(find.text('Still here'), findsOneWidget);
      expect(find.text('Soon gone'), findsNothing);
      expect(find.text('1 task no longer exists'), findsOneWidget);
      await h.dispose();
    });
  });

  group('discarding', () {
    testWidgets('asks first; Keep draft keeps it, Discard drops it',
        (tester) async {
      final h = await openRitual(tester);
      await typeIn(tester, 'to be dropped');
      await tester.pump(draftSaveDelay);
      await h.settle();
      await tapText(tester, h, 'Discard draft');
      expect(find.text('Discard this draft?'), findsOneWidget);
      await tapText(tester, h, 'Keep draft');
      expect(await h.write(() => rituals(h).find('morning', today)), isNotNull);
      await tapText(tester, h, 'Discard draft');
      await tester.tap(find.text('Discard draft').last);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await h.write(() => rituals(h).find('morning', today)), isNull);
      expect(find.text('to be dropped'), findsNothing);
      expect(stepOf(1, 4), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a ritual nobody started has nothing to discard',
        (tester) async {
      await openRitual(tester);
      expect(find.text('Discard draft'), findsNothing);
      await unmount(tester);
    });
  });

  group('a step whose data cannot load', () {
    testWidgets('yesterday degrades to the note field', (tester) async {
      final h = await openRitual(
        tester,
        overrides: [
          yesterdayOutcomeProvider.overrideWith(
            (ref, d) => throw StateError('tasks table gone'),
          ),
        ],
      );
      expect(
          find.byKey(const ValueKey('ritual-step-degraded')), findsOneWidget);
      expect(find.textContaining('tasks table gone'), findsNothing);
      await typeIn(tester, 'From memory: a quiet day.');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.reflection, 'From memory: a quiet day.');
      await tapText(tester, h, 'Continue');
      expect(stepOf(2, 4), findsOneWidget, reason: 'the flow is not blocked');
      await unmount(tester);
    });

    testWidgets('Top 3 degrades to a typed list', (tester) async {
      final h = await openRitual(
        tester,
        overrides: [
          topCandidatesProvider.overrideWith(
            (ref, d) => throw StateError('gone'),
          ),
        ],
      );
      await tapText(tester, h, 'Continue');
      expect(
          find.byKey(const ValueKey('ritual-step-degraded')), findsOneWidget);
      expect(find.text('Choose tasks'), findsNothing);
      await typeIn(tester, 'Ship it');
      await tester.pump(draftSaveDelay);
      await h.settle();
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.wins, 'Ship it');
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Continue');
      await tapText(tester, h, 'Begin my day');
      expect(find.text('Ship it'), findsOneWidget);
      await unmount(tester);
    });
  });

  testWidgets('the route kind opens the morning flow', (tester) async {
    await openRitual(tester, kind: RitualKind.morning);
    expect(find.text('Morning ritual'), findsWidgets);
    await unmount(tester);
  });
}
