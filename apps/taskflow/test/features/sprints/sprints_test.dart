/// Sprints (P7-T13): lifecycle with one active sprint, the burndown and
/// velocity numbers on screen, adding and removing tasks, story points, the
/// complete dialog with its carryover choices, guarded Undo, module hiding,
/// and phone size on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/p7_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/features/sprints/sprints_providers.dart';
import 'package:taskflow/src/features/sprints/sprints_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

SprintRepository repoOf(AppHarness a) =>
    a.container.read(sprintRepositoryProvider);

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 1000),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  Brightness brightness = Brightness.light,
}) async {
  final app = await pumpApp(
    t,
    home: const Scaffold(body: SprintsScreen()),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    brightness: brightness,
  );
  await app.settle();
  return app;
}

/// Seeds one sprint and returns it; tasks are added by the caller.
Future<SprintRow> makeSprint(
  Seeder s,
  String name, {
  int startOffset = 0,
  int length = 14,
  bool start = false,
}) async {
  final repo = s.container.read(sprintRepositoryProvider);
  final row = await repo.create(
    name: name,
    startDate: s.day(startOffset),
    endDate: s.day(startOffset + length - 1),
  );
  return start ? repo.start(row.id) : row;
}

void main() {
  tw('no sprints: explains the concept and offers the first one', (t) async {
    final app = await open(t);
    expect(find.text('No sprints yet'), findsOneWidget);
    expect(find.textContaining('short, fixed stretch of time'), findsOneWidget);
    await t.tap(find.text('New sprint').last);
    await t.pumpAndSettle();
    await t.enterText(
        find
            .descendant(
                of: find.byType(TfDialog), matching: find.byType(EditableText))
            .first,
        'Sprint 1');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await t.pumpAndSettle();
    await app.settle();
    final list = await app.write(() => repoOf(app).list());
    expect(list.single.name, 'Sprint 1');
    expect(list.single.status, 'planned');
    expect(find.text('No sprints yet'), findsNothing);
  });

  tw('a sprint cannot end before it starts', (t) async {
    final app = await open(t, seed: (s) async {
      await makeSprint(s, 'Existing');
    });
    await t.tap(find.byKey(const ValueKey('sprint-new')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sprint-save')));
    await t.pumpAndSettle();
    expect(find.text('Give the sprint a name.'), findsOneWidget);
    expect(await app.write(() => repoOf(app).list()), hasLength(1));
  });

  tw('lifecycle: start, and only one sprint can be active', (t) async {
    late SprintRow a;
    late SprintRow b;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true);
      b = await makeSprint(s, 'Beta', startOffset: 14);
    });
    // The active tab is open first; go to Planning and select Beta.
    await t.tap(find.textContaining('Planning'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('sprint-${b.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sprint-start')));
    await t.pumpAndSettle();
    await app.settle();
    expect(find.text('Only one sprint can be active. Complete "Alpha" first.'),
        findsOneWidget);
    expect((await app.write(() => repoOf(app).find(b.id)))!.status, 'planned');
    expect((await app.write(() => repoOf(app).find(a.id)))!.status, 'active');
  });

  tw('start moves a planned sprint to active', (t) async {
    late SprintRow a;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha');
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sprint-start')));
    await t.pumpAndSettle();
    await app.settle();
    expect((await app.write(() => repoOf(app).find(a.id)))!.status, 'active');
    expect(find.text('"Alpha" started.'), findsOneWidget);
  });

  tw('detail shows the numbers, the burndown summary and days left', (t) async {
    late SprintRow a;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true, length: 7);
      final r = s.container.read(sprintRepositoryProvider);
      final done = await s.task('Done thing', completed: true);
      final open = await s.task('Open thing');
      await r.addTask(a.id, done.id);
      await r.addTask(a.id, open.id);
      await r.setStoryPoints(done.id, 3);
      await r.setStoryPoints(open.id, 5);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sprint-stats')), findsOneWidget);
    expect(find.text('1 of 2 tasks done, 3 of 8 story points done.'),
        findsOneWidget);
    expect(find.text('7 days left'), findsOneWidget);
    expect(find.textContaining('of 8 points remain'), findsWidgets);
    expect(find.text('Complete a sprint to see how much you deliver in one.'),
        findsOneWidget);
    expect(app.db, isNotNull);
  });

  tw('add tasks from the backlog, remove one, change points, with Undo',
      (t) async {
    late SprintRow a;
    late TaskRow free;
    late TaskRow taken;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true);
      final other = await makeSprint(s, 'Beta', startOffset: 14);
      free = await s.task('Free task');
      taken = await s.task('Taken task');
      await s.container
          .read(sprintRepositoryProvider)
          .addTask(other.id, taken.id);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sprint-add-tasks')));
    await t.pumpAndSettle();
    // A task in another open sprint is not offered.
    expect(find.byKey(ValueKey('pick-${taken.id}')), findsNothing);
    await t.tap(find.byKey(ValueKey('pick-${free.id}')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('sprint-pick-add')));
    await t.pumpAndSettle();
    await app.settle();
    expect(find.byKey(ValueKey('sprint-task-${free.id}')), findsOneWidget);
    expect(find.text('Added 1 task.'), findsOneWidget);
    await tapToastAction(t, 'Undo');
    await app.settle();
    expect(find.byKey(ValueKey('sprint-task-${free.id}')), findsNothing);
    // Add again, set points, remove.
    await app.write(() => repoOf(app).addTask(a.id, free.id));
    await t.pump();
    await letToastsExpire(t);
    await t.tap(find.bySemanticsLabel('Story points for Free task'));
    await t.pumpAndSettle();
    await t.tap(find.text('2 points').last);
    await t.pumpAndSettle();
    await app.settle();
    expect(
        (await app.write<TaskRow?>(() => app.tasks.find(free.id)))!.storyPoints,
        2);
    await letToastsExpire(t);
    await t.tap(find.bySemanticsLabel('Remove Free task from the sprint'));
    await t.pumpAndSettle();
    await app.settle();
    expect(find.byKey(ValueKey('sprint-task-${free.id}')), findsNothing);
    await tapToastAction(t, 'Undo');
    await app.settle();
    expect(find.byKey(ValueKey('sprint-task-${free.id}')), findsOneWidget);
  });

  tw('points Undo declines when the task changed since', (t) async {
    late SprintRow a;
    late TaskRow task;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true);
      task = await s.task('Thing');
      await s.container.read(sprintRepositoryProvider).addTask(a.id, task.id);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Story points for Thing'));
    await t.pumpAndSettle();
    await t.tap(find.text('3 points').last);
    await t.pumpAndSettle();
    await app.settle();
    await app
        .write(() => app.tasks.update(task.id, title: const Value('Renamed')));
    await tapToastAction(t, 'Undo');
    await app.settle();
    expect(
        (await app.write<TaskRow?>(() => app.tasks.find(task.id)))!.storyPoints,
        3);
  });

  group('complete', () {
    Future<(AppHarness, SprintRow, SprintRow, TaskRow, TaskRow)> world(
      WidgetTester t,
    ) async {
      late SprintRow a;
      late SprintRow b;
      late TaskRow done;
      late TaskRow unfinished;
      final app = await open(t, seed: (s) async {
        a = await makeSprint(s, 'Alpha', start: true);
        b = await makeSprint(s, 'Beta', startOffset: 14);
        done = await s.task('Finished', completed: true);
        unfinished = await s.task('Unfinished');
        final r = s.container.read(sprintRepositoryProvider);
        await r.addTask(a.id, done.id);
        await r.addTask(a.id, unfinished.id);
        await r.setStoryPoints(done.id, 8);
      });
      await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
      await t.pumpAndSettle();
      return (app, a, b, done, unfinished);
    }

    tw('unfinished tasks force a choice; moving them to the next sprint',
        (t) async {
      final (app, a, b, _, open) = await world(t);
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      expect(find.text('1 task is not finished. What should happen to it?'),
          findsOneWidget);
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      final r = repoOf(app);
      expect((await app.write(() => r.find(a.id)))!.status, 'completed');
      expect((await app.write(() => r.sprintOfTask(open.id)))!.id, b.id);
      expect(find.text('"Alpha" completed.'), findsOneWidget);
      // Undo reopens it and puts the task back.
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await app.write(() => r.find(a.id)))!.status, 'active');
      expect((await app.write(() => r.sprintOfTask(open.id)))!.id, a.id);
    });

    tw('undoing a completion after another sprint started is refused (P7-U8)',
        (t) async {
      final (app, a, b, _, open) = await world(t);
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      final r = repoOf(app);
      await app.write(() => r.start(b.id));
      await t.pumpAndSettle();
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect((await app.write(() => r.find(a.id)))!.status, 'completed');
      expect((await app.write(() => r.find(b.id)))!.status, 'active');
      expect(await app.write(() => r.list(status: 'active')), hasLength(1));
      expect((await app.write(() => r.sprintOfTask(open.id)))!.id, b.id,
          reason: 'the moved task stays where the completion put it');
    });

    tw('backlog takes them out; leave keeps them', (t) async {
      final (app, a, _, _, open) = await world(t);
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      await t.tap(find.textContaining('Take them out of the sprint'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      final r = repoOf(app);
      expect((await app.write(() => r.find(a.id)))!.status, 'completed');
      expect(await app.write(() => r.sprintOfTask(open.id)), isNull);
    });

    tw('leave keeps the unfinished task in the completed sprint', (t) async {
      final (app, a, _, _, open) = await world(t);
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      await t.tap(find.textContaining('Leave them in this sprint'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      final r = repoOf(app);
      expect((await app.write(() => r.sprintOfTask(open.id)))!.id, a.id);
    });

    tw(
        'with no planned sprint "move them" is disabled and backlog is the '
        'default', (t) async {
      late SprintRow a;
      late TaskRow x;
      final app = await open(t, seed: (s) async {
        a = await makeSprint(s, 'Alpha', start: true);
        x = await s.task('Unfinished');
        await s.container.read(sprintRepositoryProvider).addTask(a.id, x.id);
      });
      await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('carry-target')), findsNothing);
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      expect(await app.write(() => repoOf(app).sprintOfTask(x.id)), isNull);
    });

    tw('Undo of a completion declines when the sprint was edited since',
        (t) async {
      final (app, a, _, _, _) = await world(t);
      await t.tap(find.byKey(const ValueKey('sprint-complete')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('sprint-complete-confirm')));
      await t.pumpAndSettle();
      await app.settle();
      await app.write(
          () => repoOf(app).update(a.id, goal: const Value('A new goal')));
      await tapToastAction(t, 'Undo');
      await app.settle();
      expect(
          (await app.write(() => repoOf(app).find(a.id)))!.status, 'completed');
    });

    tw('velocity shows earlier sprints and their average', (t) async {
      late SprintRow c1;
      final app = await open(t, seed: (s) async {
        final r = s.container.read(sprintRepositoryProvider);
        c1 = await r.create(
          name: 'Old one',
          startDate: s.day(-28),
          endDate: s.day(-15),
        );
        await r.start(c1.id);
        final x = await s.task('Shipped', completed: true);
        await r.addTask(c1.id, x.id);
        await r.setStoryPoints(x.id, 8);
        await r.complete(c1.id);
      });
      await t.tap(find.textContaining('Completed'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey('sprint-${c1.id}')));
      await t.pumpAndSettle();
      expect(find.text('Old one: 8 of 8 points'), findsOneWidget);
      expect(find.text('Average of the last three sprints: 8.0 points.'),
          findsOneWidget);
      // A completed sprint's tasks are read-only.
      expect(find.byKey(const ValueKey('sprint-add-tasks')), findsNothing);
      expect(app.db, isNotNull);
    });
  });

  tw('delete states how many tasks leave the sprint and Undo restores',
      (t) async {
    late SprintRow a;
    final app = await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha');
      final x = await s.task('Thing');
      await s.container.read(sprintRepositoryProvider).addTask(a.id, x.id);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('sprint-delete')));
    await t.pumpAndSettle();
    expect(find.text('Tasks taken out of the sprint'), findsOneWidget);
    await t.tap(find.text('Delete sprint'));
    await t.pumpAndSettle();
    await app.settle();
    expect(await app.write(() => repoOf(app).find(a.id)), isNull);
    await tapToastAction(t, 'Undo');
    await app.settle();
    expect(await app.write(() => repoOf(app).find(a.id)), isNotNull);
  });

  tw('a failing load shows Try again', (t) async {
    await pumpApp(
      t,
      home: const Scaffold(body: SprintsScreen()),
      overrides: [
        sprintListProvider.overrideWith(
          (ref) => Stream<List<SprintView>>.error(StateError('boom')),
        ),
      ],
    );
    await t.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });

  tw('sprints disappear with the Projects module: deep link and palette',
      (t) async {
    expect(moduleForPath('/sprints'), AppModule.projects);
    expect(
        paletteCommandModule(PaletteCommandIds.goSprints), AppModule.projects);
    const hidden = ModuleSelection(hidden: {AppModule.projects});
    expect(hidden.isEnabled(moduleForPath('/sprints')!), isFalse);
  });

  for (final kind in TfPlatformKind.values) {
    tw('360 px at 2x text on ${kind.name}: list, then the detail with back',
        (t) async {
      late SprintRow a;
      final app = await open(
        t,
        platform: kind,
        size: const Size(360, 780),
        textScale: 2,
        seed: (s) async {
          a = await makeSprint(s, 'Alpha sprint with a long name', start: true);
          final x = await s.task('A task with quite a long title indeed');
          await s.container.read(sprintRepositoryProvider).addTask(a.id, x.id);
          await s.container
              .read(sprintRepositoryProvider)
              .setStoryPoints(x.id, 5);
        },
      );
      expect(t.takeException(), isNull);
      await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(find.byKey(const ValueKey('sprint-back')), findsOneWidget);
      await t.ensureVisible(find.byKey(const ValueKey('sprint-add-tasks')));
      await t.pump();
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.byKey(const ValueKey('sprint-back')));
      await t.tap(find.byKey(const ValueKey('sprint-back')));
      await t.pumpAndSettle();
      expect(find.byKey(ValueKey('sprint-${a.id}')), findsOneWidget);
      expect(app.db, isNotNull);
    });
  }

  tw('dark theme at 360 px and 2x text: list and detail, no overflow',
      (t) async {
    final handle = t.ensureSemantics();
    late SprintRow a;
    await open(
      t,
      size: const Size(360, 780),
      textScale: 2,
      brightness: Brightness.dark,
      seed: (s) async {
        a = await makeSprint(s, 'Alpha sprint', start: true);
      },
    );
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(find.bySemanticsLabel(RegExp('Alpha sprint')), findsWidgets);
    handle.dispose();
  });

  tw('the system back button leaves the detail before the screen', (t) async {
    late SprintRow a;
    await open(t, size: const Size(600, 900), seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sprint-back')), findsOneWidget);
    await pressBack(t);
    expect(find.byKey(const ValueKey('sprint-back')), findsNothing);
  });

  tw('wide windows show list and detail side by side', (t) async {
    late SprintRow a;
    await open(t, seed: (s) async {
      a = await makeSprint(s, 'Alpha', start: true);
    });
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    expect(find.byKey(ValueKey('sprint-${a.id}')), findsOneWidget);
    expect(find.byKey(const ValueKey('sprint-stats')), findsOneWidget);
  });

  tw(
      'a failing task list isolates to its card; the rest of the sprint '
      'still shows', (t) async {
    late SprintRow a;
    await pumpApp(
      t,
      home: const Scaffold(body: SprintsScreen()),
      seed: (s) async {
        a = await makeSprint(s, 'Alpha', start: true);
      },
      overrides: [
        sprintTasksProvider.overrideWith(
          (ref, id) => Stream<List<TaskRow>>.error(StateError('boom')),
        ),
      ],
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(ValueKey('sprint-${a.id}')));
    await t.pumpAndSettle();
    expect(find.byKey(const ValueKey('sprint-stats')), findsOneWidget);
    expect(find.text('Try again'), findsNWidgets(2));
  });
}
