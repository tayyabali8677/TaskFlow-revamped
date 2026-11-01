/// Tests for `lib/src/repository/area_repository.dart`. See
/// `task_repository_test.dart` for the fuller pattern these follow; this
/// file covers what is distinctive to areas rather than repeating every
/// stamping and tombstone-filtering case already proven there.
library;

import 'package:drift/drift.dart' hide isNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late AreaRepository repo;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = AreaRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
  });

  tearDown(() => fixture.db.close());

  test('create stamps the tracking columns and rejects a blank name', () async {
    final area = await repo.create(name: 'Work');
    expect(area.hlc, fixture.sync.lastIssued.toString());
    expect(area.deletedAt, isNull);
    expect(() => repo.create(name: '  '), throwsArgumentError);
  });

  test('list returns live areas in position order, archived included',
      () async {
    final b = await repo.create(name: 'B', position: 1);
    final a = await repo.create(name: 'A', position: 0);
    await repo.update(b.id, archived: const Value(true));

    final result = await repo.list();

    expect(result.map((r) => r.id), [a.id, b.id]);
    expect(result.firstWhere((r) => r.id == b.id).archived, isTrue);
  });

  test('list excludes a tombstoned area', () async {
    final kept = await repo.create(name: 'Kept');
    final gone = await repo.create(name: 'Gone');
    await repo.deleteKeepingProjects(gone.id);

    expect((await repo.list()).map((r) => r.id), [kept.id]);
  });

  test('delete cascades to its projects', () async {
    final area = await repo.create(name: 'Work');
    final projectId = await fixture.insert('projects', {
      'area_id': area.id,
      'name': 'Rewrite',
      'position': 0,
      'archived': 0,
    });

    final counts = await repo.deleteCascading(area.id);

    expect(counts.byTable['areas'], 1);
    expect(await fixture.isLive('projects', projectId), isFalse);
  });

  test('update throws for an area that does not exist', () async {
    expect(
      () => repo.update('missing', name: const Value('X')),
      throwsStateError,
    );
  });
}
