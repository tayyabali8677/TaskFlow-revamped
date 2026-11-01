/// Tests for `TombstoneService.restore` (undo of a soft delete).
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';
import 'support/org_helpers.dart';

void main() {
  late Fixture f;
  late ProjectRepository projects;
  late TagRepository tags;

  setUp(() async {
    f = Fixture(openTestDatabase());
    await f.installDevice();
    projects = ProjectRepository(f.db, f.sync, tombstonesFor(f));
    tags = TagRepository(f.db, f.sync, tombstonesFor(f));
  });
  tearDown(() => f.db.close());

  test('restores a project and the tasks its delete removed, not older ones',
      () async {
    final p = await projects.create(name: 'P');
    final kept = await insertTask(f, projectId: p.id);
    final earlier = await insertTask(f, projectId: p.id);
    await deleteTask(f, earlier);
    await Future<void>.delayed(const Duration(milliseconds: 5));

    final counts = await projects.delete(p.id);
    expect(counts.byTable['tasks'], 1);
    expect(await projects.find(p.id), isNull);

    final restored = await tombstonesFor(f).restore('projects', p.id);
    expect(restored.byTable['projects'], 1);
    expect(restored.byTable['tasks'], 1);
    expect(await projects.find(p.id), isNotNull);
    final live = await f.db
        .customSelect('SELECT id FROM tasks WHERE deleted_at IS NULL')
        .get();
    expect([for (final r in live) r.read<String>('id')], [kept]);
  });

  test('restoring a live row throws; a restored tag regains its links',
      () async {
    final t = await tags.create(name: 'x');
    expect(
      () => tombstonesFor(f).restore('tags', t.id),
      throwsA(isA<StateError>()),
    );
    final task = await insertTask(f);
    await f.insert('task_tags', {'task_id': task, 'tag_id': t.id});
    final deleted = await tags.delete(t.id);
    expect(deleted.byTable['task_tags'], 1);
    final back = await tombstonesFor(f).restore('tags', t.id);
    expect(back.byTable['task_tags'], 1);
    expect((await tags.usageCounts())[t.id]!.tasks, 1);
  });
}
