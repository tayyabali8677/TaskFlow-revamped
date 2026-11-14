/// Motion of the task list (TOKENS 17.3 and 17.4, audit finding 8): a row that
/// is inserted fades and rises in, a row that leaves collapses in place for
/// `base`, nothing animates on the first paint or in a long list, and reduced
/// motion removes both.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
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

Future<AppHarness> _open(
  WidgetTester tester, {
  required Future<void> Function(Seeder seed) seed,
  bool reduced = false,
}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: reduced);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  return pumpApp(
    tester,
    router: _router(),
    seed: seed,
    size: const Size(1280, 800),
  );
}

void tw(String name, Future<void> Function(WidgetTester tester) body) =>
    testWidgets(name, (tester) async {
      await body(tester);
      await tester.pump(const Duration(seconds: 12));
    });

Finder _appearOf(String title) => find.ancestor(
      of: find.widgetWithText(TfTaskRow, title),
      matching: find.byType(TfAppear),
    );

Future<void> _few(Seeder s) async {
  await s.task('First', dueInDays: 0);
  await s.task('Second', dueInDays: 0);
  await s.task('Third', dueInDays: 0);
}

void main() {
  tw('the first paint animates no row', (tester) async {
    await _open(tester, seed: _few);
    for (final t in ['First', 'Second', 'Third']) {
      expect(tester.widget<TfAppear>(_appearOf(t)).animate, isFalse);
    }
    expect(find.byType(TfCollapseOut), findsNothing);
  });

  tw('a task that is added fades in, the others do not', (tester) async {
    final app = await _open(tester, seed: _few);
    await app.write(
      () => app.tasks.create(title: 'Brand new', dueDate: testToday),
    );
    expect(tester.widget<TfAppear>(_appearOf('Brand new')).animate, isTrue);
    expect(tester.widget<TfAppear>(_appearOf('First')).animate, isFalse);
    await tester.pumpAndSettle();
    expect(find.text('Brand new'), findsOneWidget);
  });

  tw('a task that leaves collapses in place, then is gone', (tester) async {
    final app = await _open(tester, seed: _few);
    final second = (await app.write(() => app.tasks.listForProject(null)))
        .firstWhere((t) => t.title == 'Second');
    // Not `app.write`: its settle waits out the exit this test looks at.
    await tester.runAsync(() => app.tasks.complete(second.id));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(TfCollapseOut), findsOneWidget);
    expect(find.text('Second'), findsOneWidget, reason: 'still collapsing');
    await tester.pumpAndSettle();
    expect(find.byType(TfCollapseOut), findsNothing);
    expect(find.text('Second'), findsNothing);
  });

  tw('reduced motion: rows appear and leave at once', (tester) async {
    final app = await _open(tester, seed: _few, reduced: true);
    await app.write(
      () => app.tasks.create(title: 'Brand new', dueDate: testToday),
    );
    expect(tester.widget<TfAppear>(_appearOf('Brand new')).animate, isFalse);
    final second = (await app.write(() => app.tasks.listForProject(null)))
        .firstWhere((t) => t.title == 'Second');
    await app.write(() => app.tasks.complete(second.id));
    expect(find.byType(TfCollapseOut), findsNothing);
    expect(find.text('Second'), findsNothing);
  });

  tw('a list over $tfAnimatedListLimit rows animates nothing', (tester) async {
    final app = await _open(tester, seed: (s) async {
      for (var i = 0; i < tfAnimatedListLimit + 5; i++) {
        await s.task('Task $i', dueInDays: 0);
      }
    });
    await app.write(
      () => app.tasks.create(title: 'Brand new', dueDate: testToday),
    );
    final appears = tester.widgetList<TfAppear>(find.byType(TfAppear));
    expect(appears.where((a) => a.animate), isEmpty);
    expect(find.byType(TfCollapseOut), findsNothing);
  });
}
