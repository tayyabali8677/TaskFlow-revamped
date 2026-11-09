/// What the canvas screens (P7-T09, T10, T11, T15, T16) need from the data
/// layer: live queries, hlc-guarded element writes, edge streams and the
/// knowledge graph snapshot.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture f;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late WhiteboardRepository boards;
  late TaskRepository tasks;
  late TaskRelationRepository relations;
  late NoteRepository notes;
  late NoteLinkRepository links;
  late TagRepository tags;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    db = openTestDatabase();
    f = Fixture(db);
    await f.installDevice();
    tombstones = TombstoneService(db, f.sync);
    boards = WhiteboardRepository(db, f.sync, tombstones);
    tasks = TaskRepository(db, f.sync, tombstones);
    relations = TaskRelationRepository(db, f.sync, tombstones);
    notes = NoteRepository(db, f.sync, tombstones);
    links = NoteLinkRepository(db, f.sync, tombstones);
    tags = TagRepository(db, f.sync, tombstones);
  });

  tearDown(() => db.close());

  group('guarded element writes', () {
    test('a stale hlc writes nothing and says so', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky', x: 5);
      f.clock.advance(const Duration(seconds: 1));
      await boards.updateElement(
          e.id, const ElementPatch(content: Value<String>('newer')));
      f.clock.advance(const Duration(seconds: 1));
      await expectLater(
        boards.updateElement(
          e.id,
          const ElementPatch(x: Value(99)),
          expectedHlc: e.hlc,
        ),
        throwsA(isA<ElementChangedElsewhere>()),
      );
      final now = (await boards.findElement(e.id))!;
      expect(now.x, 5);
      expect(now.content, 'newer');
    });

    test('the current hlc lets the write through', () async {
      final b = await boards.createBoard();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky');
      f.clock.advance(const Duration(seconds: 1));
      final moved = await boards.updateElement(
        e.id,
        const ElementPatch(x: Value(7)),
        expectedHlc: e.hlc,
      );
      expect(moved.x, 7);
    });

    test('a group move is all or nothing', () async {
      final b = await boards.createBoard();
      final a = await boards.addElement(boardId: b.id, kind: 'sticky');
      final c = await boards.addElement(boardId: b.id, kind: 'sticky');
      f.clock.advance(const Duration(seconds: 1));
      await boards.updateElement(
          c.id, const ElementPatch(content: Value('edited')));
      await expectLater(
        boards.moveElements(
          {a.id: (x: 10, y: 10), c.id: (x: 20, y: 20)},
          expectedHlcs: {a.id: a.hlc, c.id: c.hlc},
        ),
        throwsA(isA<ElementChangedElsewhere>()),
      );
      expect(
        (await boards.findElement(a.id))!.x,
        0,
        reason: 'the first element was rolled back too',
      );
      expect((await boards.findElement(c.id))!.x, 0);
    });
  });

  group('live queries', () {
    test('watchElements re-emits after a change and a delete', () async {
      final b = await boards.createBoard();
      final seen = <int>[];
      final sub = boards.watchElements(b.id).listen((l) => seen.add(l.length));
      await pumpEventQueue();
      final e = await boards.addElement(boardId: b.id, kind: 'sticky');
      await pumpEventQueue();
      await boards.deleteElement(e.id);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.first, 0);
      expect(seen, contains(1));
      expect(seen.last, 0);
    });

    test('watchDated lists tasks with any date, open and closed', () async {
      await tasks.create(title: 'none');
      await tasks.create(title: 'due', dueDate: LocalDate(2026, 11, 3));
      final done =
          await tasks.create(title: 'done', startDate: LocalDate(2026, 11, 1));
      await tasks.setStatus(done.id, TaskStatus.completed);
      final rows = await tasks.watchDated().first;
      expect(rows.map((t) => t.title).toSet(), {'due', 'done'});
    });

    test('watchBoards lists a new board', () async {
      final seen = <int>[];
      final sub = boards.watchBoards().listen((l) => seen.add(l.length));
      await pumpEventQueue();
      await boards.createBoard(title: 'A');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.last, 1);
    });

    test(
      'watchEdges follows relations of one kind between live tasks',
      () async {
        final a = await tasks.create(title: 'a');
        final b = await tasks.create(title: 'b');
        final c = await tasks.create(title: 'c');
        final seen = <List<({String from, String to})>>[];
        final sub = relations.watchEdges('blocked_by').listen(seen.add);
        await pumpEventQueue();
        await relations.add(b.id, a.id, 'blocked_by');
        await relations.add(c.id, a.id, 'related');
        await pumpEventQueue();
        expect(seen.last, [(from: b.id, to: a.id)]);
        await tasks.delete(a.id);
        await pumpEventQueue();
        await sub.cancel();
        expect(seen.last, isEmpty, reason: 'a deleted task takes its edge');
      },
    );
  });

  group('SubtaskRepository.listForTasks', () {
    test('reads several tasks in one query, ordered, without deleted ones',
        () async {
      final subtasks = SubtaskRepository(db, f.sync, tombstones);
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      final c = await tasks.create(title: 'c');
      await subtasks.create(taskId: a.id, title: 'a2', position: 2);
      await subtasks.create(taskId: a.id, title: 'a1', position: 1);
      final gone = await subtasks.create(taskId: b.id, title: 'gone');
      await subtasks.delete(gone.id);
      final map = await subtasks.listForTasks([a.id, b.id, c.id]);
      expect(map.keys, [a.id]);
      expect(map[a.id]!.map((s) => s.title), ['a1', 'a2']);
      expect(await subtasks.listForTasks([]), isEmpty);
    });
  });

  group('NoteGraphReader', () {
    test('reads notes, tags, links in the text and explicit links', () async {
      final t1 = await tasks.create(title: 'Task one');
      final t2 = await tasks.create(title: 'Task two');
      final tag = await tags.create(name: 'idea');
      final n1 = await notes.create(title: 'One');
      final n2 = await notes.create(title: 'Two');
      final gone = await notes.create(title: 'Gone');
      await notes.addTag(n1.id, tag.id);
      await links.link(n1.id, t1.id);
      // A link in the text (the derived index): to a note, to a task, and to a
      // note that is then deleted.
      for (final (src, kind, target) in [
        (n1.id, 'note', n2.id),
        (n2.id, 'task', t2.id),
        (n1.id, 'note', gone.id),
      ]) {
        await db.customStatement(
          'INSERT INTO note_link_index (source_note_id, target_kind, '
          'target_id) VALUES (?, ?, ?)',
          [src, kind, target],
        );
      }
      await notes.delete(gone.id);

      final snap = await NoteGraphReader(db).snapshot();
      expect(snap.notes.map((n) => n.title).toSet(), {'One', 'Two'});
      final one = snap.notes.firstWhere((n) => n.id == n1.id);
      expect(one.tagIds, {tag.id});
      expect(one.taskIds, {t1.id});
      final two = snap.notes.firstWhere((n) => n.id == n2.id);
      expect(two.taskIds, {t2.id});
      expect(snap.tasks.map((t) => t.title).toSet(), {'Task one', 'Task two'});
      expect(snap.noteLinks, [(from: n1.id, to: n2.id)]);
    });

    test(
      'an empty database is an empty snapshot; a deleted task drops out',
      () async {
        final reader = NoteGraphReader(db);
        expect((await reader.snapshot()).notes, isEmpty);
        final t = await tasks.create(title: 'T');
        final n = await notes.create(title: 'N');
        await links.link(n.id, t.id);
        expect((await reader.snapshot()).tasks, hasLength(1));
        await tasks.delete(t.id);
        final after = await reader.snapshot();
        expect(after.tasks, isEmpty);
        expect(after.notes.single.taskIds, isEmpty);
      },
    );

    test('watchSnapshot re-emits when a note is added', () async {
      final seen = <int>[];
      final sub = NoteGraphReader(db)
          .watchSnapshot()
          .listen((s) => seen.add(s.notes.length));
      await pumpEventQueue();
      await notes.create(title: 'New');
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.last, 1);
    });
  });
}
