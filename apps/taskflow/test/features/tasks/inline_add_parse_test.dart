/// The inline add of the Tasks screen (list, table and board column) reads its
/// text with the same parser as quick capture (P3-T12): what is certain
/// applies, a guess stays in the title, and the title is never empty.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/task_list_state.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
        ),
      ],
    );

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  String mode = 'List',
}) async {
  final app = await pumpApp(
    tester,
    router: _router(),
    seed: seed ?? (s) async => s.world(),
    size: const Size(1900, 900),
  );
  if (mode != 'List') {
    await tester.tap(find.text(mode));
    await tester.pump();
    await app.settle();
  }
  await tester.tap(find.descendant(
    of: find.byType(TfTabs),
    matching: find.textContaining('All'),
  ));
  await tester.pump();
  await app.settle();
  return app;
}

Future<void> addInline(
  WidgetTester tester,
  AppHarness app,
  String text,
) async {
  await tester.enterText(find.byType(EditableText).last, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await app.settle();
}

Future<TaskRow> byTitle(AppHarness app, String title) async {
  final all = await app.write(() async {
    final out = <TaskRow>[...await app.tasks.listForProject(null)];
    for (final p in await app.projects.watchAll().first) {
      out.addAll(await app.tasks.listForProject(p.id));
    }
    return out;
  });
  return all.firstWhere((t) => t.title == title);
}

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

void main() {
  tw('what is certain applies and its words leave the title', (tester) async {
    late ProjectRow launch;
    final app = await open(tester, seed: (s) async {
      launch = await s.project('Launch');
    });
    await addInline(
      tester,
      app,
      'Call Sam tomorrow at 4pm p2 +Launch @phone #health ~30m',
    );
    final t = await byTitle(app, 'Call Sam');
    expect(t.projectId, launch.id);
    expect(t.dueDate, testToday.addDays(1));
    expect(t.dueTimeMinute, 16 * 60);
    expect(t.priority, Priority.high);
    expect(t.estimateMinutes, 30);
    expect(t.category, 'health');
    await app.dispose();
  });

  tw('a guess stays in the title, nothing is applied behind the back',
      (tester) async {
    final app = await open(tester);
    await addInline(tester, app, 'Call Sam at 5');
    final t = await byTitle(app, 'Call Sam at 5');
    expect(t.dueTimeMinute, isNull);
    await app.dispose();
  });

  tw('a project that does not exist is not made; its words stay',
      (tester) async {
    final app = await open(tester);
    await addInline(tester, app, 'Plan it +Nowhere');
    final t = await byTitle(app, 'Plan it +Nowhere');
    expect(t.projectId, isNull);
    final projects = await app.write(() => app.projects.watchAll().first);
    expect(projects.any((p) => p.name == 'Nowhere'), isFalse);
    await app.dispose();
  });

  tw('a repeat phrase stays in the title (there is no chip to offer it)',
      (tester) async {
    final app = await open(tester);
    await addInline(tester, app, 'Water plants every weekday');
    await byTitle(app, 'Water plants every weekday');
    await app.dispose();
  });

  tw('nothing but tokens: the text is the title, as typed', (tester) async {
    final app = await open(tester);
    await addInline(tester, app, 'tomorrow p1');
    final t = await byTitle(app, 'tomorrow p1');
    expect(t.dueDate, isNull);
    expect(t.priority, Priority.medium);
    await app.dispose();
  });

  tw('plain text is saved exactly as before', (tester) async {
    final app = await open(tester);
    await addInline(tester, app, 'Buy milk');
    final t = await byTitle(app, 'Buy milk');
    expect(t.status, TaskStatus.notStarted);
    await app.dispose();
  });

  tw('the filter tag is kept beside a tag typed in the text', (tester) async {
    final app = await open(tester);
    final urgent = (await app.write(() => app.tags.list()))
        .firstWhere((t) => t.name == 'urgent');
    app.container
        .read(taskListFiltersProvider.notifier)
        .update((f) => f.copyWith(tagId: urgent.id));
    await app.settle();
    await addInline(tester, app, 'Ring Sam @errand');
    final t = await byTitle(app, 'Ring Sam');
    final tags = await app.write<List<TagRow>>(
      () => app.container
          .read(taskTagRepositoryProvider)
          .watchTagsForTask(t.id)
          .first,
    );
    expect(tags.map((x) => x.name).toSet(), {'urgent', 'errand'});
    await app.dispose();
  });

  tw('a board column parses too and keeps its status', (tester) async {
    final app = await open(tester, mode: 'Board');
    final add = find.descendant(
      of: find.byKey(const ValueKey('board-add-in_progress')),
      matching: find.text('Add task'),
    );
    await tester.ensureVisible(add);
    await tester.pump();
    await tester.tap(add);
    await tester.pump();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('board-add-in_progress')),
        matching: find.byType(EditableText),
      ),
      'Pour concrete tomorrow p1',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    final t = await byTitle(app, 'Pour concrete');
    expect(t.status, TaskStatus.inProgress);
    expect(t.dueDate, testToday.addDays(1));
    expect(t.priority, Priority.veryHigh);
    await app.dispose();
  });
}
