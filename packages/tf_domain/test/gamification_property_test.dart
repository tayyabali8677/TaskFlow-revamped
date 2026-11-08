import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

/// Seeded, deterministic property tests over random event histories.

DateTime t(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

final base = LocalDate(2026, 1, 1);

/// A random pile of award records built through the real rules, so ids,
/// ordinals and combo bonuses are all genuine.
List<AwardRecord> randomRecords(Random rnd, {int events = 80}) {
  var ledger = AwardLedger.empty;
  final all = <AwardRecord>[];
  var clock = 0;
  void add(List<AwardRecord> r) {
    all.addAll(r);
    ledger = ledger.plus(r);
  }

  for (var i = 0; i < events; i++) {
    clock += 1 + rnd.nextInt(5000);
    final day = base.addDays(rnd.nextInt(40));
    final at = t(clock);
    final task = 'task-${rnd.nextInt(25)}';
    switch (rnd.nextInt(9)) {
      case 0:
      case 1:
      case 2:
        add(
          AwardEngine.taskCompleted(
            ledger,
            taskId: task,
            on: day,
            at: at,
            category: ['health', 'work', 'growth', null][rnd.nextInt(4)],
            onTime: rnd.nextBool(),
          ),
        );
      case 3:
        add(AwardEngine.taskUncompleted(ledger, taskId: task, on: day, at: at));
      case 4:
        add(
          AwardEngine.habitCompleted(
            ledger,
            habitId: 'h${rnd.nextInt(4)}',
            habitDate: day,
            on: day,
            at: at,
          ),
        );
      case 5:
        add(
          AwardEngine.focusSessionLogged(
            ledger,
            sessionId: 'f${rnd.nextInt(10)}',
            workMinutes: 10 + rnd.nextInt(90),
            on: day,
            at: at,
          ),
        );
      case 6:
        add(AwardEngine.dailyLogin(ledger, on: day, at: at));
      case 7:
        add(
          AwardEngine.streakMilestones(
            ledger,
            streakSourceId: 'h${rnd.nextInt(3)}',
            streakLength: rnd.nextInt(120),
            on: day,
            at: at,
          ),
        );
      default:
        all.add(
          AwardRecord(
            kind: AwardKind.hardModePenalty,
            sourceKind: 'hardmode_day',
            sourceId: '${base.addDays(rnd.nextInt(40))}',
            occurredOn: day,
            occurredAtMs: clock,
          ),
        );
    }
  }
  return all;
}

String fingerprint(AwardLedger l) =>
    '${l.totalXp}|${l.level}|${[for (final s in RpgStat.values) l.statXp(s)]}'
    '|${l.effective.map((r) => r.id).toList()}';

void main() {
  const seeds = 60;

  group('property: order independence', () {
    for (var seed = 0; seed < seeds; seed++) {
      test('seed $seed: any arrival order folds to the same ledger', () {
        final rnd = Random(seed);
        final records = randomRecords(rnd);
        final reference = AwardLedger(records);
        for (var k = 0; k < 4; k++) {
          final shuffled = [...records]..shuffle(Random(seed * 31 + k));
          expect(fingerprint(AwardLedger(shuffled)), fingerprint(reference));
        }
      });
    }
  });

  group('property: idempotent award', () {
    for (var seed = 0; seed < seeds; seed++) {
      test('seed $seed: replaying every record changes nothing', () {
        final records = randomRecords(Random(seed + 1000));
        final once = AwardLedger(records);
        final twice = AwardLedger([...records, ...records, ...records]);
        expect(fingerprint(twice), fingerprint(once));
        expect(twice.records.length, once.records.length);
      });

      test('seed $seed: two devices applying one event write one record', () {
        final rnd = Random(seed + 2000);
        final start = AwardLedger(randomRecords(rnd, events: 30));
        final taskId = 'dup-${rnd.nextInt(5)}';
        final day = base.addDays(rnd.nextInt(30));
        final a = AwardEngine.taskCompleted(
          start,
          taskId: taskId,
          on: day,
          at: t(10000000),
        );
        final b = AwardEngine.taskCompleted(
          start,
          taskId: taskId,
          on: day,
          at: t(20000000),
        );
        final merged = AwardLedger([...start.records, ...a, ...b]);
        final single = AwardLedger([...start.records, ...a]);
        expect(merged.totalXp, single.totalXp);
        expect(merged.records.length, single.records.length);
      });
    }
  });

  group('property: no negative XP, level monotonic', () {
    for (var seed = 0; seed < seeds; seed++) {
      test('seed $seed: total is never negative and level tracks total', () {
        final records = randomRecords(Random(seed + 3000), events: 120);
        // Check every prefix, since a device can look at any intermediate
        // state.
        var ledger = AwardLedger.empty;
        for (final r in records) {
          ledger = ledger.plus([r]);
          expect(ledger.totalXp, greaterThanOrEqualTo(0));
          expect(ledger.level, greaterThanOrEqualTo(1));
          for (final s in RpgStat.values) {
            expect(ledger.statXp(s), greaterThanOrEqualTo(0));
          }
        }
      });

      test('seed $seed: adding grants never lowers the level', () {
        final rnd = Random(seed + 4000);
        var ledger = AwardLedger.empty;
        var lastLevel = 1;
        var lastXp = 0;
        for (var i = 0; i < 150; i++) {
          final r = AwardEngine.taskCompleted(
            ledger,
            taskId: 'm-${rnd.nextInt(1000)}',
            on: base.addDays(rnd.nextInt(60)),
            at: t(i * 10),
            onTime: rnd.nextBool(),
          );
          ledger = ledger.plus(r);
          expect(ledger.totalXp, greaterThanOrEqualTo(lastXp));
          expect(ledger.level, greaterThanOrEqualTo(lastLevel));
          lastXp = ledger.totalXp;
          lastLevel = ledger.level;
        }
      });
    }

    test('xpToLevel is monotonic over a wide range', () {
      var last = 1;
      for (var xp = 0; xp < 20000; xp++) {
        final l = xpToLevel(xp);
        expect(l, greaterThanOrEqualTo(last));
        last = l;
      }
    });

    test('statLevel is monotonic and progress stays inside the level', () {
      var last = 1;
      for (var xp = 0; xp < 20000; xp += 3) {
        final l = statLevel(xp);
        expect(l, greaterThanOrEqualTo(last));
        last = l;
        final p = statProgress(xp);
        expect(p.current, inInclusiveRange(0, p.needed));
      }
    });
  });

  group('property: settle is order independent and terminates', () {
    for (var seed = 0; seed < 25; seed++) {
      test('seed $seed', () {
        final rnd = Random(seed + 5000);
        final ledger = AwardLedger(randomRecords(rnd, events: 100));
        final facts = BadgeFacts(
          tasksCompleted: rnd.nextInt(600),
          longestStreak: rnd.nextInt(120),
          focusSessions: rnd.nextInt(80),
          totalFocusMinutes: rnd.nextInt(4000),
          notesCreated: rnd.nextInt(30),
        );
        SettleResult run(AwardLedger l) => settle(
              ledger: l,
              facts: facts,
              ownedBadges: const {},
              ownedCards: const {},
              on: base,
              at: t(99),
              seasonsCompleted: 1,
            );
        final shuffled =
            AwardLedger([...ledger.records]..shuffle(Random(seed)));
        final a = run(ledger);
        final b = run(shuffled);
        expect(a.newBadges.toSet(), b.newBadges.toSet());
        expect(a.newCards.toSet(), b.newCards.toSet());
        expect(a.ledger.totalXp, b.ledger.totalXp);
        // Settling again from the result unlocks nothing more.
        final again = settle(
          ledger: a.ledger,
          facts: facts,
          ownedBadges: a.newBadges.toSet(),
          ownedCards: a.newCards.toSet(),
          on: base,
          at: t(100),
          seasonsCompleted: 1,
        );
        expect(again.isEmpty, isTrue);
      });
    }
  });
}
