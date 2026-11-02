/// Adversarial audit of the two switches (`applying`, `gc_running`) and of
/// garbage collection's bookkeeping.
library;

import 'dart:async';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import '../support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late AreaRepository areas;
  late TagRepository tags;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    tombstones = TombstoneService(db, fixture.sync);
    areas = AreaRepository(db, fixture.sync, tombstones);
    tags = TagRepository(db, fixture.sync, tombstones);
  });
  tearDown(() => db.close());

  Future<int> scalar(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  Future<int> outboxFor(String id) =>
      scalar("SELECT COUNT(*) AS n FROM sync_outbox WHERE row_id = '$id'");

  group('withCaptureSuspended', () {
    test('is re-entrant: the inner exit does not switch capture back on',
        () async {
      late String id;
      await db.withCaptureSuspended(() async {
        await db.withCaptureSuspended(() async {});
        id = await fixture.insert('areas', {
          'name': 'remote',
          'position': 0,
          'archived': 0,
        });
      });
      expect(await outboxFor(id), 0,
          reason: 'still inside the outer suspension: must not be captured');
      expect(await scalar('SELECT applying AS n FROM sync_apply_state'), 0);
    });

    test('a local write racing the suspension is not lost', () async {
      final gate = Completer<void>();
      final suspended = db.withCaptureSuspended(() => gate.future);
      // Let the suspended body start, then write locally while it is open.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final local = areas.create(name: 'typed by the user');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      gate.complete();
      await suspended;
      final area = await local;
      expect(await outboxFor(area.id), 1,
          reason: 'a user write must never fall into a suspension window');
      expect(
        await scalar(
            "SELECT COUNT(*) AS n FROM sync_field_clock WHERE row_id = '${area.id}'"),
        greaterThan(0),
      );
    });
  });

  group('withPhysicalDeleteAllowed', () {
    test('is re-entrant: the inner exit does not lift the lift', () async {
      final tag = await tags.create(name: 'x');
      await tombstones.softDelete('tags', tag.id);
      await db.withPhysicalDeleteAllowed(() async {
        await db.withPhysicalDeleteAllowed(() async {});
        await db.customStatement('DELETE FROM tags WHERE id = ?', [tag.id]);
      });
      expect(await fixture.exists('tags', tag.id), isFalse);
    });

    test('a hard delete racing the lift is still refused', () async {
      final tag = await tags.create(name: 'x');
      final gate = Completer<void>();
      final lifted = db.withPhysicalDeleteAllowed(() => gate.future);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final sneaky =
          db.customStatement('DELETE FROM tags WHERE id = ?', [tag.id]);
      final outcome = sneaky.then((_) => 'deleted', onError: (_) => 'refused');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      gate.complete();
      await lifted;
      expect(await outcome, 'refused');
      expect(await fixture.exists('tags', tag.id), isTrue);
    });
  });

  group('garbage collection bookkeeping', () {
    test('purging a tombstone leaves no field clocks behind', () async {
      final tag = await tags.create(name: 'gone');
      final keep = await tags.create(name: 'kept');
      await tombstones.softDelete('tags', tag.id);
      final removed = await TombstoneCollector(db).purge(
        now: DateTime.fromMillisecondsSinceEpoch(
          fixture.clock.millis + const Duration(days: 91).inMilliseconds,
        ),
      );
      expect(removed['tags'], 1);
      expect(
        await scalar("SELECT COUNT(*) AS n FROM sync_field_clock "
            "WHERE entity_table = 'tags' AND row_id = '${tag.id}'"),
        0,
        reason: 'clocks of a row that no longer exists are garbage',
      );
      expect(
        await scalar("SELECT COUNT(*) AS n FROM sync_field_clock "
            "WHERE entity_table = 'tags' AND row_id = '${keep.id}'"),
        greaterThan(0),
      );
    });
  });
}
