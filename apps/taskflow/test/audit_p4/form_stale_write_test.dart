/// Audit P4: an edit form writes only the fields the person changed.
///
/// A form holds a snapshot from the moment it opened. Before the fix it wrote
/// every field back, so a change another device had synced into a field the
/// person never touched (a key result's progress, a habit's name) was
/// overwritten with the old snapshot value.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/features/goals/goal_forms.dart';
import 'package:taskflow/src/features/habits/habit_form.dart';
import 'package:taskflow/src/features/milestones/milestone_forms.dart';
import 'package:taskflow/src/features/routine/routine_form.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

Finder _fields(Type form) => find.descendant(
      of: find.byType(form),
      matching: find.byType(EditableText),
    );

Future<void> _save(WidgetTester tester) async {
  final f = find.text('Save');
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('key result form keeps progress changed elsewhere meanwhile',
      (tester) async {
    late KeyResultRow snapshot;
    late String goalId;
    final h = await pumpApp(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (_) => KeyResultForm(goalId: goalId, keyResult: snapshot),
        ),
      ),
      seed: (s) async {
        final repo = s.container.read(goalRepositoryProvider);
        final g = await repo.create(title: 'Read', quarter: '2026-Q4');
        goalId = g.id;
        snapshot = await repo.addKeyResult(g.id, title: 'Books', target: 10);
      },
    );
    await h.settle();
    final repo = h.container.read(goalRepositoryProvider);
    // Another device moves the progress while the form is open.
    await h.write(() => repo.setProgress(snapshot.id, 7));
    await tester.enterText(_fields(KeyResultForm).at(0), 'Books finished');
    await tester.pump();
    await _save(tester);
    await h.settle();
    final kr = (await h.write(() => repo.findKeyResult(snapshot.id)))!;
    expect(kr.title, 'Books finished');
    expect(kr.currentValue, 7, reason: 'progress was not edited in the form');
    await _unmount(tester);
  });

  testWidgets('habit form keeps a name changed elsewhere meanwhile',
      (tester) async {
    late HabitRow snapshot;
    final h = await pumpApp(
      tester,
      home: Scaffold(
        body: Builder(builder: (_) => HabitForm(habit: snapshot)),
      ),
      seed: (s) async {
        snapshot = await s.container
            .read(habitRepositoryProvider)
            .create(name: 'Read', startDate: testToday);
      },
    );
    await h.settle();
    final repo = h.container.read(habitRepositoryProvider);
    await h.write(
      () => repo.update(snapshot.id, name: const Value('Read more')),
    );
    // The description is under More options (P13-T01), then the second
    // text field.
    await tester.tap(find.byKey(const ValueKey('habit-more')));
    await tester.pumpAndSettle();
    await tester.enterText(_fields(HabitForm).at(1), 'Twenty pages');
    await tester.pump();
    await _save(tester);
    await h.settle();
    final row = (await h.write(() => repo.find(snapshot.id)))!;
    expect(row.description, 'Twenty pages');
    expect(row.name, 'Read more');
    await _unmount(tester);
  });

  testWidgets('milestone form keeps a due date changed elsewhere meanwhile',
      (tester) async {
    late MilestoneRow snapshot;
    final h = await pumpApp(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (_) => MilestoneForm(
            projectId: snapshot.projectId,
            milestone: snapshot,
          ),
        ),
      ),
      seed: (s) async {
        final p = await s.project('P');
        snapshot = await s.container
            .read(milestoneRepositoryProvider)
            .create(projectId: p.id, name: 'Beta');
      },
    );
    await h.settle();
    final repo = h.container.read(milestoneRepositoryProvider);
    final due = LocalDate(2026, 12, 1);
    await h.write(() => repo.update(snapshot.id, dueDate: Value(due)));
    await tester.enterText(_fields(MilestoneForm).at(0), 'Beta release');
    await tester.pump();
    await _save(tester);
    await h.settle();
    final row = (await h.write(() => repo.find(snapshot.id)))!;
    expect(row.name, 'Beta release');
    expect(row.dueDate, due);
    await _unmount(tester);
  });

  testWidgets('routine form keeps an icon changed elsewhere meanwhile',
      (tester) async {
    late RoutineItemRow snapshot;
    final h = await pumpApp(
      tester,
      home: Scaffold(
        body: Builder(builder: (_) => RoutineItemForm(item: snapshot)),
      ),
      seed: (s) async {
        snapshot = await s.container
            .read(routineRepositoryProvider)
            .createItem(name: 'Stretch');
      },
    );
    await h.settle();
    final repo = h.container.read(routineRepositoryProvider);
    await h.write(
      () => repo.updateItem(snapshot.id, icon: const Value('run')),
    );
    await tester.enterText(_fields(RoutineItemForm).at(0), 'Stretch well');
    await tester.pump();
    await _save(tester);
    await h.settle();
    final row = (await h.write(() => repo.findItem(snapshot.id)))!;
    expect(row.name, 'Stretch well');
    expect(row.icon, 'run');
    await _unmount(tester);
  });
}
