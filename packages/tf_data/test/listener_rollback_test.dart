/// The user's write never depends on a listener: a listener that throws must
/// not roll back (or fail) a task write. Uses only the plain constructor.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

final class _Boom implements TaskWriteListener {
  @override
  Future<void> onTaskCreated(TaskRow task) => throw StateError('boom');
  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) =>
      throw StateError('boom');
  @override
  Future<void> onTaskDeleted(TaskRow task) => throw StateError('boom');
  @override
  Future<void> onTaskRestored(TaskRow task) => throw StateError('boom');
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  test('a throwing listener does not roll back or fail the write', () async {
    final fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    final db = fixture.db;
    final tasks = TaskRepository(
      db,
      fixture.sync,
      TombstoneService(db, fixture.sync),
      listener: _Boom(),
    );
    final t = await tasks.create(title: 'Write');
    await tasks.setStatus(t.id, TaskStatus.completed);
    expect((await tasks.find(t.id))!.status, TaskStatus.completed);
    final del = await tasks.bulkDelete({t.id});
    expect(await tasks.find(t.id), isNull);
    await tasks.restoreDeleted(del.deleteHlcs);
    expect(await tasks.find(t.id), isNotNull);
    await db.close();
  });
}
