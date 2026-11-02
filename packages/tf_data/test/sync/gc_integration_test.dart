/// P2-T15: tombstone garbage collection with peers, the maintenance job and
/// the health numbers, on real databases.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../support/fixture.dart';
import 'support/peer.dart';

const Duration _day = Duration(days: 1);

void main() {
  late TestClock clock;
  late InMemoryMailboxHub hub;
  final open = <Peer>[];

  Future<Peer> peer(int i) async {
    final p = await Peer.open(
      discriminator: peerDiscriminators[i],
      hub: hub,
      clock: clock,
    );
    open.add(p);
    return p;
  }

  setUp(() {
    clock = TestClock();
    hub = InMemoryMailboxHub(nowMs: clock.call);
  });

  tearDown(() async {
    for (final p in open) {
      await p.close();
    }
    open.clear();
  });

  DateTime now() => DateTime.fromMillisecondsSinceEpoch(clock.millis);

  Future<void> round(List<Peer> ps, {int times = 3}) async {
    for (var i = 0; i < times; i++) {
      clock.advance(const Duration(minutes: 1));
      for (final p in ps) {
        final r = await p.service.sync();
        expect(r.errors, isEmpty, reason: p.id);
      }
    }
  }

  group('the collector with an ack floor', () {
    late Peer a;

    setUp(() async {
      a = await peer(0);
    });

    Future<({String project, String task, String sub})> tree() async {
      final p = await a.projects.create(name: 'P');
      final t = await a.tasks.create(projectId: p.id, title: 'T');
      final s = await a.subtasks.create(taskId: t.id, title: 'S');
      await a.projects.delete(p.id);
      return (project: p.id, task: t.id, sub: s.id);
    }

    test('inside the retention window nothing goes, whatever the peers say',
        () async {
      await tree();
      clock.advance(const Duration(days: 30));
      final removed = await TombstoneCollector(a.db).purge(
        now: now(),
        floor: AckFloor((_) => true),
      );
      expect(removed, isEmpty);
    });

    test('outside the window a tombstone nobody has acknowledged stays',
        () async {
      await tree();
      clock.advance(const Duration(days: 100));
      final removed = await TombstoneCollector(a.db).purge(
        now: now(),
        floor: AckFloor((_) => false),
      );
      expect(removed, isEmpty);
      expect(await a.count('SELECT COUNT(*) AS n FROM tasks'), 1);
    });

    test('acknowledged tombstones go children first, leaving no trace',
        () async {
      await tree();
      clock.advance(const Duration(days: 100));
      final seen = <String>[];
      final removed = await TombstoneCollector(a.db).purge(
        now: now(),
        floor: AckFloor((t) {
          seen.add(t.table);
          return true;
        }),
      );
      expect(removed, {'projects': 1, 'tasks': 1, 'subtasks': 1});
      // Children before parents: a parent is only offered once its subtree
      // is gone.
      expect(seen, ['subtasks', 'tasks', 'projects']);
      expect(await a.db.foreignKeyViolations(), isEmpty);
      for (final t in ['projects', 'tasks', 'subtasks']) {
        expect(await a.count('SELECT COUNT(*) AS n FROM $t'), 0);
        expect(
          await a.count(
            "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = '$t'",
          ),
          0,
        );
      }
      expect(await a.count('SELECT COUNT(*) AS n FROM sync_outbox'), 0);
    });

    test('without a floor the retention window alone decides, as before',
        () async {
      await tree();
      clock.advance(const Duration(days: 100));
      final removed = await TombstoneCollector(a.db).purge(now: now());
      expect(removed, {'projects': 1, 'tasks': 1, 'subtasks': 1});
    });

    test('a tombstone with the merge marker is old enough at once', () async {
      final g = await a.tags.create(name: 'dup');
      await a.db.withCaptureSuspended(
        () => a.db.customStatement(
          'UPDATE tags SET deleted_at = 0 WHERE id = ?',
          [g.id],
        ),
      );
      final removed = await TombstoneCollector(a.db).purge(
        now: now(),
        floor: AckFloor((t) => t.deletedAt == 0),
      );
      expect(removed, {'tags': 1});
    });
  });

  group('peers decide', () {
    test('an active peer that has not seen the delete holds it back', () async {
      final a = await peer(0);
      final b = await peer(1);
      final task = await a.tasks.create(title: 'T');
      await round([a, b]);

      clock.advance(_day);
      await a.tasks.delete(task.id); // A is offline: nothing is sent
      final deletedAt = clock.millis;

      clock.advance(const Duration(days: 90));
      await b.service.sync(); // B shows up, fresh, without the delete
      clock.advance(_day);

      // A is past the retention window, but B has not acknowledged.
      final held = await a.service.runGc();
      expect(held.purged, 0);
      expect(held.skippedReason, isNull);
      expect(await a.count('SELECT COUNT(*) AS n FROM tasks'), 1);
      expect(clock.millis - deletedAt, greaterThan(90 * 86400000));

      // Once B has read the delete and A has heard so, it goes.
      await round([a, b], times: 3);
      final gone = await a.service.runGc();
      expect(gone.purged, 1);
      expect(gone.excludedStale, isEmpty);
      expect(gone.epoch, 0);
      expect(await a.count('SELECT COUNT(*) AS n FROM tasks'), 0);
      expect(await a.db.foreignKeyViolations(), isEmpty);
      expect(await a.count('SELECT COUNT(*) AS n FROM sync_outbox'), 0);

      // B is not held back by A: it was the one that acknowledged.
      expect((await b.service.runGc()).purged, 1);
      expect(await b.count('SELECT COUNT(*) AS n FROM tasks'), 0);
    });

    test(
        'the collector with the engine\'s floor purges exactly what the '
        'engine would', () async {
      final a = await peer(0);
      final b = await peer(1);
      final task = await a.tasks.create(title: 'T');
      await round([a, b]);
      await a.tasks.delete(task.id);
      await round([a, b]);
      clock.advance(const Duration(days: 95));
      await round([a, b]);

      final plan = await a.service.engine.gcPlan();
      final removed = await TombstoneCollector(a.db).purge(
        now: now(),
        floor: AckFloor.fromPlan(plan),
      );
      expect(removed, {'tasks': 1});
    });

    test(
        'a stale peer is left out, the epoch advances, and when it returns '
        'it cannot bring back what was purged', () async {
      final a = await peer(0);
      final b = await peer(1);
      final c = await peer(2);
      final gone = await a.tasks.create(title: 'to be purged');
      final keep = await a.tasks.create(title: 'stays');
      await round([a, b, c]);

      // C goes quiet. Before it does, nothing here has been deleted.
      clock.advance(const Duration(days: 1));
      await a.tasks.delete(gone.id);
      await round([a, b]);

      // Weeks pass. C edits the task it still believes in, offline, and also
      // makes a new one.
      clock.advance(const Duration(days: 50));
      await c.tasks.update(gone.id, title: const Value('edited on C'));
      final fresh = await c.tasks.create(title: 'made on C while away');

      clock.advance(const Duration(days: 50));
      await round([a, b]);
      final r = await a.service.runGc();
      expect(r.purged, 1);
      expect(r.excludedStale, [c.id]);
      expect(r.epoch, 1);
      expect(await a.service.engine.gcEpoch(), 1);
      await round([a, b]);
      // B either purges it itself or drops it when it catches up to the epoch.
      await b.service.runGc();
      expect(await b.service.store.read('tasks', gone.id), isNull);

      // C comes back.
      await round([c, a, b]);
      final status = await c.service.sync();
      expect(status.errors, isEmpty);

      for (final p in [a, b, c]) {
        expect(await p.tasks.find(gone.id), isNull, reason: p.id);
        expect(await p.service.store.read('tasks', gone.id), isNull,
            reason: '${p.id}: the purged row stayed purged');
        expect(await p.tasks.find(keep.id), isNotNull, reason: p.id);
        expect(await p.tasks.find(fresh.id), isNotNull,
            reason: '${p.id}: work made offline is not lost');
      }
      // The edit to the purged row is kept aside on C, not pushed, not lost.
      final aside = await c.service.store.readParked(
        reason: ParkReason.quarantine,
      );
      expect(aside.map((x) => x.row.id), contains(gone.id));
      expect(await c.service.engine.gcEpoch(), 1);
      expect(await a.db.foreignKeyViolations(), isEmpty);
      expect(await c.db.foreignKeyViolations(), isEmpty);
    });
  });

  group('SyncMaintenance', () {
    test('runs once a day, not more', () async {
      final a = await peer(0);
      final m = SyncMaintenance(
        db: a.db,
        service: a.service,
        nowMs: clock.call,
      );
      expect(await m.runIfDue(), isNotNull);
      clock.advance(const Duration(hours: 5));
      expect(await m.runIfDue(), isNull);
      clock.advance(const Duration(hours: 20));
      expect(await m.runIfDue(), isNotNull);
    });

    test('purges through the engine and reports it', () async {
      final a = await peer(0);
      final b = await peer(1);
      final task = await a.tasks.create(title: 'T');
      await round([a, b]);
      await a.tasks.delete(task.id);
      await round([a, b]);
      clock.advance(const Duration(days: 95));
      await round([a, b]);

      final m = SyncMaintenance(
        db: a.db,
        service: a.service,
        nowMs: clock.call,
      );
      final before = await m.health();
      expect(before.tombstones, {'tasks': 1});
      expect(before.peers.map((p) => p.deviceId), [b.id]);
      expect(before.peers.single.stale, isFalse);

      final report = await m.run();
      expect(report.purged, {'tasks': 1});
      expect(report.purgedTotal, 1);
      expect(report.gc!.skippedReason, isNull);
      expect(report.health.tombstones, isEmpty);
      expect(report.health.orphanClockRows, 0);
      // The last report is kept for the diagnostics screen.
      expect(
        (await a.db
                .customSelect(
                  "SELECT value FROM sync_state WHERE key = "
                  "'${SyncMaintenance.lastReportKey}'",
                )
                .getSingle())
            .read<String>('value'),
        contains('"purgedTotal":1'),
      );
    });

    test('without a sync group the retention window alone decides', () async {
      final a = await peer(0);
      final task = await a.tasks.create(title: 'T');
      await a.tasks.delete(task.id);
      final m = SyncMaintenance(db: a.db, nowMs: clock.call);
      expect((await m.run()).purged, isEmpty);
      clock.advance(const Duration(days: 91));
      expect((await m.run()).purged, {'tasks': 1});
    });

    test('bookkeeping about rows that are gone is cleaned up and counted',
        () async {
      final a = await peer(0);
      await a.db.customStatement(
        'INSERT INTO sync_field_clock (entity_table, row_id, column_name, hlc) '
        "VALUES ('tasks', 'ghost', 'title', ?)",
        [a.context.stamp().hlcSql],
      );
      await a.db.customStatement(
        "INSERT INTO sync_outbox (entity_table, row_id) VALUES ('tasks', 'ghost')",
      );
      final m = SyncMaintenance(db: a.db, nowMs: clock.call);
      expect((await m.health()).orphanClockRows, 1);
      final report = await m.run();
      expect(report.clocksRemoved, 1);
      expect(report.queueRemoved, 1);
      expect(report.health.orphanClockRows, 0);
    });

    test('health counts what sync is holding', () async {
      final a = await peer(0);
      final b = await peer(1);
      final t = await a.tasks.create(title: 'T', notes: 'x');
      await round([a, b]);
      await a.tasks.update(t.id, notes: const Value('from a'));
      clock.advance(const Duration(seconds: 1));
      await b.tasks.update(t.id, notes: const Value('from b'));
      await round([a, b]);
      await a.areas.create(name: 'queued');
      // A row waiting for a parent.
      await a.service.store.park([
        ParkedRow(
          (await a.service.store.read('tasks', t.id))!,
          ParkReason.clockSkew,
          1,
        ),
      ]);

      final h = await SyncMaintenance(
        db: a.db,
        service: a.service,
        nowMs: clock.call,
      ).health();
      expect(h.outboxRows, 1);
      expect(h.fieldClockRows, greaterThan(20));
      expect(h.conflicts, 1);
      expect(h.parked, {'clockSkew': 1});
      expect(h.parkedTotal, 1);
      expect(h.mergedAway, 0);
      expect(h.peers.single.deviceId, b.id);
      expect(
        h.peers.single.lastSeenMs,
        lessThanOrEqualTo(clock.millis),
      );
      expect(
        (await a.db.customSelect(
          'SELECT COUNT(*) AS n FROM sync_conflict WHERE row_id = ?',
          variables: [Variable<String>(t.id)],
        ).getSingle())
            .read<int>('n'),
        1,
      );
    });
  });
}
