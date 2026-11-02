/// The repeating task's own home (P1-T18/T19 audit): a notice before a task
/// starts repeating, "Open task" from the rule list and the occurrence sheet,
/// "Stop repeating, keep the task" (rule list, rule form, task form) with
/// counts and Undo, the older-overdue "Show each one", and a paused rule.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/recurrence/occurrence_providers.dart';
import 'package:taskflow/src/features/recurrence/recurrence_form.dart';
import 'package:taskflow/src/features/recurrence/recurrence_screen.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/task_detail_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

late RecurrenceRuleEntry _rule;
late TaskRow _task;
late String _openId;

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(seconds: 12));
    });

GoRouter _router(String path) => GoRouter(
      initialLocation: path,
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (_, s) => Scaffold(
            body: TaskDetailScreen(taskId: s.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '/recurrence',
          builder: (_, __) => const Scaffold(body: RecurrenceScreen()),
        ),
      ],
    );

String _at(AppHarness h) =>
    h.router!.routerDelegate.currentConfiguration.uri.toString();

/// A repeating "Standup" whose host carries a subtask and a tag, with two
/// stored day changes.
Future<void> _seedHosted(Seeder s) async {
  _rule = await s.series('Standup');
  _openId = _rule.taskId;
  final host =
      (await s.container.read(taskRepositoryProvider).find(_rule.taskId))!;
  await s.subtask(host, 'Prepare notes');
  final tag = await s.tag('team');
  await s.container
      .read(taskTagRepositoryProvider)
      .setTagsForTask(host.id, {tag.id});
  final overrides = s.container.read(recurrenceOverrideRepositoryProvider);
  await overrides.apply(_rule.id, LocalDate(2026, 11, 1),
      (c) => c.copyWith(status: const Value(TaskStatus.completed)));
  await overrides.apply(_rule.id, LocalDate(2026, 11, 2),
      (c) => c.copyWith(status: const Value(TaskStatus.cancelled)));
}

Future<void> _expectKept(AppHarness h, {required bool hosted}) async {
  final host = await h.write(() => h.tasks.find(_rule.taskId));
  expect(host!.isTemplate, hosted);
  final subtasks = await h.write(() =>
      h.container.read(subtaskRepositoryProvider).listForTask(_rule.taskId));
  expect(subtasks.map((s) => s.title), ['Prepare notes']);
  final tags = await h.write(() =>
      h.container.read(taskTagRepositoryProvider).tagIdsForTask(_rule.taskId));
  expect(tags, hasLength(1));
}

Future<List<RecurrenceRuleEntry>> _rules(AppHarness h) =>
    h.write(() => h.container.read(recurrenceRuleRepositoryProvider).listAll());

Future<AppHarness> _openForm(WidgetTester tester,
    {required Future<void> Function(Seeder s) seed}) async {
  final h = await pumpApp(
    tester,
    seed: seed,
    home: Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => openRecurrenceForm(context, taskId: _openId),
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

Future<void> _confirmStop(WidgetTester tester, AppHarness h) async {
  expect(find.text('Stop repeating Standup?'), findsOneWidget);
  expect(find.text('Completed, skipped or changed days that will be removed'),
      findsOneWidget);
  final row = find.ancestor(
    of: find.text('Completed, skipped or changed days that will be removed'),
    matching: find.byType(Row),
  );
  expect(
      find.descendant(of: row.first, matching: find.text('2')), findsOneWidget);
  await tester.tap(find.widgetWithText(TfButton, 'Stop repeating').last);
  await tester.pumpAndSettle();
  await h.settle();
}

void main() {
  group('notice before a task starts repeating', () {
    tw('an existing task says where it goes and what stays', (tester) async {
      await _openForm(tester, seed: (s) async {
        _task = await s.task('Pay rent', dueInDays: 3);
        await s.subtask(_task, 'Check amount');
        _openId = _task.id;
      });
      expect(find.byKey(const ValueKey('rule-host-notice')), findsOneWidget);
      expect(
        find.text('This task will repeat. It moves to the Repeating list and '
            'shows up as occurrences. Its notes, subtasks and tags stay on '
            'the task.'),
        findsOneWidget,
      );
    });

    tw('no notice when editing an existing rule', (tester) async {
      await _openForm(tester, seed: _seedHosted);
      expect(find.byKey(const ValueKey('rule-host-notice')), findsNothing);
    });

    tw('no notice for a brand-new series', (tester) async {
      final h = await pumpApp(
        tester,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => openRecurrenceForm(context),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.byKey(const ValueKey('rule-title')), findsOneWidget);
      expect(find.byKey(const ValueKey('rule-host-notice')), findsNothing);
    });
  });

  group('stop repeating, keep the task', () {
    tw('rule form: counts, keeps subtasks and tags, Undo re-hides',
        (tester) async {
      final h = await _openForm(tester, seed: _seedHosted);
      final stop = find.byKey(const ValueKey('rule-stop'));
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      await _confirmStop(tester, h);

      expect(await _rules(h), isEmpty);
      await _expectKept(h, hosted: false);
      expect(find.byKey(const ValueKey('rule-save')), findsNothing,
          reason: 'the form closed');
      expectToast('Standup no longer repeats.', action: 'Undo');

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await _rules(h), hasLength(1));
      await _expectKept(h, hosted: true);
      final changed = await h.write(() => h.container
          .read(recurrenceOverrideRepositoryProvider)
          .forRule(_rule.id));
      expect(changed, hasLength(2));
    });

    tw('Undo is refused once the task got a new rule', (tester) async {
      final h = await _openForm(tester, seed: _seedHosted);
      final stop = find.byKey(const ValueKey('rule-stop'));
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      await _confirmStop(tester, h);
      await h.write(
          () => h.container.read(recurrenceRuleRepositoryProvider).create(
                taskId: _rule.taskId,
                rule: RecurrenceRule(
                    frequency: Frequency.weekly,
                    startDate: LocalDate(2026, 11, 1)),
                hostTask: true,
              ));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      final rules = await _rules(h);
      expect(rules, hasLength(1));
      expect(rules.single.rule.frequency, Frequency.weekly);
      expect(find.textContaining('changed'), findsWidgets);
    });

    tw('a cancelled confirm changes nothing', (tester) async {
      final h = await _openForm(tester, seed: _seedHosted);
      final stop = find.byKey(const ValueKey('rule-stop'));
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfButton, 'Cancel').last);
      await tester.pumpAndSettle();
      expect(await _rules(h), hasLength(1));
      await _expectKept(h, hosted: true);
    });

    tw('rule list menu: Open task, Stop repeating and the separate delete',
        (tester) async {
      final h = await pumpApp(
        tester,
        router: _router('/recurrence'),
        seed: _seedHosted,
      );
      await tester.tap(find.bySemanticsLabel('Actions for Standup'));
      await tester.pumpAndSettle();
      expect(find.text('Open task'), findsOneWidget);
      expect(find.text('Stop repeating, keep the task'), findsOneWidget);
      expect(find.text('Delete task and series'), findsOneWidget);

      await tester.tap(find.text('Stop repeating, keep the task'));
      await tester.pumpAndSettle();
      await _confirmStop(tester, h);
      expect(await _rules(h), isEmpty);
      await _expectKept(h, hosted: false);
      expect(find.text('Nothing repeats yet'), findsOneWidget);
    });

    tw('rule list menu: Open task opens the hidden host', (tester) async {
      final h = await pumpApp(
        tester,
        router: _router('/recurrence'),
        seed: _seedHosted,
      );
      await tester.tap(find.bySemanticsLabel('Actions for Standup'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open task'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(_at(h), '/tasks/${_rule.taskId}');
      expect(
          find.byKey(ValueKey('task-detail:${_rule.taskId}')), findsOneWidget);
    });

    tw('task form: a repeating task offers Stop repeating', (tester) async {
      final h = await pumpApp(
        tester,
        seed: _seedHosted,
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => showTaskForm(context, taskId: _rule.taskId),
              child: const Text('open form'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      final stop = find.byKey(const ValueKey('task-repeat-stop'));
      await tester.ensureVisible(stop);
      await tester.tap(stop);
      await tester.pumpAndSettle();
      await _confirmStop(tester, h);
      expect(await _rules(h), isEmpty);
      await _expectKept(h, hosted: false);
    });
  });

  group('occurrence sheet', () {
    tw('Open task goes to the host', (tester) async {
      final h = await pumpApp(
        tester,
        router: _router('/tasks'),
        seed: (s) async => _rule = await s.series('Water plants'),
        size: const Size(412, 915),
        platform: TfPlatformKind.android,
      );
      await h.settle();
      await tester.tap(find.bySemanticsLabel('Actions for Water plants').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit this one'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('occ-open-task')));
      await tester.pumpAndSettle();
      await h.settle();
      expect(_at(h), '/tasks/${_rule.taskId}');
      expect(
          find.byKey(ValueKey('task-detail:${_rule.taskId}')), findsOneWidget);
    });
  });

  group('older overdue', () {
    tw('Show each one lists them so each can be completed on its own',
        (tester) async {
      final h = await pumpApp(
        tester,
        router: _router('/tasks'),
        seed: (s) async =>
            _rule = await s.series('Water plants', startInDays: -60),
      );
      final today = testToday;
      final target = today.addDays(-45);
      expect(find.byKey(ValueKey('occ-row-${_rule.id}|$target')), findsNothing);

      await tester.tap(find.byKey(const ValueKey('occ-older-toggle')));
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Hide them'), findsOneWidget);
      final first = find.byKey(ValueKey('occ-row-${_rule.id}|$target'));
      await tester.ensureVisible(first);
      expect(first, findsOneWidget);

      final box = find.descendant(
        of: first,
        matching: find.bySemanticsLabel('Complete Water plants for this day'),
      );
      await tester.ensureVisible(box);
      await tester.pumpAndSettle();
      await tester.tap(box);
      await h.settle();
      final row = await h.write(() => h.container
          .read(recurrenceOverrideRepositoryProvider)
          .find(_rule.id, target));
      expect(row!.status, TaskStatus.completed);
      expect(find.text('29 older occurrences are overdue'), findsOneWidget);
      expect(find.byKey(ValueKey('occ-row-${_rule.id}|$target')), findsNothing);

      final toggle = find.byKey(const ValueKey('occ-older-toggle'));
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('Show each one'), findsOneWidget);
    });
  });

  group('a paused rule', () {
    tw('an action on a row of a paused rule is refused and reported',
        (tester) async {
      late List<RecurrenceSeries> frozen;
      final h = await pumpApp(
        tester,
        router: _router('/tasks'),
        seed: (s) async {
          _rule = await s.series('Water plants');
          frozen = await s.container
              .read(recurrenceRuleRepositoryProvider)
              .listSeries();
        },
        overrides: [
          recurrenceSeriesProvider.overrideWith((ref) => Stream.value(frozen)),
        ],
      );
      await h.write(() =>
          h.container.read(recurrenceRuleRepositoryProvider).pause(_rule.id));
      await tester
          .tap(find.bySemanticsLabel('Complete Water plants for this day'));
      await h.settle();
      expectToast('This repeating task is paused, so nothing changed.');
      final row = await h.write(() => h.container
          .read(recurrenceOverrideRepositoryProvider)
          .find(_rule.id, testToday));
      expect(row, isNull);
    });
  });
}
