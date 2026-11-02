/// The task form's "Edit repeat" opens the rule form (the T11 seam, now
/// implemented), and the saved rule shows in the task form.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/form/task_form.dart';
import 'package:tf_data/tf_data.dart';

import '../../support/pump_app.dart';

late TaskRow _task;

void main() {
  testWidgets(
      'Edit repeat in the task form opens the rule form and the '
      'summary follows the save', (tester) async {
    final h = await pumpApp(
      tester,
      seed: (s) async => _task = await s.task('Pay rent', dueInDays: 3),
      home: Builder(
        builder: (context) => Center(
          child: TextButton(
            onPressed: () => showTaskForm(context, taskId: _task.id),
            child: const Text('open form'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open form'));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();

    final edit = find.byKey(const ValueKey('task-repeat-edit'));
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await h.settle();
    expect(find.byKey(const ValueKey('rule-frequency')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('rule-save')));
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();

    final rules = await h.write(
        () => h.container.read(recurrenceRuleRepositoryProvider).listAll());
    expect(rules.single.taskId, _task.id);
    // Back in the task form the rule is summarised.
    expect(find.text('Every week'), findsWidgets);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(seconds: 12));
  });
}
