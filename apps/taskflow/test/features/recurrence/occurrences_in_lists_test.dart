/// Occurrences of repeating tasks in the Tasks list and Today (P1-T19):
/// virtual rows, counts that match, and every occurrence action with Undo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/recurrence/occurrence_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/features/today/today_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router(String path) => GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
        ),
        GoRoute(
          path: '/today',
          builder: (_, __) => const Scaffold(body: TodayScreen()),
        ),
      ],
    );

/// `testWidgets` that lets the view-state debounce and toast timers run out
/// before the framework checks for pending timers.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      // Unmount so no live Drift stream outlives the test.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

late RecurrenceRuleEntry _rule;

Future<AppHarness> openTasks(
  WidgetTester tester, {
  Future<void> Function(Seeder s)? seed,
  List<Override> overrides = const [],
  bool android = false,
}) =>
    pumpApp(
      tester,
      router: _router('/tasks'),
      seed: seed ?? (s) async => _rule = await s.series('Water plants'),
      overrides: overrides,
      size: android ? const Size(412, 915) : const Size(1280, 800),
      platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    );

Future<void> tab(WidgetTester tester, String name) async {
  await tester.tap(find.descendant(
    of: find.byType(TfTabs),
    matching: find.textContaining(name),
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Map<String, String?> tabCounts(WidgetTester tester) => {
      for (final t in tester.widget<TfTabs>(find.byType(TfTabs)).tabs)
        t.label: t.count,
    };

Future<OverrideState?> overrideOf(AppHarness h, LocalDate date) =>
    h.write(() async {
      final row = await h.container
          .read(recurrenceOverrideRepositoryProvider)
          .find(_rule.id, date);
      if (row == null) return null;
      return OverrideState(
        status: row.status,
        rescheduledTo: row.rescheduledTo,
        priority: row.priority,
        notes: row.notes,
      );
    });

Future<void> openMenu(WidgetTester tester, String title) async {
  await tester.tap(find.bySemanticsLabel('Actions for $title').first);
  await tester.pumpAndSettle();
}

void main() {
  final today = testToday;

  group('in the Tasks list', () {
    tw('Today lists the occurrence under Repeating; the host is not a task',
        (tester) async {
      final h = await openTasks(tester);
      expect(find.text('Repeating'), findsOneWidget);
      expect(find.text('Water plants'), findsOneWidget);
      expect(
          find.byKey(ValueKey('occ-row-${_rule.id}|$today')), findsOneWidget);
      // The template host never shows as an ordinary task.
      final tasks = await h.write(() => h.tasks.listDueOrOverdue(today));
      expect(tasks, isEmpty);
    });

    tw('tab counts include the occurrences each view shows', (tester) async {
      final h = await openTasks(
        tester,
        seed: (s) async {
          await s.task('Plain today', dueInDays: 0);
          _rule = await s.series('Water plants');
        },
      );
      final counts = tabCounts(tester);
      // Today: one task and one occurrence. Upcoming: 30 days of occurrences.
      expect(counts['Today'], '2');
      expect(counts['Upcoming'], '30');
      await tab(tester, 'Upcoming');
      await h.settle();
      // The list is virtualised: the first days are built, the count says 30.
      expect(
        find.byKey(ValueKey('occ-row-${_rule.id}|${today.addDays(1)}')),
        findsOneWidget,
      );
      expect(find.text('30'), findsWidgets);
    });

    tw('a paused series shows nothing and resuming brings it back',
        (tester) async {
      final h = await openTasks(tester);
      await h.write(() =>
          h.container.read(recurrenceRuleRepositoryProvider).pause(_rule.id));
      expect(find.text('Water plants'), findsNothing);
      await h.write(() =>
          h.container.read(recurrenceRuleRepositoryProvider).resume(_rule.id));
      expect(find.text('Water plants'), findsOneWidget);
    });

    tw('a view with only a series is not the first-use page', (tester) async {
      final h = await openTasks(tester);
      await tab(tester, 'Inbox');
      await h.settle();
      expect(find.text('Capture a task'), findsNothing);
    });

    tw('the search filter narrows the occurrences too', (tester) async {
      await openTasks(
        tester,
        seed: (s) async {
          _rule = await s.series('Water plants');
          await s.series('Stretch');
        },
      );
      expect(find.text('Stretch'), findsOneWidget);
      await tester.enterText(find.byType(EditableText).first, 'stre');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Water plants'), findsNothing);
      expect(find.text('Stretch'), findsOneWidget);
    });
  });

  group('complete, skip, move', () {
    tw('completing leaves the next day; Undo puts it back', (tester) async {
      final h = await openTasks(tester);
      final before = await h.write(() => h.tasks.find(_rule.taskId));
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      expect(find.text('Water plants'), findsNothing);
      expectToast('Completed Water plants for this day.', action: 'Undo');
      expect((await overrideOf(h, today))!.status, TaskStatus.completed);
      // The template task was not written.
      final after = await h.write(() => h.tasks.find(_rule.taskId));
      expect(after!.hlc, before!.hlc);
      expect(after.status, before.status);

      await tab(tester, 'Upcoming');
      await h.settle();
      expect(
        find.byKey(ValueKey('occ-row-${_rule.id}|${today.addDays(1)}')),
        findsOneWidget,
      );
      await tab(tester, 'Today');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(find.text('Water plants'), findsOneWidget);
      expect(await overrideOf(h, today), isNull);
    });

    tw('Skip this one removes only that day', (tester) async {
      final h = await openTasks(tester, android: true);
      await openMenu(tester, 'Water plants');
      await tester.tap(find.text('Skip this one'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Water plants'), findsNothing);
      expectToast('Skipped Water plants for this day.', action: 'Undo');
      expect((await overrideOf(h, today))!.status, TaskStatus.cancelled);
    });

    tw('Move to another day sends it to that day and keeps its identity',
        (tester) async {
      final h = await openTasks(tester, android: true);
      await openMenu(tester, 'Water plants');
      await tester.tap(find.text('Move to another day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow').last);
      await tester.pumpAndSettle();
      await h.settle();
      final o = (await overrideOf(h, today))!;
      expect(o.rescheduledTo, today.addDays(1));
      expect(o.status, isNull);
      expectToast('Moved Water plants to Mon, Nov 2, 2026.', action: 'Undo');
    });

    tw('complete then move keeps both; Undo of the first is refused',
        (tester) async {
      final h = await openTasks(tester);
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      final service = h.container.read(undoServiceProvider);
      // A second change to the same occurrence lands before the Undo.
      await h.write(
          () => h.container.read(recurrenceOverrideRepositoryProvider).apply(
                _rule.id,
                today,
                (c) => c.copyWith(rescheduledTo: Value(today.addDays(2))),
              ));
      final o = (await overrideOf(h, today))!;
      expect(o.status, TaskStatus.completed);
      expect(o.rescheduledTo, today.addDays(2));
      expect(await h.write(service.undoLast), UndoResult.refused);
      await h.settle();
      final still = (await overrideOf(h, today))!;
      expect(still.status, TaskStatus.completed, reason: 'refused, kept');
      expect(still.rescheduledTo, today.addDays(2));
    });

    tw('the override sheet saves day, priority and note in one change',
        (tester) async {
      final h = await openTasks(tester);
      await tester.tap(find.text('Water plants'));
      await tester.pumpAndSettle();
      expect(find.text('Scheduled for Sun, Nov 1, 2026'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('occ-notes')),
        'bring umbrella',
      );
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('occ-save')));
      await tester.pumpAndSettle();
      await h.settle();
      final o = (await overrideOf(h, today))!;
      expect(o.notes, 'bring umbrella');
      expect(o.rescheduledTo, isNull);
      expect(o.priority, isNull, reason: 'unchanged priority stays inherited');
      // A changed occurrence is marked, and Put back clears it.
      expect(find.text('Changed'), findsOneWidget);
      await tester.tap(find.text('Water plants'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('occ-clear')));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await overrideOf(h, today), isNull);
    });

    tw('a rule deleted while its row is open fails calmly and unchecks',
        (tester) async {
      late List<RecurrenceSeries> frozen;
      final h = await openTasks(
        tester,
        seed: (s) async {
          _rule = await s.series('Water plants');
          frozen = await s.container
              .read(recurrenceRuleRepositoryProvider)
              .listSeries();
        },
        overrides: [
          // The list keeps showing the row it had, as it would for the moment
          // between the delete and the next emission.
          recurrenceSeriesProvider.overrideWith((ref) => Stream.value(frozen)),
        ],
      );
      await h.write(() =>
          h.container.read(recurrenceRuleRepositoryProvider).delete(_rule.id));
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      expectToast('This repeating task was deleted, so nothing changed.');
      expect(find.text('Water plants'), findsOneWidget);
      expect(await overrideOf(h, today), isNull);
      final box = tester.widget<TfTaskRow>(
        find.byKey(ValueKey('occ-row-${_rule.id}|$today')),
      );
      expect(box.completed, isFalse);
    });

    tw('a failed write is reverted and reported, never shown applied',
        (tester) async {
      final h = await openTasks(tester);
      // Make the insert fail the way a full disk or a constraint would.
      await h.write(() => h.db.customStatement(
          'CREATE TRIGGER boom BEFORE INSERT ON recurrence_overrides '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END"));
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      final box = tester.widget<TfTaskRow>(
        find.byKey(ValueKey('occ-row-${_rule.id}|$today')),
      );
      expect(box.completed, isFalse);
      await h.write(() => h.db.customStatement('DROP TRIGGER boom'));
    });
  });

  group('older overdue', () {
    tw('open occurrences older than 30 days collapse into one row',
        (tester) async {
      final h = await openTasks(
        tester,
        seed: (s) async =>
            _rule = await s.series('Water plants', startInDays: -60),
      );
      // 31 rows (30 days back through today) and 30 collapsed.
      expect(find.byKey(const ValueKey('occ-older')), findsOneWidget);
      expect(find.text('30 older occurrences are overdue'), findsOneWidget);
      expect(tabCounts(tester)['Today'], '61');
      await tester.tap(find.byKey(const ValueKey('occ-older-skip')));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.byKey(const ValueKey('occ-older')), findsNothing);
      expectToast('Skipped 30 older occurrences.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(find.byKey(const ValueKey('occ-older')), findsOneWidget);
    });
  });

  group('Today screen', () {
    tw('lists the occurrence and completes it', (tester) async {
      final h = await pumpApp(
        tester,
        router: _router('/today'),
        seed: (s) async => _rule = await s.series('Water plants'),
      );
      expect(find.text('Repeating'), findsOneWidget);
      expect(find.text('Water plants'), findsOneWidget);
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      expect(find.text('Water plants'), findsNothing);
      expectToast('Completed Water plants for this day.', action: 'Undo');
      expect((await overrideOf(h, today))!.status, TaskStatus.completed);
    });

    tw('only a series that is not due today is not the first-use page',
        (tester) async {
      await pumpApp(
        tester,
        router: _router('/today'),
        seed: (s) async => _rule = await s.series('Later', startInDays: 5),
      );
      expect(find.text('Repeating'), findsNothing);
      expect(find.text('Your day starts here'), findsNothing);
      expect(find.text('Nothing is due today'), findsOneWidget);
    });
  });
}
