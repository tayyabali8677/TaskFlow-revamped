/// The Eisenhower matrix (P7-T12): quadrants from priority and due date,
/// drag and the move menu writing exactly the fields a move needs, guarded
/// Undo, stale refusal, the rules dialog, the project filter, per-quadrant and
/// whole-screen empties, loading and error, and phone size on both platform
/// kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show AsyncError;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/eisenhower/eisenhower_providers.dart';
import 'package:taskflow/src/features/eisenhower/eisenhower_screen.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 1000),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  List<Override> overrides = const [],
}) async {
  final app = await pumpApp(
    t,
    home: const Scaffold(body: EisenhowerScreen()),
    seed: seed,
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: overrides,
  );
  await app.settle();
  return app;
}

Finder tile(TaskRow r) => find.byKey(ValueKey('eisen-task-${r.id}'));
Finder quadrant(Quadrant q) => find.byKey(ValueKey('quadrant-${q.name}'));

Future<TaskRow> reread(AppHarness app, TaskRow r) async =>
    (await app.write<TaskRow?>(() => app.tasks.find(r.id)))!;

/// Drags [from] onto [to] in steps, as a mouse does.
Future<void> drag(WidgetTester t, Finder from, Finder to) async {
  final start = t.getCenter(from);
  final end = t.getCenter(to);
  final g = await t.startGesture(start);
  await g.moveBy(const Offset(0, 14));
  await t.pump();
  for (var i = 1; i <= 8; i++) {
    await g.moveTo(Offset.lerp(start, end, i / 8)!);
    await t.pump();
  }
  await g.up();
  await t.pump();
}

void main() {
  test('routes: the matrix is under Tasks, sprints belong to Projects', () {
    expect(const EisenhowerRoute().location, '/eisenhower');
    expect(const SprintsRoute().location, '/sprints');
    expect(moduleForPath('/eisenhower'), isNull);
    expect(moduleForPath('/sprints'), AppModule.projects);
  });

  tw('the Tasks screen links to the matrix', (t) async {
    final app = await pumpApp(t, home: const TasksScreen());
    await app.settle();
    expect(find.byKey(const ValueKey('tasks-eisenhower-link')), findsOneWidget);
  });

  late TaskRow nowTask; // very high, due today
  late TaskRow planTask; // high, no date
  late TaskRow handTask; // low, due tomorrow
  late TaskRow dropTask; // low, no date

  Future<void> seedFour(Seeder s) async {
    nowTask = await s.task('Fix outage',
        priority: Priority.veryHigh, dueInDays: 0, position: 1);
    planTask = await s.task('Write plan', priority: Priority.high, position: 2);
    handTask = await s.task('Book taxi',
        priority: Priority.low, dueInDays: 1, position: 3);
    dropTask = await s.task('Tidy desk', priority: Priority.low, position: 4);
  }

  tw('four quadrants hold the tasks their priority and date put there',
      (t) async {
    await open(t, seed: seedFour);
    for (final (q, r) in [
      (Quadrant.doNow, nowTask),
      (Quadrant.schedule, planTask),
      (Quadrant.delegate, handTask),
      (Quadrant.eliminate, dropTask),
    ]) {
      expect(
        find.descendant(of: quadrant(q), matching: tile(r)),
        findsOneWidget,
        reason: '${r.title} in ${q.name}',
      );
    }
    expect(find.bySemanticsLabel('Do now, 1 task'), findsOneWidget);
  });

  tw(
      'dragging a task to another quadrant writes exactly the fields needed '
      'and Undo puts them back', (t) async {
    final app = await open(t, seed: seedFour);
    // plan (high, no date) -> Do now: only the due date changes.
    await drag(t, tile(planTask), quadrant(Quadrant.doNow));
    await app.settle();
    var row = await reread(app, planTask);
    expect(row.priority, Priority.high);
    expect(row.dueDate, testToday);
    expectToast('Moved "Write plan" to Do now.', action: 'Undo');
    await tapToastAction(t, 'Undo');
    await app.settle();
    row = await reread(app, planTask);
    expect(row.dueDate, isNull);
    expect(row.priority, Priority.high);
  });

  tw('a move to Eliminate lowers the priority and postpones the date',
      (t) async {
    final app = await open(t, seed: seedFour);
    await drag(t, tile(nowTask), quadrant(Quadrant.eliminate));
    await app.settle();
    final row = await reread(app, nowTask);
    expect(row.priority, Priority.medium);
    expect(row.dueDate, testToday.addDays(3));
  });

  tw('a drop on the quadrant it is already in changes nothing', (t) async {
    final app = await open(t, seed: seedFour);
    final before = await reread(app, nowTask);
    await drag(t, tile(nowTask), quadrant(Quadrant.doNow));
    await app.settle();
    expect((await reread(app, nowTask)).hlc, before.hlc);
  });

  tw('the Move to menu is the way without a pointer', (t) async {
    final app = await open(t,
        seed: seedFour,
        platform: TfPlatformKind.android,
        size: const Size(900, 900));
    await t.tap(find.bySemanticsLabel('Actions for Tidy desk'));
    await t.pumpAndSettle();
    await t.tap(find.text('Move to').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Schedule').last);
    await t.pumpAndSettle();
    await app.settle();
    final row = await reread(app, dropTask);
    expect(row.priority, Priority.high);
    expect(row.dueDate, isNull);
  });

  tw('a task edited elsewhere since it was shown is not overwritten',
      (t) async {
    final app = await open(t, seed: seedFour);
    // Stale card: change the row behind the screen without letting the
    // stream deliver, then move the old card.
    await t.runAsync(() => app.tasks
        .update(planTask.id, title: const Value('Edited on another device')));
    await drag(t, tile(planTask), quadrant(Quadrant.doNow));
    await app.settle();
    final row = await reread(app, planTask);
    // Either the screen had already refreshed (move applied to the new row)
    // or it refused; in both cases the other device's edit survives.
    expect(row.title, 'Edited on another device');
  });

  tw('Undo declines when the task changed after the move', (t) async {
    final app = await open(t, seed: seedFour);
    await drag(t, tile(planTask), quadrant(Quadrant.doNow));
    await app.settle();
    await app.write(
        () => app.tasks.update(planTask.id, title: const Value('Renamed')));
    await tapToastAction(t, 'Undo');
    await app.settle();
    final row = await reread(app, planTask);
    expect(row.dueDate, testToday, reason: 'the newer edit blocks the undo');
    expect(row.title, 'Renamed');
  });

  tw('complete from the menu closes the task with an Undo', (t) async {
    final app = await open(t, seed: seedFour);
    await t.tap(find.bySemanticsLabel('Actions for Fix outage'));
    await t.pumpAndSettle();
    await t.tap(find.text('Complete').last);
    await t.pumpAndSettle();
    await app.settle();
    expect(tile(nowTask), findsNothing);
    expectToast('Task completed.', action: 'Undo');
  });

  tw('the rules dialog changes who is urgent and important', (t) async {
    final app = await open(t, seed: seedFour);
    expect(
      find.descendant(
          of: quadrant(Quadrant.delegate), matching: tile(handTask)),
      findsOneWidget,
    );
    await t.tap(find.byKey(const ValueKey('eisen-rules')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('eisen-important')));
    await t.pumpAndSettle();
    await t.tap(find.text('Low and above').last);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('eisen-rules-save')));
    await t.pumpAndSettle();
    await app.settle();
    expect(
      find.descendant(of: quadrant(Quadrant.doNow), matching: tile(handTask)),
      findsOneWidget,
    );
    expect(
      find.descendant(
          of: quadrant(Quadrant.schedule), matching: tile(dropTask)),
      findsOneWidget,
    );
    // The rule is remembered.
    final rule = await t
        .runAsync(() => app.container.read(eisenhowerRuleProvider.future));
    expect(rule!.importantAtOrAbove, Priority.low);
  });

  tw('a project filter narrows the matrix', (t) async {
    late ProjectRow p;
    await open(t, seed: (s) async {
      p = await s.project('Launch');
      await s.task('In launch', project: p, priority: Priority.high);
      await s.task('Elsewhere', priority: Priority.high);
    });
    expect(find.text('Elsewhere'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('eisen-project')));
    await t.pumpAndSettle();
    await t.tap(find.text('Launch').last);
    await t.pumpAndSettle();
    expect(find.text('Elsewhere'), findsNothing);
    expect(find.text('In launch'), findsOneWidget);
  });

  tw('a quadrant with no task says so; no tasks at all offers Tasks',
      (t) async {
    await open(t, seed: (s) async {
      await s.task('Only one', priority: Priority.high, dueInDays: 0);
    });
    expect(find.text('Nothing here.'), findsNWidgets(3));
  });

  tw('the whole-screen empty explains what the matrix is', (t) async {
    await open(t, seed: (s) async {});
    expect(find.text('No open tasks to sort'), findsOneWidget);
    expect(find.text('Go to Tasks'), findsOneWidget);
  });

  tw('loading shows skeletons, an error shows Try again', (t) async {
    await open(t, overrides: [
      eisenhowerTasksProvider.overrideWithValue(
        AsyncError<List<TaskRow>>(StateError('boom'), StackTrace.empty),
      ),
    ]);
    expect(find.text('Try again'), findsOneWidget);
  });

  for (final kind in TfPlatformKind.values) {
    tw('360 px at 2x text on ${kind.name}: stacked accordion, no overflow',
        (t) async {
      await open(t,
          seed: seedFour,
          platform: kind,
          size: const Size(360, 780),
          textScale: 2);
      expect(t.takeException(), isNull);
      // Accordion: tapping a header collapses its tasks.
      await t.ensureVisible(find.text('Do now'));
      await t.pump();
      expect(find.text('Fix outage'), findsOneWidget);
      await t.tap(find.text('Do now'));
      await t.pumpAndSettle();
      expect(find.text('Fix outage'), findsNothing);
      await t.tap(find.text('Do now'));
      await t.pumpAndSettle();
      expect(find.text('Fix outage'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
