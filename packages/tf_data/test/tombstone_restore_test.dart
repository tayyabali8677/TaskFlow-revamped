/// Tests for `TombstoneService.restore` (undo of a soft delete).
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';
import 'support/org_helpers.dart';

void main() {
  late Fixture f;
  late ProjectRepository projects;
  late AreaRepository areas;
  late TagRepository tags;
  late TombstoneService tombstones;

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    tombstones = tombstonesFor(f);
    projects = ProjectRepository(f.db, f.sync, tombstones);
    areas = AreaRepository(f.db, f.sync, tombstones);
    tags = TagRepository(f.db, f.sync, tombstones);
  });
  tearDown(() => f.db.close());

  Future<List<String>> liveTaskIds() async => [
        for (final r in await f.db
            .customSelect('SELECT id FROM tasks WHERE deleted_at IS NULL')
            .get())
          r.read<String>('id'),
      ];

  test('softDelete reports the hlc it stamped on every row', () async {
    final p = await projects.create(name: 'P');
    await insertTask(f, projectId: p.id);
    final counts = await projects.delete(p.id);
    expect(counts.deleteHlc, isNotNull);
    final rows = await f.db
        .customSelect('SELECT hlc FROM tasks WHERE deleted_at IS NOT NULL')
        .get();
    expect(rows.single.read<String>('hlc'), counts.deleteHlc);
  });

  test('restores a project and the tasks its delete removed, not older ones',
      () async {
    final p = await projects.create(name: 'P');
    final kept = await insertTask(f, projectId: p.id);
    final earlier = await insertTask(f, projectId: p.id);
    await deleteTask(f, earlier);

    final deleted = await projects.delete(p.id);
    expect(deleted.byTable['tasks'], 1);
    expect(await projects.find(p.id), isNull);

    final restored = await tombstones.restore(
      'projects',
      p.id,
      expectedHlc: deleted.deleteHlc!,
    );
    expect(restored.byTable['projects'], 1);
    expect(restored.byTable['tasks'], 1);
    expect(await projects.find(p.id), isNotNull);
    expect(await liveTaskIds(), [kept]);
  });

  test('refuses when the root changed after the delete, writing nothing',
      () async {
    final p = await projects.create(name: 'P');
    await insertTask(f, projectId: p.id);
    final deleted = await projects.delete(p.id);
    // Another device stamped the tombstoned row again.
    await f.db.customStatement(
      "UPDATE projects SET hlc = 'zzzz-newer' WHERE id = ?",
      [p.id],
    );
    await expectLater(
      tombstones.restore('projects', p.id, expectedHlc: deleted.deleteHlc!),
      throwsA(isA<RestoreRefused>()),
    );
    expect(await projects.find(p.id), isNull);
    expect(await liveTaskIds(), isEmpty);
  });

  test('refuses to bring a task back under a project that is still deleted',
      () async {
    final p = await projects.create(name: 'P');
    final task = await insertTask(f, projectId: p.id);
    final taskDelete = await deleteTask(f, task);
    await projects.delete(p.id);
    await expectLater(
      tombstones.restore('tasks', task, expectedHlc: taskDelete.deleteHlc!),
      throwsA(isA<RestoreBlocked>()),
    );
    expect(await liveTaskIds(), isEmpty);
  });

  test(
      'a project whose area was deleted since comes back unassigned only '
      'when asked', () async {
    final area = await areas.create(name: 'A');
    final p = await projects.create(name: 'P', areaId: area.id);
    final deleted = await projects.delete(p.id);
    await areas.deleteCascading(area.id);

    await expectLater(
      tombstones.restore('projects', p.id, expectedHlc: deleted.deleteHlc!),
      throwsA(isA<RestoreBlocked>()),
    );
    expect(await projects.find(p.id), isNull);

    await tombstones.restore(
      'projects',
      p.id,
      expectedHlc: deleted.deleteHlc!,
      unlinkDeadParents: true,
    );
    final back = await projects.find(p.id);
    expect(back, isNotNull);
    expect(back!.areaId, isNull);
  });

  test('restoring a live row throws; a restored tag regains its links',
      () async {
    final t = await tags.create(name: 'x');
    expect(
      () => tombstones.restore('tags', t.id, expectedHlc: 'any'),
      throwsA(isA<StateError>()),
    );
    final task = await insertTask(f);
    await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
    final deleted = await tags.delete(t.id);
    expect(deleted.byTable['task_tags'], 1);
    final back = await tombstones.restore(
      'tags',
      t.id,
      expectedHlc: deleted.deleteHlc!,
    );
    expect(back.byTable['task_tags'], 1);
    expect((await tags.usageCounts())[t.id]!.tasks, 1);
  });

  test('a failure leaves the delete in place (atomic)', () async {
    final p = await projects.create(name: 'P');
    await insertTask(f, projectId: p.id);
    final deleted = await projects.delete(p.id);
    // Make the task update fail midway: the revive of the root already ran.
    await f.db.customStatement('''
      CREATE TRIGGER fail_task_revive BEFORE UPDATE ON tasks
      WHEN NEW.deleted_at IS NULL
      BEGIN SELECT RAISE(ABORT, 'boom'); END
    ''');
    await expectLater(
      tombstones.restore('projects', p.id, expectedHlc: deleted.deleteHlc!),
      throwsA(anything),
    );
    expect(await projects.find(p.id), isNull);
    expect(await liveTaskIds(), isEmpty);
  });

  Future<int> liveCount(String table) async => (await f.db
          .customSelect(
            'SELECT COUNT(*) AS n FROM $table WHERE deleted_at IS NULL',
          )
          .getSingle())
      .read<int>('n');

  group('other parents of revived children', () {
    test('membership under a tag deleted since stays tombstoned', () async {
      final p = await projects.create(name: 'P');
      final task = await insertTask(f, projectId: p.id);
      final t = await tags.create(name: 'x');
      await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
      final deleted = await projects.delete(p.id);
      await tags.delete(t.id);

      final back = await tombstones.restore(
        'projects',
        p.id,
        expectedHlc: deleted.deleteHlc!,
      );
      expect(back.byTable['tasks'], 1);
      expect(back.byTable['task_tags'], isNull);
      expect(back.skippedByTable['task_tags'], 1);
      expect(await liveCount('task_tags'), 0);
      expect(await liveCount('tasks'), 1);
    });

    test('counts equal rows actually revived; live tag keeps its link',
        () async {
      final p = await projects.create(name: 'P');
      final task = await insertTask(f, projectId: p.id);
      final dead = await tags.create(name: 'dead');
      final live = await tags.create(name: 'live');
      await f.insert('task_tags', {'task_id': task, 'tag_id': dead.id});
      await f.insert('task_tags', {'task_id': task, 'tag_id': live.id});
      final deleted = await projects.delete(p.id);
      await tags.delete(dead.id);
      final back = await tombstones.restore(
        'projects',
        p.id,
        expectedHlc: deleted.deleteHlc!,
      );
      expect(back.total, 3); // project, task, one membership
      expect(back.skippedTotal, 1);
      expect(await liveCount('task_tags'), back.byTable['task_tags']);
      expect(await liveCount('tasks'), back.byTable['tasks']);
      expect(await liveCount('projects'), back.byTable['projects']);
    });

    test('a task whose project is dead stays tombstoned on tag restore',
        () async {
      final p = await projects.create(name: 'P');
      final task = await insertTask(f, projectId: p.id);
      final t = await tags.create(name: 'x');
      await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
      final tagDelete = await tags.delete(t.id);
      await projects.delete(p.id);
      final back = await tombstones.restore(
        'tags',
        t.id,
        expectedHlc: tagDelete.deleteHlc!,
      );
      expect(back.byTable['tags'], 1);
      expect(back.skippedByTable['task_tags'], 1);
      expect(await liveCount('task_tags'), 0);
    });
  });

  group('uniqueness clashes are refused', () {
    Future<void> expectRefused(
      Future<Object?> Function() run,
      RestoreRefusalReason reason,
    ) async {
      await expectLater(
        run(),
        throwsA(
          isA<RestoreRefused>().having((e) => e.reason, 'reason', reason),
        ),
      );
    }

    test('live tag with the same name', () async {
      final t = await tags.create(name: 'x');
      final deleted = await tags.delete(t.id);
      await tags.create(name: 'x');
      await expectRefused(
        () => tombstones.restore('tags', t.id, expectedHlc: deleted.deleteHlc!),
        RestoreRefusalReason.tagNameTaken,
      );
      expect(await liveCount('tags'), 1);
    });

    test('Arabic variant of the name', () async {
      final t = await tags.create(name: 'كتاب');
      final deleted = await tags.delete(t.id);
      await tags.create(name: 'کتاب'); // Persian kaf
      await expectRefused(
        () => tombstones.restore('tags', t.id, expectedHlc: deleted.deleteHlc!),
        RestoreRefusalReason.tagNameTaken,
      );
    });

    test('task number reused', () async {
      final task = await insertTask(f);
      final deleted = await deleteTask(f, task);
      final number = (await f.db.customSelect(
        'SELECT task_number FROM tasks WHERE id = ?',
        variables: [Variable<String>(task)],
      ).getSingle())
          .read<String>('task_number');
      await f.insert('tasks', {
        'task_number': number,
        'title': 'New',
        'status': TaskStatus.notStarted.dbValue,
        'priority': Priority.medium.dbValue,
        'position': 0,
        'is_template': 0,
        'is_archived': 0,
      });
      await expectRefused(
        () =>
            tombstones.restore('tasks', task, expectedHlc: deleted.deleteHlc!),
        RestoreRefusalReason.taskNumberTaken,
      );
    });

    test('duplicate membership pair', () async {
      final task = await insertTask(f);
      final t = await tags.create(name: 'x');
      final m1 = await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
      final deleted = await tombstones.softDelete('task_tags', m1);
      await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
      await expectRefused(
        () => tombstones.restore('task_tags', m1,
            expectedHlc: deleted.deleteHlc!),
        RestoreRefusalReason.duplicateMembership,
      );
    });
  });

  test('inTransaction hook failure rolls the restore back', () async {
    final p = await projects.create(name: 'P');
    final deleted = await projects.delete(p.id);
    await expectLater(
      tombstones.restore(
        'projects',
        p.id,
        expectedHlc: deleted.deleteHlc!,
        inTransaction: () async => throw StateError('boom'),
      ),
      throwsA(isA<StateError>()),
    );
    expect(await projects.find(p.id), isNull);
  });

  test('area undo re-assigns projects atomically', () async {
    final area = await areas.create(name: 'A');
    final p1 = await projects.create(name: 'P1', areaId: area.id);
    final p2 = await projects.create(name: 'P2', areaId: area.id);
    final deleted = await areas.deleteKeepingProjects(area.id);
    final hlcs = {
      for (final id in [p1.id, p2.id]) id: (await projects.find(id))!.hlc,
    };
    await f.db.customStatement('''
      CREATE TRIGGER fail_assign BEFORE UPDATE ON projects
      WHEN NEW.area_id IS NOT NULL AND NEW.id = '${p2.id}'
      BEGIN SELECT RAISE(ABORT, 'boom'); END
    ''');
    await expectLater(
      areas.undoDeleteKeepingProjects(
        area.id,
        expectedHlc: deleted.deleteHlc!,
        projectHlcs: hlcs,
      ),
      throwsA(anything),
    );
    expect(await areas.find(area.id), isNull);
    expect((await projects.find(p1.id))!.areaId, isNull);

    await f.db.customStatement('DROP TRIGGER fail_assign');
    await areas.undoDeleteKeepingProjects(
      area.id,
      expectedHlc: deleted.deleteHlc!,
      projectHlcs: hlcs,
    );
    expect((await projects.find(p1.id))!.areaId, area.id);
    expect((await projects.find(p2.id))!.areaId, area.id);
  });
}
