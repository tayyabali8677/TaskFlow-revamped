/// The clock must never start behind data already in the database: after a
/// restart, and after a restore from a device whose clock ran ahead.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

String hlcAt(int millis, [int counter = 0, String disc = 'abcdef0123456789']) =>
    Hlc(millis: millis, counter: counter, deviceId: disc).toString();

void main() {
  late TaskFlowDatabase db;
  setUp(() => db = openTestDatabase());
  tearDown(() => db.close());

  test('string order equals Hlc order (why MAX(hlc) is sound)', () {
    final rnd = Random(4);
    String hex16() =>
        List.generate(16, (_) => rnd.nextInt(16).toRadixString(16)).join();
    final all = [
      for (var i = 0; i < 500; i++)
        Hlc(
          millis: rnd.nextInt(1 << 20) * rnd.nextInt(1 << 20),
          counter: rnd.nextInt(3),
          deviceId: hex16(),
        ),
    ];
    for (var i = 0; i + 1 < all.length; i++) {
      expect(
        all[i].toString().compareTo(all[i + 1].toString()).sign,
        all[i].compareTo(all[i + 1]).sign,
      );
    }
  });

  test('maxHlc is null on an empty database', () async {
    expect(await db.maxHlc(), isNull);
  });

  test('maxHlc is the greatest across every replicating table', () async {
    final f = Fixture(db);
    await f.installDevice();
    final tree = await f.seedTree();
    await db.customStatement(
      'UPDATE tags SET hlc = ? WHERE id = ?',
      [hlcAt(9000000000000, 3), tree.tagId],
    );
    await db.customStatement(
      'UPDATE subtasks SET hlc = ? WHERE id = ?',
      [hlcAt(9000000000000, 2), tree.subtaskId],
    );
    expect((await db.maxHlc())!.toString(), hlcAt(9000000000000, 3));
  });

  test('a restore advances a running clock past every restored HLC', () async {
    final source = openTestDatabase();
    addTearDown(source.close);
    final f = Fixture(source);
    await f.installDevice();
    final tree = await f.seedTree();
    final future = hlcAt(DateTime.utc(2099).millisecondsSinceEpoch, 7);
    await source.customStatement(
      'UPDATE tasks SET hlc = ? WHERE id = ?',
      [future, tree.taskId],
    );
    final bytes = await BackupService(source, appVersion: 't').createBackup();

    final sync = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
    );
    await BackupService(db, appVersion: 't', syncContext: sync).restore(bytes);

    final maxRestored = (await db.maxHlc())!;
    expect(maxRestored.toString(), future);
    expect(sync.stamp().hlc > maxRestored, isTrue);
  });

  test('a seeded SyncContext stamps after existing data', () async {
    final f = Fixture(db);
    await f.installDevice();
    await f.seedTree();
    await db.customStatement(
      'UPDATE tasks SET hlc = ?',
      [hlcAt(DateTime.utc(2099).millisecondsSinceEpoch, 1)],
    );
    final seeded = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
      last: await db.maxHlc(),
    );
    expect(seeded.stamp().hlc > (await db.maxHlc())!, isTrue);

    final unseeded = SyncContext(
      deviceId: DeviceId.generate(),
      wallClock: () => 1700000000000,
    );
    expect(unseeded.stamp().hlc > (await db.maxHlc())!, isFalse);
  });
}
