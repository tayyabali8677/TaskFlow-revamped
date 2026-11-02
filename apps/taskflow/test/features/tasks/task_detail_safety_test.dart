/// Task detail data safety (P1-T10 audit): the user's text is never lost
/// silently and newer data is never overwritten silently.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/detail/draft_store.dart';
import 'package:taskflow/src/features/tasks/detail/task_detail_panel.dart';
import 'package:taskflow/src/features/tasks/task_detail_screen.dart';
import 'package:tf_data/tf_data.dart';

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
        GoRoute(
          path: '/elsewhere',
          builder: (_, __) => const Scaffold(body: Text('elsewhere')),
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      // Let any toast expire while its scope is still mounted.
      await t.pump(const Duration(seconds: 15));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<(AppHarness, TaskRow)> open(
  WidgetTester t, {
  Size size = const Size(1280, 2200),
  TfPlatformKind platform = TfPlatformKind.desktop,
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
      task = await s.task('Ship it');
      await s.subtask(task, 'Draft', position: 0);
    },
  );
  router.go('/tasks/${task.id}');
  await app.settle();
  return (app, task);
}

Finder k(String key) => find.byKey(ValueKey(key));

Future<TaskRow?> row(AppHarness app, String id) =>
    app.write(() => app.tasks.find(id));

Future<void> breakWrites(AppHarness app) => app.write(
      () => app.db.customStatement(
        "CREATE TRIGGER boom BEFORE UPDATE ON tasks "
        "BEGIN SELECT RAISE(ABORT, 'injected'); END",
      ),
    );

Future<void> fixWrites(AppHarness app) =>
    app.write(() => app.db.customStatement('DROP TRIGGER boom'));

/// Leaves the detail without going through its own close path.
Future<void> leave(WidgetTester t, AppHarness app) async {
  app.router!.go('/elsewhere');
  await app.settle();
}

Duration get pause => notesAutosaveDelay + const Duration(milliseconds: 50);

void main() {
  tw('a pending conflict is NOT flushed on leave: parked, announced, restorable',
      (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'MINE');
    await t.pump();
    await app.write(
      () => app.tasks.update(task.id, notes: const Value('THEIRS')),
    );
    expect(k('detail-conflict-banner'), findsOneWidget);

    await leave(t, app);
    // Newer data survived, and the text is not gone: parked + toast.
    expect((await row(app, task.id))!.notes, 'THEIRS');
    final store = app.container.read(parkedTextStoreProvider);
    expect(store.of(task.id)!.notes, 'MINE');
    expect(store.of(task.id)!.reason, DraftReason.conflict);
    expect(
      find.textContaining('The task changed elsewhere, so your text'),
      findsOneWidget,
    );

    // Tapping the toast reopens the task, with the offer.
    await t.tap(find.text('Restore'));
    await app.settle();
    expect(k('detail-draft-banner'), findsOneWidget);
    expect(find.text('You have unsaved text from earlier.'), findsOneWidget);
    await t.tap(k('detail-draft-restore'));
    await t.pump();
    expect(find.text('MINE'), findsOneWidget);
    expect(store.of(task.id), isNull);
    await t.pump(pause);
    await app.settle();
    expect((await row(app, task.id))!.notes, 'MINE'); // restored on purpose
  });

  tw('a failed write is parked when the route is replaced, and restorable',
      (t) async {
    final (app, task) = await open(t);
    await breakWrites(app);
    await t.enterText(k('detail-notes-field'), 'precious');
    await t.pump(pause);
    await app.settle();
    expect(find.text('Could not save the notes'), findsOneWidget);

    await leave(t, app);
    expect((await row(app, task.id))!.notes, isNull);
    expect(find.text('Notes not saved, tap to restore'), findsOneWidget);
    final store = app.container.read(parkedTextStoreProvider);
    expect(store.of(task.id)!.notes, 'precious');

    await fixWrites(app);
    app.router!.go('/tasks/${task.id}');
    await app.settle();
    expect(k('detail-draft-banner'), findsOneWidget);
    await t.tap(k('detail-draft-restore'));
    await t.pump(pause);
    await app.settle();
    expect((await row(app, task.id))!.notes, 'precious');
    expect(store.of(task.id), isNull);
  });

  tw('Discard drops the parked text for good', (t) async {
    final (app, task) = await open(t);
    await breakWrites(app);
    await t.enterText(k('detail-notes-field'), 'junk');
    await t.pump(pause);
    await app.settle();
    await leave(t, app);
    await fixWrites(app);
    app.router!.go('/tasks/${task.id}');
    await app.settle();
    await t.tap(k('detail-draft-discard'));
    await app.settle();
    expect(k('detail-draft-banner'), findsNothing);
    expect(app.container.read(parkedTextStoreProvider).of(task.id), isNull);
    expect((await row(app, task.id))!.notes, isNull);
  });

  tw(
      'a flush after an edit that raced in is guarded: newer data wins, '
      'the text is parked', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'one');
    await t.pump();
    app.tasks.debugBeforeBulkUpdate = () async {
      app.tasks.debugBeforeBulkUpdate = null;
      await app.tasks.update(task.id, notes: const Value('outside'));
    };
    await leave(t, app);
    await app.write(() async {});
    expect((await row(app, task.id))!.notes, 'outside');
    expect(
        app.container.read(parkedTextStoreProvider).of(task.id)!.notes, 'one');
  });

  tw('an in-flight autosave never overwrites an outside write that raced it',
      (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'one');
    await t.pump();
    app.tasks.debugBeforeBulkUpdate = () async {
      app.tasks.debugBeforeBulkUpdate = null;
      await app.tasks.update(task.id, notes: const Value('outside'));
    };
    await t.pump(pause);
    await app.settle();
    expect((await row(app, task.id))!.notes, 'outside');
    expect(k('detail-conflict-banner'), findsOneWidget);
    expect(find.text('one'), findsOneWidget); // the typed text is kept
    // Keep my edits resolves it on purpose.
    await t.tap(k('detail-conflict-keep'));
    await t.pump(pause);
    await app.settle();
    expect((await row(app, task.id))!.notes, 'one');
  });

  tw('the panel\'s own successful saves do not raise the banner', (t) async {
    final (app, task) = await open(t);
    for (final text in ['first', 'second', 'third']) {
      await t.enterText(k('detail-notes-field'), text);
      await t.pump(pause);
      await app.settle();
    }
    await t.tap(k('detail-pinned'));
    await app.settle();
    await t.enterText(k('detail-notes-field'), 'fourth');
    await t.pump(pause);
    await app.settle();
    expect(k('detail-conflict-banner'), findsNothing);
    expect(k('detail-changed-banner'), findsNothing);
    final saved = (await row(app, task.id))!;
    expect(saved.notes, 'fourth');
    expect(saved.isPinned, isTrue);
  });

  tw('a task deleted elsewhere while typing: no resurrection, message + Copy',
      (t) async {
    final (app, task) = await open(t);
    String? copied;
    t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => t.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await t.enterText(k('detail-notes-field'), 'my thoughts');
    await t.pump();
    await app.write(() => app.tasks.delete(task.id));
    expect(k('detail-deleted-banner'), findsOneWidget);
    expect(find.textContaining('deleted elsewhere'), findsOneWidget);
    await t.tap(find.text('Copy text').last);
    await t.pump();
    expect(copied, contains('my thoughts'));

    await t.pump(pause); // the debounce must not write into a deleted task
    await leave(t, app);
    expect(await row(app, task.id), isNull);
    expect(
      app.container.read(parkedTextStoreProvider).of(task.id)!.reason,
      DraftReason.taskDeleted,
    );
  });

  tw('backgrounding the app saves typed notes and title at once', (t) async {
    final (app, task) = await open(t);
    await t.enterText(k('detail-notes-field'), 'saved on pause');
    await t.pump(); // well inside the debounce
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await app.settle();
    expect((await row(app, task.id))!.notes, 'saved on pause');
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await t.enterText(k('detail-title'), 'Ship it now');
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await app.settle();
    expect((await row(app, task.id))!.title, 'Ship it now');
  });

  tw('the failed notes row does not overflow the drawer', (t) async {
    final (app, _) = await open(t);
    await breakWrites(app);
    await t.enterText(k('detail-notes-field'), 'x');
    await t.pump(pause);
    await app.settle();
    expect(k('detail-notes-retry'), findsOneWidget);
    expect(t.takeException(), isNull);
    // The narrowest drawer, large text.
    await t.drag(
      find.bySemanticsLabel('Resize task panel'),
      const Offset(400, 0),
    );
    await app.settle();
    expect(t.takeException(), isNull);
    await leave(t, app); // the parked-text toast expires with the scope up
  });

  tw('the failed notes row does not overflow on a phone at 2x text', (t) async {
    late TaskRow task;
    final router = _router();
    addTearDown(router.dispose);
    final app = await pumpApp(
      t,
      router: router,
      size: const Size(320, 800),
      platform: TfPlatformKind.android,
      textScale: 2,
      seed: (s) async => task = await s.task('Ship it'),
    );
    router.go('/tasks/${task.id}');
    await app.settle();
    await breakWrites(app);
    await t.enterText(k('detail-notes-field'), 'x');
    await t.pump(pause);
    await app.settle();
    expect(k('detail-notes-retry'), findsOneWidget);
    expect(t.takeException(), isNull);
    await leave(t, app);
  });

  tw('a subtask rename typed but not committed survives leaving', (t) async {
    final (app, task) = await open(t);
    final field = find.descendant(
      of: k('detail-subtasks'),
      matching: find.widgetWithText(TextField, 'Draft'),
    );
    await t.enterText(field, 'Drafted properly');
    await t.pump();
    await leave(t, app); // no focus loss, no submit
    final repo = app.container.read(subtaskRepositoryProvider);
    final rows = await app.write(() => repo.listForTask(task.id));
    expect(rows.single.title, 'Drafted properly');
  });
}
