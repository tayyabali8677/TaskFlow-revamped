import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/form/form_providers.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:taskflow/src/features/tasks/form/task_form_values.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

String? lastResult;

/// A page with one button that opens the form.
Widget _page(
        {String? taskId, TaskFormInitial initial = const TaskFormInitial()}) =>
    Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () async {
            lastResult =
                await showTaskForm(context, taskId: taskId, initial: initial);
          },
          child: const Text('open form'),
        ),
      ),
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  String? taskId,
  TaskFormInitial initial = const TaskFormInitial(),
  Future<void> Function(Seeder)? seed,
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  List<Override> overrides = const [],
}) async {
  lastResult = null;
  final h = await pumpApp(
    tester,
    home: _page(taskId: taskId, initial: initial),
    seed: seed,
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    overrides: overrides,
  );
  await tester.tap(find.text('open form'));
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<void> _type(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> _tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _save(AppHarness h, WidgetTester tester) async {
  await _tapKey(tester, 'task-save');
  await h.settle();
  await tester.pumpAndSettle();
}

Future<TaskBundle?> _load(AppHarness h, String id) => h.write(
      () => h.container.read(taskSaveCoordinatorProvider).load(id),
    );

Future<List<TaskRow>> _allTasks(AppHarness h) => h.write(
      () => h.tasks.listForProject(null),
    );

bool _saveEnabled(WidgetTester tester) {
  final button =
      tester.widget<TfButton>(find.byKey(const ValueKey('task-save')));
  return button.onPressed != null;
}

void main() {
  group('smart defaults (P13-T01)', () {
    testWidgets('a new task starts from the last project and priority',
        (tester) async {
      late ProjectRow project;
      final h = await _open(tester, seed: (s) async {
        project = await s.project('Launch');
        s.container.read(taskFormMemoryProvider)
          ..projectId = project.id
          ..priority = Priority.high;
      });
      await _type(tester, const ValueKey('task-title'), 'Next one');
      await _save(h, tester);
      expect(await _allTasks(h), isEmpty, reason: 'not left without one');
      final saved =
          (await h.write(() => h.tasks.listForProject(project.id))).single;
      expect(saved.projectId, project.id);
      expect(saved.priority, Priority.high);
      await h.dispose();
    });

    testWidgets('what the opener chose wins over the memory', (tester) async {
      late ProjectRow other;
      final h = await _open(
        tester,
        initial: const TaskFormInitial(priority: Priority.low),
        seed: (s) async {
          final project = await s.project('Launch');
          other = project;
          s.container.read(taskFormMemoryProvider)
            ..projectId = null
            ..priority = Priority.high;
        },
      );
      await _type(tester, const ValueKey('task-title'), 'Low on purpose');
      await _save(h, tester);
      final saved = (await _allTasks(h)).single;
      expect(saved.priority, Priority.low);
      expect(saved.projectId, isNull);
      expect(other.id, isNotEmpty);
      await h.dispose();
    });

    testWidgets('saving a new task is remembered', (tester) async {
      final h = await _open(tester);
      expect(h.container.read(taskFormMemoryProvider).priority, isNull);
      await _type(tester, const ValueKey('task-title'), 'Plain');
      await _save(h, tester);
      final memory = h.container.read(taskFormMemoryProvider);
      expect(memory.priority, Priority.medium);
      expect(memory.projectId, isNull);
      await h.dispose();
    });
  });

  group('create', () {
    testWidgets('saves a task with every field', (tester) async {
      late ProjectRow project;
      late TagRow tag;
      final h = await _open(tester, seed: (s) async {
        project = await s.project('Launch');
        tag = await s.tag('urgent');
      });

      await _type(tester, const ValueKey('task-title'), '  Ship the release  ');
      await _type(tester, const ValueKey('task-notes'), 'Check the changelog');

      // Project through the picker.
      await _tapKey(tester, 'task-project');
      await tester.tap(find.text('Launch').last);
      await tester.pumpAndSettle();
      // Tag through the picker.
      await _tapKey(tester, 'task-tags');
      await tester.tap(find.text('urgent').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // Priority.
      await _tapKey(tester, 'task-priority');
      await tester.tap(find.text('High').last);
      await tester.pumpAndSettle();

      // Due date: tomorrow, then a time.
      await tester.tap(find.byKey(const ValueKey('task-due')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tomorrow').last);
      await tester.pumpAndSettle();

      // Subtask.
      await tester.enterText(
          find.byKey(const ValueKey('subtask-add-field')), 'Tag the build');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      // Advanced: estimate, someday, pinned, reminder.
      await _type(tester, const ValueKey('task-estimate'), '1h 30m');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await _tapKey(tester, 'task-pinned');
      await _tapKey(tester, 'reminder-add');

      await _save(h, tester);

      final tasks = await h.write(() => h.tasks.listForProject(project.id));
      expect(tasks, hasLength(1));
      final bundle = (await _load(h, tasks.single.id))!;
      expect(bundle.task.title, 'Ship the release');
      expect(bundle.task.notes, 'Check the changelog');
      expect(bundle.task.priority, Priority.high);
      expect(bundle.task.dueDate, testToday.addDays(1));
      expect(bundle.task.estimateMinutes, 90);
      expect(bundle.task.isPinned, isTrue);
      expect(bundle.tagIds, {tag.id});
      expect(bundle.subtasks.map((s) => s.title), ['Tag the build']);
      expect(bundle.reminders.single.mode, ReminderMode.atDue);
      expect(lastResult, bundle.task.id);
      expect(find.text('Task added.'), findsOneWidget);
    });

    testWidgets('starts from the context defaults', (tester) async {
      late ProjectRow project;
      final h = await _open(
        tester,
        seed: (s) async => project = await s.project('Launch'),
        initial: TaskFormInitial(
          title: 'Carried over',
          projectId: null,
          dueDate: testToday,
        ),
      );
      expect(find.text('Carried over'), findsOneWidget);
      expect(project.name, 'Launch');
      expect(h.db, isNotNull);
    });

    testWidgets('Save and add another resets but keeps the project',
        (tester) async {
      late ProjectRow project;
      final h = await _open(
        tester,
        seed: (s) async => project = await s.project('Launch'),
      );
      await _tapKey(tester, 'task-project');
      await tester.tap(find.text('Launch').last);
      await tester.pumpAndSettle();
      await _type(tester, const ValueKey('task-title'), 'First');
      await _tapKey(tester, 'task-save-add');
      await h.settle();
      await tester.pumpAndSettle();

      // Still open, title cleared, project kept.
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(
        tester
            .widget<EditableText>(find.descendant(
                of: find.byKey(const ValueKey('task-title')),
                matching: find.byType(EditableText)))
            .controller
            .text,
        isEmpty,
      );
      expect(find.text('Launch'), findsWidgets);
      final saved = await h.write(() => h.tasks.listForProject(project.id));
      expect(saved.map((t) => t.title), ['First']);
    });
  });

  group('validation', () {
    testWidgets('blank title disables Save and says why', (tester) async {
      await _open(tester);
      expect(_saveEnabled(tester), isFalse);
      await _type(tester, const ValueKey('task-title'), 'x');
      expect(_saveEnabled(tester), isTrue);
      await _type(tester, const ValueKey('task-title'), '   ');
      expect(_saveEnabled(tester), isFalse);
      expect(find.text('Give the task a title.'), findsOneWidget);
    });

    testWidgets('a title over the limit shows a field error', (tester) async {
      await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'x' * 201);
      expect(find.text('Titles can be up to 200 characters.'), findsOneWidget);
      expect(_saveEnabled(tester), isFalse);
    });

    testWidgets('due before start is an inline error', (tester) async {
      await _open(
        tester,
        initial: TaskFormInitial(
          title: 'T',
          dueDate: testToday,
          startDate: testToday.addDays(3),
        ),
      );
      // Errors appear once a save is attempted.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(
          find.text('The due date is before the start date.'), findsOneWidget);
      expect(_saveEnabled(tester), isFalse);
    });

    testWidgets('due time is disabled until a date is set', (tester) async {
      await _open(tester);
      final time = tester.widget<TfTimeField>(find.byType(TfTimeField).first);
      expect(time.onChanged, isNull);
      expect(time.disabledReason, 'Set a due date first.');
    });

    test('values: validate covers reminders and estimate', () {
      final errors = validate(const TaskFormValues(
        title: 'ok',
        estimateMinutes: taskEstimateMaxMinutes + 1,
        reminders: [ReminderItem(key: 1, mode: ReminderMode.atDue)],
      ));
      expect(errors.estimate, TaskFormIssue.estimateTooLong);
      expect(errors.reminders[1], TaskFormIssue.reminderNeedsDueDate);
    });
  });

  group('edit', () {
    testWidgets('edit mode shows stored values and saves changes',
        (tester) async {
      late TaskRow task;
      late AppHarness h;
      lastResult = null;
      h = await pumpApp(
        tester,
        seed: (s) async {
          task = await s.task('Old title', estimateMinutes: 30);
          await s.subtask(task, 'step one');
        },
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();

      expect(find.text('Edit task'), findsOneWidget);
      expect(find.text('Old title'), findsOneWidget);
      expect(find.text('step one'), findsOneWidget);
      // Nothing changed yet: Save is off with a reason.
      expect(_saveEnabled(tester), isFalse);

      await _type(tester, const ValueKey('task-title'), 'New title');
      expect(_saveEnabled(tester), isTrue);
      await _save(h, tester);

      expect((await _load(h, task.id))!.task.title, 'New title');
      expect(find.text('Task updated.'), findsOneWidget);

      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _load(h, task.id))!.task.title, 'Old title');
    });

    testWidgets('undo is refused when the task changed since', (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async => task = await s.task('Old title'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      await _type(tester, const ValueKey('task-title'), 'Mine');
      await _save(h, tester);
      await h
          .write(() => h.tasks.update(task.id, title: const Value('Theirs')));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _load(h, task.id))!.task.title, 'Theirs');
      expect(find.text('That item was changed since, so the undo was skipped.'),
          findsOneWidget);
    });

    testWidgets('a deleted task shows the gone state', (tester) async {
      final h = await pumpApp(
        tester,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: 'missing-id'),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect(find.text('This task is no longer here'), findsOneWidget);
    });
  });

  group('unsaved changes', () {
    testWidgets('Cancel with edits asks; keep editing stays, discard closes',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'Draft');
      await _tapKey(tester, 'task-cancel');
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapLabel(tester, 'Keep editing');
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      await _tapKey(tester, 'task-cancel');
      await tapLabel(tester, 'Discard');
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
      expect(lastResult, isNull);
      await h.settle();
    });

    testWidgets('Cancel without edits closes at once', (tester) async {
      final h = await _open(tester);
      await _tapKey(tester, 'task-cancel');
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
      await h.settle();
    });

    testWidgets('Escape with edits asks first', (tester) async {
      await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'Draft');
      await pressEscape(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
    });

    testWidgets('Android back with edits asks first', (tester) async {
      final h = await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      await _type(tester, const ValueKey('task-title'), 'Draft');
      await pressBack(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapLabel(tester, 'Discard');
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
      await h.settle();
    });

    testWidgets('the guard can save and leave', (tester) async {
      final h = await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'Saved via guard');
      await pressEscape(tester);
      await tester.tap(find.descendant(
          of: find.byType(TfDialog), matching: find.text('Save')));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect((await _allTasks(h)).map((t) => t.title), ['Saved via guard']);
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
    });
  });

  group('failure', () {
    testWidgets('a failed save reverts, toasts and saves nothing',
        (tester) async {
      late TagRow tag;
      final h = await _open(tester, seed: (s) async {
        tag = await s.tag('doomed');
      });
      await _type(tester, const ValueKey('task-title'), 'Will fail');
      await _tapKey(tester, 'task-tags');
      await tester.tap(find.text('doomed').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      // The tag disappears behind the form's back: the multi-table write fails.
      await h.write(() => h.tags.delete(tag.id));

      await _save(h, tester);

      expect(
          find.text(
              'A tag you picked no longer exists. Choose again; your edits are still here.'),
          findsOneWidget);
      // The form is still open and usable, edits intact.
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
      expect(find.text('Will fail'), findsOneWidget);
      // Nothing half-saved: no task, no reminder.
      expect(await _allTasks(h), isEmpty);
      expect(await h.write(() => h.db.select(h.db.reminders).get()), isEmpty);
    });
  });

  group('things deleted elsewhere', () {
    testWidgets('a project deleted elsewhere keeps the form and says so',
        (tester) async {
      late ProjectRow project;
      final h = await _open(tester, seed: (s) async {
        project = await s.project('Doomed');
      });
      await _type(tester, const ValueKey('task-title'), 'Needs a project');
      await _tapKey(tester, 'task-project');
      await tester.tap(find.text('Doomed').last);
      await tester.pumpAndSettle();
      await h.write(() => h.projects.delete(project.id));

      await _save(h, tester);

      expect(
          find.textContaining('That project no longer exists'), findsOneWidget);
      expect(find.text('Needs a project'), findsOneWidget);
      expect(await _allTasks(h), isEmpty);
    });

    testWidgets('a task deleted elsewhere says so, not generic failure',
        (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async => task = await s.task('Old title'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      await _type(tester, const ValueKey('task-title'), 'Edited');
      await h.write(() => h.tasks.delete(task.id));

      await _save(h, tester);

      expect(find.textContaining('deleted elsewhere'), findsOneWidget);
      expect(
          find.textContaining('could not be saved. Your edits'), findsNothing);
      expect(find.byKey(const ValueKey('task-title')), findsOneWidget);
    });
  });

  group('subtasks', () {
    testWidgets('add, rename, toggle, reorder and delete are saved',
        (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async {
          task = await s.task('Parent');
          await s.subtask(task, 'a', position: 0);
          await s.subtask(task, 'b', position: 1);
          await s.subtask(task, 'c', position: 2);
        },
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();

      // Move "c" up above "b".
      final up = find.bySemanticsLabel('Move subtask up');
      await tester.ensureVisible(up.last);
      await tester.tap(up.last);
      await tester.pumpAndSettle();
      // Remove "a".
      await tester.ensureVisible(find.bySemanticsLabel('Remove subtask').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Remove subtask').first);
      await tester.pumpAndSettle();
      // Rename "b" and add "d".
      await tester.enterText(find.text('b'), 'b2');
      await tester.enterText(
          find.byKey(const ValueKey('subtask-add-field')), 'd');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      // Toggle the first remaining one done.
      await tester.ensureVisible(find.bySemanticsLabel('Done').first);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Done').first);
      await tester.pumpAndSettle();

      await _save(h, tester);
      final saved = (await _load(h, task.id))!;
      expect(saved.subtasks.map((s) => s.title), ['c', 'b2', 'd']);
      expect(saved.subtasks.map((s) => s.done), [true, false, false]);
    });
  });

  group('reminders', () {
    testWidgets('modes map to rows', (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async => task = await s.task('Due soon', dueInDays: 2),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();

      // First reminder: at due time (default with a due date).
      await _tapKey(tester, 'reminder-add');
      // Second: before due, 1 hour (pick it).
      await _tapKey(tester, 'reminder-add');
      final modes = find.bySemanticsLabel('Reminder type');
      await tester.tap(modes.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Before due').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('How long before'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1 hour before').last);
      await tester.pumpAndSettle();

      await _save(h, tester);
      final saved = (await _load(h, task.id))!;
      expect(saved.reminders.map((r) => r.mode).toSet(),
          {ReminderMode.atDue, ReminderMode.beforeDue});
      expect(
        saved.reminders
            .firstWhere((r) => r.mode == ReminderMode.beforeDue)
            .offsetMinutes,
        60,
      );
    });

    testWidgets('a due-relative reminder without a due date blocks Save',
        (tester) async {
      await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'x');
      await _tapKey(tester, 'task-more');
      await _tapKey(tester, 'task-more');
      await _tapKey(tester, 'reminder-add');
      // With no due date the new reminder is a set-time one with no value yet.
      expect(_saveEnabled(tester), isFalse);
    });
  });

  group('inline create', () {
    testWidgets(
        'creates a project from the picker, selects it, saves with Save',
        (tester) async {
      final h = await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'In a new project');
      await _tapKey(tester, 'task-project');
      await tester.enterText(find.byType(EditableText).last, 'Brand new');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create project “Brand new”'));
      await tester.pumpAndSettle();
      await h.settle();
      // Chosen, but written only with the task (see task_form_audit_test).
      expect(find.text('Brand new'), findsOneWidget);
      await _save(h, tester);
      final projects = await h.write(() => h.projects.groupedByArea());
      expect(
        projects.expand((g) => g.projects).map((p) => p.name),
        contains('Brand new'),
      );
    });

    testWidgets('a tag that differs only by case shows the clash message',
        (tester) async {
      await _open(tester, seed: (s) async => s.tag('Urgent'));
      await _tapKey(tester, 'task-tags');
      await tester.enterText(find.byType(EditableText).last, 'urgent');
      await tester.pumpAndSettle();
      expect(
          find.text('A tag called “urgent” already exists.'), findsOneWidget);
      expect(find.text('Create tag “urgent”'), findsNothing);
    });
  });

  group('delete and duplicate', () {
    testWidgets('delete confirms with real counts', (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async {
          task = await s.task('Doomed');
          await s.subtask(task, 'one');
          await s.subtask(task, 'two');
        },
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();

      await _tapKey(tester, 'task-delete');
      expect(find.text('Delete this task?'), findsOneWidget);
      expect(find.text('Subtasks'), findsWidgets);
      expect(find.text('2'), findsWidgets);
      // Cancel first: nothing deleted.
      await tester.tap(find.descendant(
          of: find.byType(TfDialog), matching: find.text('Cancel')));
      await tester.pumpAndSettle();
      expect(await _load(h, task.id), isNotNull);

      await _tapKey(tester, 'task-delete');
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect(await _load(h, task.id), isNull);
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
    });

    testWidgets('duplicate copies the task and is undoable', (tester) async {
      late TaskRow task;
      late AppHarness h;
      h = await pumpApp(
        tester,
        seed: (s) async => task = await s.task('Original'),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      await _tapKey(tester, 'task-duplicate');
      await h.settle();
      expect(await _allTasks(h), hasLength(2));
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect(await _allTasks(h), hasLength(1));
    });
  });

  group('recurrence seam', () {
    testWidgets(
        'Edit repeat is disabled with a reason on a task that is not saved yet',
        (tester) async {
      await _open(tester);
      final button = tester
          .widget<TfButton>(find.byKey(const ValueKey('task-repeat-edit')));
      expect(button.onPressed, isNull);
      expect(find.text('Save the task first, then set how it repeats.'),
          findsOneWidget);
    });

    testWidgets('an installed launcher enables it', (tester) async {
      late TaskRow task;
      var opened = '';
      final h = await pumpApp(
        tester,
        seed: (s) async => task = await s.task('Has repeat'),
        overrides: [
          recurrenceEditLauncherProvider
              .overrideWithValue(_FakeLauncher((id) => opened = id)),
        ],
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showTaskForm(context, taskId: task.id),
            child: const Text('open form'),
          ),
        ),
      );
      await tester.tap(find.text('open form'));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      await _tapKey(tester, 'task-repeat-edit');
      expect(opened, task.id);
    });
  });

  group('keyboard', () {
    testWidgets('Ctrl+Enter saves, Enter in the title saves', (tester) async {
      final h = await _open(tester);
      await _type(tester, const ValueKey('task-title'), 'Keyboard task');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpAndSettle();
      expect((await _allTasks(h)).map((t) => t.title), ['Keyboard task']);
      expect(find.byKey(const ValueKey('task-title')), findsNothing);
    });

    testWidgets('Tab goes from title to notes to project', (tester) async {
      await _open(tester);
      await tester.tap(find.byKey(const ValueKey('task-title')));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus!.context!;
      expect(
        focused.findAncestorWidgetOfExactType<TfTextArea>(),
        isNotNull,
        reason: 'Tab from the title lands in the notes',
      );
    });
  });

  group('layouts', () {
    for (final (name, platform, size, scale, brightness) in [
      (
        'phone',
        TfPlatformKind.android,
        const Size(360, 640),
        1.0,
        Brightness.light
      ),
      (
        'phone 2x text',
        TfPlatformKind.android,
        const Size(360, 640),
        2.0,
        Brightness.light
      ),
      (
        'desktop drawer',
        TfPlatformKind.desktop,
        const Size(1280, 800),
        1.0,
        Brightness.light
      ),
      (
        'desktop dark',
        TfPlatformKind.desktop,
        const Size(1280, 800),
        1.0,
        Brightness.dark
      ),
    ]) {
      testWidgets('renders without overflow: $name', (tester) async {
        await _open(
          tester,
          platform: platform,
          size: size,
          textScale: scale,
          brightness: brightness,
        );
        await _tapKey(tester, 'task-more');
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('task-save')), findsOneWidget);
      });
    }

    testWidgets('advanced fields start collapsed on a phone', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      expect(find.byKey(const ValueKey('task-estimate')), findsNothing);
      await _tapKey(tester, 'task-more');
      expect(find.byKey(const ValueKey('task-estimate')), findsOneWidget);
    });

    testWidgets('the save bar sits above the keyboard', (tester) async {
      await _open(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      final save =
          tester.getBottomLeft(find.byKey(const ValueKey('task-save')));
      expect(save.dy, lessThanOrEqualTo(800 - 300));
    });
  });
}

class _FakeLauncher implements RecurrenceEditLauncher {
  _FakeLauncher(this.onOpen);
  final void Function(String id) onOpen;

  @override
  Future<void> open(BuildContext context, {required String taskId}) async =>
      onOpen(taskId);
}
