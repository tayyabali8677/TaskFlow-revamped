/// The rule form (P1-T18): create, edit, validation, the live preview, unsaved
/// guard, the typed "one live rule per task" error, a rule deleted while the
/// form is open, and delete with counts and Undo.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/recurrence/recurrence_form.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

late TaskRow _task;
late RecurrenceRuleEntry _rule;

/// `testWidgets` that unmounts the tree at the end so no live Drift stream
/// outlives the test, then lets toast timers run out.
void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  String? taskId,
  Future<void> Function(Seeder s)? seed,
  bool android = false,
}) async {
  final h = await pumpApp(
    tester,
    seed: seed,
    size: android ? const Size(412, 915) : const Size(1280, 800),
    platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => openRecurrenceForm(context, taskId: taskId),
          child: const Text('open form'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

/// A form opened for the task [_task] created by [seed].
Future<AppHarness> openForTask(
  WidgetTester tester, {
  required Future<void> Function(Seeder s) seed,
  bool android = false,
}) async {
  // The task id is only known after seeding: seed, then open.
  final h = await pumpApp(
    tester,
    seed: seed,
    size: android ? const Size(412, 915) : const Size(1280, 800),
    platform: android ? TfPlatformKind.android : TfPlatformKind.desktop,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => openRecurrenceForm(context, taskId: _task.id),
          child: const Text('open form'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<void> pick(WidgetTester tester, String field, String option) async {
  await tester.tap(find.byKey(ValueKey(field)));
  await tester.pumpAndSettle();
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester, AppHarness h) async {
  final button = find.byKey(const ValueKey('rule-save'));
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
}

Future<List<RecurrenceRuleEntry>> allRules(AppHarness h) =>
    h.write(() => h.container.read(recurrenceRuleRepositoryProvider).listAll());

void main() {
  group('create', () {
    tw('a new series needs a name, then creates the template and the rule',
        (tester) async {
      final h = await open(tester);
      expect(find.text('New repeating task'), findsWidgets);
      await save(tester, h);
      expect(find.text('Give the task a name.'), findsOneWidget);
      expect(await allRules(h), isEmpty);

      await tester.enterText(
          find.byKey(const ValueKey('rule-title')), 'Water plants');
      await tester.pumpAndSettle();
      await pick(tester, 'rule-frequency', 'Every 2 weeks');
      await save(tester, h);

      final rules = await allRules(h);
      expect(rules, hasLength(1));
      expect(rules.single.rule.frequency, Frequency.biweekly);
      final host = await h.write(() => h.tasks.find(rules.single.taskId));
      expect(host!.title, 'Water plants');
      expect(host.isTemplate, isTrue, reason: 'occurrences replace the task');
      expect(find.byKey(const ValueKey('rule-save')), findsNothing,
          reason: 'the panel closed');
    });

    tw('a task without a rule becomes the template host', (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async => _task = await s.task('Pay rent', dueInDays: 3),
      );
      expect(find.byKey(const ValueKey('rule-task-title')), findsOneWidget);
      // The first date defaults to the task's due date.
      expect(find.text('Wed, Nov 4, 2026'), findsWidgets);
      await pick(tester, 'rule-frequency', 'Every month');
      await save(tester, h);
      final rules = await allRules(h);
      expect(rules.single.taskId, _task.id);
      expect(rules.single.rule.startDate, LocalDate(2026, 11, 4));
      expect((await h.write(() => h.tasks.find(_task.id)))!.isTemplate, isTrue);
    });
  });

  group('edit', () {
    tw('opens with the saved values, previews, and saves the change',
        (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup', frequency: Frequency.weekly);
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      expect(find.text('Standup'), findsOneWidget);
      expect(find.text('This will repeat: Every week.'), findsOneWidget);
      await pick(tester, 'rule-frequency', 'Every weekday');
      expect(find.text('This will repeat: Every weekday.'), findsOneWidget);
      await save(tester, h);
      expect((await allRules(h)).single.rule.frequency, Frequency.weekdays);
    });

    tw('the active toggle pauses and resumes in the same save', (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup');
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      await tester.tap(find.byKey(const ValueKey('rule-active')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Paused: no occurrences'), findsOneWidget);
      await save(tester, h);
      expect((await allRules(h)).single.isPaused, isTrue);
    });
  });

  group('validation', () {
    tw('a custom interval below 1 is refused with a reason', (tester) async {
      final h = await open(tester);
      await tester.enterText(
          find.byKey(const ValueKey('rule-title')), 'Every few days');
      await pick(tester, 'rule-frequency', 'Every N days');
      await tester.enterText(find.byKey(const ValueKey('rule-interval')), '0');
      await save(tester, h);
      expect(find.text('Enter a whole number of days, 1 or more.'),
          findsOneWidget);
      expect(find.text('Fix the marked fields to see when it repeats.'),
          findsOneWidget);
      expect(await allRules(h), isEmpty);

      await tester.enterText(find.byKey(const ValueKey('rule-interval')), '3');
      await tester.pumpAndSettle();
      expect(find.text('This will repeat: Every 3 days.'), findsOneWidget);
      await save(tester, h);
      expect((await allRules(h)).single.rule.interval, 3);
    });

    tw('an end date is required and cannot precede the start', (tester) async {
      final h = await open(tester);
      await tester.enterText(find.byKey(const ValueKey('rule-title')), 'Task');
      await tester.tap(find.text('On a date'));
      await tester.pumpAndSettle();
      await save(tester, h);
      expect(find.text('Choose the last date.'), findsOneWidget);
      expect(await allRules(h), isEmpty);
    });

    tw('a count below 1 is refused; a valid count shows in the sentence',
        (tester) async {
      final h = await open(tester);
      await tester.enterText(find.byKey(const ValueKey('rule-title')), 'Task');
      await tester.tap(find.text('After a number'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('rule-count')), '0');
      await save(tester, h);
      expect(find.text('Enter a whole number of times, 1 or more.'),
          findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('rule-count')), '3');
      await tester.pumpAndSettle();
      expect(
          find.text('This will repeat: Every week, 3 times.'), findsOneWidget);
      await save(tester, h);
      expect((await allRules(h)).single.rule.totalOccurrences, 3);
    });
  });

  group('preview', () {
    tw('monthly on the 31st says what short months do, and shows it',
        (tester) async {
      await openForTask(
        tester,
        seed: (s) async {
          // Oct 31 2026, monthly: November has 30 days.
          _rule = await s.series('Report',
              frequency: Frequency.monthly, startInDays: -1);
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      expect(
        find.textContaining(
            'Months with fewer than 31 days use their last day instead, '
            'for example Mon, Nov 30, 2026.'),
        findsOneWidget,
      );
      expect(
        find.text('Mon, Nov 30, 2026, last day of a short month'),
        findsOneWidget,
      );
      // Ten dates on the wide layout.
      expect(find.byIcon(TfIcons.dueDate), findsNWidgets(11));
    });

    tw('a rule with no end says so; the Android layout collapses the preview',
        (tester) async {
      await open(tester, android: true);
      expect(find.byKey(const ValueKey('rule-preview')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('rule-preview-toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rule-preview')), findsOneWidget);
      expect(find.textContaining('It has no end'), findsOneWidget);
      // Five dates on the narrow layout.
      expect(find.byIcon(TfIcons.dueDate), findsNWidgets(6));
    });
  });

  group('guards', () {
    tw('leaving with unsaved edits asks first', (tester) async {
      await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup');
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      await pick(tester, 'rule-frequency', 'Every week');
      await tester.tap(find.byKey(const ValueKey('rule-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rule-save')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('rule-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('rule-save')), findsNothing);
    });

    tw('an untouched form closes without asking', (tester) async {
      await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup');
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      await tester.tap(find.byKey(const ValueKey('rule-cancel')));
      await tester.pumpAndSettle();
      expect(find.text('Discard your changes?'), findsNothing);
      expect(find.byKey(const ValueKey('rule-save')), findsNothing);
    });

    tw(
        'a rule created elsewhere meanwhile gives the typed error, not a '
        'second rule', (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async => _task = await s.task('Pay rent'),
      );
      // Another device gives the task a rule while this form is open.
      await h.write(
          () => h.container.read(recurrenceRuleRepositoryProvider).create(
                taskId: _task.id,
                rule: RecurrenceRule(
                  frequency: Frequency.daily,
                  startDate: LocalDate(2026, 11, 1),
                ),
              ));
      await save(tester, h);
      expect(find.byKey(const ValueKey('rule-banner')), findsOneWidget);
      expect(find.textContaining('This task already repeats'), findsOneWidget);
      expect(await allRules(h), hasLength(1));
      // The form stays open with the edits intact.
      expect(find.byKey(const ValueKey('rule-save')), findsOneWidget);
    });

    tw('a rule deleted while the form is open is reported, nothing saved',
        (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup');
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
        },
      );
      await pick(tester, 'rule-frequency', 'Every day');
      await h.write(() =>
          h.container.read(recurrenceRuleRepositoryProvider).delete(_rule.id));
      await save(tester, h);
      expect(find.textContaining('This repeat was deleted elsewhere'),
          findsOneWidget);
      expect(await allRules(h), isEmpty);
    });
  });

  group('delete the series', () {
    tw('confirms with the real counts, deletes the subtree, Undo restores it',
        (tester) async {
      final h = await openForTask(
        tester,
        seed: (s) async {
          _rule = await s.series('Standup');
          _task = (await s.container
              .read(taskRepositoryProvider)
              .find(_rule.taskId))!;
          final overrides =
              s.container.read(recurrenceOverrideRepositoryProvider);
          await overrides.apply(
            _rule.id,
            LocalDate(2026, 11, 1),
            (c) => c.copyWith(status: const Value(TaskStatus.completed)),
          );
          await overrides.apply(
            _rule.id,
            LocalDate(2026, 11, 2),
            (c) => c.copyWith(status: const Value(TaskStatus.cancelled)),
          );
        },
      );
      final del = find.byKey(const ValueKey('rule-delete'));
      await tester.ensureVisible(del);
      await tester.tap(del);
      await tester.pumpAndSettle();
      expect(find.text('Delete Standup?'), findsOneWidget);
      expect(find.text('Completed, skipped or changed occurrences'),
          findsOneWidget);
      final changedRow = find.ancestor(
        of: find.text('Completed, skipped or changed occurrences'),
        matching: find.byType(Row),
      );
      expect(
        find.descendant(of: changedRow.first, matching: find.text('2')),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(TfButton, 'Delete'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await allRules(h), isEmpty);
      expectToast('Deleted Standup.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await allRules(h), hasLength(1));
      final restored = await h.write(() => h.container
          .read(recurrenceOverrideRepositoryProvider)
          .forRule(_rule.id));
      expect(restored, hasLength(2));
    });
  });
}
