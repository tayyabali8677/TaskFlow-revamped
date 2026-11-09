/// Two or three installs, each with its own database and the real
/// repositories, syncing through the real engine over an in-memory mailbox.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../support/fixture.dart';
import 'support/peer.dart';

void main() {
  late TestClock clock;
  late InMemoryMailboxHub hub;
  late List<Peer> peers;

  Future<Peer> open(int i) => Peer.open(
        discriminator: peerDiscriminators[i],
        hub: hub,
        clock: clock,
      );

  setUp(() async {
    clock = TestClock();
    hub = InMemoryMailboxHub(nowMs: clock.call);
    peers = [await open(0), await open(1), await open(2)];
  });

  tearDown(() async {
    for (final p in peers) {
      await p.close();
    }
  });

  /// Syncs every peer in turn, several rounds, with time passing.
  Future<void> settle([List<Peer>? which]) async {
    final ps = which ?? peers;
    for (var round = 0; round < 4; round++) {
      clock.advance(const Duration(seconds: 30));
      for (final p in ps) {
        final r = await p.service.sync();
        expect(r.errors, isEmpty, reason: '${p.id} round $round');
        expect(r.status, SyncStatus.ok);
      }
    }
  }

  Future<void> expectConverged([List<Peer>? which]) async {
    final ps = which ?? peers;
    final first = await ps.first.dump(envelope: false);
    for (final p in ps.skip(1)) {
      expect(await p.dump(envelope: false), first, reason: p.id);
      expect(await p.service.store.digest(),
          await ps.first.service.store.digest());
    }
    for (final p in ps) {
      expect(await p.db.foreignKeyViolations(), isEmpty, reason: p.id);
      expect(await p.service.store.readParked(), isEmpty, reason: p.id);
    }
  }

  test('a task tree made on one install appears on the others', () async {
    final a = peers[0];
    final area = await a.areas.create(name: 'Work');
    final project = await a.projects.create(areaId: area.id, name: 'Rewrite');
    final task = await a.tasks.create(
      projectId: project.id,
      title: 'Audit',
      notes: 'first',
    );
    final sub = await a.subtasks.create(taskId: task.id, title: 'Read');
    final tag = await a.tags.create(name: 'urgent');
    await a.taskTags.add(taskId: task.id, tagId: tag.id);

    await settle();

    for (final p in peers.skip(1)) {
      expect((await p.tasks.find(task.id))!.title, 'Audit');
      expect((await p.tasks.find(task.id))!.notes, 'first');
      expect((await p.subtasks.find(sub.id))!.title, 'Read');
      expect(await p.taskTags.tagIdsForTask(task.id), [tag.id]);
      expect((await p.projects.find(project.id))!.areaId, area.id);
    }
    await expectConverged();
  });

  test('the outbox is trimmed after a successful push', () async {
    final a = peers[0];
    await a.areas.create(name: 'x');
    expect(
        await a.count('SELECT COUNT(*) AS n FROM sync_outbox'), greaterThan(0));
    final r = await a.service.sync();
    expect(r.pushedSeq, isNotNull);
    expect(await a.count('SELECT COUNT(*) AS n FROM sync_outbox'), 0);
    // Applying what a peer sent does not queue it again.
    await peers[1].service.sync();
    expect(await peers[1].count('SELECT COUNT(*) AS n FROM sync_outbox'), 0);
    // And a later local edit is captured again (the switch came back on).
    await peers[1].areas.create(name: 'y');
    expect(await peers[1].count('SELECT COUNT(*) AS n FROM sync_outbox'), 1);
  });

  test('a push survives rows that vanished from the queue meanwhile', () async {
    final a = peers[0];
    final area = await a.areas.create(name: 'x');
    await a.tombstones.softDelete('areas', area.id);
    clock.advance(const Duration(days: 100));
    // Collected before the first sync: the queue still names the row.
    await TombstoneCollector(a.db)
        .purge(now: DateTime.fromMillisecondsSinceEpoch(clock.millis));
    expect(await a.count('SELECT COUNT(*) AS n FROM areas'), 0);
    await a.db.customStatement(
      "INSERT INTO sync_outbox (entity_table, row_id) VALUES ('areas', '${area.id}')",
    );
    final r = await a.service.sync();
    expect(r.errors, isEmpty);
    expect(await a.count('SELECT COUNT(*) AS n FROM sync_outbox'), 0);
  });

  test('deleting a project on one install removes its tasks everywhere',
      () async {
    final a = peers[0];
    final project = await a.projects.create(name: 'P');
    final task = await a.tasks.create(projectId: project.id, title: 'T');
    final sub = await a.subtasks.create(taskId: task.id, title: 'S');
    await settle();

    await peers[1].projects.delete(project.id);
    // Meanwhile a third install edits the subtask.
    await peers[2].subtasks.update(sub.id, title: const Value('S edited'));
    await settle();

    for (final p in peers) {
      expect(await p.tasks.find(task.id), isNull, reason: p.id);
      expect(await p.subtasks.find(sub.id), isNull, reason: p.id);
      expect(await p.projects.find(project.id), isNull, reason: p.id);
    }
    // The edit survived inside the tombstone, for a later restore.
    final row = await peers[0].service.store.read('subtasks', sub.id);
    expect(row!.isDeleted, isTrue);
    expect(row.fields['title']!.value, 'S edited');
    await expectConverged();
  });

  test('concurrent edits to one note keep both versions', () async {
    final task = await peers[0].tasks.create(title: 'T', notes: 'base');
    await settle();
    await peers[0].tasks.update(task.id, notes: const Value('from A'));
    clock.advance(const Duration(seconds: 1));
    await peers[1].tasks.update(task.id, notes: const Value('from B'));
    await settle();

    final live = (await peers[0].tasks.find(task.id))!.notes;
    expect(live, 'from B');
    final lost = <String>{
      for (final p in peers)
        for (final c in await p.service.store.readConflicts())
          if (c.column == 'notes') c.lostValue! as String,
    };
    expect(lost, {'from A'});
    final stored = await peers[0]
        .db
        .customSelect('SELECT lost_value, entity_table FROM sync_conflict')
        .get();
    expect(stored.length, 1);
    await expectConverged();
  });

  test('edits to different fields of one task both survive', () async {
    final task = await peers[0].tasks.create(title: 'T');
    await settle();
    await peers[0].tasks.update(task.id, title: const Value('renamed'));
    await peers[1].tasks.update(task.id, isPinned: const Value(true));
    await settle();
    for (final p in peers) {
      final t = (await p.tasks.find(task.id))!;
      expect(t.title, 'renamed', reason: p.id);
      expect(t.isPinned, isTrue, reason: p.id);
    }
    await expectConverged();
  });

  group('unique keys', () {
    test('two installs creating the same tag converge on one tag', () async {
      final a = peers[0];
      final b = peers[1];
      final ta = await a.tasks.create(title: 'on A');
      final tb = await b.tasks.create(title: 'on B');
      final tagA = await a.tags.create(name: 'work');
      final tagB = await b.tags.create(name: 'work');
      await a.taskTags.add(taskId: ta.id, tagId: tagA.id);
      await b.taskTags.add(taskId: tb.id, tagId: tagB.id);

      await settle();

      final winner = [tagA.id, tagB.id]..sort();
      for (final p in peers) {
        final live = await p.tags.list();
        expect(live.map((t) => t.id), [winner.first], reason: p.id);
        expect(await p.taskTags.tagIdsForTask(ta.id), [winner.first]);
        expect(await p.taskTags.tagIdsForTask(tb.id), [winner.first]);
      }
      // The loser carries the merge marker, not a delete time.
      final loser = winner.last;
      expect(
        (await a.service.store.read('tags', loser))!.deletedAt.value,
        mergedAwayMarker,
      );
      await expectConverged();
    });

    test('the same collision applied in the other order gives the same result',
        () async {
      // Which device syncs first must not matter.
      Future<List<String>> run(bool aFirst) async {
        final h = InMemoryMailboxHub(nowMs: clock.call);
        final a = await Peer.open(
          discriminator: peerDiscriminators[0],
          hub: h,
          clock: clock,
        );
        final b = await Peer.open(
          discriminator: peerDiscriminators[1],
          hub: h,
          clock: clock,
        );
        final t = await a.tags.create(name: 'same');
        // Same id on both sides so the two orders are comparable.
        await b.tags.create(name: 'same');
        for (final p in aFirst ? [a, b, a, b] : [b, a, b, a]) {
          clock.advance(const Duration(seconds: 5));
          await p.service.sync();
        }
        final live = (await a.tags.list()).map((x) => x.name).toList();
        expect(live, ['same']);
        expect((await b.tags.list()).length, 1);
        expect(t.name, 'same');
        final ids = [
          (await a.tags.list()).single.id,
          (await b.tags.list()).single.id
        ];
        await a.close();
        await b.close();
        return ids;
      }

      final one = await run(true);
      expect(one[0], one[1]);
      final two = await run(false);
      expect(two[0], two[1]);
    });

    test('a membership added to a tag after it lost follows the winner',
        () async {
      final a = peers[0];
      final b = peers[1];
      final tagA = await a.tags.create(name: 'k');
      final tagB = await b.tags.create(name: 'k');
      await settle([a, b]);
      final winner = ([tagA.id, tagB.id]..sort()).first;
      // Both now agree on the winner. A task is tagged afterwards.
      final t = await a.tasks.create(title: 'late');
      await settle([a, b]);
      await a.taskTags.add(taskId: t.id, tagId: winner);
      await settle([a, b]);
      expect(await b.taskTags.tagIdsForTask(t.id), [winner]);
      await expectConverged([a, b]);
    });

    test('two recurrence rules for one task: the oldest stays', () async {
      final a = peers[0];
      final b = peers[1];
      final task = await a.tasks.create(title: 'habit');
      await settle([a, b]);
      final ra = await a.rules.create(
        taskId: task.id,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      clock.advance(const Duration(seconds: 2));
      final rb = await b.rules.create(
        taskId: task.id,
        rule: RecurrenceRule(
            frequency: Frequency.daily, startDate: LocalDate(2026, 1, 1)),
      );
      await settle([a, b]);
      for (final p in [a, b]) {
        final live = await p.db
            .customSelect(
              'SELECT id FROM recurrence_rules WHERE deleted_at IS NULL',
            )
            .get();
        expect(live.map((r) => r.read<String>('id')), [ra.id], reason: p.id);
      }
      expect(rb.id, isNot(ra.id));
      await expectConverged([a, b]);
    });
  });

  group('schema skew', () {
    test(
        'a build behind the group neither pushes nor acknowledges; after the '
        'upgrade its held work goes out', () async {
      final a = peers[0];
      final old = await Peer.open(
        discriminator: peerDiscriminators[3],
        hub: hub,
        clock: clock,
        schemaVersion: 4,
      );
      addTearDown(old.close);

      await a.areas.create(name: 'from the new build');
      await a.service.sync(); // publishes meta at schema 10

      final area = await old.areas.create(name: 'made on the old build');
      final blocked = await old.service.sync();
      expect(blocked.status, SyncStatus.blocked);
      expect(blocked.updateRequiredSchema, 10);
      expect(await hub.mailbox(old.id).listSegments(old.id), isEmpty);
      expect(await old.count('SELECT COUNT(*) AS n FROM areas'), 1);

      // The user updates the app: same database, new build.
      final upgraded = await SyncService.create(
        db: old.db,
        context: old.context,
        mailbox: hub.mailbox(old.id),
        wallMs: clock.call,
      );
      final ok = await upgraded.sync();
      expect(ok.status, SyncStatus.ok);
      expect(ok.pushedSeq, isNotNull);
      await a.service.sync();
      expect((await a.areas.find(area.id))!.name, 'made on the old build');
      expect(await old.areas.list(), hasLength(2));
    });
  });

  test(
      'the same reminder added to one task on two installs parks the second '
      'copy on each (known gap, no resolver)', () async {
    final a = peers[0];
    final b = peers[1];
    final task = await a.tasks.create(title: 'T');
    await settle([a, b]);
    ReminderSpec spec() => ReminderSpec(
          id: Uuid.v7().toString(),
          taskId: task.id,
          mode: ReminderMode.beforeDue,
          offsetMinutes: 15,
        );
    await a.reminders.setForTask(task.id, [spec()]);
    await b.reminders.setForTask(task.id, [spec()]);

    // Nothing throws and the rest of every batch still applies.
    final rounds = <SyncResult>[];
    for (var i = 0; i < 3; i++) {
      clock.advance(const Duration(seconds: 20));
      rounds.add(await a.service.sync());
      rounds.add(await b.service.sync());
    }
    expect(rounds.every((r) => r.status == SyncStatus.ok), isTrue);
    for (final p in [a, b]) {
      final parked = await p.service.store.readParked();
      expect(parked.map((x) => x.reason), [ParkReason.constraint],
          reason: p.id);
      expect(await p.reminders.listForTask(task.id), hasLength(1));
    }
  });
}
