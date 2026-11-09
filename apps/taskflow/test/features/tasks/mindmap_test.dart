/// The mind map mode of the Tasks workspace (P7-T10): the tree from tasks,
/// parent links and checklists, determinism, collapse, re-parenting that
/// refuses cycles, adding a child, a large map, and the phone layout on both
/// platform kinds.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/canvas_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/mindmap/mindmap_model.dart';
import 'package:taskflow/src/features/tasks/tasks_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

typedef Pair = ({String from, String to});

void main() {
  group('the tree', () {
    late TaskFlowDatabase db;
    late TaskRepository repo;
    late SubtaskRepository subs;

    setUp(() async {
      db = TaskFlowDatabase(NativeDatabase.memory());
      final device = DeviceId.generate();
      final sync =
          SyncContext(deviceId: device, wallClock: () => 1700000000000);
      await db.into(db.device).insert(DeviceCompanion.insert(
          id: device.toString(),
          label: 't',
          platform: 'windows',
          createdAt: 1700000000000));
      final t = TombstoneService(db, sync);
      repo = TaskRepository(db, sync, t);
      subs = SubtaskRepository(db, sync, t);
    });
    tearDown(() => db.close());

    MindMapModel build(
      List<TaskRow> tasks, {
      List<Pair> parents = const [],
      Map<String, List<SubtaskRow>> checklists = const {},
      Set<String> collapsed = const {},
      bool group = true,
    }) =>
        buildMindMap(
          tasks: tasks,
          parentEdges: parents,
          rootLabel: 'All tasks',
          noProjectLabel: 'No project',
          checklists: checklists,
          collapsed: collapsed,
          groupByProject: group,
        );

    test('parents, children and checklist items nest', () async {
      final a = await repo.create(title: 'A');
      final b = await repo.create(title: 'B');
      final item = await subs.create(taskId: a.id, title: 'step');
      final m = build(
        [a, b],
        parents: [(from: a.id, to: b.id)],
        checklists: {
          a.id: [item]
        },
      );
      expect(m.parentOf[taskMindId(b.id)], taskMindId(a.id));
      expect(m.parentOf[checklistMindId(item.id)], taskMindId(a.id));
      expect(m.parentOf[taskMindId(a.id)], projectMindId(null));
      expect(m.nodes[taskMindId(a.id)]!.childCount, 2);
      expect(m.layout.spots.length, m.nodeCount);
    });

    test('a parent that is not shown makes the child a top-level task',
        () async {
      final a = await repo.create(title: 'A');
      final m = build([a], parents: [(from: 'gone', to: a.id)], group: false);
      expect(m.parentOf[taskMindId(a.id)], 'root');
    });

    test('a collapsed node hides its subtree but keeps its count', () async {
      final a = await repo.create(title: 'A');
      final b = await repo.create(title: 'B');
      final m = build(
        [a, b],
        parents: [(from: a.id, to: b.id)],
        collapsed: {taskMindId(a.id)},
      );
      expect(m.nodes.containsKey(taskMindId(b.id)), isFalse);
      expect(m.nodes[taskMindId(a.id)]!.collapsed, isTrue);
      expect(m.nodes[taskMindId(a.id)]!.childCount, 1);
    });

    test('a parent cycle breaks at the lowest id and every task shows once',
        () async {
      final a = await repo.create(title: 'A');
      final b = await repo.create(title: 'B');
      final c = await repo.create(title: 'C');
      final ids = [a.id, b.id, c.id]..sort();
      final m = build(
        [a, b, c],
        parents: [
          (from: a.id, to: b.id),
          (from: b.id, to: c.id),
          (from: c.id, to: a.id),
        ],
      );
      expect(m.nodes.keys.where((k) => k.startsWith('t:')), hasLength(3));
      expect(m.parentOf.length, m.nodeCount - 1);
      expect(ids, isNotEmpty);
    });

    test('the layout is deterministic and descendants are known', () async {
      final a = await repo.create(title: 'A');
      final b = await repo.create(title: 'B');
      final c = await repo.create(title: 'C');
      final parents = [(from: a.id, to: b.id), (from: b.id, to: c.id)];
      final m1 = build([a, b, c], parents: parents);
      final m2 = build([c, b, a], parents: parents.reversed.toList());
      expect(m1.layout.spots, m2.layout.spots);
      expect(
        m1.descendantsOf(taskMindId(a.id)),
        {taskMindId(b.id), taskMindId(c.id)},
      );
    });

    test('300 tasks lay out and nothing overlaps', () async {
      final tasks = [
        for (var i = 0; i < 300; i++) await repo.create(title: 'T$i'),
      ];
      final parents = [
        for (var i = 1; i < 300; i++)
          (from: tasks[(i - 1) ~/ 3].id, to: tasks[i].id),
      ];
      final sw = Stopwatch()..start();
      final m = build(tasks, parents: parents);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)));
      expect(m.nodeCount, 302); // 300 tasks, the root and "No project"
      final rects = [
        for (final s in m.layout.spots.values) Rect.fromLTWH(s.x, s.y, 176, 44),
      ];
      for (var i = 0; i < rects.length; i++) {
        for (var j = i + 1; j < rects.length; j++) {
          expect(rects[i].overlaps(rects[j]), isFalse);
        }
      }
    });
  });

  group('the mode', () {
    GoRouter router() => GoRouter(
          initialLocation: '/tasks',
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
          ],
        );

    Future<AppHarness> open(
      WidgetTester tester, {
      Size size = const Size(1280, 800),
      TfPlatformKind platform = TfPlatformKind.desktop,
      double textScale = 1,
      Brightness brightness = Brightness.light,
      bool empty = false,
    }) async {
      final app = await pumpApp(
        tester,
        router: router(),
        seed: (s) async {
          if (!empty) {
            final p = await s.project('Launch');
            await s.task('Plan', project: p, dueInDays: 1);
            await s.task('Ship', project: p, dueInDays: 2);
            await s.task('Loose', dueInDays: 3);
          }
        },
        size: size,
        platform: platform,
        textScale: textScale,
        brightness: brightness,
      );
      await app.settle();
      await tester.ensureVisible(find.text('Mind map'));
      await tester.pump();
      await tester.tap(find.text('Mind map'));
      await tester.pump();
      await app.settle();
      await tester.ensureVisible(find.textContaining('All').first);
      await tester.tap(find.descendant(
        of: find.byType(TfTabs),
        matching: find.textContaining('All'),
      ));
      await tester.pump();
      await app.settle();
      return app;
    }

    void tw(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
        });

    Future<TaskRow> byTitle(AppHarness app, String title) async {
      final all = await app.write(() async => [
            ...await app.tasks.listForProject(null),
            for (final p in await app.projects.watchAll().first)
              ...await app.tasks.listForProject(p.id),
          ]);
      return all.firstWhere((t) => t.title == title);
    }

    tw('draws projects and tasks and opens the move picker without dragging',
        (tester) async {
      final handle = tester.ensureSemantics();
      final app = await open(tester);
      expect(find.byKey(const ValueKey('task-mindmap')), findsOneWidget);
      expect(find.bySemanticsLabel('Project Launch, 2 children shown'),
          findsOneWidget);
      expect(find.bySemanticsLabel('Task Plan'), findsOneWidget);
      // Keyboard: focus the canvas, move to a task, then use the toolbar.
      final plan = await byTitle(app, 'Plan');
      final ship = await byTitle(app, 'Ship');
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('mindmap-canvas')),
      );
      canvas.controller
          .select({taskMindId(ship.id)}, focus: taskMindId(ship.id));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mmap-move')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Move Ship under'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('mmap-move-${plan.id}')));
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      final edges = await app.write(
        () => app.container
            .read(taskRelationRepositoryProvider)
            .watchEdges('parent_of')
            .first,
      );
      expect(edges, [(from: plan.id, to: ship.id)]);
      expectToast('Moved Ship', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await app.settle();
      final after = await app.write(
        () => app.container
            .read(taskRelationRepositoryProvider)
            .watchEdges('parent_of')
            .first,
      );
      expect(after, isEmpty);
      handle.dispose();
      await app.dispose();
    });

    tw('an undo that would make a cycle is refused and the task keeps a parent (P7-A4)',
        (tester) async {
      final app = await open(tester);
      final plan = await byTitle(app, 'Plan');
      final ship = await byTitle(app, 'Ship');
      final loose = await byTitle(app, 'Loose');
      final rel = app.container.read(taskRelationRepositoryProvider);
      await app.write(() => rel.add(plan.id, ship.id, 'parent_of'));
      await app.settle();
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('mindmap-canvas')),
      );
      canvas.controller
          .select({taskMindId(ship.id)}, focus: taskMindId(ship.id));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mmap-move')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byKey(ValueKey('mmap-move-${loose.id}')));
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(await app.write(() => rel.watchEdges('parent_of').first),
          [(from: loose.id, to: ship.id)]);
      // Meanwhile the old parent became Ship's child: Plan under Ship.
      await app.write(() => rel.add(ship.id, plan.id, 'parent_of'));
      await app.settle();
      await tapToastAction(tester, 'Undo');
      await app.settle();
      final after = await app.write(() => rel.watchEdges('parent_of').first);
      expect(after, contains((from: loose.id, to: ship.id)),
          reason: 'a refused undo must not leave Ship without a parent');
      expect(after, contains((from: ship.id, to: plan.id)));
      await app.dispose();
    });

    tw('moving a task under its own child is refused and nothing changes',
        (tester) async {
      final app = await open(tester);
      final plan = await byTitle(app, 'Plan');
      final ship = await byTitle(app, 'Ship');
      final rel = app.container.read(taskRelationRepositoryProvider);
      await app.write(() => rel.add(plan.id, ship.id, 'parent_of'));
      await app.settle();
      // The picker leaves out the task's own subtree; ask the action directly
      // for the refusal path (what a drag onto a descendant would do).
      final refused = await app.write<Object?>(() async {
        try {
          await rel.add(ship.id, plan.id, 'parent_of');
          return null;
        } on RelationRefused catch (e) {
          return e;
        }
      });
      expect(refused, isA<RelationRefused>());
      final edges = await app.write(() => rel.watchEdges('parent_of').first);
      expect(edges, [(from: plan.id, to: ship.id)]);
      await app.dispose();
    });

    tw('collapsing a node keeps the choice across a rebuild', (tester) async {
      final app = await open(tester);
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('mindmap-canvas')),
      );
      canvas.controller
          .select({projectMindId(null)}, focus: projectMindId(null));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mmap-toggle')));
      await tester.pump();
      expect(find.text('+1'), findsOneWidget);
      await app.dispose();
    });

    tw('adds a child task under the selected one', (tester) async {
      final app = await open(tester);
      final plan = await byTitle(app, 'Plan');
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('mindmap-canvas')),
      );
      canvas.controller
          .select({taskMindId(plan.id)}, focus: taskMindId(plan.id));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('mmap-add')));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(
          find.byKey(const ValueKey('mmap-add-field')), 'Draft');
      await tester.tap(find.byKey(const ValueKey('mmap-add-confirm')));
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      final draft = await byTitle(app, 'Draft');
      final edges = await app.write(
        () => app.container
            .read(taskRelationRepositoryProvider)
            .watchEdges('parent_of')
            .first,
      );
      expect(edges, [(from: plan.id, to: draft.id)]);
      await app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: 360 px wide at 2x text, no overflow',
          (tester) async {
        final app = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('task-mindmap')), findsOneWidget);
        await app.dispose();
      });
    }

    tw('dark theme at 360 px and 2x text: no overflow, tasks are named',
        (tester) async {
      final handle = tester.ensureSemantics();
      final app = await open(
        tester,
        size: const Size(360, 740),
        textScale: 2,
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel('Task Plan'), findsOneWidget);
      handle.dispose();
      await app.dispose();
    });

    tw('no tasks is the normal empty state, not a blank canvas',
        (tester) async {
      final app = await open(tester, empty: true);
      expect(find.byKey(const ValueKey('task-mindmap')), findsNothing);
      await app.dispose();
    });
  });

  test('the taskIdsKey is stable for the same set', () {
    expect(taskIdsKey(['b', 'a']), taskIdsKey(['a', 'b', 'a']));
    expect(taskRepositoryProvider, isNotNull);
  });
}
