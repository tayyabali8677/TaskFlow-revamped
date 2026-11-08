/// Schema step C (P7-T18): the RPG record and the award pipeline, on real
/// SQLite with the tf_domain gamification engine.
library;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'support/fixture.dart';

void main() {
  late Fixture fixture;
  late TaskFlowDatabase db;
  late TombstoneService tombstones;
  late RpgAwardRepository awards;
  late RpgAwarder awarder;
  late TaskRepository tasks;
  late RpgProgramRepository programs;
  late DateTime now;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    now = DateTime(2026, 11, 3, 10);
    fixture.clock.millis = now.millisecondsSinceEpoch;
    tombstones = TombstoneService(db, fixture.sync);
    awards = RpgAwardRepository(db, fixture.sync);
    awarder = RpgAwarder(db, awards, now: () => now);
    tasks = TaskRepository(db, fixture.sync, tombstones, listener: awarder);
    programs =
        RpgProgramRepository(db, fixture.sync, tombstones, awarder: awarder);
  });

  tearDown(() async {
    await awarder.dispose();
    await db.close();
  });

  final today = LocalDate(2026, 11, 3);

  Future<int> count(String sql) async =>
      (await db.customSelect(sql).getSingle()).read<int>('n');

  AwardRecord record({
    String source = 't1',
    int xp = 10,
    LocalDate? on,
    int at = 1000,
  }) =>
      AwardRecord(
        kind: AwardKind.taskComplete,
        sourceKind: 'task',
        sourceId: source,
        occurredOn: on ?? today,
        occurredAtMs: at,
        xp: xp,
        stat: RpgStat.discipline,
        statXp: 4,
      );

  group('the award record', () {
    test('append writes a row with the domain id and is idempotent', () async {
      final r = record();
      expect(await awards.append([r]), [r]);
      expect(await awards.append([r]), isEmpty);
      expect(await count('SELECT COUNT(*) n FROM xp_events'), 1);
      final row = await db.customSelect('SELECT id FROM xp_events').getSingle();
      expect(row.read<String>('id'), r.id.toString());
      final ledger = await awards.ledger();
      expect(ledger.totalXp, 10);
      expect(ledger.statXp(RpgStat.discipline), 4);
    });

    test('nothing derived is a column', () async {
      final cols = [
        for (final c
            in await db.customSelect("PRAGMA table_info('xp_events')").get())
          c.read<String>('name'),
      ];
      for (final bad in [
        'total_xp',
        'level',
        'streak',
        'combo',
        'lives',
        'rank',
        'hard_mode',
        'shields',
      ]) {
        expect(cols, isNot(contains(bad)));
      }
      for (final t in ['rpg_profiles', 'rpg_programs', 'rpg_program_days']) {
        final c = [
          for (final x
              in await db.customSelect("PRAGMA table_info('$t')").get())
            x.read<String>('name'),
        ];
        expect(
            c,
            isNot(anyOf(
                contains('level'), contains('hard_mode'), contains('streak'))),
            reason: t);
      }
    });

    test('the fact cannot be changed, deleted or replaced locally', () async {
      final r = record();
      await awards.append([r]);
      final id = r.id.toString();
      for (final sql in [
        "UPDATE xp_events SET xp = 99 WHERE id = '$id'",
        "UPDATE xp_events SET stat = 'focus' WHERE id = '$id'",
        "UPDATE xp_events SET occurred_on = '2020-01-01' WHERE id = '$id'",
        "UPDATE xp_events SET direction = 'revoke' WHERE id = '$id'",
        "UPDATE xp_events SET id = 'x' WHERE id = '$id'",
        "UPDATE xp_events SET deleted_at = 1 WHERE id = '$id'",
        "INSERT OR REPLACE INTO xp_events (id, hlc, updated_at, last_device_id, "
            "kind, source_kind, source_id, direction, ordinal, xp, stat_xp, "
            "occurred_on, occurred_at_ms) SELECT id, hlc, updated_at, "
            "last_device_id, kind, source_kind, source_id, direction, ordinal, "
            "99, stat_xp, occurred_on, occurred_at_ms FROM xp_events",
        "INSERT INTO xp_events (id, hlc, updated_at, last_device_id, kind, "
            "source_kind, source_id, direction, ordinal, xp, stat_xp, "
            "occurred_on, occurred_at_ms) SELECT id, hlc, updated_at, "
            "last_device_id, kind, source_kind, source_id, direction, ordinal, "
            "99, stat_xp, occurred_on, occurred_at_ms FROM xp_events WHERE true "
            "ON CONFLICT (id) DO UPDATE SET xp = 99",
      ]) {
        await expectLater(
          () => db.customStatement(sql),
          throwsA(predicate((e) => '$e'.contains('tf_append'))),
          reason: sql,
        );
      }
      expect((await awards.ledger()).totalXp, 10);
    });

    test('the same fact applied as a sync batch is not refused', () async {
      final r = record();
      await awards.append([r]);
      await db.withCaptureSuspended(() => db.customStatement(
          "UPDATE xp_events SET xp = 15, occurred_at_ms = 5 WHERE id = ?",
          [r.id.toString()]));
      expect((await awards.ledger()).totalXp, 15);
    });

    test('a revoke then the next grant nets one award', () async {
      final grant = record();
      final revoke = grant.revokedBy(on: today, atMs: 2000);
      final again = AwardRecord(
        kind: grant.kind,
        sourceKind: grant.sourceKind,
        sourceId: grant.sourceId,
        occurredOn: today,
        occurredAtMs: 3000,
        ordinal: 1,
        xp: 10,
        stat: RpgStat.discipline,
        statXp: 4,
      );
      await awards.append([grant]);
      expect((await awards.ledger()).totalXp, 10);
      await awards.append([revoke]);
      expect((await awards.ledger()).totalXp, 0);
      await awards.append([again]);
      expect((await awards.ledger()).totalXp, 10);
      expect(await count('SELECT COUNT(*) n FROM xp_events'), 3);
    });

    test('a row written by a newer build with an unknown kind is ignored',
        () async {
      await awards.append([record()]);
      await db.withCaptureSuspended(() => db.customStatement(
          "INSERT INTO xp_events (id, hlc, updated_at, last_device_id, kind, "
          "source_kind, source_id, direction, ordinal, xp, stat_xp, "
          "occurred_on, occurred_at_ms) VALUES ('z', 'a', 1, 'd', 'time_travel', "
          "'x', 'y', 'grant', 0, 500, 0, '2026-11-03', 1)"));
      expect((await awards.ledger()).totalXp, 10);
    });
  });

  group('badges, cards and the profile', () {
    test('a badge or card is written once, with its natural id', () async {
      expect(
          await awards.recordBadge('first_task', on: today, at: now), isTrue);
      expect(
          await awards.recordBadge('first_task', on: today, at: now), isFalse);
      expect(
          await awards.recordCard('first_light', on: today, at: now), isTrue);
      expect(await awards.ownedBadges(), {'first_task'});
      expect(await awards.ownedCards(), {'first_light'});
      final id = await db.customSelect('SELECT id FROM badges').getSingle();
      expect(
          id.read<String>('id'),
          deterministicId(NaturallyKeyedTable.badges, ['first_task'])
              .toString());
    });

    test('an earned badge is never deleted', () async {
      await awards.recordBadge('first_task', on: today, at: now);
      await expectLater(
        () => db.customStatement('UPDATE badges SET deleted_at = 1'),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
      await expectLater(
        () => db.customStatement("UPDATE badges SET badge_key = 'other'"),
        throwsA(predicate((e) => '$e'.contains('tf_append'))),
      );
    });

    test('the profile is one row with a fixed id; saves write what differs',
        () async {
      expect(await awards.profile(), isNull);
      final a = await awards.saveProfile(displayName: const Value('Hero'));
      expect(a.id, rpgProfileId());
      final same = await awards.saveProfile(displayName: const Value('Hero'));
      expect(same.hlc, a.hlc);
      final b = await awards.saveProfile(avatar: const Value('X'));
      expect([b.displayName, b.avatar], ['Hero', 'X']);
      expect(await count('SELECT COUNT(*) n FROM rpg_profiles'), 1);
      await expectLater(
        () => fixture.insert('rpg_profiles', {'display_name': 'two'}),
        throwsA(anything),
        reason: 'a second profile row cannot exist',
      );
    });
  });

  group('the pipeline through the task repository', () {
    test('completing a task awards 10 XP and 4 discipline once', () async {
      final t = await tasks.create(title: 'a');
      await tasks.complete(t.id);
      final ledger = await awards.ledger();
      // 10 task XP + 10 for the first_task badge.
      expect(ledger.countEffective(AwardKind.taskComplete), 1);
      expect(ledger.statXp(RpgStat.discipline), 4);
      expect(ledger.xpEarned, 20);
      expect(await awards.ownedBadges(), contains('first_task'));
    });

    test('on time pays 15; late pays 10', () async {
      final onTime = await tasks.create(title: 'a', dueDate: today);
      final late =
          await tasks.create(title: 'b', dueDate: LocalDate(2026, 11, 1));
      await tasks.complete(onTime.id);
      await tasks.complete(late.id);
      final ledger = await awards.ledger();
      expect(
          ledger
              .effectiveFor(
                  awardKey(AwardKind.taskComplete, 'task', onTime.id))!
              .xp,
          15);
      expect(
          ledger
              .effectiveFor(awardKey(AwardKind.taskComplete, 'task', late.id))!
              .xp,
          10);
    });

    test('complete, un-complete, complete nets a single award', () async {
      final t = await tasks.create(title: 'a');
      await tasks.complete(t.id);
      await tasks.reopen(t.id);
      var ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.taskComplete), 0);
      await tasks.complete(t.id);
      ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.taskComplete), 1);
      expect(
          await count(
              "SELECT COUNT(*) n FROM xp_events WHERE kind = 'task_complete'"),
          3,
          reason: 'grant, revoke, grant');
    });

    test('completing twice is no new award', () async {
      final t = await tasks.create(title: 'a');
      await tasks.complete(t.id);
      final before = await count('SELECT COUNT(*) n FROM xp_events');
      await tasks.complete(t.id);
      expect(await count('SELECT COUNT(*) n FROM xp_events'), before);
    });

    test('a task created already completed is awarded; an edit is not',
        () async {
      final t = await tasks.create(title: 'a', status: TaskStatus.completed);
      expect((await awards.ledger()).countEffective(AwardKind.taskComplete), 1);
      final before = await count('SELECT COUNT(*) n FROM xp_events');
      await tasks.update(t.id, title: const Value('renamed'));
      expect(await count('SELECT COUNT(*) n FROM xp_events'), before);
    });

    test('a bulk status change awards each task', () async {
      final a = await tasks.create(title: 'a');
      final b = await tasks.create(title: 'b');
      await tasks.bulkUpdate(
          {a.id, b.id}, const TaskPatch(status: Value(TaskStatus.completed)));
      expect((await awards.ledger()).countEffective(AwardKind.taskComplete), 2);
    });

    test('five completions in a day pay the combo and a speed badge', () async {
      for (var i = 0; i < 5; i++) {
        final t = await tasks.create(title: 't$i');
        await tasks.complete(t.id);
      }
      final ledger = await awards.ledger();
      expect(ledger.countEffective(AwardKind.combo5), 1);
      expect(await awards.ownedBadges(),
          containsAll(['first_task', 'speed_demon']));
    });

    test('outcomes are emitted for local writes, with the level change',
        () async {
      final seen = <AwardOutcome>[];
      awarder.outcomes.listen(seen.add);
      final t = await tasks.create(title: 'a');
      await tasks.complete(t.id);
      await pumpEventQueue();
      expect(seen, hasLength(1));
      expect(seen.single.newBadges, ['first_task']);
      expect(seen.single.records.map((r) => r.kind),
          containsAll([AwardKind.taskComplete, AwardKind.badgeEarned]));
    });

    test('a rolled-back write rolls the award back with it', () async {
      final t = await tasks.create(title: 'a');
      await expectLater(
        () => db.transaction(() async {
          await tasks.complete(t.id);
          throw StateError('boom');
        }),
        throwsStateError,
      );
      expect(await count('SELECT COUNT(*) n FROM xp_events'), 0);
      expect((await tasks.find(t.id))!.status, isNot(TaskStatus.completed));
    });
  });

  group('sync-applied rows never celebrate', () {
    test(
        'a completion applied as a sync batch writes no award and emits nothing',
        () async {
      final seen = <AwardOutcome>[];
      awarder.outcomes.listen(seen.add);
      final t = await tasks.create(title: 'a');
      // The way a remote change lands: capture suspended, no repository.
      await db.withCaptureSuspended(() => db.customStatement(
          "UPDATE tasks SET status = 'completed', completed_at = 5, "
          "hlc = 'f' || substr(hlc, 2) WHERE id = ?",
          [t.id]));
      await pumpEventQueue();
      expect(seen, isEmpty);
      expect(await count('SELECT COUNT(*) n FROM xp_events'), 0);
    });
  });

  group('derived state', () {
    test('character state folds every figure from the rows', () async {
      await awards.append([
        record(source: 'a'),
        record(source: 'b'),
        AwardRecord(
          kind: AwardKind.shieldGranted,
          sourceKind: 'shield',
          sourceId: 'w1',
          occurredOn: today,
          occurredAtMs: 5,
        ),
      ]);
      final s = await awards.characterState(today: today);
      expect(s.totalXp, 20);
      expect(s.level, 1);
      expect(s.statXp(RpgStat.discipline), 8);
      expect(s.shields, 1);
      expect(s.combo, 2);
      expect(s.hardMode.enabled, isFalse);
      expect(s.lives, hardModeStartingLives);
    });

    test('hard mode is an event; lives and the streak are derived', () async {
      now = DateTime(2026, 11, 1, 9);
      await awarder.setHardMode(enabled: true);
      now = DateTime(2026, 11, 5, 9);
      var state =
          (await awards.characterState(today: LocalDate(2026, 11, 5))).hardMode;
      expect(state.enabled, isTrue);
      // Nov 2, 3, 4 had no completion: three lives, so the penalty applied.
      expect(state.missedDays.length, 3);
      expect(state.lives, hardModeStartingLives,
          reason: 'reset after the penalty');
      final out = await awarder.sweepHardMode();
      expect(
          out.records.where((r) => r.kind == AwardKind.lifeLost), hasLength(3));
      expect(out.records.where((r) => r.kind == AwardKind.hardModePenalty),
          hasLength(1));
      final again = await awarder.sweepHardMode();
      expect(again.isEmpty, isTrue, reason: 'each day is judged once');
      state =
          (await awards.characterState(today: LocalDate(2026, 11, 5))).hardMode;
      expect(state.penaltyCount, 1);
    });

    test('the daily login pays once a day', () async {
      expect((await awarder.dailyLogin()).isEmpty, isFalse);
      expect((await awarder.dailyLogin()).isEmpty, isTrue);
      now = now.add(const Duration(days: 1));
      expect((await awarder.dailyLogin()).isEmpty, isFalse);
    });

    test('a sprint completion pays 80 XP once', () async {
      final s = SprintRepository(db, fixture.sync, tombstones,
          onCompleted: (sprint) async {
        await awarder.sprintCompleted(sprint);
      });
      final sp = await s.create(
          name: 'x', startDate: today, endDate: today.addDays(13));
      await s.start(sp.id);
      await s.complete(sp.id);
      expect(
          (await awards.ledger()).countEffective(AwardKind.sprintComplete), 1);
      await s.reopen(sp.id);
      await s.complete(sp.id);
      expect(
          (await awards.ledger()).countEffective(AwardKind.sprintComplete), 1,
          reason:
              'the key is the sprint, so completing again is the same award');
    });

    test('the season calendar is a function of the ledger', () async {
      await awards.append([record(source: 'a', on: LocalDate(2026, 10, 1))]);
      final ledger = await awards.ledger();
      final anchor = SeasonCalendar.anchorFor(ledger)!;
      expect(anchor, LocalDate(2026, 10, 1));
      final s = SeasonEngine.summarise(ledger, SeasonCalendar(anchor), 1,
          today: LocalDate(2026, 10, 20));
      expect(s.xpEarned, 10);
    });
  });

  group('the 66-day program', () {
    test('check-in is idempotent per day and one row per (program, day)',
        () async {
      final p = await programs.start(startDate: today);
      final r1 = await programs.checkIn(p.id, today: today, note: ' first ');
      expect(r1.recorded, isTrue);
      final r2 = await programs.checkIn(p.id, today: today);
      expect(r2.outcome, CheckInOutcome.alreadyCheckedIn);
      final days = await programs.daysOf(p.id);
      expect(days, hasLength(1));
      expect(days.single.id, programDayId(p.id, 1).toString());
      expect(days.single.note, 'first');
      expect(
          (await awards.ledger()).countEffective(AwardKind.programCheckIn), 1);
    });

    test('not started and ended are refused by the domain, nothing written',
        () async {
      final p = await programs.start(startDate: today.addDays(3));
      expect((await programs.checkIn(p.id, today: today)).outcome,
          CheckInOutcome.notStarted);
      final q = await programs.start(startDate: today.addDays(-70));
      expect((await programs.checkIn(q.id, today: today)).outcome,
          CheckInOutcome.programEnded);
      expect(await count('SELECT COUNT(*) n FROM rpg_program_days'), 0);
    });

    test('reset archives the program; a new one starts; history keeps both',
        () async {
      final p = await programs.start(startDate: today);
      await programs.checkIn(p.id, today: today);
      expect((await programs.currentProgram())!.id, p.id);
      final q = await programs.start(startDate: today.addDays(1));
      expect((await programs.currentProgram())!.id, q.id);
      expect((await programs.find(p.id))!.archivedAt, isNotNull);
      expect(await programs.history(), hasLength(2));
      expect(await programs.daysOf(p.id), hasLength(1),
          reason: 'history stays');
      await expectLater(
          () => programs.checkIn(p.id, today: today), throwsStateError);
      expect(await programs.reset(p.id), isFalse);
    });

    test('the note can be edited; progress is derived', () async {
      final p = await programs.start(startDate: today.addDays(-2));
      for (var i = 0; i < 3; i++) {
        await programs.checkIn(p.id, today: today.addDays(-2 + i));
      }
      expect(await programs.setNote(p.id, 2, 'better'), isTrue);
      expect(await programs.setNote(p.id, 40, 'nope'), isFalse);
      final view = (await programs.viewOf(p.id))!;
      final prog = view.progress(today);
      expect(prog.checkedDays, 3);
      expect(prog.currentStreak, 3);
      expect(view.days[1].note, 'better');
    });

    test('deleting a program tombstones its days; undo revives them', () async {
      final p = await programs.start(startDate: today);
      await programs.checkIn(p.id, today: today);
      final done = await programs.delete(p.id);
      expect(done.byTable['rpg_program_days'], 1);
      await programs.restore(p.id, expectedHlc: done.deleteHlc!);
      expect(await programs.daysOf(p.id), hasLength(1));
    });
  });

  test('every RPG table is registered with the class the plan gives it', () {
    expect(specFor('xp_events').syncClass, SyncClass.appendOnly);
    expect(specFor('badges').syncClass, SyncClass.appendOnly);
    expect(specFor('rpg_cards').syncClass, SyncClass.appendOnly);
    expect(specFor('rpg_profiles').syncClass, SyncClass.singleton);
    expect(specFor('rpg_programs').syncClass, SyncClass.fieldLevelLww);
    expect(specFor('rpg_program_days').syncClass, SyncClass.fieldLevelLww,
        reason: 'Class 1: the note is editable');
    for (final t in [
      'xp_events',
      'badges',
      'rpg_cards',
      'rpg_profiles',
      'rpg_programs',
      'rpg_program_days'
    ]) {
      expect(specFor(t).syncEnabled, isTrue, reason: t);
    }
  });
}
