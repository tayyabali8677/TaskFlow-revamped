/// What the activity log screen reads (S-78): a range of days, how many entries
/// "clear old" would remove, and which referenced rows still exist.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late Fixture fixture;
  late TaskFlowDatabase db;
  late ActivityRepository activity;

  Future<void> at(DateTime when, String name,
      {ActivityAction action = ActivityAction.created,
      String type = 'task',
      String? id}) async {
    fixture.clock.millis = when.millisecondsSinceEpoch;
    await activity.record(
      action: action,
      entityType: type,
      entityId: id ?? name,
      entityName: name,
    );
  }

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    await fixture.installDevice();
    db = fixture.db;
    activity = ActivityRepository(db, fixture.sync);
  });
  tearDown(() => db.close());

  test('entriesBetween bounds by local day, newest first, and limits',
      () async {
    await at(DateTime(2026, 10, 1, 9), 'old');
    await at(DateTime(2026, 10, 15, 9), 'mid');
    await at(DateTime(2026, 10, 15, 18), 'mid late');
    await at(DateTime(2026, 11, 1, 9), 'new');

    final all = await activity.entriesBetween();
    expect(all.map((e) => e.entityName), ['new', 'mid late', 'mid', 'old']);

    final range = await activity.entriesBetween(
      from: LocalDate(2026, 10, 10),
      to: LocalDate(2026, 10, 31),
    );
    expect(range.map((e) => e.entityName), ['mid late', 'mid']);

    final from = await activity.entriesBetween(from: LocalDate(2026, 10, 15));
    expect(from, hasLength(3));
    final to = await activity.entriesBetween(to: LocalDate(2026, 10, 1));
    expect(to.single.entityName, 'old');

    expect(await activity.entriesBetween(limit: 2), hasLength(2));
  });

  test('a cleared entry is not listed and not counted', () async {
    await at(DateTime(2026, 10, 1, 9), 'old');
    await at(DateTime(2026, 11, 1, 9), 'new');
    expect(await activity.countBefore(LocalDate(2026, 10, 15)), 1);
    expect(await activity.countBefore(LocalDate(2026, 10, 1)), 0);
    expect(await activity.clearBefore(LocalDate(2026, 10, 15)), 1);
    expect(await activity.countBefore(LocalDate(2026, 12, 1)), 1);
    final left = await activity.entriesBetween();
    expect(left.single.entityName, 'new');
  });

  test('existing names the rows that are still there', () async {
    final tombstones = TombstoneService(db, fixture.sync);
    final tasks = TaskRepository(db, fixture.sync, tombstones);
    final kept = await tasks.create(title: 'kept');
    final gone = await tasks.create(title: 'gone');
    await tasks.delete(gone.id);
    final found = await activity.existing('task', [kept.id, gone.id, 'nope']);
    expect(found, {kept.id});
    // A type this version cannot look up is neither existing nor gone.
    expect(await activity.existing('whiteboard', [kept.id]), isNull);
    expect(await activity.existing('task', const []), isEmpty);
  });

  test('existing handles more ids than one statement carries', () async {
    final ids = [for (var i = 0; i < 1200; i++) 'missing-$i'];
    expect(await activity.existing('task', ids), isEmpty);
  });
}
