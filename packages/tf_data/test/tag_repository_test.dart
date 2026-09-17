/// Tests for `lib/src/repository/tag_repository.dart`.
library;

import 'package:drift/drift.dart' hide isNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TagRepository repo;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    repo = TagRepository(
      fixture.db,
      fixture.sync,
      TombstoneService(fixture.db, fixture.sync),
    );
  });

  tearDown(() => fixture.db.close());

  test('create stamps the tracking columns and trims the name', () async {
    final tag = await repo.create(name: '  urgent  ');
    expect(tag.hlc, fixture.sync.lastIssued.toString());
    expect(tag.name, 'urgent');
  });

  test('rejects a blank name', () async {
    expect(() => repo.create(name: '   '), throwsArgumentError);
  });

  test('rejects a duplicate name rather than surfacing the SQL constraint',
      () async {
    await repo.create(name: 'urgent');
    expect(() => repo.create(name: 'urgent'), throwsStateError);
  });

  test('a tombstoned tag\'s name can be reused', () async {
    final gone = await repo.create(name: 'urgent');
    await repo.delete(gone.id);

    final reused = await repo.create(name: 'urgent');
    expect(reused.name, 'urgent');
    expect(reused.id, isNot(gone.id));
  });

  test('list is alphabetical and excludes tombstoned tags', () async {
    final z = await repo.create(name: 'zzz');
    final a = await repo.create(name: 'aaa');
    final gone = await repo.create(name: 'mmm');
    await repo.delete(gone.id);

    expect((await repo.list()).map((t) => t.id), [a.id, z.id]);
  });

  test('update rejects renaming to a name another live tag already has',
      () async {
    await repo.create(name: 'urgent');
    final other = await repo.create(name: 'later');

    expect(
      () => repo.update(other.id, name: const Value('urgent')),
      throwsStateError,
    );
  });

  test('update allows a tag to keep its own name unchanged', () async {
    final tag = await repo.create(name: 'urgent', colour: '#B87333');
    final updated = await repo.update(tag.id,
        name: const Value('urgent'), colour: const Value('#000000'));
    expect(updated.name, 'urgent');
    expect(updated.colour, '#000000');
  });
}
