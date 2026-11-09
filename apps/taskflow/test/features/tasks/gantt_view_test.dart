/// The Timeline mode of the Tasks workspace and the roadmap (P7-T09): bars
/// from the dates, drag and keyboard rescheduling through guarded writes with
/// Undo, a failed or stale write that leaves the bar where it was, the
/// touch route (the label sheet), grouping, culling, states and the phone
/// layout on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/canvas_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/roadmap/roadmap_screen.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

GoRouter _router(String start) => GoRouter(
      initialLocation: start,
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
          ],
        ),
        GoRoute(
          path: '/roadmap',
          builder: (_, __) => const Scaffold(body: RoadmapScreen()),
        ),
      ],
    );

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      // Unmount so no live stream or timer outlives the test.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

Future<AppHarness> open(
  WidgetTester tester, {
  Future<void> Function(Seeder seed)? seed,
  String start = '/roadmap',
  Size size = const Size(1280, 800),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
}) async {
  final app = await pumpApp(
    tester,
    router: _router(start),
    seed: seed ?? (s) async => s.world(),
    size: size,
    platform: platform,
    textScale: textScale,
  );
  await app.settle();
  if (start == '/tasks') {
    await tester.ensureVisible(find.text('Timeline'));
    await tester.pump();
    await tester.tap(find.text('Timeline'));
    await tester.pump();
    await app.settle();
    await tester.tap(find.descendant(
      of: find.byType(TfTabs),
      matching: find.textContaining('All'),
    ));
    await tester.pump();
    await app.settle();
  }
  return app;
}

Finder bar(TaskRow t) => find.byKey(ValueKey('gantt-bar-${t.id}'));

Future<TaskRow> dated(
  AppHarness app,
  String title, {
  int? start,
  int? due,
  String? projectId,
}) =>
    app.write(() => app.tasks.create(
          title: title,
          projectId: projectId,
          startDate: start == null ? null : testToday.addDays(start),
          dueDate: due == null ? null : testToday.addDays(due),
        ));

Future<TaskRow> fresh(AppHarness app, TaskRow t) async =>
    (await app.write<TaskRow?>(() => app.tasks.find(t.id)))!;

/// Drags the bar body by [dx] pixels in small steps; [before] runs just before
/// the pointer is released.
Future<void> dragBar(
  WidgetTester tester,
  Finder bar,
  double dx, {
  Future<void> Function()? before,
}) async {
  final g = await tester.startGesture(tester.getCenter(bar));
  await g.moveBy(Offset(dx.sign * 20, 0));
  await tester.pump();
  const steps = 6;
  for (var i = 1; i <= steps; i++) {
    await g.moveBy(Offset((dx - dx.sign * 20) / steps, 0));
    await tester.pump();
  }
  await before?.call();
  await g.up();
  await tester.pump();
}

int countBars() => find
    .byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('gantt-bar-'))
    .evaluate()
    .length;

void main() {
  group('the roadmap', () {
    tw('groups bars by project and collapses a group', (tester) async {
      final app = await open(tester);
      expect(find.text('Roadmap'), findsWidgets);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Plant tulips'), findsOneWidget);
      // Collapse the Launch group: its tasks leave the chart.
      await tester.tap(find.text('Launch'));
      await tester.pump();
      await app.settle();
      expect(find.text('Send invoice'), findsNothing);
      expect(find.text('Plant tulips'), findsOneWidget);
      await tester.tap(find.text('Launch'));
      await tester.pump();
      expect(find.text('Send invoice'), findsOneWidget);
      await app.dispose();
    });

    tw('says so when no task has a date', (tester) async {
      final app = await open(tester, seed: (s) async {
        await s.task('No date');
      });
      expect(find.text('No dated tasks to plot'), findsOneWidget);
      await app.dispose();
    });

    tw('only the rows on screen are built, 500 bars', (tester) async {
      final app = await open(tester, seed: (s) async {
        for (var i = 0; i < 500; i++) {
          await s.container.read(taskRepositoryProvider).create(
                title: 'Bulk $i',
                dueDate: s.day(i % 60),
              );
        }
      });
      expect(countBars(), greaterThan(5));
      expect(countBars(), lessThan(60));
      await tester.drag(
        find.byType(SingleChildScrollView).last,
        const Offset(0, -2000),
      );
      await tester.pump();
      expect(countBars(), lessThan(60));
      await app.dispose();
    });

    tw('a dependency draws and the critical path can be switched on',
        (tester) async {
      final handle = tester.ensureSemantics();
      final app = await open(tester, seed: (s) async {});
      final a = await dated(app, 'Design', start: 0, due: 3);
      final b = await dated(app, 'Build', start: 4, due: 9);
      await app.write(
        () => app.container
            .read(taskRelationRepositoryProvider)
            .add(b.id, a.id, 'blocked_by'),
      );
      await app.settle();
      await tester.tap(find.byKey(const ValueKey('gantt-critical')));
      await tester.pump();
      await app.settle();
      expect(
        find.bySemanticsLabel(RegExp('^Build, .* to .*')),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(bar(b)).value,
        'On the critical path',
      );
      expect(tester.getSemantics(bar(a)).value, 'On the critical path');
      handle.dispose();
      await app.dispose();
    });
  });

  group('rescheduling', () {
    tw('dragging a bar moves both dates; Undo puts them back', (tester) async {
      final app = await open(tester, seed: (s) async {});
      final t = await dated(app, 'Plan', start: 2, due: 5);
      await app.settle();
      await dragBar(tester, bar(t), 36); // 18 px a day at week scale
      await app.settle();
      var now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(4));
      expect(now.dueDate, testToday.addDays(7));
      expectToast('Rescheduled Plan', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await app.settle();
      now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(2));
      expect(now.dueDate, testToday.addDays(5));
      await app.dispose();
    });

    tw('arrow keys move by a day, shift stretches the end, alt the start',
        (tester) async {
      final app = await open(tester, seed: (s) async {});
      final t = await dated(app, 'Plan', start: 2, due: 5);
      await app.settle();
      await dragBar(tester, bar(t), 20); // +1 day and focus the bar
      await app.settle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await app.settle();
      var now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(4));
      expect(now.dueDate, testToday.addDays(7));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await app.settle();
      now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(4));
      expect(now.dueDate, testToday.addDays(8));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await app.settle();
      now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(3));
      expect(now.dueDate, testToday.addDays(8));
      await app.dispose();
    });

    tw('a task edited elsewhere is not overwritten: nothing moves, a message',
        (tester) async {
      final app = await open(tester, seed: (s) async {});
      final t = await dated(app, 'Plan', start: 2, due: 5);
      await app.settle();
      await dragBar(
        tester,
        bar(t),
        72,
        before: () => app.write(
          () => app.tasks.update(t.id, title: const Value('Plan v2')),
        ),
      );
      await app.settle();
      final now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(2));
      expect(now.dueDate, testToday.addDays(5));
      expect(now.title, 'Plan v2');
      expect(
        find.text('Plan v2 was changed somewhere else. Nothing was moved.'),
        findsOneWidget,
      );
      await app.dispose();
    });

    tw('a failed write leaves the bar where it was and says so',
        (tester) async {
      final app = await open(tester, seed: (s) async {});
      final t = await dated(app, 'Plan', start: 2, due: 5);
      await app.settle();
      // The write fails as a full disk would.
      app.tasks.debugBeforeBulkUpdate =
          () async => throw StateError('disk full');
      await dragBar(tester, bar(t), 72);
      await app.settle();
      expect(
        find.text('That change could not be saved. It was put back.'),
        findsOneWidget,
      );
      final now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(2));
      expect(now.dueDate, testToday.addDays(5));
      expect(
        tester.getTopLeft(bar(t)).dx,
        isNotNull,
        reason: 'the bar is still drawn',
      );
      await app.dispose();
    });

    tw('moving a blocked task before its blocker ends warns in the message',
        (tester) async {
      final app = await open(tester, seed: (s) async {});
      final a = await dated(app, 'Design', start: 0, due: 3);
      final b = await dated(app, 'Build', start: 4, due: 6);
      await app.write(
        () => app.container
            .read(taskRelationRepositoryProvider)
            .add(b.id, a.id, 'blocked_by'),
      );
      await app.settle();
      await dragBar(tester, bar(b), -54); // three days earlier
      await app.settle();
      expect(
        find.text('Rescheduled Build. It now overlaps Design, which it '
            'depends on.'),
        findsOneWidget,
      );
      expect((await fresh(app, b)).startDate, testToday.addDays(1));
      await app.dispose();
    });

    tw('the label opens the sheet: dates change without dragging',
        (tester) async {
      final app = await open(
        tester,
        seed: (s) async {},
        size: const Size(360, 740),
        platform: TfPlatformKind.android,
      );
      final t = await dated(app, 'Plan', start: 2, due: 5);
      await app.settle();
      await tester.tap(find.byKey(ValueKey('gantt-label-${t.id}')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Reschedule Plan'), findsOneWidget);
      expect(find.byKey(const ValueKey('gantt-field-start')), findsOneWidget);
      expect(find.byKey(const ValueKey('gantt-field-due')), findsOneWidget);
      expect(find.byKey(const ValueKey('gantt-open-task')), findsOneWidget);
      // Nothing changed: saving writes nothing and the sheet closes.
      await tester.tap(find.byKey(const ValueKey('gantt-save')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      final now = await fresh(app, t);
      expect(now.startDate, testToday.addDays(2));
      expect(now.dueDate, testToday.addDays(5));
      await app.dispose();
    });
  });

  group('the Timeline mode of the Tasks screen', () {
    tw('shows the dated tasks as bars and keeps the smart view tabs',
        (tester) async {
      final app = await open(tester, start: '/tasks');
      expect(find.byKey(const ValueKey('task-timeline')), findsOneWidget);
      expect(find.text('Send invoice'), findsOneWidget);
      expect(find.text('Call the bank'), findsNothing,
          reason: 'a task without a date has no bar');
      expect(find.byType(TfTabs), findsOneWidget);
      await app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: 360 px wide at 2x text, no overflow',
          (tester) async {
        final app = await open(
          tester,
          start: '/tasks',
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('task-timeline')), findsOneWidget);
        expect(find.text('Send invoice'), findsOneWidget);
        await app.dispose();
      });
    }

    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: the roadmap at 360 px and 2x text', (tester) async {
        final app = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.text('Roadmap'), findsWidgets);
        expect(find.text('Send invoice'), findsOneWidget);
        await app.dispose();
      });
    }
  });

  test('the roadmap belongs to the Projects module', () {
    expect(moduleForPath('/roadmap'), AppModule.projects);
  });
}
