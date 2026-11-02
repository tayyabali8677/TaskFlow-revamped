/// Tests for the habit repository (P4-T01): completions that are one row per
/// habit and day however often they are toggled, skips, challenges, stacking,
/// and a delete that takes the whole subtree or nothing.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late HabitRepository habits;

  final d1 = LocalDate(2026, 11, 2);
  final d2 = LocalDate(2026, 11, 3);
  final start = LocalDate(2026, 1, 1);

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    habits = HabitRepository(
      db,
      fixture.sync,
      TombstoneService(db, fixture.sync),
    );
  });

  tearDown(() => db.close());

  Future<HabitRow> make([String name = 'Read']) =>
      habits.create(name: name, startDate: start);

  Future<int> count(String table, {bool live = false}) async => (await db
          .customSelect('SELECT COUNT(*) AS n FROM $table'
              '${live ? ' WHERE deleted_at IS NULL' : ''}')
          .getSingle())
      .read<int>('n');

  Future<String> hlcOf(String table, String id) async =>
      (await fixture.read<String>(table, id, 'hlc'))!;

  group('habits', () {
    test('create stamps the row and queues it for sync', () async {
      final h = await habits.create(
        name: 'Read',
        startDate: start,
        scheduleDays: '135',
        colour: '#336699',
        description: 'Twenty pages',
        reminderTime: '07:30',
        shieldsAvailable: 2,
      );
      expect(h.id, isNotEmpty);
      expect(h.hlc, isNotEmpty);
      expect(h.lastDeviceId, fixture.device.toString());
      expect(h.scheduleDays, '135');
      expect(h.reminderTime, '07:30');
      expect(h.position, 0);
      expect(h.archived, isFalse);
      expect(
        await count('sync_outbox'),
        1,
        reason: 'the capture trigger queued the new row',
      );
      expect(
        (await db
                .customSelect('SELECT COUNT(*) AS n FROM sync_field_clock '
                    "WHERE entity_table = 'habits' AND row_id = '${h.id}'")
                .getSingle())
            .read<int>('n'),
        (await db.trackedColumns('habits')).length,
      );
    });

    test('positions follow creation; reorder renumbers in one clock reading',
        () async {
      final a = await make('A');
      final b = await make('B');
      final c = await make('C');
      expect([a.position, b.position, c.position], [0, 1, 2]);
      await habits.reorder([c.id, a.id, b.id]);
      expect([for (final h in await habits.list()) h.name], ['C', 'A', 'B']);
      expect(
        {for (final h in await habits.list()) h.hlc}.length,
        lessThanOrEqualTo(2),
        reason: 'the rows moved share one reading; the unmoved one keeps its',
      );
      expect(() => habits.reorder([a.id, a.id]), throwsArgumentError);
      expect(() => habits.reorder(['nope']), throwsArgumentError);
    });

    test('validation: blank name, schedule digits, reminder time', () {
      expect(() => habits.create(name: ' ', startDate: start),
          throwsArgumentError);
      for (final bad in ['', '0', '8', '21', '112', 'abc']) {
        expect(
          () => habits.create(name: 'x', startDate: start, scheduleDays: bad),
          throwsArgumentError,
          reason: bad,
        );
      }
      for (final bad in ['7:30', '24:00', '07:60', '0730', '07:3']) {
        expect(
          () => habits.create(name: 'x', startDate: start, reminderTime: bad),
          throwsArgumentError,
          reason: bad,
        );
      }
    });

    test('update changes fields; a change that alters nothing is not stamped',
        () async {
      final h = await make();
      final same = await habits.update(h.id, name: const Value('Read'));
      expect(same.hlc, h.hlc);
      final edited = await habits.update(
        h.id,
        name: const Value('Read more'),
        description: const Value('x'),
        reminderTime: const Value('21:00'),
      );
      expect(edited.name, 'Read more');
      expect(edited.reminderTime, '21:00');
      expect(edited.hlc.compareTo(h.hlc), greaterThan(0));
      await expectLater(
          habits.update('nope', name: const Value('x')), throwsStateError);
    });

    test('archived habits leave the Today list but are kept', () async {
      final a = await make('A');
      await make('B');
      await habits.complete(a.id, d1);
      await habits.archive(a.id);
      expect([for (final t in await habits.listWithToday(d1)) t.habit.name],
          ['B']);
      expect(await habits.list(), hasLength(1));
      expect(await habits.list(includeArchived: true), hasLength(2));
      expect(await habits.completionsBetween(a.id, d1, d1), hasLength(1),
          reason: 'history is kept');
      await habits.unarchive(a.id);
      expect(await habits.listWithToday(d1), hasLength(2));
    });

    test('listWithToday reports scheduled, done and skipped for the day',
        () async {
      // 2026-11-02 is a Monday.
      final mwf = await habits.create(
          name: 'MWF', startDate: start, scheduleDays: '135');
      final tue =
          await habits.create(name: 'Tue', startDate: start, scheduleDays: '2');
      final skipped = await make('Skipped');
      await habits.complete(mwf.id, d1);
      await habits.skip(skipped.id, d1, reason: 'travel');
      final today = {
        for (final t in await habits.listWithToday(d1)) t.habit.name: t,
      };
      expect(today['MWF']!.scheduledToday, isTrue);
      expect(today['MWF']!.completedToday, isTrue);
      expect(today['Tue']!.scheduledToday, isFalse);
      expect(today['Tue']!.completedToday, isFalse);
      expect(today['Skipped']!.skippedToday, isTrue);
      expect(today['Skipped']!.completedToday, isFalse);
      expect(tue.id, isNotEmpty);
    });
  });

  group('completions', () {
    test('completing twice on one day is one row and one write', () async {
      final h = await make();
      final first = await habits.complete(h.id, d1);
      final again = await habits.complete(h.id, d1);
      expect(again.id, first.id);
      expect(again.hlc, first.hlc, reason: 'the second call wrote nothing');
      expect(first.id, habitCompletionId(h.id, d1).toString());
      expect(await count('habit_completions'), 1);
    });

    test('complete, uncomplete, complete: one row, three clock advances',
        () async {
      final h = await make();
      final c1 = await habits.complete(h.id, d1);
      expect(await habits.uncomplete(h.id, d1), isTrue);
      final h2 = await hlcOf('habit_completions', c1.id);
      expect(await habits.completionsBetween(h.id, d1, d1), isEmpty);
      final c3 = await habits.complete(h.id, d1);
      expect(c3.id, c1.id, reason: 'the same deterministic row is revived');
      expect(c3.deletedAt, isNull);
      expect(await count('habit_completions'), 1);
      expect(await count('habit_completions', live: true), 1);
      expect(c1.hlc.compareTo(h2), lessThan(0));
      expect(h2.compareTo(c3.hlc), lessThan(0));
    });

    test('uncompleting a day that is not done changes nothing', () async {
      final h = await make();
      expect(await habits.uncomplete(h.id, d1), isFalse);
      await habits.complete(h.id, d1);
      await habits.uncomplete(h.id, d1);
      final hlc = await hlcOf(
          'habit_completions', habitCompletionId(h.id, d1).toString());
      expect(await habits.uncomplete(h.id, d1), isFalse);
      expect(
          await hlcOf(
              'habit_completions', habitCompletionId(h.id, d1).toString()),
          hlc);
    });

    test('a deleted or unknown habit cannot be completed', () async {
      final h = await make();
      await habits.delete(h.id);
      await expectLater(habits.complete(h.id, d1), throwsStateError);
      await expectLater(habits.complete('nope', d1), throwsStateError);
      expect(await count('habit_completions'), 0);
    });

    test('range reads are inclusive, ordered and skip tombstones', () async {
      final h = await make();
      for (final n in [3, 1, 2, 5]) {
        await habits.complete(h.id, LocalDate(2026, 11, n));
      }
      await habits.uncomplete(h.id, LocalDate(2026, 11, 2));
      final rows = await habits.completionsBetween(
          h.id, LocalDate(2026, 11, 1), LocalDate(2026, 11, 3));
      expect([for (final r in rows) r.date.day], [1, 3]);
    });

    test(
        'completing a skipped day clears the skip; skipping a done day is '
        'refused', () async {
      final h = await make();
      await habits.skip(h.id, d1, reason: 'sick');
      await habits.complete(h.id, d1);
      expect(await habits.skipsBetween(h.id, d1, d1), isEmpty);
      await expectLater(habits.skip(h.id, d1), throwsStateError);
      expect(await habits.skipsBetween(h.id, d1, d1), isEmpty);
    });

    test('every write moved the device clock and was captured', () async {
      final h = await make();
      final c = await habits.complete(h.id, d1);
      final outbox = await db
          .customSelect(
            "SELECT row_id FROM sync_outbox WHERE entity_table = "
            "'habit_completions'",
          )
          .get();
      expect([for (final r in outbox) r.read<String>('row_id')], [c.id]);
      expect(c.lastDeviceId, fixture.device.toString());
    });
  });

  group('skips', () {
    test('skip is idempotent, edits the reason, and revives after unskip',
        () async {
      final h = await make();
      final s1 = await habits.skip(h.id, d1, reason: 'sick');
      final s2 = await habits.skip(h.id, d1, reason: 'sick');
      expect(s2.hlc, s1.hlc);
      final s3 = await habits.skip(h.id, d1, reason: 'travel');
      expect(s3.id, s1.id);
      expect(s3.reason, 'travel');
      expect(await habits.unskip(h.id, d1), isTrue);
      expect(await habits.unskip(h.id, d1), isFalse);
      final s4 = await habits.skip(h.id, d1);
      expect(s4.id, s1.id);
      expect(s4.reason, isNull);
      expect(await count('habit_skips'), 1);
      expect(s1.id, habitSkipId(h.id, d1).toString());
    });
  });

  group('stacking', () {
    test('a habit can follow another; cycles and strangers are refused',
        () async {
      final a = await make('A');
      final b = await make('B');
      final c = await make('C');
      await habits.setStack(b.id, a.id);
      await habits.setStack(c.id, b.id);
      expect(() => habits.setStack(a.id, c.id), throwsArgumentError,
          reason: 'A -> C -> B -> A closes a cycle');
      expect(() => habits.setStack(a.id, a.id), throwsArgumentError);
      expect(() => habits.setStack(a.id, 'nope'), throwsArgumentError);
      expect(
          () => habits.create(
              name: 'D', startDate: start, stackAfterHabitId: 'nope'),
          throwsArgumentError);
      final d = await habits.create(
          name: 'D', startDate: start, stackAfterHabitId: c.id);
      expect(d.stackAfterHabitId, c.id);
      expect((await habits.setStack(b.id, null)).stackAfterHabitId, isNull);
    });

    test(
        'deleting the habit it follows leaves it standing, reading as '
        'following nothing, and writes nothing to it', () async {
      final a = await make('A');
      final b = await make('B');
      await habits.setStack(b.id, a.id);
      final before = await hlcOf('habits', b.id);
      final deletion = await habits.delete(a.id);
      expect(await hlcOf('habits', b.id), before);
      expect((await habits.listWithToday(d1)).single.stackAfterHabitId, isNull);
      await habits.restore(a.id, expectedHlc: deletion.deleteHlc!);
      expect(
        (await habits.listWithToday(d1))
            .singleWhere((t) => t.habit.id == b.id)
            .stackAfterHabitId,
        a.id,
        reason: 'the undo restores the stack with nothing to put back',
      );
    });
  });

  group('delete and restore', () {
    Future<(HabitRow, String, String, String)> seed() async {
      final h = await make();
      final c = await habits.complete(h.id, d1);
      final s = await habits.skip(h.id, d2, reason: 'x');
      final ch = await habits.createChallenge(
        habitId: h.id,
        title: '30 days',
        targetDays: 30,
        startDate: d1,
        endDate: LocalDate(2026, 12, 1),
      );
      return (h, c.id, s.id, ch.id);
    }

    test('deleting a habit tombstones the whole subtree in one reading',
        () async {
      final (h, c, s, ch) = await seed();
      final counts = await habits.delete(h.id);
      expect(counts.byTable, {
        'habits': 1,
        'habit_completions': 1,
        'habit_skips': 1,
        'habit_challenges': 1,
      });
      for (final (t, id) in [
        ('habits', h.id),
        ('habit_completions', c),
        ('habit_skips', s),
        ('habit_challenges', ch),
      ]) {
        expect(await fixture.isLive(t, id), isFalse, reason: t);
        expect(await hlcOf(t, id), counts.deleteHlc, reason: t);
      }
      expect(await habits.find(h.id), isNull);
      expect(await habits.list(includeArchived: true), isEmpty);
      expect(await habits.challengesOf(h.id), isEmpty);
    });

    test('an injected failure leaves nothing tombstoned', () async {
      final (h, c, s, ch) = await seed();
      await db.customStatement(
        'CREATE TRIGGER fail_skips BEFORE UPDATE ON habit_skips '
        "BEGIN SELECT RAISE(ABORT, 'injected failure'); END",
      );
      await expectLater(habits.delete(h.id), throwsA(anything));
      await db.customStatement('DROP TRIGGER fail_skips');
      for (final (t, id) in [
        ('habits', h.id),
        ('habit_completions', c),
        ('habit_skips', s),
        ('habit_challenges', ch),
      ]) {
        expect(await fixture.isLive(t, id), isTrue, reason: t);
      }
    });

    test(
        'restore brings the subtree back; a completion undone earlier '
        'stays undone', () async {
      final (h, c, s, ch) = await seed();
      final other = await habits.complete(h.id, LocalDate(2026, 11, 4));
      await habits.uncomplete(h.id, LocalDate(2026, 11, 4));
      final counts = await habits.delete(h.id);
      await habits.restore(h.id, expectedHlc: counts.deleteHlc!);
      expect(await fixture.isLive('habits', h.id), isTrue);
      expect(await fixture.isLive('habit_completions', c), isTrue);
      expect(await fixture.isLive('habit_skips', s), isTrue);
      expect(await fixture.isLive('habit_challenges', ch), isTrue);
      expect(await fixture.isLive('habit_completions', other.id), isFalse);
    });

    test('restore is refused when the habit changed since the delete',
        () async {
      final h = await make();
      final counts = await habits.delete(h.id);
      await expectLater(
        habits.restore(h.id, expectedHlc: 'not-the-delete'),
        throwsA(isA<RestoreRefused>()),
      );
      expect(await fixture.isLive('habits', h.id), isFalse);
      await habits.restore(h.id, expectedHlc: counts.deleteHlc!);
      expect(await fixture.isLive('habits', h.id), isTrue);
    });

    test('no repository path hard-deletes', () async {
      final (h, _, _, _) = await seed();
      await habits.delete(h.id);
      expect(await count('habits'), 1);
      expect(await count('habit_completions'), 1);
      expect(await count('habit_skips'), 1);
      expect(await count('habit_challenges'), 1);
    });
  });

  group('challenges', () {
    test('create, edit, abandon, delete and restore', () async {
      final h = await make();
      final ch = await habits.createChallenge(
        habitId: h.id,
        title: 'Seven days',
        targetDays: 7,
        startDate: d1,
        endDate: LocalDate(2026, 11, 9),
      );
      expect(ch.status, 'active');
      expect((await habits.challengesOf(h.id)).single.id, ch.id);
      final edited = await habits.updateChallenge(
        ch.id,
        targetDays: const Value(5),
        status: const Value('completed'),
      );
      expect(edited.targetDays, 5);
      expect(edited.status, 'completed');
      final same =
          await habits.updateChallenge(ch.id, targetDays: const Value(5));
      expect(same.hlc, edited.hlc);
      expect((await habits.abandonChallenge(ch.id)).status, 'abandoned');
      final del = await habits.deleteChallenge(ch.id);
      expect(await habits.challengesOf(h.id), isEmpty);
      await habits.restoreChallenge(ch.id, expectedHlc: del.deleteHlc!);
      expect(await habits.challengesOf(h.id), hasLength(1));
    });

    test('validation and a missing habit', () async {
      final h = await make();
      expect(
        () => habits.createChallenge(
            habitId: h.id,
            title: 'x',
            targetDays: 0,
            startDate: d1,
            endDate: d2),
        throwsArgumentError,
      );
      expect(
        () => habits.createChallenge(
            habitId: h.id,
            title: 'x',
            targetDays: 3,
            startDate: d2,
            endDate: d1),
        throwsArgumentError,
      );
      await expectLater(
        habits.createChallenge(
            habitId: 'nope',
            title: 'x',
            targetDays: 3,
            startDate: d1,
            endDate: d2),
        throwsStateError,
      );
      final ch = await habits.createChallenge(
          habitId: h.id, title: 'x', targetDays: 3, startDate: d1, endDate: d2);
      expect(() => habits.updateChallenge(ch.id, status: const Value('late')),
          throwsArgumentError);
      expect(
        () => habits.updateChallenge(ch.id, endDate: Value(d1.addDays(-1))),
        throwsArgumentError,
      );
    });
  });
}
