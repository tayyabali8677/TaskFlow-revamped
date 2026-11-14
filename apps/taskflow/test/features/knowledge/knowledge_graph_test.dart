/// The knowledge graph (P7-T16): the view model (filters, cap, search,
/// determinism) and the screen (empty, drawn, search, neighbours, open, the
/// phone layout on both platform kinds).
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/notes_providers.dart';
import 'package:taskflow/src/features/knowledge/knowledge_graph_screen.dart';
import 'package:taskflow/src/features/knowledge/knowledge_model.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/pump_app.dart';

NoteGraphSnapshot snapshot({
  int notes = 3,
  List<({String from, String to})> links = const [],
  Map<int, Set<String>> tags = const {},
  Set<String> tasksOfFirst = const {},
}) =>
    NoteGraphSnapshot(
      notes: [
        for (var i = 0; i < notes; i++)
          NoteGraphNote(
            id: 'n${i.toString().padLeft(4, '0')}',
            title: 'Note $i',
            tagIds: tags[i] ?? const {},
            taskIds: i == 0 ? tasksOfFirst : const {},
          ),
      ],
      tasks: [
        for (final t in tasksOfFirst)
          NoteGraphTask(id: t, title: 'Task $t', status: 'not_started'),
      ],
      noteLinks: links,
    );

void main() {
  group('the view', () {
    test('the same data always draws the same picture', () {
      final s = snapshot(
        notes: 12,
        links: [
          for (var i = 1; i < 12; i++)
            (from: 'n0000', to: 'n${i.toString().padLeft(4, '0')}')
        ],
      );
      final a = buildKnowledgeView(graphOfSnapshot(s));
      final b = buildKnowledgeView(graphOfSnapshot(s));
      expect(a.layout.spots, b.layout.spots);
    });

    test('the filters leave out notes or tasks and the edges to them', () {
      final s = snapshot(
        notes: 2,
        tasksOfFirst: {'t1'},
        links: [(from: 'n0000', to: 'n0001')],
      );
      final g = graphOfSnapshot(s);
      final noTasks = buildKnowledgeView(g, showTasks: false);
      expect(noTasks.shown.nodes.every((n) => n.kind == KnowledgeNodeKind.note),
          isTrue);
      expect(noTasks.shown.edges.length, 1);
      final noNotes = buildKnowledgeView(g, showNotes: false);
      expect(noNotes.shown.nodes, hasLength(1));
      expect(noNotes.shown.edges, isEmpty);
    });

    test('orphans are drawn and counted', () {
      final g = graphOfSnapshot(
          snapshot(notes: 3, links: [(from: 'n0000', to: 'n0001')]));
      final v = buildKnowledgeView(g);
      expect(v.shown.nodes, hasLength(3));
      expect(v.shown.orphans, ['n:n0002']);
    });

    test(
        'a graph over the cap falls back to the neighbourhood of the busiest node',
        () {
      const count = knowledgeNodeCap + 500;
      final s = snapshot(
        notes: count,
        links: [
          for (var i = 1; i <= 20; i++)
            (from: 'n0000', to: 'n${i.toString().padLeft(4, '0')}'),
        ],
      );
      final sw = Stopwatch()..start();
      final v = buildKnowledgeView(graphOfSnapshot(s));
      expect(v.local, isTrue);
      expect(v.center, 'n:n0000');
      expect(v.shown.nodes, hasLength(21));
      expect(v.total, count);
      expect(sw.elapsed, lessThan(const Duration(seconds: 10)));
    });

    test('a neighbourhood is capped too: a hub linked to everything (P7-A3)',
        () {
      const count = knowledgeNodeCap + 500;
      final s = snapshot(
        notes: count,
        links: [
          for (var i = 1; i < count; i++)
            (from: 'n0000', to: 'n${i.toString().padLeft(4, '0')}'),
        ],
      );
      final sw = Stopwatch()..start();
      final v = buildKnowledgeView(graphOfSnapshot(s));
      expect(v.local, isTrue);
      expect(v.center, 'n:n0000');
      expect(v.shown.nodes.length, lessThanOrEqualTo(knowledgeLocalCap));
      expect(v.shown.node('n:n0000'), isNotNull, reason: 'the centre stays');
      expect(v.total, count);
      expect(sw.elapsed, lessThan(const Duration(seconds: 2)),
          reason: 'forceLayout is O(n^2) on the UI thread');
      // A chosen centre and a deeper reach are capped the same way.
      final w =
          buildKnowledgeView(graphOfSnapshot(s), center: 'n:n0005', depth: 2);
      expect(w.shown.nodes.length, lessThanOrEqualTo(knowledgeLocalCap));
      expect(w.shown.node('n:n0005'), isNotNull);
    });

    test('a chosen centre narrows to its neighbours; an unknown one is ignored',
        () {
      final s = snapshot(
        notes: 5,
        links: [(from: 'n0000', to: 'n0001'), (from: 'n0003', to: 'n0004')],
      );
      final g = graphOfSnapshot(s);
      final v = buildKnowledgeView(g, center: 'n:n0000');
      expect(v.shown.nodes.map((n) => n.id).toSet(), {'n:n0000', 'n:n0001'});
      expect(buildKnowledgeView(g, center: 'n:ghost').local, isFalse);
    });

    test('search finds titles in any case and ignores blanks', () {
      final g = graphOfSnapshot(snapshot(notes: 3));
      expect(searchNodes(g, 'note 1'), ['n:n0001']);
      expect(searchNodes(g, '  '), isEmpty);
      expect(searchNodes(g, 'zzz'), isEmpty);
    });
  });

  group('the screen', () {
    GoRouter router() => GoRouter(
          initialLocation: '/knowledge-graph',
          routes: [
            GoRoute(
              path: '/knowledge-graph',
              builder: (_, __) => const Scaffold(body: KnowledgeGraphScreen()),
            ),
            GoRoute(
              path: '/notes',
              builder: (_, __) => const Text('notes'),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, s) => Text('note ${s.pathParameters['id']}'),
                ),
              ],
            ),
            GoRoute(
              path: '/tasks/:id',
              builder: (_, s) => Text('task ${s.pathParameters['id']}'),
            ),
          ],
        );

    void tw(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
        });

    Future<({AppHarness app, List<NoteRow> notes, TaskRow? task})> open(
      WidgetTester tester, {
      bool empty = false,
      Size size = const Size(1280, 800),
      TfPlatformKind platform = TfPlatformKind.desktop,
      double textScale = 1,
      Brightness brightness = Brightness.light,
    }) async {
      final notes = <NoteRow>[];
      TaskRow? task;
      final app = await pumpApp(
        tester,
        router: router(),
        seed: (s) async {
          if (empty) return;
          final nr = s.container.read(noteRepositoryProvider);
          final tag = await s.tag('idea');
          for (final t in ['Alpha', 'Beta', 'Gamma']) {
            notes.add(await nr.create(title: t));
          }
          await nr.addTag(notes[0].id, tag.id);
          await nr.addTag(notes[1].id, tag.id);
          task = await s.task('Pay rent');
          await s.container
              .read(noteLinkRepositoryProvider)
              .link(notes[2].id, task!.id);
        },
        size: size,
        platform: platform,
        textScale: textScale,
        brightness: brightness,
      );
      await app.settle();
      return (app: app, notes: notes, task: task);
    }

    tw('no notes: says so', (tester) async {
      final r = await open(tester, empty: true);
      expect(find.byKey(const ValueKey('kgr-empty')), findsOneWidget);
      expect(find.byKey(const ValueKey('kgr-canvas')), findsNothing);
      await r.app.dispose();
    });

    tw('draws notes and the linked task; find selects and open goes there',
        (tester) async {
      final r = await open(tester);
      expect(find.byKey(const ValueKey('kgr-canvas')), findsOneWidget);
      expect(find.text('Alpha'), findsWidgets);
      expect(find.text('Pay rent'), findsWidgets);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('kgr-search')),
          matching: find.byType(EditableText),
        ),
        'gamma',
      );
      await tester.tap(find.byKey(const ValueKey('kgr-find')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('kgr-open')));
      await tester.pumpAndSettle();
      expect(find.text('note ${r.notes[2].id}'), findsOneWidget);
      await r.app.dispose();
    });

    tw('show neighbours narrows the graph and show everything restores it',
        (tester) async {
      final r = await open(tester);
      final canvas = tester
          .widget<TfCanvasViewport>(find.byKey(const ValueKey('kgr-canvas')));
      canvas.controller
          .select({'n:${r.notes[2].id}'}, focus: 'n:${r.notes[2].id}');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('kgr-neighbours')));
      await tester.pump();
      await r.app.settle();
      expect(find.byKey(const ValueKey('kgr-local-note')), findsOneWidget);
      expect(find.text('Showing 2 of 4 nodes around the chosen one.'),
          findsOneWidget);
      // The controls scroll inside 45% of the window.
      await tester.ensureVisible(find.byKey(const ValueKey('kgr-all')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('kgr-all')));
      await tester.pump();
      expect(find.byKey(const ValueKey('kgr-local-note')), findsNothing);
      await r.app.dispose();
    });

    for (final platform in TfPlatformKind.values) {
      tw('${platform.name}: 360 px wide at 2x text, no overflow',
          (tester) async {
        final r = await open(
          tester,
          size: const Size(360, 740),
          platform: platform,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(const ValueKey('kgr-canvas')), findsOneWidget);
        await r.app.dispose();
      });
    }

    tw('dark theme at 360 px and 2x text: no overflow, nodes are named',
        (tester) async {
      final handle = tester.ensureSemantics();
      final r = await open(
        tester,
        size: const Size(360, 740),
        textScale: 2,
        brightness: Brightness.dark,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('kgr-canvas')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'^Note ')), findsWidgets);
      handle.dispose();
      await r.app.dispose();
    });
  });

  test('the knowledge graph belongs to the Notes module', () {
    expect(moduleForPath('/knowledge-graph'), AppModule.notes);
  });
}
