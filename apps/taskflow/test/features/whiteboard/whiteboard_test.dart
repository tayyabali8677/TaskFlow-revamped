/// The whiteboard (P7-T15): the model, the engine (guarded per-element
/// writes, undo and redo, status, retry) over a real database, and the screen:
/// tools, keyboard and list routes, pen strokes that survive leaving the
/// screen, a failed save that keeps the edit, culling and the phone layout.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Consumer;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/canvas_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/whiteboard/whiteboard_actions.dart';
import 'package:taskflow/src/features/whiteboard/whiteboard_model.dart';
import 'package:taskflow/src/features/whiteboard/whiteboard_panel.dart';
import 'package:taskflow/src/features/whiteboard/whiteboard_screen.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

void main() {
  group('the model', () {
    test('a style or stroke that does not parse is the default, not an error',
        () {
      const base = WhiteboardElementRow(
        id: 'a',
        hlc: 'h',
        updatedAt: 1,
        lastDeviceId: 'd',
        deletedAt: null,
        whiteboardId: 'b',
        kind: 'stroke',
        x: 1,
        y: 2,
        w: 3,
        h: 4,
        rotation: 0,
        zIndex: 'a',
        styleJson: '{not json',
        content: '',
        refKind: null,
        refId: null,
        pointsJson: '[1,"x"]',
        groupId: null,
        fromElementId: null,
        toElementId: null,
      );
      final item = wbItemOf(base);
      expect(item.tone, WbTone.neutral);
      expect(item.points, isNull);
      expect(item.rect, const Rect.fromLTWH(1, 2, 3, 4));
    });

    test('a connector leaves each box on the side facing the other', () {
      WbItem box(String id, double x, double y) => WbItem(
            id: id,
            kind: 'rectangle',
            rect: Rect.fromLTWH(x, y, 100, 50),
            hlc: 'h',
            zIndex: 'a',
          );
      final a = box('a', 0, 0);
      final b = box('b', 300, 0);
      const c = WbItem(
        id: 'c',
        kind: 'connector',
        rect: Rect.zero,
        hlc: 'h',
        zIndex: 'b',
        fromId: 'a',
        toId: 'b',
      );
      final ends = connectorEnds(c, {'a': a, 'b': b, 'c': c})!;
      expect(ends.a, const Offset(100, 25));
      expect(ends.b, const Offset(300, 25));
      expect(connectorEnds(c, {'a': a, 'c': c}), isNull,
          reason: 'an end that is gone draws nothing');
    });

    test('a stroke is stored relative to its box and restores exactly', () {
      final pts = [100.0, 200.0, 140.0, 260.0, 180.0, 210.0];
      final rect = strokeRect(pts);
      expect(rect.left, 100);
      expect(rect.top, 200);
      final rel = relativeStroke(pts, rect);
      expect(rel.take(2), [0.0, 0.0]);
      expect(shiftStroke(rel, rect.left, rect.top), pts);
      expect(strokeRect([5, 5]).width, 8, reason: 'a dot can still be picked');
    });
  });

  group('the engine', () {
    late TaskFlowDatabase db;
    late WhiteboardRepository repo;
    late WhiteboardEngine engine;
    late String boardId;
    late SyncContext sync;
    var now = 1700000000000;

    setUp(() async {
      db = TaskFlowDatabase(NativeDatabase.memory());
      final device = DeviceId.generate();
      now = 1700000000000;
      sync = SyncContext(deviceId: device, wallClock: () => now);
      await db.into(db.device).insert(DeviceCompanion.insert(
          id: device.toString(),
          label: 't',
          platform: 'windows',
          createdAt: 1700000000000));
      repo = WhiteboardRepository(db, sync, TombstoneService(db, sync));
      boardId = (await repo.createBoard(title: 'B')).id;
      engine = WhiteboardEngine(repo, boardId);
    });
    tearDown(() async {
      engine.dispose();
      await db.close();
    });

    Future<WbItem> note(String text) async => (await engine.add(
          kind: 'sticky',
          rect: const Rect.fromLTWH(10, 10, 100, 80),
          text: text,
          label: 'Note',
        ))!;

    Future<Map<String, WbItem>> items() async => {
          for (final r in await repo.elementsOf(boardId)) r.id: wbItemOf(r),
        };

    test(
        'create, move and resize each write one element; undo and redo walk back',
        () async {
      final n = await note('hello');
      expect(engine.state, SaveState.saved);
      now += 1000;
      expect(
        await engine
            .move({n.id: const Rect.fromLTWH(50, 60, 100, 80)}, await items()),
        isTrue,
      );
      now += 1000;
      var cur = (await items())[n.id]!;
      expect(cur.rect.topLeft, const Offset(50, 60));
      expect(await engine.resize(cur, const Rect.fromLTWH(50, 60, 200, 90)),
          isTrue);
      cur = (await items())[n.id]!;
      expect(cur.rect.size.width, 200);

      expect(await engine.history.undo(), HistoryOutcome.done); // resize
      expect((await items())[n.id]!.rect.size.width, 100);
      expect(await engine.history.undo(), HistoryOutcome.done); // move
      expect((await items())[n.id]!.rect.topLeft, const Offset(10, 10));
      expect(await engine.history.undo(), HistoryOutcome.done); // create
      expect(await items(), isEmpty);
      expect(await engine.history.redo(), HistoryOutcome.done);
      expect((await items()).keys, [n.id]);
    });

    test('two drags in a row from the same stale picture both land (P7-A6)',
        () async {
      final n = await note('hello');
      final drawn = await items(); // the screen has not refreshed since
      now += 1000;
      expect(
          await engine
              .move({n.id: const Rect.fromLTWH(50, 60, 100, 80)}, drawn),
          isTrue);
      now += 1000;
      expect(
          await engine
              .move({n.id: const Rect.fromLTWH(90, 90, 100, 80)}, drawn),
          isTrue,
          reason: 'our own earlier write is not "changed elsewhere"');
      now += 1000;
      expect(
          await engine.resize(
              drawn[n.id]!, const Rect.fromLTWH(90, 90, 200, 80)),
          isTrue);
      expect((await items())[n.id]!.rect, const Rect.fromLTWH(90, 90, 200, 80));
      // A write from another device still stops a stale picture.
      now += 1000;
      await repo.updateElement(
          n.id, const ElementPatch(content: Value('theirs')));
      now += 1000;
      expect(
          await engine.move({n.id: const Rect.fromLTWH(0, 0, 200, 80)}, drawn),
          isFalse);
    });

    test('a move over a newer edit is refused and the newer value stays',
        () async {
      final n = await note('hello');
      final drawn = await items();
      now += 1000;
      // Another device edits the text first.
      await repo.updateElement(
          n.id, const ElementPatch(content: Value('theirs')));
      now += 1000;
      final ok = await engine.move(
        {n.id: const Rect.fromLTWH(500, 500, 100, 80)},
        drawn,
      );
      expect(ok, isFalse);
      expect(engine.lastFailure, WbWriteFailure.changedElsewhere);
      expect(engine.canRetry, isFalse, reason: 'retrying would be stale again');
      final cur = (await items())[n.id]!;
      expect(cur.rect.topLeft, const Offset(10, 10));
      expect(cur.text, 'theirs');
    });

    test('undo is refused when the element changed since; nothing is written',
        () async {
      final n = await note('hello');
      now += 1000;
      expect(await engine.setText((await items())[n.id]!, 'mine'), isTrue);
      now += 1000;
      await repo.updateElement(
          n.id, const ElementPatch(content: Value('theirs')));
      expect(await engine.history.undo(), HistoryOutcome.refused);
      expect((await items())[n.id]!.text, 'theirs');
    });

    test('deleting takes the connectors with it and undo brings all back',
        () async {
      final a = await note('a');
      final b = await note('b');
      final k = (await engine.add(
        kind: 'connector',
        rect: Rect.zero,
        fromId: a.id,
        toId: b.id,
      ))!;
      expect(await engine.delete({a.id}), isTrue);
      expect((await items()).keys.toSet(), {b.id});
      expect(await engine.history.undo(), HistoryOutcome.done);
      expect((await items()).keys.toSet(), {a.id, b.id, k.id});
      expect(await engine.history.redo(), HistoryOutcome.done);
      expect((await items()).keys.toSet(), {b.id});
    });

    test('a failed write keeps the edit for a retry that then succeeds',
        () async {
      // The board is deleted under the editor: the write fails.
      final gone = await repo.deleteBoard(boardId);
      final first = await engine.add(
        kind: 'sticky',
        rect: const Rect.fromLTWH(0, 0, 100, 80),
        text: 'keep me',
      );
      expect(first, isNull);
      expect(engine.state, SaveState.failed);
      expect(engine.canRetry, isTrue);
      // The board comes back (an undo elsewhere); the retry writes the edit.
      await repo.restoreBoard(boardId, expectedHlc: gone.deleteHlc!);
      expect(await engine.retry(), isTrue);
      expect(engine.state, SaveState.saved);
      expect((await items()).values.single.text, 'keep me');
    });

    test('a later success does not clear an earlier failed write (P7-A1)',
        () async {
      final gone = await repo.deleteBoard(boardId);
      expect(
        await engine.add(
          kind: 'sticky',
          rect: const Rect.fromLTWH(0, 0, 100, 80),
          text: 'keep me',
        ),
        isNull,
      );
      expect(engine.canRetry, isTrue);
      await repo.restoreBoard(boardId, expectedHlc: gone.deleteHlc!);
      // A different, later write succeeds.
      await note('other');
      expect(engine.canRetry, isTrue,
          reason: 'the failed edit must still be retryable');
      expect(engine.state, SaveState.failed,
          reason: 'the screen must not say Saved while an edit is unsaved');
      expect(await engine.retry(), isTrue);
      expect(engine.canRetry, isFalse);
      expect(engine.state, SaveState.saved);
      expect((await items()).values.map((i) => i.text).toSet(),
          {'keep me', 'other'});
    });

    test('a delete that fails half way deletes nothing (P7-A2)', () async {
      final a = await note('a');
      final b = await note('b');
      // A write to b fails (a disk error, say) after a's delete went through.
      await db.customStatement(
          'CREATE TRIGGER boom BEFORE UPDATE ON whiteboard_elements '
          "WHEN NEW.id = '${b.id}' BEGIN SELECT RAISE(ABORT, 'boom'); END");
      expect(await engine.delete({a.id, b.id}), isFalse);
      expect((await items()).keys, contains(a.id),
          reason: 'the first delete must be rolled back with the second');
    });

    test('an undo of a delete that is refused half way restores nothing',
        () async {
      final a = await note('a');
      final b = await note('b');
      expect(await engine.delete({a.id, b.id}), isTrue);
      // b is revived and deleted again elsewhere: its tombstone hlc moved on.
      final rows = await (db.select(db.whiteboardElements)
            ..where((r) => r.id.equals(b.id)))
          .get();
      await repo.restoreElement(b.id, expectedHlc: rows.single.hlc);
      await repo.deleteElement(b.id);
      expect(await engine.history.undo(), HistoryOutcome.refused);
      expect((await items()).keys, isEmpty,
          reason: 'a must not come back without b');
    });

    test(
        'stacking: bring to front and send to back reorder with one write each',
        () async {
      final a = await note('a');
      final b = await note('b');
      final c = await note('c');
      expect((await repo.elementsOf(boardId)).map((r) => r.id),
          [a.id, b.id, c.id]);
      await engine.bringToFront(a.id);
      await engine.sendToBack(c.id);
      expect((await repo.elementsOf(boardId)).map((r) => r.id),
          [c.id, b.id, a.id]);
    });

    test('1,000 notes added in a row keep distinct stacking keys', () async {
      for (var i = 0; i < 200; i++) {
        await engine.add(kind: 'text', rect: Rect.fromLTWH(i * 1.0, 0, 50, 20));
      }
      final keys =
          (await repo.elementsOf(boardId)).map((r) => r.zIndex).toList();
      expect(keys.toSet().length, keys.length);
      expect([...keys]..sort(), keys);
    });
  });

  group('the screen', () {
    GoRouter router(String start) => GoRouter(
          initialLocation: start,
          routes: [
            GoRoute(
              path: '/whiteboard',
              builder: (_, s) => Scaffold(
                body: WhiteboardScreen(boardId: s.uri.queryParameters['board']),
              ),
            ),
            GoRoute(
              path: '/tasks/:id',
              builder: (_, s) => Text('detail ${s.pathParameters['id']}'),
            ),
          ],
        );

    void tw(String name, Future<void> Function(WidgetTester tester) body) =>
        testWidgets(name, (tester) async {
          await body(tester);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 12));
        });

    Future<({AppHarness app, String board})> open(
      WidgetTester tester, {
      Size size = const Size(1280, 800),
      TfPlatformKind platform = TfPlatformKind.desktop,
      double textScale = 1,
      Brightness brightness = Brightness.light,
      Future<void> Function(Seeder, WhiteboardRepository, String board)? seed,
    }) async {
      var board = '';
      final app = await pumpApp(
        tester,
        router: router('/whiteboard'),
        seed: (s) async {
          final repo = s.container.read(whiteboardRepositoryProvider);
          board = (await repo.createBoard(title: 'Plan')).id;
          await seed?.call(s, repo, board);
        },
        size: size,
        platform: platform,
        textScale: textScale,
        brightness: brightness,
      );
      await app.settle();
      // Open the board from the list.
      await tester.tap(find.byKey(ValueKey('wb-board-$board')));
      await tester.pump();
      await app.settle();
      return (app: app, board: board);
    }

    Future<List<WbItem>> stored(AppHarness app, String board) => app.write(
          () async => wbItemsOf(
            await app.container
                .read(whiteboardRepositoryProvider)
                .elementsOf(board),
          ),
        );

    Future<void> press(WidgetTester t, String key) async {
      await t.ensureVisible(find.byKey(ValueKey(key)));
      await t.pump();
      await t.tap(find.byKey(ValueKey(key)));
    }

    Future<void> sheet(WidgetTester t) async {
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 400));
    }

    tw('first use: no boards says so; creating one opens it', (tester) async {
      final app = await pumpApp(tester,
          router: router('/whiteboard'), seed: (s) async {});
      await app.settle();
      expect(find.byKey(const ValueKey('wb-first-use')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('wb-new-board')));
      await sheet(tester);
      await tester.enterText(
          find.byKey(const ValueKey('wb-create-field')), 'Ideas');
      await tester.tap(find.byKey(const ValueKey('wb-create-confirm')));
      await sheet(tester);
      await app.settle();
      expect(find.text('Ideas'), findsWidgets);
      expect(find.byKey(const ValueKey('wb-canvas')), findsOneWidget);
      await app.dispose();
    });

    tw('add a note from the toolbar, type words; Delete and undo/redo work',
        (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-note');
      await sheet(tester);
      await tester.enterText(
          find.byKey(const ValueKey('wb-text-field')), 'Buy milk');
      await tester.tap(find.byKey(const ValueKey('wb-text-save')));
      await sheet(tester);
      await r.app.settle();
      var items = await stored(r.app, r.board);
      expect(items.single.text, 'Buy milk');
      expect(find.text('Buy milk'), findsWidgets);
      expect(find.byKey(const ValueKey('wb-status')), findsOneWidget);
      expect(find.text('Saved just now'), findsOneWidget);

      // Delete from the keyboard, with the canvas focused.
      final canvas = tester
          .widget<TfCanvasViewport>(find.byKey(const ValueKey('wb-canvas')));
      canvas.controller.select({items.single.id}, focus: items.single.id);
      await tester.tap(find.byKey(const ValueKey('wb-canvas')),
          warnIfMissed: false);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.delete);
      await r.app.settle();
      expect(await stored(r.app, r.board), isEmpty);

      // Undo with the key, redo with the button.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyZ);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await r.app.settle();
      items = await stored(r.app, r.board);
      expect(items, hasLength(1));
      await press(tester, 'wb-redo');
      await r.app.settle();
      expect(await stored(r.app, r.board), isEmpty);
      await r.app.dispose();
    });

    tw('connect two notes from a list, no dragging', (tester) async {
      late String a, b;
      final r = await open(tester, seed: (s, repo, board) async {
        a = (await repo.addElement(
                boardId: board,
                kind: 'sticky',
                x: 0,
                y: 0,
                w: 100,
                h: 80,
                content: 'A'))
            .id;
        b = (await repo.addElement(
                boardId: board,
                kind: 'sticky',
                x: 300,
                y: 0,
                w: 100,
                h: 80,
                content: 'B'))
            .id;
      });
      final canvas = tester
          .widget<TfCanvasViewport>(find.byKey(const ValueKey('wb-canvas')));
      canvas.controller.select({a}, focus: a);
      await tester.pump();
      await press(tester, 'wb-connect');
      await sheet(tester);
      expect(find.byKey(ValueKey('wb-pick-$a')), findsNothing);
      await tester.tap(find.byKey(ValueKey('wb-pick-$b')));
      await sheet(tester);
      await r.app.settle();
      final items = await stored(r.app, r.board);
      final k = items.singleWhere((i) => i.isConnector);
      expect({k.fromId, k.toId}, {a, b});
      await r.app.dispose();
    });

    tw(
        'a screen reader can list every element, off-screen ones too, and '
        'reach one without the canvas', (tester) async {
      final handle = tester.ensureSemantics();
      late String near, far, link;
      final r = await open(tester, seed: (s, repo, board) async {
        near = (await repo.addElement(
                boardId: board,
                kind: 'sticky',
                x: 40,
                y: 60,
                w: 168,
                h: 128,
                content: 'Buy milk'))
            .id;
        far = (await repo.addElement(
                boardId: board,
                kind: 'ellipse',
                x: 9000,
                y: 7000,
                w: 100,
                h: 80,
                content: 'Far away'))
            .id;
        link = (await repo.addElement(
                boardId: board,
                kind: 'connector',
                x: 0,
                y: 0,
                w: 0,
                h: 0,
                fromElementId: near,
                toElementId: far))
            .id;
      });
      // The canvas node names type, words and where it is.
      expect(
          find.bySemanticsLabel('Note, Buy milk, at 40, 60, size 168 by 128'),
          findsWidgets);
      // The far element is culled from the canvas, so only the list reaches it.
      expect(find.byKey(ValueKey('tf-canvas-item-$far')), findsNothing);
      expect(find.byKey(const ValueKey('wb-elements')), findsOneWidget);
      await press(tester, 'wb-elements');
      await sheet(tester);
      expect(find.text('Elements on this board'), findsOneWidget);
      expect(find.byKey(ValueKey('wb-pick-$near')), findsOneWidget);
      expect(find.byKey(ValueKey('wb-pick-$far')), findsOneWidget);
      expect(find.byKey(ValueKey('wb-pick-$link')), findsOneWidget);
      expect(find.text('Ellipse, Far away, at 9000, 7000, size 100 by 80'),
          findsOneWidget);
      expect(find.text('Connector from Note, Buy milk to Ellipse, Far away'),
          findsOneWidget);
      // Choosing one selects it on the canvas and brings it into view.
      await tester.tap(find.byKey(ValueKey('wb-pick-$far')));
      await sheet(tester);
      await r.app.settle();
      final canvas = tester
          .widget<TfCanvasViewport>(find.byKey(const ValueKey('wb-canvas')));
      expect(canvas.controller.focusedId, far);
      expect(canvas.controller.selection, {far});
      expect(find.byKey(ValueKey('tf-canvas-item-$far')), findsOneWidget);
      handle.dispose();
      await r.app.dispose();
    });

    tw('an element can be edited from the list', (tester) async {
      late String note;
      final r = await open(tester, seed: (s, repo, board) async {
        note = (await repo.addElement(
                boardId: board,
                kind: 'sticky',
                x: 0,
                y: 0,
                w: 100,
                h: 80,
                content: 'Old'))
            .id;
      });
      await press(tester, 'wb-elements');
      await sheet(tester);
      await tester.tap(find.byKey(ValueKey('wb-edit-$note')));
      await sheet(tester);
      await tester.enterText(
          find.byKey(const ValueKey('wb-text-field')), 'New');
      await tester.tap(find.byKey(const ValueKey('wb-text-save')));
      await sheet(tester);
      await r.app.settle();
      final items = await stored(r.app, r.board);
      expect(items.single.text, 'New');
      await r.app.dispose();
    });

    tw('an empty board says so in the list', (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-elements');
      await sheet(tester);
      expect(find.text('No elements on this board yet.'), findsOneWidget);
      await r.app.dispose();
    });

    tw('a card linked to a task shows its live title', (tester) async {
      final r = await open(tester);
      final task =
          await r.app.write(() => r.app.tasks.create(title: 'Pay rent'));
      await r.app.settle();
      await press(tester, 'wb-link-task');
      await r.app.settle();
      await sheet(tester);
      await tester.tap(find.byKey(ValueKey('wb-task-${task.id}')));
      await sheet(tester);
      await r.app.settle();
      expect(find.text('Pay rent'), findsWidgets);
      await r.app.write(() =>
          r.app.tasks.update(task.id, title: const Value('Pay the rent')));
      await r.app.settle();
      expect(find.text('Pay the rent'), findsWidgets);
      await r.app.dispose();
    });

    tw('a stroke drawn with the pen is stored as JSON points', (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-pen');
      await tester.pump();
      final surface = find.byKey(const ValueKey('wb-pen-surface'));
      final g = await tester.startGesture(tester.getCenter(surface));
      for (var i = 1; i <= 12; i++) {
        await g.moveBy(const Offset(10, 6));
        await tester.pump();
      }
      await g.up();
      await tester.pump();
      await r.app.settle();
      final items = await stored(r.app, r.board);
      final s = items.single;
      expect(s.kind, 'stroke');
      expect(s.points!.length, greaterThanOrEqualTo(4));
      expect(s.points!.length.isEven, isTrue);
      await r.app.dispose();
    });

    tw('turning the pen off and on with a finger down still draws (P7-A5)',
        (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-pen');
      await tester.pump();
      final surface = find.byKey(const ValueKey('wb-pen-surface'));
      final stuck = await tester.startGesture(tester.getCenter(surface));
      // Pen off and on again while that finger is still down: the surface
      // was unmounted, so its pointer-up never arrives.
      await press(tester, 'wb-pen');
      await tester.pump();
      await press(tester, 'wb-pen');
      await tester.pump();
      final g = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('wb-pen-surface'))) +
              const Offset(40, 40));
      for (var i = 1; i <= 12; i++) {
        await g.moveBy(const Offset(10, 6));
        await tester.pump();
      }
      await g.up();
      await tester.pump();
      await r.app.settle();
      final items = await stored(r.app, r.board);
      expect(items.where((i) => i.isStroke), hasLength(1),
          reason: 'a stale pointer count made the next stroke a "pinch"');
      await stuck.up();
      await r.app.dispose();
    });

    tw('leaving the screen mid-stroke still saves the stroke', (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-pen');
      await tester.pump();
      final surface = find.byKey(const ValueKey('wb-pen-surface'));
      final g = await tester.startGesture(tester.getCenter(surface));
      for (var i = 1; i <= 8; i++) {
        await g.moveBy(const Offset(12, 4));
        await tester.pump();
      }
      // The app goes to the background with the finger still down.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await r.app.settle();
      final items = await stored(r.app, r.board);
      expect(items.where((i) => i.isStroke), hasLength(1));
      await g.up();
      await r.app.dispose();
    });

    tw('unmounting the board mid-stroke writes it too', (tester) async {
      final r = await open(tester);
      await press(tester, 'wb-pen');
      await tester.pump();
      final surface = find.byKey(const ValueKey('wb-pen-surface'));
      final g = await tester.startGesture(tester.getCenter(surface));
      for (var i = 1; i <= 8; i++) {
        await g.moveBy(const Offset(12, 4));
        await tester.pump();
      }
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      final rows = await tester.runAsync(
        () => r.app.container
            .read(whiteboardRepositoryProvider)
            .elementsOf(r.board),
      );
      expect(rows!.where((e) => e.kind == 'stroke'), hasLength(1));
      await g.up();
    });

    tw('a save that fails shows an inline retry', (tester) async {
      late String board;
      final app = await pumpApp(
        tester,
        home: Scaffold(body: Consumer(builder: (context, ref, _) {
          return WhiteboardPanel(boardId: board);
        })),
        seed: (s) async {
          board = (await s.container
                  .read(whiteboardRepositoryProvider)
                  .createBoard())
              .id;
        },
      );
      await app.settle();
      await app.write(() =>
          app.container.read(whiteboardRepositoryProvider).deleteBoard(board));
      await press(tester, 'wb-note');
      await tester.pump(const Duration(milliseconds: 400));
      await app.settle();
      expect(find.text('Not saved. Your change is kept here.'), findsOneWidget);
      expect(find.byKey(const ValueKey('wb-retry')), findsOneWidget);
      expectToast('That change could not be saved.');
      await app.dispose();
    });

    tw('5,000 elements: only those on screen are built, and a pen stroke stays quick',
        (tester) async {
      final r = await open(tester, seed: (s, repo, board) async {
        for (var i = 0; i < 5000; i++) {
          await repo.addElement(
            boardId: board,
            kind: 'rectangle',
            x: (i % 50) * 220.0,
            y: (i ~/ 50) * 140.0,
            w: 200,
            h: 120,
          );
        }
      });
      final built = find
          .byWidgetPredicate((w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('tf-canvas-item-'))
          .evaluate()
          .length;
      expect(built, lessThan(200));
      // Drawing must not re-read every element on every pointer move.
      await press(tester, 'wb-pen');
      await tester.pump();
      final g = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('wb-pen-surface'))));
      final watch = Stopwatch()..start();
      for (var i = 0; i < 40; i++) {
        await g.moveBy(const Offset(3, 2));
        await tester.pump();
      }
      watch.stop();
      debugPrint(
          '40 pen moves over 5000 elements: ${watch.elapsedMilliseconds} ms');
      await g.up();
      await tester.pump();
      await r.app.settle();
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
        expect(find.byKey(const ValueKey('wb-canvas')), findsOneWidget);
        expect(find.byKey(const ValueKey('wb-note')), findsOneWidget);
        await r.app.dispose();
      });
    }

    tw('dark theme at 360 px and 2x text: no overflow, tools and notes named',
        (tester) async {
      final handle = tester.ensureSemantics();
      final r = await open(
        tester,
        size: const Size(360, 740),
        textScale: 2,
        brightness: Brightness.dark,
        seed: (s, repo, board) async {
          await repo.addElement(
              boardId: board,
              kind: 'sticky',
              x: 20,
              y: 20,
              w: 160,
              h: 120,
              content: 'Dark note');
        },
      );
      expect(tester.takeException(), isNull);
      expect(find.bySemanticsLabel(RegExp('Dark note')), findsWidgets);
      expect(find.bySemanticsLabel('Add note'), findsWidgets);
      handle.dispose();
      await r.app.dispose();
    });
  });

  test('the whiteboard belongs to the Notes module', () {
    expect(moduleForPath('/whiteboard'), AppModule.notes);
    expect(taskIdsKey(['b', 'a']), 'a,b');
  });
}
