/// Tests for `TombstoneService.restore` (undo of a soft delete).
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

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
}
