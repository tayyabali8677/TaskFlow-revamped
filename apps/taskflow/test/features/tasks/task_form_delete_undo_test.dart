/// Undo of a delete made from the task form: guarded by the delete's hlc,
/// reviving the whole subtree, expiring after 10 minutes, and reachable from
/// the app-wide Ctrl+Z.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/core/undo/undo_service.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

late TaskRow _task;
late TagRow _tag;

Future<void> _seed(Seeder s) async {
  _tag = await s.tag('Home');
  _task = await s.task('Doomed', dueInDays: 1, tags: [_tag]);
  await s.subtask(_task, 'one');
  await s.subtask(_task, 'two');
  await s.container.read(reminderRepositoryProvider).setForTask(_task.id, [
    ReminderSpec(id: 'rem-1', taskId: _task.id, mode: ReminderMode.atDue),
  ]);
}

Widget _home() => Builder(
      builder: (context) => Center(
        child: TextButton(
          onPressed: () => showTaskForm(context, taskId: _task.id),
          child: const Text('open form'),
        ),
      ),
    );

Future<AppHarness> _open(
  WidgetTester tester, {
  DateTime Function()? clock,
  bool useApp = false,
}) async {
  final h = await pumpApp(
    tester,
    home: useApp ? null : _home(),
    useApp: useApp,
    seed: _seed,
    clock: clock,
  );
  if (useApp) {
    final context = tester.element(find.byType(Scaffold).first);
    showTaskForm(context, taskId: _task.id);
  } else {
    await tester.tap(find.text('open form'));
  }
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
  return h;
}

Future<void> _deleteFromForm(AppHarness h, WidgetTester tester) async {
  final button = find.byKey(const ValueKey('task-delete'));
  await tester.ensureVisible(button);
  await tester.pump();
  await tester.tap(button);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Delete').last);
  await tester.pumpAndSettle();
  await h.settle();
  await tester.pumpAndSettle();
}

/// Live row counts of the task's subtree, straight from the tables.
Future<List<int>> _live(AppHarness h) => h.write(() async {
      Future<int> count(String table, String col) async {
        final rows = await h.db
            .customSelect(
              "SELECT COUNT(*) AS n FROM $table "
              "WHERE $col = '${_task.id}' AND deleted_at IS NULL",
            )
            .get();
        return rows.single.read<int>('n');
      }

      return [
        await count('tasks', 'id'),
        await count('subtasks', 'task_id'),
        await count('reminders', 'task_id'),
        await count('task_tags', 'task_id'),
      ];
    });

Future<String> _hlc(AppHarness h) => h.write(() async {
      final rows = await h.db
          .customSelect("SELECT hlc FROM tasks WHERE id = '${_task.id}'")
          .get();
      return rows.single.read<String>('hlc');
    });

void main() {
  const whole = [1, 2, 1, 1];
  const gone = [0, 0, 0, 0];

  testWidgets('delete closes the form, toasts, and Undo restores the subtree',
      (tester) async {
    final h = await _open(tester);
    expect(await _live(h), whole);
    await _deleteFromForm(h, tester);

    expect(find.byKey(const ValueKey('task-title')), findsNothing);
    expectToast('Task deleted.', action: 'Undo');
    expect(await _live(h), gone);

    await tapToastAction(tester, 'Undo');
    await h.settle();
    expect(await _live(h), whole);
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('a second Undo is refused safely', (tester) async {
    final h = await _open(tester);
    await _deleteFromForm(h, tester);
    final service = h.container.read(undoServiceProvider);
    await tapToastAction(tester, 'Undo');
    await h.settle();
    expect(await service.undoLast(), UndoResult.gone);
    expect(await _live(h), whole);
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('Undo is refused when the task was edited elsewhere',
      (tester) async {
    final h = await _open(tester);
    await _deleteFromForm(h, tester);
    // Another device touches the tombstoned root after the delete.
    await h.write(() async {
      await h.db.customStatement(
        "UPDATE tasks SET hlc = hlc || 'z' WHERE id = '${_task.id}'",
      );
    });
    await tapToastAction(tester, 'Undo');
    await h.settle();
    await tester.pumpAndSettle();
    expect(
      find.text('That item was changed since, so the undo was skipped.'),
      findsOneWidget,
    );
    expect(await _live(h), gone);
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('Undo is refused when the task was deleted again',
      (tester) async {
    final h = await _open(tester);
    await _deleteFromForm(h, tester);
    final service = h.container.read(undoServiceProvider);
    // Revived by another route, then deleted again: a newer stamp.
    final hlc = await _hlc(h);
    await h.write(() async {
      await h.container
          .read(tombstoneServiceProvider)
          .restore('tasks', _task.id, expectedHlc: hlc);
      await h.tasks.delete(_task.id);
    });
    expect(await service.undoLast(), UndoResult.refused);
    expect(await _live(h), gone);
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('Undo after the 10 minute expiry is refused', (tester) async {
    var now = testNow;
    final h = await _open(tester, clock: () => now);
    await _deleteFromForm(h, tester);
    now = testNow.add(const Duration(minutes: 11));
    await tapToastAction(tester, 'Undo');
    await h.settle();
    expect(find.text('It is too late to undo that.'), findsOneWidget);
    expect(await _live(h), gone);
    await h.dispose();
  });

  testWidgets('Ctrl+Z outside a text field undoes the delete', (tester) async {
    final h = await _open(tester, useApp: true);
    await _deleteFromForm(h, tester);
    expect(await _live(h), gone);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.control);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.control);
    await tester.pumpAndSettle();
    await h.settle();
    expect(await _live(h), whole);
    expectToast('Undone.');
    await tester.pump(const Duration(seconds: 12));
  });
}
