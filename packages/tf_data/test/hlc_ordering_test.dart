/// Clock ordering against real SQLite, implementing the test
/// `docs/specs/04-SYNC-READINESS.md` section 5.1.4 requires be run "against
/// real SQLite, not just Dart comparison".
///
/// The reason for that insistence is specific. `Hlc.compareTo` in Dart and
/// `ORDER BY hlc` in SQLite are two different comparison implementations over
/// the same values, and only the second one decides what a merge actually sees.
/// A collation mistake is invisible from Dart and would appear only here.
library;

import 'dart:math';

import 'package:drift/drift.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:test/test.dart';

import 'support/fixture.dart';

void main() {
  late TaskFlowDatabase db;
  late Fixture fixture;

  setUp(() async {
    db = openTestDatabase();
    fixture = Fixture(db);
    await fixture.installDevice();
  });

  tearDown(() => db.close());

  test('ORDER BY hlc returns causal order', () async {
    // Rows are written in a shuffled order so that insertion order, rowid order
    // and causal order all differ. Only the clock can put them back.
    final clocks = <Hlc>[];
    final clock = HlcClock(deviceId: fixture.device.hlcDiscriminator);
    for (var i = 0; i < 300; i++) {
      clocks.add(clock.issue());
    }

    final shuffled = [...clocks]..shuffle(Random(3));
    for (final hlc in shuffled) {
      await db.customInsert(
        'INSERT INTO areas (id, name, position, archived, hlc, updated_at, '
        'last_device_id) VALUES (?, ?, 0, 0, ?, 0, ?)',
        variables: [
          Variable<String>(Uuid.v7().toString()),
          Variable<String>(hlc.toString()),
          Variable<String>(hlc.toString()),
          Variable<String>(fixture.device.toString()),
        ],
      );
    }

    final rows =
        await db.customSelect('SELECT hlc FROM areas ORDER BY hlc').get();
    final readBack = [for (final row in rows) row.read<String>('hlc')];

    expect(readBack, clocks.map((c) => c.toString()).toList());
  });

  test('SQLite ordering agrees with Dart ordering on random pairs', () async {
    // The property that matters is not that both are sorted, but that the two
    // implementations agree on every pair. Disagreement on a single pair is
    // enough to resolve one merge the wrong way.
    final random = Random(11);
    final clocks = <Hlc>[];
    for (var i = 0; i < 60; i++) {
      clocks.add(Hlc(
        millis: 1700000000000 + random.nextInt(5),
        counter: random.nextInt(3),
        deviceId: [
          '00000000000000aa',
          'ffffffffffffffff',
          '8f2a11d4c0b37e91'
        ][random.nextInt(3)],
      ));
    }

    for (final a in clocks) {
      for (final b in clocks) {
        final row = await db.customSelect(
          'SELECT CASE WHEN ? < ? THEN -1 WHEN ? > ? THEN 1 ELSE 0 END AS c',
          variables: [
            Variable<String>(a.toString()),
            Variable<String>(b.toString()),
            Variable<String>(a.toString()),
            Variable<String>(b.toString()),
          ],
        ).getSingle();

        expect(
          row.read<int>('c').sign,
          a.compareTo(b).sign,
          reason: 'SQLite and Dart disagree on $a vs $b',
        );
      }
    }
  });

  test('a NOCASE column would break ordering, which is why BINARY is stated',
      () async {
    // Demonstrates that the explicit COLLATE BINARY in the schema is
    // load-bearing rather than decorative. Under NOCASE these two values
    // compare equal; under BINARY they do not, and the tie-break depends on
    // them not doing so.
    //
    // The app never writes uppercase — Hlc.parse rejects it — but that is a
    // second line of defence, not this one.
    await db.customStatement(
      'CREATE TABLE scratch (v TEXT COLLATE NOCASE)',
    );
    final nocase = await db
        .customSelect(
          "SELECT ('0193c4e8a1f0-0000-8f2a11d4c0b37e91' = "
          "'0193C4E8A1F0-0000-8F2A11D4C0B37E91' COLLATE NOCASE) AS eq",
        )
        .getSingle();
    expect(nocase.read<int>('eq'), 1, reason: 'NOCASE conflates them');

    final binary = await db
        .customSelect(
          "SELECT ('0193c4e8a1f0-0000-8f2a11d4c0b37e91' = "
          "'0193C4E8A1F0-0000-8F2A11D4C0B37E91' COLLATE BINARY) AS eq",
        )
        .getSingle();
    expect(binary.read<int>('eq'), 0, reason: 'BINARY keeps them distinct');
  });

  test('the clock survives the wall clock going backwards', () async {
    // A user corrects the device date, or NTP adjusts a drift. Physical time
    // moves back; causal time must not.
    final clock = TestClock();
    final sync = SyncContext(deviceId: fixture.device, wallClock: clock.call);

    final first = sync.stamp();
    clock.rewind(const Duration(hours: 6));
    final second = sync.stamp();

    expect(second.hlc.compareTo(first.hlc), greaterThan(0));

    // And SQLite must agree, because that is what a merge reads.
    final row = await db.customSelect(
      'SELECT (? > ?) AS later',
      variables: [
        Variable<String>(second.hlcSql),
        Variable<String>(first.hlcSql),
      ],
    ).getSingle();
    expect(row.read<int>('later'), 1);

    // updated_at, being wall clock, legitimately went backwards. That is
    // exactly why it is display-only and never the ordering key.
    expect(second.updatedAt, lessThan(first.updatedAt));
  });

  group('deterministic ids through the database', () {
    test('two devices logging the same fact produce one row', () async {
      // Section 7, end to end. The unique constraint and the primary key
      // describe the same fact, so the second write collides on the primary key
      // rather than creating a duplicate the merge would have to reconcile.
      final habitId = await fixture.insert('habits', {
        'name': 'Read',
        'schedule_days': '1234567',
        'start_date': '2026-01-01',
        'shields_available': 0,
        'archived': 0,
      });

      final date = LocalDate.parse('2026-03-03');
      final idOnThisDevice = habitCompletionId(habitId, date);
      final idOnOtherDevice = habitCompletionId(habitId, date);
      expect(idOnThisDevice, idOnOtherDevice);

      await fixture.insert(
        'habit_completions',
        {'habit_id': habitId, 'date': date.toString(), 'recorded_at': 0},
        id: idOnThisDevice.toString(),
      );

      // The same fact arriving from the other device is an upsert onto the same
      // row, not a second row.
      await db.customStatement(
        'INSERT INTO habit_completions (id, habit_id, date, recorded_at, hlc, '
        'updated_at, last_device_id) VALUES (?, ?, ?, ?, ?, ?, ?) '
        'ON CONFLICT (id) DO UPDATE SET hlc = excluded.hlc',
        [
          idOnOtherDevice.toString(),
          habitId,
          date.toString(),
          0,
          'ffffffffffff-ffff-ffffffffffffffff',
          0,
          'other-device',
        ],
      );

      final row = await db
          .customSelect('SELECT COUNT(*) AS n FROM habit_completions')
          .getSingle();
      expect(row.read<int>('n'), 1);
    });
  });
}
