/// The rule list at /recurrence (P1-T18): rows, state, actions, empty state.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/recurrence/recurrence_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

/// Unmounts the tree at the end so no live Drift stream outlives the test.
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
}) =>
    pumpApp(
      tester,
      home: const RecurrenceScreen(),
      seed: seed,
      size: android ? const Size(412, 915) : const Size(1280, 800),
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    );

Future<List<RecurrenceRuleEntry>> rules(AppHarness h) =>
    h.write(() => h.container.read(recurrenceRuleRepositoryProvider).listAll());

void main() {
  tw('the empty state explains recurrence with an example', (tester) async {
    await open(tester);
    expect(find.text('Nothing repeats yet'), findsOneWidget);
    expect(
        find.textContaining('Pay rent every month on the 1st'), findsOneWidget);
    await tester.tap(find.widgetWithText(TfButton, 'New repeating task').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rule-title')), findsOneWidget);
  });

  tw('rows show the task, the rule in words and the next occurrence',
      (tester) async {
    await open(
      tester,
      seed: (s) async {
        await s.series('Water plants', frequency: Frequency.weekly);
        await s.series(
          'Pay rent',
          frequency: Frequency.monthly,
          startInDays: 3,
          end: RecurrenceEnd.afterOccurrences(6),
        );
      },
    );
    expect(find.text('Recurring tasks'), findsOneWidget);
    expect(find.text('Water plants'), findsOneWidget);
    expect(find.text('Every week'), findsOneWidget);
    expect(find.text('Next: Sun, Nov 1, 2026'), findsOneWidget);
    expect(find.text('Every month on day 4, 6 times'), findsOneWidget);
    expect(find.text('Next: Wed, Nov 4, 2026'), findsOneWidget);
    // Soonest first.
    final first = tester.getTopLeft(find.text('Water plants')).dy;
    final second = tester.getTopLeft(find.text('Pay rent')).dy;
    expect(first, lessThan(second));
  });

  tw('pause and resume change the state in words and the data', (tester) async {
    late RecurrenceRuleEntry rule;
    final h = await open(
      tester,
      seed: (s) async => rule = await s.series('Water plants'),
    );
    await tester.tap(find.byKey(ValueKey('rule-pause-${rule.id}')));
    await tester.pumpAndSettle();
    await h.settle();
    expect((await rules(h)).single.isPaused, isTrue);
    expect(find.text('Paused'), findsWidgets);
    expectToast('Paused Water plants.');
    expect(find.widgetWithText(TfButton, 'Resume'), findsOneWidget);

    await tester.tap(find.widgetWithText(TfButton, 'Resume'));
    await tester.pumpAndSettle();
    await h.settle();
    expect((await rules(h)).single.isPaused, isFalse);
    expect(find.text('Next: Sun, Nov 1, 2026'), findsOneWidget);
  });

  tw('an ended rule says Ended and has no next date', (tester) async {
    await open(
      tester,
      seed: (s) async => s.series(
        'Course',
        startInDays: -10,
        end: RecurrenceEnd.afterOccurrences(3),
      ),
    );
    expect(find.text('Ended'), findsWidgets);
    expect(find.textContaining('Next:'), findsNothing);
  });

  tw('a changed occurrence is counted and a moved next one says so',
      (tester) async {
    late RecurrenceRuleEntry rule;
    await open(
      tester,
      seed: (s) async {
        rule = await s.series('Water plants', frequency: Frequency.weekly);
        await s.container.read(recurrenceOverrideRepositoryProvider).apply(
              rule.id,
              LocalDate(2026, 11, 1),
              (c) => c.copyWith(rescheduledTo: Value(LocalDate(2026, 11, 5))),
            );
      },
    );
    expect(find.text('1 occurrence changed'), findsOneWidget);
    expect(find.text('Next: Thu, Nov 5, 2026'), findsOneWidget);
    expect(find.text('Moved from Sun, Nov 1, 2026'), findsOneWidget);
  });

  tw('Edit opens the form on that rule', (tester) async {
    await open(
      tester,
      seed: (s) async => s.series('Water plants'),
    );
    await tester.tap(find.bySemanticsLabel('Actions for Water plants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit repeat'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('rule-task-title')), findsOneWidget);
    expect(find.byKey(const ValueKey('rule-delete')), findsOneWidget);
  });

  tw('delete: confirm with counts, Undo brings the rule back', (tester) async {
    final h = await open(
      tester,
      seed: (s) async => s.series('Water plants'),
    );
    await tester.tap(find.bySemanticsLabel('Actions for Water plants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete task and series'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Water plants?'), findsOneWidget);
    expect(find.textContaining('nothing is kept as history'), findsOneWidget);
    await tester.tap(find.widgetWithText(TfButton, 'Delete').last);
    await tester.pumpAndSettle();
    await h.settle();
    expect(await rules(h), isEmpty);
    expect(find.text('Nothing repeats yet'), findsOneWidget);
    expectToast('Deleted Water plants.', action: 'Undo');

    await tapToastAction(tester, 'Undo');
    await h.settle();
    expect(await rules(h), hasLength(1));
    expect(find.text('Water plants'), findsOneWidget);
  });

  tw('Android: the list is reachable by the menu alone', (tester) async {
    final h = await open(
      tester,
      android: true,
      seed: (s) async => s.series('Water plants'),
    );
    expect(find.byKey(const ValueKey('rules-new')), findsOneWidget);
    // No inline pause button on a phone; the menu has it.
    expect(find.widgetWithText(TfButton, 'Pause'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Actions for Water plants'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pause'));
    await tester.pumpAndSettle();
    await h.settle();
    expect((await rules(h)).single.isPaused, isTrue);
  });
}
