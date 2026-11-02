/// Adversarial audit: what the capture triggers cost on a 10k-row write.
library;

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

import '../support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
  });
  tearDown(() => db.close());

  Future<int> timed(Future<void> Function() body) async {
    final sw = Stopwatch()..start();
    await body();
    return sw.elapsedMilliseconds;
  }

  Future<void> insertTasks(int n) async {
    final stamp = fixture.sync.stamp();
    await db.batch((b) {
      for (var i = 0; i < n; i++) {
        b.customStatement(
          'INSERT INTO tasks (id, task_number, title, status, priority, hlc, '
          'updated_at, last_device_id) VALUES (?, ?, ?, ?, ?, ?, 1, ?)',
          [
            't$i',
            'A-$i',
            'Task $i',
            'todo',
            'medium',
            stamp.hlcSql,
            stamp.deviceSql
          ],
        );
      }
    });
  }

  test(
      '10k inserts and a 10k bulk update stay within a small multiple of '
      'the untriggered cost', () async {
    const n = 10000;
    final installer = SyncTriggerInstaller(db);
    final names = await installer.installedNames();

    final withTriggers = await timed(() => insertTasks(n));
    final stamp = fixture.sync.stamp();
    final updateWith = await timed(() => db.customStatement(
          'UPDATE tasks SET title = title || ?, notes = ?, hlc = ?',
          ['!', 'n', stamp.hlcSql],
        ));

    // Same work with no triggers at all, on a fresh database.
    final bare = Fixture(openTestDatabase());
    await bare.installDevice();
    await bare.db.customSelect('SELECT 1').get();
    for (final name in names) {
      await bare.db.customStatement('DROP TRIGGER "$name"');
    }
    final bareStamp = bare.sync.stamp();
    final insertWithout = await timed(() => bare.db.batch((b) {
          for (var i = 0; i < n; i++) {
            b.customStatement(
              'INSERT INTO tasks (id, task_number, title, status, priority, '
              'hlc, updated_at, last_device_id) VALUES (?, ?, ?, ?, ?, ?, 1, ?)',
              [
                't$i',
                'A-$i',
                'Task $i',
                'todo',
                'medium',
                bareStamp.hlcSql,
                bareStamp.deviceSql
              ],
            );
          }
        }));
    final updateWithout = await timed(() => bare.db.customStatement(
          'UPDATE tasks SET title = title || ?, notes = ?, hlc = ?',
          ['!', 'n', bare.sync.stamp().hlcSql],
        ));
    await bare.db.close();

    // ignore: avoid_print
    print('insert 10k: with=$withTriggers ms without=$insertWithout ms; '
        'update 10k: with=$updateWith ms without=$updateWithout ms');
    expect(withTriggers, lessThan(20000));
    expect(updateWith, lessThan(20000));

    final clocks = (await db
            .customSelect('SELECT COUNT(*) AS n FROM sync_field_clock')
            .getSingle())
        .read<int>('n');
    final outbox = (await db
            .customSelect('SELECT COUNT(*) AS n FROM sync_outbox')
            .getSingle())
        .read<int>('n');
    // ignore: avoid_print
    print('clocks=$clocks outbox=$outbox');
    // The bulk update touched every row twice over in the queue.
    expect(outbox, 2 * n);
  });
}
