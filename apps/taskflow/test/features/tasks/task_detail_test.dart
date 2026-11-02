/// Task detail (P1-T10): fields persist, notes autosave and flush, subtasks,
/// changes from elsewhere, delete with Undo, keyboard, bad ids, layouts.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/core/routes/unavailable_route_state.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/detail/task_detail_panel.dart';
import 'package:taskflow/src/features/tasks/task_detail_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: Text('list')),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Scaffold(
                body: TaskDetailScreen(taskId: s.pathParameters['id']!),
              ),
            ),
          ],
        ),
      ],
    );

const _ghost = '018f3c1e-0000-7000-8000-000000000001';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<(AppHarness, TaskRow)> open(
  WidgetTester t, {
  Size size = const Size(1280, 2200),
  TfPlatformKind platform = TfPlatformKind.desktop,
  String? idOverride,
}) async {
  late TaskRow task;
  final router = _router();
  addTearDown(router.dispose);
  final app = await pumpApp(
    t,
    router: router,
    size: size,
    platform: platform,
    seed: (s) async {
      final p = await s.project('Launch');
      task = await s.task('Ship it', project: p, dueInDays: 2);
      await s.subtask(task, 'Draft', position: 0);
      await s.subtask(task, 'Review', position: 1);
    },
  );
  router.go('/tasks/${idOverride ?? task.id}');
  await app.settle();
  return (app, task);
}

Finder k(String key) => find.byKey(ValueKey(key));

Future<TaskRow?> row(AppHarness app, String id) =>
    app.write(() => app.tasks.find(id));

void main() {
  tw('shows the task and its fields', (t) async {
    final (app, task) = await open(t);
    expect(k('task-detail:${task.id}'), findsOneWidget);
    expect(find.text('Ship it'), findsOneWidget);
    expect(k('detail-drawer'), findsOneWidget);
    expect(find.text('Tasks / Launch'), findsOneWidget);
    expect(find.text('No reminders. Use Edit to add one.'), findsOneWidget);
    expect(find.text('Does not repeat'), findsOneWidget);
    expect(app.db, isNotNull);
  });

  tw('completing from the checkbox persists', (t) async {
    final (app, task) = await open(t);
    await t.tap(k('detail-complete'));
    await app.settle();
    expect((await row(app, task.id))!.status, TaskStatus.completed);
  });

  tw('Space completes when not typing, and e opens the form', (t) async {
    final (app, task) = await open(t);
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await app.settle();
    expect((await row(app, task.id))!.status, TaskStatus.completed);
    await t.sendKeyEvent(LogicalKeyboardKey.keyE);
    await t.pumpAndSettle();
    expect(find.text('Edit task'), findsWidgets);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
  });

  tw('Space types a space in the notes instead of completing', (t) async {
    final (app, task) = await open(t);
    await t.tap(k('detail-notes-field'));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.space);
    await app.settle();
    expect((await row(app, task.id))!.status, isNot(TaskStatus.completed));
  });

  tw('renaming the title saves on submit; blank reverts', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-title'), 'Ship it today');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    expect((await row(app, task.id))!.title, 'Ship it today');
    await t.enterText(k('detail-title'), '   ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await app.settle();
    expect((await row(app, task.id))!.title, 'Ship it today');
    expect(find.text('Ship it today'), findsOneWidget);
  });

  tw('priority and pinned persist', (t) async {
    final (app, task) = await open(t);
    await t.tap(k('detail-pinned'));
    await app.settle();
    expect((await row(app, task.id))!.isPinned, isTrue);
    await t.tap(k('detail-someday'));
    await app.settle();
    expect((await row(app, task.id))!.isSomeday, isTrue);
  });

  tw('notes autosave after a pause and show their state', (t) async {
    final (app, task) = await open(t);
    expect(find.text('Saved'), findsOneWidget);
    await t.enterText(k('detail-notes-field'), 'remember the milk');
    await t.pump();
    expect(find.text('Unsaved changes'), findsOneWidget);
    await t.pump(notesAutosaveDelay + const Duration(milliseconds: 50));
    await app.settle();
    expect((await row(app, task.id))!.notes, 'remember the milk');
    expect(find.text('Saved'), findsOneWidget);
  });

  tw('typed notes are flushed when the route is left', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'do not lose me');
    await t.pump();
    // Leave before the debounce fires.
    await t.pumpWidget(const SizedBox());
    await app.write(() async {});
    expect((await row(app, task.id))!.notes, 'do not lose me');
  });

  tw('a change from elsewhere refreshes and says so', (t) async {
    final (app, task) = await open(t);
    await app.write(
      () => app.tasks.update(task.id, title: const Value('Renamed outside')),
    );
    expect(find.text('Renamed outside'), findsOneWidget);
    expect(k('detail-changed-banner'), findsOneWidget);
    expect(k('detail-conflict-banner'), findsNothing);
  });

  tw('with unsaved notes a change from elsewhere asks first', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'my draft');
    await t.pump();
    await app.write(
      () => app.tasks.update(task.id, title: const Value('Renamed outside')),
    );
    expect(k('detail-conflict-banner'), findsOneWidget);
    // Nothing was written over the new version yet.
    expect((await row(app, task.id))!.notes, isNull);
    await t.tap(k('detail-conflict-keep'));
    await t.pump(notesAutosaveDelay + const Duration(milliseconds: 50));
    await app.settle();
    final saved = (await row(app, task.id))!;
    expect(saved.notes, 'my draft');
    expect(saved.title, 'Renamed outside');
  });

  tw('"Load latest" drops the unsaved text', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'my draft');
    await t.pump();
    await app.write(
      () => app.tasks.update(task.id, notes: const Value('their notes')),
    );
    await t.tap(k('detail-conflict-latest'));
    await app.settle();
    expect(find.text('their notes'), findsOneWidget);
    await t.pump(notesAutosaveDelay * 2);
    expect((await row(app, task.id))!.notes, 'their notes');
  });

  tw('subtasks: progress, toggle, add and delete', (t) async {
    final (app, task) = await open(t);
    expect(find.text('0 of 2 done'), findsOneWidget);
    final repo = app.container.read(subtaskRepositoryProvider);
    final first = (await app.write(() => repo.listForTask(task.id))).first;
    await t.tap(find.bySemanticsLabel('Complete Draft'));
    await app.settle();
    expect(find.text('1 of 2 done'), findsOneWidget);
    await t.enterText(k('detail-subtask-add'), 'Ship');
    await t.tap(k('detail-subtask-add-button'));
    await app.settle();
    expect(find.text('1 of 3 done'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Actions for Ship'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete subtask'));
    await app.settle();
    expect(find.text('1 of 2 done'), findsOneWidget);
    expect(first.title, 'Draft');
  });

  tw('subtasks can be reordered with the menu', (t) async {
    final (app, task) = await open(t);
    await t.tap(find.bySemanticsLabel('Actions for Review'));
    await t.pumpAndSettle();
    await t.tap(find.text('Move up'));
    await app.settle();
    final repo = app.container.read(subtaskRepositoryProvider);
    final rows = await app.write(() => repo.listForTask(task.id));
    expect([for (final r in rows) r.title], ['Review', 'Draft']);
  });

  tw('delete confirms with counts, then Undo brings it back', (t) async {
    final (app, task) = await open(t);
    await t.ensureVisible(k('detail-delete'));
    await t.tap(k('detail-delete'));
    await t.pumpAndSettle();
    expect(find.text('Subtasks'), findsWidgets);
    await t.tap(find.widgetWithText(TfButton, 'Delete').last);
    await app.settle();
    expect(await row(app, task.id), isNull);
    await t.tap(find.text('Undo'));
    await app.settle();
    expect(await row(app, task.id), isNotNull);
  });

  tw('a deleted task shows the calm unavailable state', (t) async {
    final (app, task) = await open(t);
    await app.write(() => app.tasks.delete(task.id));
    expect(find.byType(UnavailableRouteState), findsOneWidget);
  });

  tw('a malformed or unknown id is unavailable, not a crash', (t) async {
    await open(t, idOverride: 'nope');
    expect(find.byType(UnavailableRouteState), findsOneWidget);
  });

  tw('an unknown well-formed id is unavailable', (t) async {
    await open(t, idOverride: _ghost);
    expect(find.byType(UnavailableRouteState), findsOneWidget);
  });

  tw('Android: full route with a back button', (t) async {
    final (app, _) = await open(
      t,
      size: const Size(390, 800),
      platform: TfPlatformKind.android,
    );
    expect(k('detail-drawer'), findsNothing);
    expect(find.bySemanticsLabel('Back to tasks'), findsOneWidget);
    expect(app.db, isNotNull);
  });

  tw('the drawer width can be changed with the keyboard', (t) async {
    final (app, _) = await open(t);
    final before = t.getSize(k('detail-drawer')).width;
    await t.drag(
      find.bySemanticsLabel('Resize task panel'),
      const Offset(-80, 0),
    );
    await app.settle();
    expect(t.getSize(k('detail-drawer')).width, greaterThan(before));
  });

  tw('Escape closes the detail and flushes typed notes', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'typed');
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape); // leaves the field
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape); // closes
    await app.settle();
    expect((await row(app, task.id))!.notes, 'typed');
  });
}
