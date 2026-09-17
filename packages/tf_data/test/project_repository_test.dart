/// Tests for `lib/src/repository/project_repository.dart`.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late ProjectRepository repo;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = ProjectRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
  });

  tearDown(() => fixture.db.close());

  test('create stamps the tracking columns and rejects a blank name',
      () async {
    final project = await repo.create(name: 'Rewrite');
    expect(project.hlc, fixture.sync.lastIssued.toString());
    expect(() => repo.create(name: ''), throwsArgumentError);
  });

  test('honours dates and description', () async {
    final start = LocalDate(2026, 3, 1);
    final due = LocalDate(2026, 4, 1);
    final project = await repo.create(
      name: 'Rewrite',
      description: 'Ground-up Flutter rebuild',
      startDate: start,
      dueDate: due,
    );

    expect(project.description, 'Ground-up Flutter rebuild');
    expect(project.startDate, start);
    expect(project.dueDate, due);
  });

  test('listForArea(null) returns only projects with no area', () async {
    final areaId = await fixture.insert('areas', {
      'name': 'Work',
      'position': 0,
      'archived': 0,
    });
    await repo.create(name: 'Has an area', areaId: areaId);
    final orphan = await repo.create(name: 'No area');

    final result = await repo.listForArea(null);

    expect(result.map((r) => r.id), [orphan.id]);
  });

  test('listForArea excludes a tombstoned project', () async {
    final kept = await repo.create(name: 'Kept');
    final gone = await repo.create(name: 'Gone');
    await repo.delete(gone.id);

    expect((await repo.listForArea(null)).map((r) => r.id), [kept.id]);
  });

  test('delete cascades to its tasks', () async {
    final project = await repo.create(name: 'Rewrite');
    final taskId = await fixture.insert('tasks', {
      'project_id': project.id,
      'task_number': 'A-1',
      'title': 'Do the thing',
      'status': TaskStatus.notStarted.dbValue,
      'priority': Priority.medium.dbValue,
      'position': 0,
    });

    final counts = await repo.delete(project.id);

    expect(counts.byTable['projects'], 1);
    expect(await fixture.isLive('tasks', taskId), isFalse);
  });
}
