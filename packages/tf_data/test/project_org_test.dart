/// Tests for project status, counts, grouping, move, and area unassign/reorder.
library;

import 'package:drift/drift.dart' show Value;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';
import 'support/org_helpers.dart';

void main() {
  late Fixture f;
  late ProjectRepository projects;
  late AreaRepository areas;
  final today = LocalDate(2026, 6, 15);

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    projects = ProjectRepository(f.db, f.sync, tombstonesFor(f));
    areas = AreaRepository(f.db, f.sync, tombstonesFor(f));
  });
  tearDown(() => f.db.close());

  group('project status (D12)', () {
    test('defaults to active and keeps archived mirrored', () async {
      final p = await projects.create(name: 'P', icon: 'rocket');
      expect(p.projectStatus, ProjectStatus.active);
      expect(p.archived, isFalse);
      expect(p.icon, 'rocket');

      final archived = await projects.setStatus(p.id, ProjectStatus.archived);
      expect(archived.status, 'archived');
      expect(archived.archived, isTrue);

      final paused = await projects.setStatus(p.id, ProjectStatus.paused);
      expect(paused.status, 'paused');
      expect(paused.archived, isFalse);
    });

    test('legacy archived flag drives status and back', () async {
      final p = await projects.create(name: 'P');
      final a = await projects.update(p.id, archived: const Value(true));
      expect(a.projectStatus, ProjectStatus.archived);
      final b = await projects.update(p.id, archived: const Value(false));
      expect(b.projectStatus, ProjectStatus.active);
    });

    test('un-archiving a completed project keeps it completed', () async {
      final p = await projects.create(
        name: 'P',
        status: ProjectStatus.completed,
      );
      final r = await projects.update(p.id, archived: const Value(false));
      expect(r.projectStatus, ProjectStatus.completed);
    });

    test('contradicting status and archived is rejected', () async {
      final p = await projects.create(name: 'P');
      await expectLater(
        projects.update(
          p.id,
          status: const Value(ProjectStatus.archived),
          archived: const Value(false),
        ),
        throwsArgumentError,
      );
    });

    test('unknown stored status is rejected on read helper', () {
      expect(() => ProjectStatus.fromDb('bogus'), throwsArgumentError);
    });
  });

  group('taskCounts', () {
    test('derives open/done/overdue and excludes templates, archived, dead',
        () async {
      final p = (await projects.create(name: 'P')).id;
      final other = (await projects.create(name: 'Other')).id;
      final yesterday = today.addDays(-1);
      await insertTask(f, projectId: p, due: yesterday); // open + overdue
      await insertTask(f, projectId: p, due: today); // open, not overdue
      await insertTask(f, projectId: p); // open, undated
      await insertTask(f,
          projectId: p, status: TaskStatus.completed, due: yesterday); // done
      await insertTask(f,
          projectId: p, status: TaskStatus.cancelled, due: yesterday); // none
      await insertTask(f, projectId: p, template: true, due: yesterday);
      await insertTask(f, projectId: p, archived: true, due: yesterday);
      final dead = await insertTask(f, projectId: p, due: yesterday);
      await deleteTask(f, dead);
      await insertTask(f, projectId: other, due: yesterday);

      final counts = await projects.taskCounts(p, today);
      expect(counts, const ProjectTaskCounts(open: 3, done: 1, overdue: 1));
    });

    test('empty project is all zero', () async {
      final p = (await projects.create(name: 'P')).id;
      expect(
        await projects.taskCounts(p, today),
        const ProjectTaskCounts(open: 0, done: 0, overdue: 0),
      );
    });

    test('watchTaskCounts re-emits when a task is soft deleted', () async {
      final p = (await projects.create(name: 'P')).id;
      final t = await insertTask(f, projectId: p);
      final seen = <int>[];
      final sub =
          projects.watchTaskCounts(p, today).listen((c) => seen.add(c.open));
      await pumpEventQueue();
      await deleteTask(f, t);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [1, 0]);
    });
  });

  group('delete counts', () {
    test('project delete returns exactly the subtree it previewed', () async {
      final p = (await projects.create(name: 'P')).id;
      final t1 = await insertTask(f, projectId: p);
      await insertTask(f, projectId: p);
      await f.insert('subtasks', {
        'task_id': t1,
        'title': 's',
        'done': 0,
        'position': 0,
      });
      final tag = await f.insert('tags', {'name': 'x'});
      await f.insert('task_tags', {'task_id': t1, 'tag_id': tag});

      final preview = await projects.deleteCounts(p);
      final done = await projects.delete(p);

      expect(done.byTable, preview.byTable);
      expect(done.byTable, {
        'projects': 1,
        'tasks': 2,
        'subtasks': 1,
        'task_tags': 1,
      });
    });

    test('area deleteCounts equals cascading delete', () async {
      final a = (await areas.create(name: 'A')).id;
      final p = (await projects.create(name: 'P', areaId: a)).id;
      await insertTask(f, projectId: p);
      final preview = await areas.deleteCounts(a);
      final done = await areas.deleteCascading(a);
      expect(done.byTable, preview.byTable);
      expect(done.byTable['projects'], 1);
      expect(done.byTable['tasks'], 1);
    });
  });

  group('area must be live', () {
    test('create and update refuse a deleted or missing area', () async {
      final a = (await areas.create(name: 'A')).id;
      await areas.deleteKeepingProjects(a);
      await expectLater(
        projects.create(name: 'P', areaId: a),
        throwsArgumentError,
      );
      await expectLater(
        projects.create(name: 'P', areaId: 'missing'),
        throwsArgumentError,
      );
      expect(await projects.listForArea(null), isEmpty);

      final p = await projects.create(name: 'P');
      await expectLater(
        projects.update(p.id, areaId: Value(a)),
        throwsArgumentError,
      );
      expect((await projects.find(p.id))!.areaId, isNull);
      // Clearing is always allowed.
      await projects.update(p.id, areaId: const Value(null));
    });
  });

  group('moveToArea and grouping', () {
    test('moveToArea moves, appends last, and can clear the area', () async {
      final a = (await areas.create(name: 'A')).id;
      final b = (await areas.create(name: 'B')).id;
      final first = await projects.create(name: '1', areaId: b, position: 4);
      final p = await projects.create(name: 'P', areaId: a);

      final moved = await projects.moveToArea(p.id, b);
      expect(moved.areaId, b);
      expect(moved.position, first.position + 1);

      final cleared = await projects.moveToArea(p.id, null);
      expect(cleared.areaId, isNull);
    });

    test('moveToArea refuses a deleted area and changes nothing', () async {
      final a = (await areas.create(name: 'A')).id;
      await areas.deleteCascading(a);
      final p = await projects.create(name: 'P');
      await expectLater(projects.moveToArea(p.id, a), throwsArgumentError);
      expect((await projects.find(p.id))!.areaId, isNull);
    });

    test('watchGroupedByArea: areas in order, empty ones kept, loose last',
        () async {
      final a = (await areas.create(name: 'A', position: 1)).id;
      final b = (await areas.create(name: 'B', position: 0)).id;
      final pa = await projects.create(name: 'pa', areaId: a);
      final loose = await projects.create(name: 'loose');

      final emissions = <List<ProjectGroup>>[];
      final sub = projects.watchGroupedByArea().listen(emissions.add);
      await pumpEventQueue();
      expect(emissions.last.map((g) => g.area?.id), [b, a, null]);
      expect(emissions.last[1].projects.map((p) => p.id), [pa.id]);
      expect(emissions.last[2].projects.map((p) => p.id), [loose.id]);
      expect(emissions.last[0].projects, isEmpty);

      await projects.delete(pa.id);
      await pumpEventQueue();
      expect(emissions.last[1].projects, isEmpty);

      await areas.deleteKeepingProjects(b);
      await pumpEventQueue();
      expect(emissions.last.map((g) => g.area?.id), [a, null]);
      await sub.cancel();
    });
  });

  group('areas', () {
    test('unassignProjects detaches live projects and keeps their tasks',
        () async {
      final a = (await areas.create(name: 'A')).id;
      final p1 = await projects.create(name: '1', areaId: a);
      final p2 = await projects.create(name: '2', areaId: a);
      final gone = await projects.create(name: 'gone', areaId: a);
      await projects.delete(gone.id);
      final t = await insertTask(f, projectId: p1.id);
      final hlcBefore = p1.hlc;

      expect(await areas.unassignProjects(a), 2);

      for (final p in [p1, p2]) {
        final row = (await projects.find(p.id))!;
        expect(row.areaId, isNull);
        expect(row.hlc.compareTo(hlcBefore) > 0, isTrue);
      }
      expect(await f.isLive('tasks', t), isTrue);
      expect(await areas.unassignProjects(a), 0);
    });

    test('deleteKeepingProjects tombstones only the area', () async {
      final a = (await areas.create(name: 'A')).id;
      final p = await projects.create(name: 'P', areaId: a);
      final t = await insertTask(f, projectId: p.id);

      final counts = await areas.deleteKeepingProjects(a);

      expect(counts.byTable, {'areas': 1});
      expect(await f.isLive('areas', a), isFalse);
      expect(await f.isLive('projects', p.id), isTrue);
      expect((await projects.find(p.id))!.areaId, isNull);
      expect(await f.isLive('tasks', t), isTrue);
    });

    test('reorder assigns positions, touches only changed rows, validates',
        () async {
      final x = await areas.create(name: 'x', position: 0);
      final y = await areas.create(name: 'y', position: 1);
      final z = await areas.create(name: 'z', position: 2);

      await areas.reorder([z.id, x.id, y.id]);
      expect((await areas.list()).map((a) => a.id), [z.id, x.id, y.id]);

      final hlcZ = (await areas.find(z.id))!.hlc;
      await areas.reorder([z.id, x.id, y.id]);
      expect((await areas.find(z.id))!.hlc, hlcZ, reason: 'no-op reorder');

      await expectLater(areas.reorder([x.id, x.id]), throwsArgumentError);
      await expectLater(areas.reorder(['nope']), throwsArgumentError);
    });

    test('watchWithCounts: project and open-task counts are derived, reactive',
        () async {
      final a = (await areas.create(name: 'A')).id;
      final empty = (await areas.create(name: 'E', position: 1)).id;
      final p = (await projects.create(name: 'P', areaId: a)).id;
      await projects.create(name: 'Q', areaId: a);
      final open = await insertTask(f, projectId: p);
      await insertTask(f, projectId: p, status: TaskStatus.completed);
      await insertTask(f, projectId: p, template: true);
      await insertTask(f, projectId: p, archived: true);

      final seen = <Map<String, List<int>>>[];
      final sub = areas.watchWithCounts().listen((l) => seen.add({
            for (final c in l) c.area.id: [c.projectCount, c.openTaskCount],
          }));
      await pumpEventQueue();
      expect(seen.last, {
        a: [2, 1],
        empty: [0, 0],
      });

      await deleteTask(f, open);
      await pumpEventQueue();
      expect(seen.last[a], [2, 0]);

      await projects.delete(p);
      await pumpEventQueue();
      expect(seen.last[a], [1, 0]);
      await sub.cancel();
    });

    test('area description round-trips', () async {
      final a = await areas.create(name: 'A', description: 'd');
      expect(a.description, 'd');
      final u = await areas.update(a.id, description: const Value('e'));
      expect(u.description, 'e');
    });
  });
}
