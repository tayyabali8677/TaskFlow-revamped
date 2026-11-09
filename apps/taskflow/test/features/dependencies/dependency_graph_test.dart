/// The dependency graph (P7-T11): the model (arcs, layers, cycles, critical
/// path) and the screen (empty, cycle warning from stored data, list-based
/// creation that needs no dragging, a refused cycle, Undo, the phone layout).
library;

import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/canvas_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/dependencies/dependency_graph_screen.dart';
import 'package:taskflow/src/features/dependencies/dependency_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

void main() {
  group('the model', () {
    late TaskFlowDatabase db;
    late TaskRepository repo;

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
      repo = TaskRepository(db, sync, TombstoneService(db, sync));
    });
    tearDown(() => db.close());

    test('arcs run from the blocker to the blocked task, in columns', () async {
      final a = await repo.create(title: 'A', estimateMinutes: 480);
      final b = await repo.create(title: 'B', estimateMinutes: 960);
      final c = await repo.create(title: 'C');
      final m = buildDependencyModel(
        tasks: [a, b, c],
        edges: [(from: b.id, to: a.id)],
      );
      expect(m.arcs, [GraphArc(a.id, b.id)]);
      expect(m.nodes.keys.toSet(), {a.id, b.id}, reason: 'C has no link');
      expect(m.layout.layerOf[a.id], 0);
      expect(m.layout.layerOf[b.id], 1);
      expect(m.nodes[a.id]!.blocksCount, 1);
      expect(m.nodes[b.id]!.blockedByCount, 1);
      expect(m.criticalChain, [a.id, b.id]);
      expect(m.lengthDays, 3);
      expect(m.nodes[a.id]!.critical && m.nodes[b.id]!.critical, isTrue);
    });

    test('stored cyclic data gives a warning, not an exception', () async {
      final a = await repo.create(title: 'A');
      final b = await repo.create(title: 'B');
      final m = buildDependencyModel(
        tasks: [a, b],
        edges: [(from: a.id, to: b.id), (from: b.id, to: a.id)],
      );
      expect(m.cycles, hasLength(1));
      expect(m.cycles.single.toSet(), {a.id, b.id});
      expect(m.nodes.values.every((n) => n.cyclic), isTrue);
      expect(m.layout.spots.length, 2);
    });

    test('links to tasks that are not in the project are ignored', () async {
      final a = await repo.create(title: 'A');
      final m = buildDependencyModel(
        tasks: [a],
        edges: [(from: a.id, to: 'elsewhere')],
      );
      expect(m.hasArcs, isFalse);
      expect(m.nodes, isEmpty);
    });

    test('a long chain lays out in order', () async {
      final tasks = [
        for (var i = 0; i < 60; i++) await repo.create(title: 'T$i'),
      ];
      final m = buildDependencyModel(tasks: tasks, edges: [
        for (var i = 1; i < 60; i++) (from: tasks[i].id, to: tasks[i - 1].id),
      ]);
      expect(m.layout.layerOf[tasks[59].id], 59);
      expect(m.criticalChain.length, 60);
    });
  });

  group('the screen', () {
    GoRouter router() => GoRouter(
          initialLocation: '/dependencies',
          routes: [
            GoRoute(
              path: '/dependencies',
              builder: (_, s) => Scaffold(
                body: DependencyGraphScreen(
                  projectId: s.uri.queryParameters['project'],
                ),
              ),
            ),
            GoRoute(
              path: '/tasks/:id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
            GoRoute(
              path: '/projects',
              builder: (_, __) => const Text('projects'),
            ),
          ],
        );

    void tw(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
        });

    Future<({AppHarness app, List<TaskRow> tasks})> open(
      WidgetTester tester, {
      int count = 3,
      Size size = const Size(1280, 800),
      TfPlatformKind platform = TfPlatformKind.desktop,
      double textScale = 1,
    }) async {
      final made = <TaskRow>[];
      final app = await pumpApp(
        tester,
        router: router(),
        seed: (s) async {
          final p = await s.project('Launch');
          for (var i = 0; i < count; i++) {
            made.add(await s.task('Task ${i + 1}', project: p));
          }
        },
        size: size,
        platform: platform,
        textScale: textScale,
      );
      await app.settle();
      return (app: app, tasks: made);
    }

    Future<void> link(AppHarness app, TaskRow blocked, TaskRow blocker) =>
        app.write(
          () => app.container
              .read(taskRelationRepositoryProvider)
              .add(blocked.id, blocker.id, 'blocked_by'),
        );

    Future<void> sheet(WidgetTester tester) async {
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    tw('no dependencies: says so and offers to add one', (tester) async {
      final r = await open(tester);
      expect(find.text('No dependencies defined'), findsOneWidget);
      expect(find.byKey(const ValueKey('depg-canvas')), findsNothing);
      await r.app.dispose();
    });

    tw('adding a dependency from the lists needs no dragging; Undo removes it',
        (tester) async {
      final r = await open(tester, platform: TfPlatformKind.android);
      final (blocked, blocker) = (r.tasks[1], r.tasks[0]);
      await tester.tap(find.text('Add dependency'));
      await sheet(tester);
      expect(find.text('Which task has to wait?'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('depg-pick-${blocked.id}')));
      await sheet(tester);
      expect(find.text('What does Task 2 wait for?'), findsOneWidget);
      expect(find.byKey(ValueKey('depg-pick-${blocked.id}')), findsNothing,
          reason: 'a task cannot wait for itself');
      await tester.tap(find.byKey(ValueKey('depg-pick-${blocker.id}')));
      await sheet(tester);
      await r.app.settle();
      expect(find.byKey(const ValueKey('depg-canvas')), findsOneWidget);
      expectToast('Task 2 now waits for Task 1.', action: 'Undo');
      await tapToastAction(tester, 'Undo');
      await r.app.settle();
      expect(find.text('No dependencies defined'), findsOneWidget);
      await r.app.dispose();
    });

    tw('a cycle is refused with the reason and nothing is written',
        (tester) async {
      final r = await open(tester);
      await link(r.app, r.tasks[1], r.tasks[0]); // 2 waits for 1
      await r.app.settle();
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('depg-canvas')),
      );
      canvas.controller.select({r.tasks[0].id}, focus: r.tasks[0].id);
      await tester.pump();
      // Task 1 should wait for Task 2: that closes a loop.
      await tester.tap(find.byKey(const ValueKey('depg-add')));
      await sheet(tester);
      await tester.tap(find.byKey(ValueKey('depg-pick-${r.tasks[1].id}')));
      await sheet(tester);
      await r.app.settle();
      expect(
        find.textContaining('Task 1 cannot wait for Task 2'),
        findsOneWidget,
      );
      final edges = await r.app.write(
        () => r.app.container
            .read(taskRelationRepositoryProvider)
            .watchEdges('blocked_by')
            .first,
      );
      expect(edges, hasLength(1));
      await r.app.dispose();
    });

    tw('cyclic data that arrived from another device shows the warning panel',
        (tester) async {
      final r = await open(tester);
      await link(r.app, r.tasks[1], r.tasks[0]);
      // The other device wrote the opposite link; sync applies it raw.
      await r.app.write(() => r.app.db.customInsert(
            'INSERT INTO task_relations (id, hlc, updated_at, '
            'last_device_id, from_task_id, to_task_id, kind) '
            "VALUES ('x-cycle', '0000000000001-0000-peer', 1, 'peer', ?, ?, "
            "'blocked_by')",
            variables: [
              Variable<String>(r.tasks[0].id),
              Variable<String>(r.tasks[1].id),
            ],
            updates: {r.app.db.taskRelations},
          ));
      await r.app.settle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('depg-cycle-warning')), findsOneWidget);
      expect(find.textContaining('Task 1 → Task 2'), findsOneWidget);
      expect(find.byKey(const ValueKey('depg-canvas')), findsOneWidget);
      await r.app.dispose();
    });

    tw('selecting a task shows what it waits for; the link can be removed',
        (tester) async {
      final r = await open(tester);
      await link(r.app, r.tasks[1], r.tasks[0]);
      await r.app.settle();
      final canvas = tester.widget<TfCanvasViewport>(
        find.byKey(const ValueKey('depg-canvas')),
      );
      canvas.controller.select({r.tasks[1].id}, focus: r.tasks[1].id);
      await tester.pump();
      expect(find.byKey(const ValueKey('depg-details')), findsOneWidget);
      await tester.tap(find.byKey(ValueKey('depg-remove-${r.tasks[0].id}')));
      await tester.pump();
      await r.app.settle();
      expect(find.text('No dependencies defined'), findsOneWidget);
      await r.app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: 360 px wide at 2x text, empty and drawn',
          (tester) async {
        final r = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        await link(r.app, r.tasks[1], r.tasks[0]);
        await r.app.settle();
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('depg-canvas')), findsOneWidget);
        await r.app.dispose();
      });
    }
  });
}
