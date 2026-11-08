/// Schema step B (P7-T14): whiteboards and their elements, data layer only.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late WhiteboardRepository boards;
  late ProjectRepository projects;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    final t = TombstoneService(db, fixture.sync);
    boards = WhiteboardRepository(db, fixture.sync, t);
    projects = ProjectRepository(db, fixture.sync, t);
  });

  tearDown(() => db.close());

  Future<Map<String, String>> clocks(String id) async {
    final rows = await db.customSelect(
        "SELECT column_name c, hlc h FROM sync_field_clock WHERE entity_table = "
        "'whiteboard_elements' AND row_id = ?",
        variables: [Variable<String>(id)]).get();
    return {for (final r in rows) r.read<String>('c'): r.read<String>('h')};
  }

  group('boards', () {
    test('standalone or in a project; a deleted project makes it standalone',
        () async {
      final p = await projects.create(name: 'P');
      final a = await boards.createBoard(title: ' Plan ');
      final b = await boards.createBoard(title: 'Roadmap', projectId: p.id);
      expect(a.title, 'Plan');
      expect(
          (await boards.listBoards(projectId: p.id)).map((x) => x.id), [b.id]);
      expect(
          (await boards.listBoards(standalone: true)).map((x) => x.id), [a.id]);
      await projects.delete(p.id);
      expect((await boards.listBoards(standalone: true)).length, 2,
          reason: 'a board of a deleted project reads as standalone');
      expect(() => boards.createBoard(projectId: 'nope'), throwsArgumentError);
    });

    test('update writes only what differs', () async {
      final a = await boards.createBoard(title: 'A');
      final same = await boards.updateBoard(a.id, title: const Value('A'));
      expect(same.hlc, a.hlc);
      final renamed = await boards.updateBoard(a.id, title: const Value('B'));
      expect(renamed.title, 'B');
      expect(renamed.hlc.compareTo(a.hlc), greaterThan(0));
    });

    test('deleting a board tombstones its elements with one clock; undo',
        () async {
      final a = await boards.createBoard();
      await boards.addElement(boardId: a.id, kind: 'sticky', content: 'x');
      await boards.addElement(boardId: a.id, kind: 'rectangle');
      expect(
          (await boards.deleteBoardCounts(a.id)).byTable['whiteboard_elements'],
          2);
      final done = await boards.deleteBoard(a.id);
      expect(await boards.findBoard(a.id), isNull);
      expect(await boards.elementCount(a.id), 0);
      await boards.restoreBoard(a.id, expectedHlc: done.deleteHlc!);
      expect(await boards.elementCount(a.id), 2);
    });
  });

  group('elements', () {
    test('every kind is accepted, an unknown one and a bad ref are refused',
        () async {
      final b = await boards.createBoard();
      for (final k in whiteboardElementKinds) {
        await boards.addElement(boardId: b.id, kind: k);
      }
      expect(() => boards.addElement(boardId: b.id, kind: 'circle'),
          throwsArgumentError);
      expect(
          () => boards.addElement(
              boardId: b.id, kind: 'linked_card', refKind: 'task'),
          throwsArgumentError);
      expect(() => boards.addElement(boardId: b.id, kind: 'rectangle', w: -1),
          throwsArgumentError);
      expect(() => boards.addElement(boardId: 'ghost', kind: 'sticky'),
          throwsStateError);
      final card = await boards.addElement(
          boardId: b.id, kind: 'linked_card', refKind: 'task', refId: 't1');
      expect([card.refKind, card.refId], ['task', 't1']);
    });

    test('new elements go in front, in stacking order', () async {
      final b = await boards.createBoard();
      final ids = <String>[];
      for (var i = 0; i < 5; i++) {
        ids.add((await boards.addElement(boardId: b.id, kind: 'sticky')).id);
      }
      expect((await boards.elementsOf(b.id)).map((e) => e.id), ids);
    });

    test('a field edit writes only the changed columns and clocks', () async {
      final b = await boards.createBoard();
      final e =
          await boards.addElement(boardId: b.id, kind: 'sticky', content: 'hi');
      final before = await clocks(e.id);
      final moved = await boards.updateElement(
          e.id, const ElementPatch(x: Value(40), y: Value(0)));
      final after = await clocks(e.id);
      expect(moved.x, 40);
      expect(after['x']!.compareTo(before['x']!), greaterThan(0));
      expect(after['content'], before['content'], reason: 'words untouched');
      expect(after['y'], before['y'], reason: 'y did not change');
    });

    test('an edit that changes nothing writes nothing', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky', x: 5);
      final again =
          await boards.updateElement(e.id, const ElementPatch(x: Value(5)));
      expect(again.hlc, e.hlc);
    });

    test('moving many in one transaction skips missing and unchanged',
        () async {
      final b = await boards.createBoard();
      final a = await boards.addElement(boardId: b.id, kind: 'rectangle');
      final c = await boards.addElement(boardId: b.id, kind: 'rectangle', x: 9);
      final moved = await boards.moveElements({
        a.id: (x: 1.5, y: 2.5),
        c.id: (x: 9.0, y: 0.0),
        'ghost': (x: 0.0, y: 0.0),
      });
      expect(moved, [a.id]);
      expect((await boards.findElement(a.id))!.y, 2.5);
    });

    test('a ref must come with its kind', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'linked_card');
      expect(
          () => boards.updateElement(
              e.id, const ElementPatch(refKind: Value('task'))),
          throwsArgumentError);
    });

    test('a stroke round trips as JSON points', () async {
      final b = await boards.createBoard();
      const pts = '[0.0,0.0,10.5,3.25,20.0,40.0]';
      final s = await boards.addElement(
          boardId: b.id, kind: 'stroke', pointsJson: pts);
      expect((await boards.findElement(s.id))!.pointsJson, pts);
    });
  });

  group('stacking', () {
    test('bring to front and send to back write one column of one row',
        () async {
      final b = await boards.createBoard();
      final a = await boards.addElement(boardId: b.id, kind: 'sticky');
      final c = await boards.addElement(boardId: b.id, kind: 'sticky');
      final d = await boards.addElement(boardId: b.id, kind: 'sticky');
      final cClocks = await clocks(c.id);
      await boards.bringToFront(a.id);
      expect(
          (await boards.elementsOf(b.id)).map((e) => e.id), [c.id, d.id, a.id]);
      expect(await clocks(c.id), cClocks,
          reason: 'neighbours are not rewritten');
      await boards.sendToBack(d.id);
      expect(
          (await boards.elementsOf(b.id)).map((e) => e.id), [d.id, c.id, a.id]);
    });

    test('already in front writes nothing', () async {
      final b = await boards.createBoard();
      final a = await boards.addElement(boardId: b.id, kind: 'sticky');
      final again = await boards.bringToFront(a.id);
      expect(again.hlc, a.hlc);
    });

    test('place between two siblings', () async {
      final b = await boards.createBoard();
      final x = await boards.addElement(boardId: b.id, kind: 'sticky');
      final y = await boards.addElement(boardId: b.id, kind: 'sticky');
      final z = await boards.addElement(boardId: b.id, kind: 'sticky');
      await boards.placeBetween(z.id, afterId: x.id, beforeId: y.id);
      expect(
          (await boards.elementsOf(b.id)).map((e) => e.id), [x.id, z.id, y.id]);
      expect(() => boards.placeBetween(z.id, afterId: y.id, beforeId: x.id),
          throwsArgumentError);
    });

    test('1,000 insertions at one spot never collide and keep their order',
        () async {
      final b = await boards.createBoard();
      final first = await boards.addElement(boardId: b.id, kind: 'sticky');
      final last = await boards.addElement(boardId: b.id, kind: 'sticky');
      var below = first.id;
      final order = [first.id];
      for (var i = 0; i < 1000; i++) {
        final e = await boards.addElement(
            boardId: b.id,
            kind: 'sticky',
            zIndex: FractionalIndex.between(
                (await boards.findElement(below))!.zIndex,
                (await boards.findElement(last.id))!.zIndex));
        order.add(e.id);
        below = e.id;
      }
      order.add(last.id);
      final stored = await boards.elementsOf(b.id);
      expect(stored.map((e) => e.id), order);
      expect(stored.map((e) => e.zIndex).toSet().length, stored.length);
    }, timeout: const Timeout(Duration(seconds: 120)));
  });

  group('delete and restore', () {
    test('delete tombstones; undo is guarded by the clock', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky');
      final done = await boards.deleteElement(e.id);
      expect(await boards.findElement(e.id), isNull);
      await boards.restoreElement(e.id, expectedHlc: done.deleteHlc!);
      expect(await boards.findElement(e.id), isNotNull);
      final again = await boards.deleteElement(e.id);
      // A concurrent edit lands on the tombstoned row (as a sync apply would).
      await db.withCaptureSuspended(() => db.customStatement(
          "UPDATE whiteboard_elements SET hlc = 'f' || substr(hlc, 2), "
          "content = 'edited elsewhere' WHERE id = ?",
          [e.id]));
      await expectLater(
        () => boards.restoreElement(e.id, expectedHlc: again.deleteHlc!),
        throwsA(isA<StateError>()),
      );
    });

    test('an edit never revives a deleted element', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky');
      await boards.deleteElement(e.id);
      await expectLater(
          () => boards.updateElement(e.id, const ElementPatch(x: Value(1))),
          throwsStateError);
    });

    test(
        'connectors that name an element are found; a dangling end stays an id',
        () async {
      final b = await boards.createBoard();
      final a = await boards.addElement(boardId: b.id, kind: 'rectangle');
      final c = await boards.addElement(boardId: b.id, kind: 'rectangle');
      final k = await boards.addElement(
          boardId: b.id,
          kind: 'connector',
          fromElementId: a.id,
          toElementId: c.id);
      expect((await boards.connectorsOf(a.id)).map((e) => e.id), [k.id]);
      await boards.deleteElement(c.id);
      final still = (await boards.findElement(k.id))!;
      expect(still.toElementId, c.id);
    });
  });

  group('sync capture', () {
    test('elements are enabled, queued and clocked; viewport is not a column',
        () async {
      final b = await boards.createBoard();
      await boards.addElement(boardId: b.id, kind: 'sticky');
      final queued = await db
          .customSelect('SELECT DISTINCT entity_table t FROM sync_outbox')
          .get();
      expect(queued.map((r) => r.read<String>('t')),
          containsAll(['whiteboards', 'whiteboard_elements']));
      final cols =
          await db.customSelect("PRAGMA table_info('whiteboards')").get();
      expect([for (final c in cols) c.read<String>('name')],
          isNot(contains('viewport')));
    });

    test('content is a Class 6 long-text column', () {
      expect(specFor('whiteboard_elements').longTextColumns, ['content']);
    });
  });
}
