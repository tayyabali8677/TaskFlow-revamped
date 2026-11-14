/// Final audit: per-device settings (language, number format, appearance,
/// modules, blocklist, backup bookkeeping) never leave the device: not through
/// sync, not through a backup, and a restore does not overwrite the target's.
library;

import 'package:drift/drift.dart' show Variable;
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
  Future<void> installDevices() async {
    await Fixture(a.db, device: a.device, clock: clock).installDevice();
    await Fixture(b.db, device: b.device, clock: clock).installDevice();
  }

  tearDown(() async {
    await a.close();
    await b.close();
  });

  const keys = {
    'language.locale': 'ar',
    'language.numberFormat': 'native',
    'appearance.themeMode': 'dark',
    'modules.hidden': 'habits,finance',
    'blocker.list': '[]',
  };

  Future<int> count(Peer p, String sql, [List<Object?> v = const []]) async =>
      (await p.db.customSelect(sql,
              variables: [for (final x in v) Variable(x)]).getSingle())
          .read<int>('n');

  Future<void> settle() async {
    for (var i = 0; i < 4; i++) {
      clock.advance(const Duration(seconds: 20));
      for (final p in [a, b]) {
        final r = await p.service.sync();
        expect(r.errors, isEmpty);
      }
    }
  }

  test('preferences on one device never reach another through sync', () async {
    await installDevices();
    final prefs = DevicePreferencesStore(a.db, a.device);
    for (final e in keys.entries) {
      await prefs.set(e.key, e.value);
    }
    await a.tasks.create(title: 'shared data still travels');
    await settle();
    expect(await count(b, 'SELECT COUNT(*) AS n FROM tasks'), 1);
    expect(await count(b, 'SELECT COUNT(*) AS n FROM device_preferences'), 0,
        reason: 'no preference crossed');
    expect(
        await count(a,
            "SELECT COUNT(*) AS n FROM sync_outbox WHERE entity_table = 'device_preferences'"),
        0);
    expect(
        await count(a,
            "SELECT COUNT(*) AS n FROM sync_field_clock WHERE entity_table = 'device_preferences'"),
        0,
        reason: 'no field clock for a local-only table');
  });

  test('a backup carries no preference and a restore keeps the target\'s own',
      () async {
    await installDevices();
    await DevicePreferencesStore(a.db, a.device).set('language.locale', 'ar');
    await a.tasks.create(title: 'from a');
    final bytes = await BackupService(a.db,
        appVersion: 't', now: () => DateTime.utc(2026, 11, 14)).createBackup();
    final prefsB = DevicePreferencesStore(b.db, b.device);
    await prefsB.set('language.locale', 'es');
    await prefsB.set('language.numberFormat', 'latin');
    await BackupService(b.db,
            appVersion: 't',
            now: () => DateTime.utc(2026, 11, 14),
            syncContext: b.context)
        .restore(bytes);
    expect(await prefsB.get('language.locale'), 'es');
    expect(await prefsB.get('language.numberFormat'), 'latin');
    expect(await count(b, 'SELECT COUNT(*) AS n FROM tasks'), 1);
  });
}
