/// P7 audit (game side): award accounting and hard mode against real SQLite.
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
  late DateTime now;

  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  setUp(() async {
    fixture = Fixture(openTestDatabase());
    db = fixture.db;
    await fixture.installDevice();
    now = DateTime(2026, 11, 1, 10);
    fixture.clock.millis = now.millisecondsSinceEpoch;
    tombstones = TombstoneService(db, fixture.sync);
    awards = RpgAwardRepository(db, fixture.sync);
    awarder = RpgAwarder(db, awards, now: () => now);
    tasks = TaskRepository(db, fixture.sync, tombstones, listener: awarder);
  });

  tearDown(() async {
    await awarder.dispose();
    await db.close();
  });

  void at(DateTime t) {
    now = t;
    fixture.clock.millis = t.millisecondsSinceEpoch;
  }

  test('complete, re-open, complete again nets one award; ids stay stable',
      () async {
    final t = await tasks.create(title: 'a');
    await tasks.setStatus(t.id, TaskStatus.completed);
    await tasks.setStatus(t.id, TaskStatus.notStarted);
    await tasks.setStatus(t.id, TaskStatus.completed);
    var ledger = await awards.ledger();
    expect(ledger.countEffective(AwardKind.taskComplete), 1);
    final ids = (await db.select(db.xpEvents).get()).map((r) => r.id).toList();
    expect(ids.toSet().length, ids.length);
    await tasks.setStatus(t.id, TaskStatus.notStarted);
    ledger = await awards.ledger();
    expect(ledger.countEffective(AwardKind.taskComplete), 0);
    // Only the first-task badge's XP stays (a badge is never taken back).
    expect(ledger.totalXp, XpTable.badgeEarned);
  });

  test('a row changed by sync (raw SQL) neither celebrates nor awards',
      () async {
    final t = await tasks.create(title: 'a');
    final seen = <AwardOutcome>[];
    final sub = awarder.outcomes.listen(seen.add);
    final stamp = fixture.sync.stamp();
    await db.customStatement(
      "UPDATE tasks SET status = 'completed', completed_at = ?, hlc = ?, "
      'updated_at = ?, last_device_id = ? WHERE id = ?',
      [
        now.millisecondsSinceEpoch,
        stamp.hlcSql,
        stamp.updatedAt,
        stamp.deviceSql,
        t.id,
      ],
    );
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(seen, isEmpty);
    expect((await awards.ledger()).totalXp, 0);
  });

  test('two devices completing one task write the same award id', () async {
    final other = Fixture(openTestDatabase());
    await other.installDevice();
    other.clock.millis = now.millisecondsSinceEpoch;
    final otherAwards = RpgAwardRepository(other.db, other.sync);
    final otherAwarder = RpgAwarder(other.db, otherAwards, now: () => now);
    final otherTasks = TaskRepository(
      other.db,
      other.sync,
      TombstoneService(other.db, other.sync),
      listener: otherAwarder,
    );
    const id = 'task-shared';
    final a = await tasks.create(id: id, title: 'x');
    await otherTasks.create(id: id, title: 'x');
    await tasks.setStatus(a.id, TaskStatus.completed);
    await otherTasks.setStatus(id, TaskStatus.completed);
    final mine = (await db.select(db.xpEvents).get())
        .where((r) => r.sourceId == id)
        .map((r) => r.id)
        .toSet();
    final theirs = (await other.db.select(other.db.xpEvents).get())
        .where((r) => r.sourceId == id)
        .map((r) => r.id)
        .toSet();
    expect(mine, isNotEmpty);
    expect(mine, theirs);
    await otherAwarder.dispose();
    await other.db.close();
  });

  group('hard mode', () {
    Future<int> penalties() async =>
        (await awards.ledger()).countEffective(AwardKind.hardModePenalty);

    test('a sweep that runs twice judges each day once', () async {
      await awarder.setHardMode(enabled: true);
      at(DateTime(2026, 11, 5, 9));
      await awarder.sweepHardMode();
      final first = (await db.select(db.xpEvents).get()).length;
      await awarder.sweepHardMode();
      expect((await db.select(db.xpEvents).get()).length, first);
      expect(await penalties(), 1);
    });

    test(
        'a completion that arrives for a judged day takes the life and the '
        'penalty back (the day was not missed after all)', () async {
      await awarder.setHardMode(enabled: true);
      at(DateTime(2026, 11, 5, 9));
      await awarder.sweepHardMode(); // 2, 3, 4 November all empty: 3 lives.
      expect(await penalties(), 1);
      // The phone that was offline completed a task on 3 November; the award
      // reaches this device as a completion for that day.
      final t = await tasks.create(title: 'late news');
      await tasks.update(
        t.id,
        status: const Value(TaskStatus.completed),
        completedAt: Value(DateTime(2026, 11, 3, 12).millisecondsSinceEpoch),
      );
      await awarder.sweepHardMode();
      final ledger = await awards.ledger();
      final state =
          RpgAwardRepository.hardModeOf(ledger, LocalDate(2026, 11, 5));
      // Derived: 2 Nov missed, 3 Nov active, 4 Nov missed -> two lives lost,
      // no penalty. The stored deductions must agree with the derivation.
      expect(state.penaltyCount, 0);
      expect(
          ledger.countEffective(AwardKind.hardModePenalty), state.penaltyCount);
      expect(
          ledger.countEffective(AwardKind.lifeLost), state.missedDays.length);
    });
  });
}
