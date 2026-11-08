/// Tests for the energy zone repository (P3-T03): a day profile edited as a
/// whole, stored as Class 1 rows so two devices' edits merge field by field.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late EnergyZoneRepository zones;

  EnergyZone z(int s, int e, EnergyLevel l, [String? id]) =>
      EnergyZone(startMinute: s, endMinute: e, level: l, id: id);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    zones = EnergyZoneRepository(
      db,
      fixture.sync,
      TombstoneService(db, fixture.sync),
    );
  });

  tearDown(() => db.close());

  List<(int, int, EnergyLevel)> shape(List<EnergyZone> list) =>
      [for (final x in list) (x.startMinute, x.endMinute, x.level)];

  Future<int> rowCount({bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM energy_zones'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  group('seedDefaultIfEmpty', () {
    test('writes the default profile once', () async {
      expect(await zones.seedDefaultIfEmpty(), isTrue);
      expect(shape(await zones.profile()), shape(EnergyProfile.defaults));
      expect(await zones.seedDefaultIfEmpty(), isFalse);
      expect(await rowCount(), 3);
    });

    test('does not come back after the user cleared the profile', () async {
      await zones.seedDefaultIfEmpty();
      await zones.replaceProfile(const []);
      expect(await zones.profile(), isEmpty);
      expect(await zones.seedDefaultIfEmpty(), isFalse,
          reason: 'an empty profile is a choice, not a missing default');
      expect(await zones.profile(), isEmpty);
    });

    test('two installs seed the same ids, so their defaults merge as one',
        () async {
      final other = Fixture(openTestDatabase());
      addTearDown(other.db.close);
      await other.installDevice();
      final otherZones = EnergyZoneRepository(
        other.db,
        other.sync,
        TombstoneService(other.db, other.sync),
      );
      await zones.seedDefaultIfEmpty();
      await otherZones.seedDefaultIfEmpty();
      final a = [for (final x in await zones.profile()) x.id];
      final b = [for (final x in await otherZones.profile()) x.id];
      expect(a, b);
      expect(a.whereType<String>(), hasLength(3));
    });
  });

  group('replaceProfile', () {
    test('stores zones in order with positions 0..n-1', () async {
      await zones.replaceProfile([
        z(840, 1020, EnergyLevel.low),
        z(360, 720, EnergyLevel.peak),
      ]);
      final profile = await zones.profile();
      expect(shape(profile), [
        (360, 720, EnergyLevel.peak),
        (840, 1020, EnergyLevel.low),
      ]);
      final positions = [
        for (final r in await db
            .customSelect('SELECT position FROM energy_zones '
                'ORDER BY start_minute')
            .get())
          r.read<int>('position'),
      ];
      expect(positions, [0, 1]);
    });

    test('rejects overlapping zones and writes nothing', () async {
      await zones.replaceProfile([z(360, 720, EnergyLevel.peak)]);
      await expectLater(
        zones.replaceProfile([
          z(360, 720, EnergyLevel.peak),
          z(700, 900, EnergyLevel.low),
        ]),
        throwsA(isA<EnergyZoneOverlap>()),
      );
      expect(shape(await zones.profile()), [(360, 720, EnergyLevel.peak)]);
    });

    test('touching zones are not an overlap', () async {
      await zones.replaceProfile([
        z(360, 720, EnergyLevel.peak),
        z(720, 900, EnergyLevel.low),
      ]);
      expect(await zones.profile(), hasLength(2));
    });

    test('rejects an impossible zone', () async {
      for (final bad in [
        z(-1, 10, EnergyLevel.peak),
        z(10, 10, EnergyLevel.peak),
        z(20, 10, EnergyLevel.peak),
        z(0, 1441, EnergyLevel.peak),
      ]) {
        await expectLater(
          zones.replaceProfile([bad]),
          throwsArgumentError,
          reason: '$bad',
        );
      }
      expect(await rowCount(), 0);
    });

    test('an update keeps ids and moves only the changed field clocks',
        () async {
      await zones.replaceProfile([
        z(360, 720, EnergyLevel.peak),
        z(720, 1020, EnergyLevel.low),
      ]);
      final before = await zones.profile();
      Future<Map<String, String>> clocks(String id) async => {
            for (final r in await db.customSelect(
              'SELECT column_name, hlc FROM sync_field_clock '
              "WHERE entity_table = 'energy_zones' AND row_id = ?",
              variables: [Variable<String>(id)],
            ).get())
              r.read<String>('column_name'): r.read<String>('hlc'),
          };
      final firstClocks = await clocks(before[0].id!);

      await zones.replaceProfile([
        z(360, 720, EnergyLevel.peak),
        z(720, 1080, EnergyLevel.low), // only the end moved
      ]);
      final after = await zones.profile();
      expect(after.map((x) => x.id), before.map((x) => x.id));
      expect(shape(after), [
        (360, 720, EnergyLevel.peak),
        (720, 1080, EnergyLevel.low),
      ]);
      expect(await clocks(before[0].id!), firstClocks,
          reason: 'an unchanged zone is not rewritten at all');
      final secondId = before[1].id!;
      final c = await clocks(secondId);
      final newest =
          (await fixture.read<String>('energy_zones', secondId, 'hlc'))!;
      expect(c['end_minute'], newest);
      expect(c['level'], isNot(newest));
      expect(c['start_minute'], isNot(newest));
    });

    test('dropping zones tombstones them; adding creates rows', () async {
      await zones.replaceProfile([
        z(0, 300, EnergyLevel.low),
        z(300, 600, EnergyLevel.good),
        z(600, 900, EnergyLevel.peak),
      ]);
      await zones.replaceProfile([z(0, 300, EnergyLevel.low)]);
      expect(await rowCount(), 3, reason: 'tombstones stay until GC');
      expect(await rowCount(live: true), 1);

      await zones.replaceProfile([
        z(0, 300, EnergyLevel.low),
        z(900, 1000, EnergyLevel.good),
      ]);
      expect(await rowCount(live: true), 2);
      expect(shape(await zones.profile()),
          [(0, 300, EnergyLevel.low), (900, 1000, EnergyLevel.good)]);
    });

    test('is atomic: a failure part-way leaves the old profile', () async {
      await zones.replaceProfile([
        z(360, 720, EnergyLevel.peak),
        z(720, 1020, EnergyLevel.low),
      ]);
      final hlcs = [
        for (final r in await db
            .customSelect('SELECT id, hlc FROM energy_zones ORDER BY id')
            .get())
          (r.read<String>('id'), r.read<String>('hlc')),
      ];
      await db.customStatement(
        'CREATE TRIGGER no_inserts BEFORE INSERT ON energy_zones '
        "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
      );
      await expectLater(
        zones.replaceProfile([
          z(0, 100, EnergyLevel.good), // would rewrite zone 1 in place
          z(100, 200, EnergyLevel.low), // rewrite zone 2
          z(200, 300, EnergyLevel.good), // INSERT fails (levels alternate:
          // touching zones of one level are stored as one)
        ]),
        throwsA(anything),
      );
      await db.customStatement('DROP TRIGGER no_inserts');
      expect(shape(await zones.profile()), [
        (360, 720, EnergyLevel.peak),
        (720, 1020, EnergyLevel.low),
      ]);
      expect([
        for (final r in await db
            .customSelect('SELECT id, hlc FROM energy_zones ORDER BY id')
            .get())
          (r.read<String>('id'), r.read<String>('hlc')),
      ], hlcs);
    });

    test('an unknown level name never reaches the database', () {
      expect(
        () => EnergyZoneRepository.levelFromDb('turbo'),
        throwsArgumentError,
      );
    });
  });

  group('reading', () {
    test('profile and watchProfile come back sorted and without tombstones',
        () async {
      await zones.replaceProfile([
        z(700, 800, EnergyLevel.good),
        z(100, 200, EnergyLevel.low),
      ]);
      expect(shape(await zones.watchProfile().first), [
        (100, 200, EnergyLevel.low),
        (700, 800, EnergyLevel.good),
      ]);
    });

    test('a profile whose merge produced an overlap is repaired on read',
        () async {
      // As if two devices each saved a different zone for the same hours.
      Future<void> raw(String id, int s, int e, String level) async {
        final stamp = fixture.sync.stamp();
        await db.customStatement(
          'INSERT INTO energy_zones (id, start_minute, end_minute, level, '
          'position, hlc, updated_at, last_device_id) '
          'VALUES (?, ?, ?, ?, 0, ?, ?, ?)',
          [id, s, e, level, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql],
        );
      }

      await raw('a', 360, 720, 'peak');
      await raw('b', 600, 900, 'low');
      final profile = await zones.profile();
      expect(EnergyProfile.hasOverlap(profile), isFalse);
      expect(shape(profile), [
        (360, 720, EnergyLevel.peak),
        (720, 900, EnergyLevel.low),
      ]);
      // The next save cleans the stored rows too.
      await zones.replaceProfile(profile);
      expect(await rowCount(live: true), 2);
    });

    test('watchProfile re-emits after a change', () async {
      final seen = <int>[];
      final sub = zones.watchProfile().listen((p) => seen.add(p.length));
      await pumpEventQueue();
      await zones.replaceProfile([z(0, 100, EnergyLevel.good)]);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [0, 1]);
    });
  });

  group('removing one zone, undo-safe', () {
    test('removeZone tombstones and restoreZone brings it back', () async {
      await zones.replaceProfile([
        z(0, 100, EnergyLevel.good),
        z(100, 200, EnergyLevel.low),
      ]);
      final id = (await zones.profile()).last.id!;
      final counts = await zones.removeZone(id);
      expect(await zones.profile(), hasLength(1));
      await zones.restoreZone(id, expectedHlc: counts.deleteHlc!);
      expect(await zones.profile(), hasLength(2));
    });

    test('restore is refused when its hours are taken meanwhile', () async {
      await zones.replaceProfile([z(0, 100, EnergyLevel.good)]);
      final id = (await zones.profile()).single.id!;
      final counts = await zones.removeZone(id);
      await zones.replaceProfile([z(50, 150, EnergyLevel.peak)]);
      await expectLater(
        zones.restoreZone(id, expectedHlc: counts.deleteHlc!),
        throwsA(isA<EnergyZoneOverlap>()),
      );
      expect(shape(await zones.profile()), [(50, 150, EnergyLevel.peak)]);
      expect(
          await fixture.read<int>('energy_zones', id, 'deleted_at'), isNotNull,
          reason: 'the refused restore rolled back');
    });

    test('a stale undo is refused', () async {
      await zones.replaceProfile([z(0, 100, EnergyLevel.good)]);
      final id = (await zones.profile()).single.id!;
      final first = await zones.removeZone(id);
      await zones.restoreZone(id, expectedHlc: first.deleteHlc!);
      await zones.removeZone(id);
      await expectLater(
        zones.restoreZone(id, expectedHlc: first.deleteHlc!),
        throwsA(isA<RestoreRefused>()),
      );
    });
  });

  group('sync discipline', () {
    test('every write is stamped, captured and passes the stamp guard',
        () async {
      await zones.seedDefaultIfEmpty();
      await zones.replaceProfile([
        z(360, 800, EnergyLevel.peak),
        z(900, 1000, EnergyLevel.good),
      ]);
      for (final r
          in await db.customSelect('SELECT id, hlc FROM energy_zones').get()) {
        final clocks = await db.customSelect(
          "SELECT hlc FROM sync_field_clock WHERE entity_table = "
          "'energy_zones' AND row_id = ?",
          variables: [Variable<String>(r.read<String>('id'))],
        ).get();
        expect(clocks,
            hasLength((await db.trackedColumns('energy_zones')).length));
      }
      expect(await db.foreignKeyViolations(), isEmpty);
    });
  });
}
