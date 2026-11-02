/// A backup restore on a synced device (DECISIONS, "Backup restore and field
/// clocks"): the restored rows keep their clocks, every log is read again, and
/// whatever of the restored data loses to a newer edit is recorded.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_sync/testing.dart' hide canonicalJson;

import '../support/fixture.dart';
import 'support/peer.dart';

void main() {
  late TestClock clock;
  late InMemoryMailboxHub hub;
  late Peer a;
  late Peer b;

  setUp(() async {
    clock = TestClock();
    hub = InMemoryMailboxHub(nowMs: clock.call);
    a = await Peer.open(
        discriminator: peerDiscriminators[0], hub: hub, clock: clock);
    b = await Peer.open(
        discriminator: peerDiscriminators[1], hub: hub, clock: clock);
  });

  tearDown(() async {
    await a.close();
    await b.close();
  });

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      clock.advance(const Duration(seconds: 20));
      for (final p in [a, b]) {
        final r = await p.service.sync();
        expect(r.errors, isEmpty);
      }
    }
  }

  BackupService backupOf(Peer p) => BackupService(
        p.db,
        appVersion: '0.1.0+1',
        now: () => DateTime.fromMillisecondsSinceEpoch(clock.millis),
        syncContext: p.context,
      );

  Future<String?> title(Peer p, String id) async =>
      (await p.tasks.find(id))?.title;

  Future<List<String>> conflicts(Peer p) async => [
        for (final c in await p.service.store.readConflicts())
          '${c.column}=${c.lostValue}',
      ]..sort();

  test('a restore never beats a newer edit, and the groups ends up equal',
      () async {
    final task = await a.tasks.create(title: 'v1');
    await settle();
    final backup = await backupOf(a).createBackup();

    clock.advance(const Duration(minutes: 5));
    await b.tasks.update(task.id, title: const Value('v2 from B'));
    await settle();
    clock.advance(const Duration(minutes: 5));
    await a.tasks.update(task.id, notes: const Value('mine'));
    await settle();
    final bBefore = await b.dump(envelope: false);

    await backupOf(a).restore(backup);
    // Right after the restore A holds the old data...
    expect(await title(a, task.id), 'v1');
    expect((await a.tasks.find(task.id))!.notes, isNull);

    await settle();

    // ...and after syncing it is back on the group's newest, with B untouched.
    expect(await title(a, task.id), 'v2 from B');
    expect((await a.tasks.find(task.id))!.notes, 'mine');
    expect(await b.dump(envelope: false), bBefore);
    expect(await a.dump(envelope: false), bBefore);
    // Nothing the restore brought silently lost: it is on record.
    expect(await conflicts(a), ['notes=null', 'title=v1']);
    expect(await conflicts(b), isEmpty);
    expect(await a.service.store.getState(restoreReconcileKey), isNull);
  });

  test('a row deleted after the backup stays deleted; the restore is recorded',
      () async {
    final keep = await a.tasks.create(title: 'keep');
    final gone = await a.tasks.create(title: 'gone');
    await settle();
    final backup = await backupOf(a).createBackup();

    clock.advance(const Duration(minutes: 5));
    await b.tasks.delete(gone.id);
    await settle();

    await backupOf(a).restore(backup);
    expect((await a.tasks.find(gone.id))!.title, 'gone'); // back for now
    await settle();

    for (final p in [a, b]) {
      expect(await p.tasks.find(gone.id), isNull, reason: p.id);
      expect(await p.tasks.find(keep.id), isNotNull, reason: p.id);
    }
    expect(await conflicts(a), ['deleted_at=null']);
    expect(await a.dump(envelope: false), await b.dump(envelope: false));
  });

  test(
      'rows only the backup has reach the others; unpublished later work is '
      'what a restore discards', () async {
    final x = await a.tasks.create(title: 'only in the backup');
    final backup = await backupOf(a).createBackup();
    final y = await a.tasks.create(title: 'made after, never synced');

    await backupOf(a).restore(backup);
    await settle();

    expect(await title(b, x.id), 'only in the backup');
    expect(await title(a, y.id), isNull);
    expect(await title(b, y.id), isNull);
    expect(await a.dump(envelope: false), await b.dump(envelope: false));
    expect(await conflicts(a), isEmpty);
  });

  test('after the first clean sync ordinary remote edits are not recorded',
      () async {
    final task = await a.tasks.create(title: 'v1');
    await settle();
    final backup = await backupOf(a).createBackup();
    await backupOf(a).restore(backup);
    await settle();
    expect(await a.service.store.getState(restoreReconcileKey), isNull);

    clock.advance(const Duration(minutes: 5));
    await b.tasks.update(task.id, title: const Value('later'));
    await settle();
    expect(await title(a, task.id), 'later');
    expect(await conflicts(a), isEmpty);
  });
}
