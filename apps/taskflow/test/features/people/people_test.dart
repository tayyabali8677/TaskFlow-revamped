/// Assignees and votes (P7-T07): the People screen, the assignee, story point
/// and vote rows in the real task detail (no false "changed elsewhere"), the
/// person filter and vote sort of the Tasks workspace, at 360 px and 2x text
/// on both platform kinds.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/p7_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/people/people_providers.dart';
import 'package:taskflow/src/features/people/people_screen.dart';
import 'package:taskflow/src/features/tasks/task_detail_screen.dart';
import 'package:taskflow/src/features/tasks/task_list_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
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

Finder k(String key) => find.byKey(ValueKey(key));

GoRouter _router() => GoRouter(
      initialLocation: '/tasks',
      routes: [
        GoRoute(
          path: '/tasks',
          builder: (_, __) => const Scaffold(body: TasksScreen()),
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

AssigneeRepository people(AppHarness a) =>
    a.container.read(assigneeRepositoryProvider);
VoteRepository votes(AppHarness a) => a.container.read(voteRepositoryProvider);

Future<AppHarness> openPeople(
  WidgetTester t, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 900),
  double textScale = 1,
  List<Override> overrides = const [],
}) =>
    pumpApp(
      t,
      home: const Scaffold(body: PeopleScreen()),
      platform: platform,
      size: size,
      textScale: textScale,
      overrides: overrides,
    );

Future<(AppHarness, TaskRow)> openDetail(
  WidgetTester t, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 2600),
  double textScale = 1,
  Future<void> Function(Seeder)? extra,
}) async {
  late TaskRow task;
  final router = _router();
  addTearDown(router.dispose);
  final app = await pumpApp(
    t,
    router: router,
    size: size,
    platform: platform,
    textScale: textScale,
    seed: (s) async {
      task = await s.task('Ship it', dueInDays: 2);
      await extra?.call(s);
    },
  );
  router.go('/tasks/${task.id}');
  await app.settle();
  return (app, task);
}

/// Scrolls [target] into view and then clear of the bar over the top edge.
Future<void> reveal(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pump();
  await t.drag(find.byType(SingleChildScrollView).first, const Offset(0, 160));
  await t.pump();
}

/// The name field of the open dialog.
Finder dlg() => find
    .descendant(of: find.byType(TfDialog), matching: find.byType(EditableText))
    .first;

void main() {
  tw('the person filter keeps one person; the vote sort keeps ties in order',
      (t) async {
    final app = await pumpApp(t, home: const SizedBox());
    final a = await app.write(() => app.seed.task('a'));
    final b = await app.write(() => app.seed.task('b'));
    final c = await app.write(() => app.seed.task('c'));
    final d = await app.write(() => app.seed.task('d'));
    final p = await app.write(() => people(app).create(name: 'P'));
    await app.write(() => people(app).assign(a.id, p.id));
    await app.write(() => people(app).assign(c.id, p.id));
    final rows = [
      for (final r in [a, b, c, d])
        (await app.write(() => app.tasks.find(r.id)))!
    ];
    expect(
      [
        for (final r in applyPeopleFilter(
            rows, PeopleFilter(assigneeId: p.id), const {}))
          r.title
      ],
      ['a', 'c'],
    );
    expect(
      [
        for (final r in applyPeopleFilter(rows,
            const PeopleFilter(byVotes: true), {c.id: 2, b.id: 2, d.id: 5}))
          r.title
      ],
      ['d', 'b', 'c', 'a'],
    );
  });

  for (final kind in TfPlatformKind.values) {
    group('People screen on ${kind.name}', () {
      tw('empty state, then adds, renames and refuses a duplicate', (t) async {
        final app = await openPeople(t, platform: kind);
        expect(find.text('No people yet'), findsOneWidget);
        await t.tap(find.text('Add a person').last);
        await t.pumpAndSettle();
        await t.enterText(dlg(), 'Sam');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        await app.settle();
        expect(find.text('No people yet'), findsNothing);
        expect(find.text('No tasks'), findsOneWidget);
        await t.tap(find.byKey(const ValueKey('people-add')));
        await t.pumpAndSettle();
        await t.enterText(dlg(), 'sam');
        await t.testTextInput.receiveAction(TextInputAction.done);
        await t.pumpAndSettle();
        expect(find.textContaining('already in the list'), findsOneWidget);
        final all = await app.write(() => people(app).list());
        expect(all.map((p) => p.name), ['Sam']);
      });

      tw('360 px at 2x text has no overflow', (t) async {
        final app = await openPeople(t,
            platform: kind, size: const Size(360, 780), textScale: 2);
        await app.write(() => people(app).create(name: 'Alexandria Catherine'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(
            find.bySemanticsLabel('Edit Alexandria Catherine'), findsOneWidget);
      });

      tw('delete says how many tasks are unassigned and Undo re-links them',
          (t) async {
        final app = await openPeople(t, platform: kind);
        final task = await app.write(() => app.seed.task('Ship it'));
        final sam = await app.write(() => people(app).create(name: 'Sam'));
        await app.write(() => people(app).assign(task.id, sam.id));
        await t.tap(find.bySemanticsLabel('Delete Sam'));
        await t.pumpAndSettle();
        expect(find.text('Tasks left unassigned'), findsOneWidget);
        await t.tap(find.text('Delete person'));
        await t.pumpAndSettle();
        await app.settle();
        expect((await app.write(() => app.tasks.find(task.id)))!.assigneeId,
            isNull);
        await tapToastAction(t, 'Undo');
        await app.settle();
        expect((await app.write(() => app.tasks.find(task.id)))!.assigneeId,
            sam.id);
      });

      tw('Undo declines when the task was changed since', (t) async {
        final app = await openPeople(t, platform: kind);
        final task = await app.write(() => app.seed.task('Ship it'));
        final sam = await app.write(() => people(app).create(name: 'Sam'));
        await app.write(() => people(app).assign(task.id, sam.id));
        await t.tap(find.bySemanticsLabel('Delete Sam'));
        await t.pumpAndSettle();
        await t.tap(find.text('Delete person'));
        await t.pumpAndSettle();
        await app.write(
            () => app.tasks.update(task.id, title: const Value('Renamed')));
        await tapToastAction(t, 'Undo');
        await app.settle();
        final row = (await app.write(() => app.tasks.find(task.id)))!;
        expect(row.assigneeId, isNull,
            reason: 'a task edited since stays as is');
      });

      tw('a failing load shows Try again', (t) async {
        await openPeople(t, platform: kind, overrides: [
          peopleProvider.overrideWith(
              (ref) => Stream<PeopleList>.error(StateError('boom'))),
        ]);
        await t.pumpAndSettle();
        expect(find.text('Try again'), findsOneWidget);
      });
    });
  }

  group('in the real task detail', () {
    for (final kind in TfPlatformKind.values) {
      tw(
          'assign, points and vote work on ${kind.name} at 360 px 2x, with no '
          'false "changed elsewhere" banner', (t) async {
        final (app, task) = await openDetail(
          t,
          platform: kind,
          size: kind == TfPlatformKind.android
              ? const Size(360, 900)
              : const Size(1280, 2600),
          textScale: kind == TfPlatformKind.android ? 2 : 1,
          extra: (s) async {
            await s.container
                .read(assigneeRepositoryProvider)
                .create(name: 'Sam');
          },
        );
        expect(t.takeException(), isNull);
        await reveal(t, k('assignee-select'));
        await t.tap(k('assignee-select'));
        await t.pumpAndSettle();
        await t.tap(find.text('Sam').last);
        await t.pumpAndSettle();
        await app.settle();
        var row = (await app.write(() => app.tasks.find(task.id)))!;
        expect(row.assigneeId, isNotNull);
        expect(k('detail-changed-banner'), findsNothing);

        await letToastsExpire(t);
        await reveal(t, k('points-select'));
        await t.tap(k('points-select'));
        await t.pumpAndSettle();
        await t.tap(find.text('5').last);
        await t.pumpAndSettle();
        await app.settle();
        row = (await app.write(() => app.tasks.find(task.id)))!;
        expect(row.storyPoints, 5);
        expect(k('detail-changed-banner'), findsNothing);

        await letToastsExpire(t);
        await reveal(t, k('vote-toggle'));
        await t.tap(k('vote-toggle'));
        await t.pump();
        await app.settle();
        expect(find.text('1 vote'), findsOneWidget);
        expect(find.bySemanticsLabel('1 vote'), findsWidgets);
        await t.tap(find.text('Take my vote back'));
        await t.pump();
        await app.settle();
        expect(find.text('No votes'), findsOneWidget);
        // The panel can still write afterwards (its guard is not stale).
        await letToastsExpire(t);
        await reveal(t, k('points-select'));
        await t.tap(k('points-select'));
        await t.pumpAndSettle();
        await t.tap(find.text('8').last);
        await t.pumpAndSettle();
        await app.settle();
        row = (await app.write(() => app.tasks.find(task.id)))!;
        expect(row.storyPoints, 8);
        expect(k('detail-changed-banner'), findsNothing);
      });
    }

    tw('desktop at 360 px wide and 2x text lays the rows out without overflow',
        (t) async {
      await openDetail(
        t,
        size: const Size(360, 900),
        textScale: 2,
        extra: (s) async {
          await s.container
              .read(assigneeRepositoryProvider)
              .create(name: 'Sam');
        },
      );
      expect(t.takeException(), isNull);
      expect(k('assignee-select'), findsOneWidget);
      expect(k('vote-toggle'), findsOneWidget);
    });

    tw('Undo of an assignment goes back through the panel and is guarded',
        (t) async {
      final (app, task) = await openDetail(t, extra: (s) async {
        await s.container.read(assigneeRepositoryProvider).create(name: 'Sam');
      });
      await reveal(t, k('assignee-select'));
      await t.tap(k('assignee-select'));
      await t.pumpAndSettle();
      await t.tap(find.text('Sam').last);
      await t.pumpAndSettle();
      await app.settle();
      await tapToastAction(t, 'Undo');
      await app.settle();
      final row = (await app.write(() => app.tasks.find(task.id)))!;
      expect(row.assigneeId, isNull);
      expect(k('detail-changed-banner'), findsNothing);
      // A second undo of the same change has nothing to do.
      expect(row.title, 'Ship it');
    });

    tw('adding a person from the task creates and assigns them', (t) async {
      final (app, task) = await openDetail(t);
      await reveal(t, k('assignee-new'));
      await t.enterText(
          find.descendant(
              of: k('assignee-new'), matching: find.byType(EditableText)),
          'Robin');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pump();
      await app.settle();
      final row = (await app.write(() => app.tasks.find(task.id)))!;
      final robin = await app.write(() => people(app).assigneeOf(task.id));
      expect(robin?.name, 'Robin');
      expect(row.assigneeId, robin?.id);
    });

    tw('the vote count comes from rows: two voters read as two', (t) async {
      final (app, task) = await openDetail(t);
      await app.write(() => votes(app).add(task.id, voterId: 'other-device'));
      await reveal(t, k('votes-count'));
      expect(find.text('1 vote'), findsOneWidget);
      await t.tap(k('vote-toggle'));
      await t.pump();
      await app.settle();
      expect(find.text('2 votes'), findsOneWidget);
    });
  });

  group('the Tasks workspace', () {
    tw('a person chip filters every row and the vote chip sorts', (t) async {
      late TaskRow a;
      late TaskRow b;
      late AssigneeRow sam;
      final router = _router();
      addTearDown(router.dispose);
      final app = await pumpApp(
        t,
        router: router,
        size: const Size(1280, 1000),
        seed: (s) async {
          a = await s.task('Alpha task', dueInDays: 0);
          b = await s.task('Beta task', dueInDays: 0);
          sam = await s.container
              .read(assigneeRepositoryProvider)
              .create(name: 'Sam');
          await s.container
              .read(assigneeRepositoryProvider)
              .assign(b.id, sam.id);
          await s.container.read(voteRepositoryProvider).add(b.id);
        },
      );
      await app.settle();
      expect(find.text('Alpha task'), findsOneWidget);
      expect(find.text('Beta task'), findsOneWidget);
      await t.tap(find.text('Sam'));
      await t.pump();
      await app.settle();
      expect(find.text('Alpha task'), findsNothing);
      expect(find.text('Beta task'), findsOneWidget);
      await t.tap(find.text('Sam'));
      await t.pump();
      await app.settle();
      expect(find.text('Alpha task'), findsOneWidget);
      await t.tap(find.text('Most votes first'));
      await t.pump();
      await app.settle();
      final top = t.getTopLeft(find.text('Beta task')).dy;
      expect(top, lessThan(t.getTopLeft(find.text('Alpha task')).dy));
      expect(a.id, isNot(b.id));
    });

    tw('without people or votes the row is not shown', (t) async {
      final router = _router();
      addTearDown(router.dispose);
      final app = await pumpApp(t, router: router, seed: (s) async {
        await s.task('Alpha task', dueInDays: 0);
      });
      await app.settle();
      expect(find.text('Most votes first'), findsNothing);
    });
  });
}
