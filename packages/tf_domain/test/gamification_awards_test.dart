import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
DateTime t(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

final day1 = d('2026-03-02');
final day2 = d('2026-03-03');

AwardLedger apply(AwardLedger l, List<AwardRecord> r) => l.plus(r);

void main() {
  group('deterministic ids', () {
    test('the same event yields the same id on two devices', () {
      final a = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 'task-1',
        on: day1,
        at: t(1000),
        category: 'work',
      );
      final b = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 'task-1',
        on: day1,
        at: t(5000), // other device, other instant
        category: 'work',
      );
      expect(a.single.id, b.single.id);
      expect(a.single.id.version, 5);
    });

    test('different kinds, sources, directions and ordinals differ', () {
      final ids = {
        awardId(
          awardKey(AwardKind.taskComplete, 'task', 'a'),
          AwardDirection.grant,
          0,
        ),
        awardId(
          awardKey(AwardKind.taskComplete, 'task', 'b'),
          AwardDirection.grant,
          0,
        ),
        awardId(
          awardKey(AwardKind.habitComplete, 'task', 'a'),
          AwardDirection.grant,
          0,
        ),
        awardId(
          awardKey(AwardKind.taskComplete, 'task', 'a'),
          AwardDirection.revoke,
          0,
        ),
        awardId(
          awardKey(AwardKind.taskComplete, 'task', 'a'),
          AwardDirection.grant,
          1,
        ),
      };
      expect(ids.length, 5);
    });

    test('a separator or empty part is rejected', () {
      expect(
        () => awardKey(AwardKind.taskComplete, 'task', 'a|b'),
        throwsArgumentError,
      );
      expect(
        () => awardKey(AwardKind.taskComplete, 'task', ''),
        throwsArgumentError,
      );
    });

    test('negative amounts and a stat XP without a stat are refused', () {
      expect(
        () => AwardRecord(
          kind: AwardKind.taskComplete,
          sourceKind: 'task',
          sourceId: 'x',
          occurredOn: day1,
          occurredAtMs: 0,
          xp: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => AwardRecord(
          kind: AwardKind.taskComplete,
          sourceKind: 'task',
          sourceId: 'x',
          occurredOn: day1,
          occurredAtMs: 0,
          statXp: 3,
        ),
        throwsArgumentError,
      );
    });
  });

  group('task awards', () {
    test('a completion is 10 XP and 4 stat XP for the category stat', () {
      final r = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 't',
        on: day1,
        at: t(1),
        category: 'health',
      );
      final l = apply(AwardLedger.empty, r);
      expect(l.totalXp, 10);
      expect(l.statXp(RpgStat.strength), 4);
      expect(l.statXp(RpgStat.discipline), 0);
    });

    test('on time is 15 XP in place of 10, not on top', () {
      final l = apply(
        AwardLedger.empty,
        AwardEngine.taskCompleted(
          AwardLedger.empty,
          taskId: 't',
          on: day1,
          at: t(1),
          onTime: true,
        ),
      );
      expect(l.totalXp, 15);
    });

    test('unknown category trains discipline', () {
      final l = apply(
        AwardLedger.empty,
        AwardEngine.taskCompleted(
          AwardLedger.empty,
          taskId: 't',
          on: day1,
          at: t(1),
        ),
      );
      expect(l.statXp(RpgStat.discipline), 4);
    });

    test('completing twice is one award (idempotent)', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 't', on: day1, at: t(1)),
      );
      final again = AwardEngine.taskCompleted(
        l,
        taskId: 't',
        on: day1,
        at: t(2),
      );
      expect(again, isEmpty);
      expect(l.totalXp, 10);
    });

    test('complete, un-complete, complete nets a single award', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 't', on: day1, at: t(1)),
      );
      expect(l.totalXp, 10);
      l = apply(
        l,
        AwardEngine.taskUncompleted(l, taskId: 't', on: day1, at: t(2)),
      );
      expect(l.totalXp, 0);
      expect(l.statXp(RpgStat.discipline), 0);
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 't', on: day2, at: t(3)),
      );
      expect(l.totalXp, 10);
      expect(l.statXp(RpgStat.discipline), 4);
      // The award now counts on the day it was re-earned.
      expect(l.xpEarnedOn(day1), 0);
      expect(l.xpEarnedOn(day2), 10);
      // Nothing was deleted: three facts remain.
      expect(l.records.length, 3);
    });

    test('un-completing something never awarded does nothing', () {
      expect(
        AwardEngine.taskUncompleted(
          AwardLedger.empty,
          taskId: 'x',
          on: day1,
          at: t(1),
        ),
        isEmpty,
      );
    });

    test('un-completing twice writes one revoke', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 't', on: day1, at: t(1)),
      );
      l = apply(
        l,
        AwardEngine.taskUncompleted(l, taskId: 't', on: day1, at: t(2)),
      );
      expect(
        AwardEngine.taskUncompleted(l, taskId: 't', on: day1, at: t(3)),
        isEmpty,
      );
    });

    test('two offline devices completing the same task merge to one award', () {
      final deviceA = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 't',
        on: day1,
        at: t(1000),
        category: 'work',
      );
      final deviceB = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 't',
        on: day1,
        at: t(2000),
        category: 'work',
      );
      final merged = AwardLedger([...deviceA, ...deviceB]);
      expect(merged.totalXp, 10);
      expect(merged.statXp(RpgStat.discipline), 4);
      expect(merged.records.length, 1);
      // And the other arrival order agrees exactly.
      final other = AwardLedger([...deviceB, ...deviceA]);
      expect(other.totalXp, merged.totalXp);
      expect(other.records.single, merged.records.single);
    });

    test('two devices that disagree on on-time converge on one answer', () {
      final a = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 't',
        on: day1,
        at: t(1000),
        onTime: true,
      );
      final b = AwardEngine.taskCompleted(
        AwardLedger.empty,
        taskId: 't',
        on: day1,
        at: t(2000),
      );
      expect(
        AwardLedger([...a, ...b]).totalXp,
        AwardLedger([...b, ...a]).totalXp,
      );
    });
  });

  group('combo', () {
    AwardLedger complete(AwardLedger l, int n, LocalDate day) {
      var cur = l;
      for (var i = 0; i < n; i++) {
        cur = apply(
          cur,
          AwardEngine.taskCompleted(
            cur,
            taskId: '$day-${cur.countEffective(AwardKind.taskComplete)}-$i',
            on: day,
            at: t(day.epochDay * 86400000 + i),
          ),
        );
      }
      return cur;
    }

    test('the fifth completion in a day adds 25, the tenth adds 75', () {
      var l = complete(AwardLedger.empty, 4, day1);
      expect(l.totalXp, 40);
      l = complete(l, 1, day1);
      expect(l.totalXp, 50 + 25);
      l = complete(l, 4, day1);
      expect(l.totalXp, 90 + 25);
      l = complete(l, 1, day1);
      expect(l.totalXp, 100 + 25 + 75);
    });

    test('the combo resets the next day', () {
      var l = complete(AwardLedger.empty, 4, day1);
      l = complete(l, 4, day2);
      expect(l.countEffective(AwardKind.combo5), 0);
      expect(AwardEngine.comboCount(l, day2), 4);
    });

    test('un-completing below the milestone takes the bonus back', () {
      var l = complete(AwardLedger.empty, 5, day1);
      expect(l.countEffective(AwardKind.combo5), 1);
      final victim = l.effectiveOf(AwardKind.taskComplete).first.sourceId;
      l = apply(
        l,
        AwardEngine.taskUncompleted(l, taskId: victim, on: day1, at: t(9999)),
      );
      expect(l.countEffective(AwardKind.combo5), 0);
      expect(l.totalXp, 40);
    });

    test('two devices reaching the fifth completion write one bonus', () {
      final base = complete(AwardLedger.empty, 4, day1);
      final a = AwardEngine.taskCompleted(
        base,
        taskId: 'fifth',
        on: day1,
        at: t(10),
      );
      final b = AwardEngine.taskCompleted(
        base,
        taskId: 'fifth',
        on: day1,
        at: t(20),
      );
      final merged = AwardLedger([...base.records, ...a, ...b]);
      expect(merged.countEffective(AwardKind.combo5), 1);
      expect(merged.totalXp, 50 + 25);
    });
  });

  group('other sources', () {
    test('habit completion is 5 XP and 3 discipline, once per habit day', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.habitCompleted(
          l,
          habitId: 'h',
          habitDate: day1,
          on: day1,
          at: t(1),
        ),
      );
      expect(l.totalXp, 5);
      expect(l.statXp(RpgStat.discipline), 3);
      expect(
        AwardEngine.habitCompleted(
          l,
          habitId: 'h',
          habitDate: day1,
          on: day1,
          at: t(2),
        ),
        isEmpty,
      );
      // A different day of the same habit is a new award.
      expect(
        AwardEngine.habitCompleted(
          l,
          habitId: 'h',
          habitDate: day2,
          on: day2,
          at: t(2),
        ),
        isNotEmpty,
      );
    });

    test('un-ticking a habit revokes it', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.habitCompleted(
          l,
          habitId: 'h',
          habitDate: day1,
          on: day1,
          at: t(1),
        ),
      );
      l = apply(
        l,
        AwardEngine.habitUncompleted(
          l,
          habitId: 'h',
          habitDate: day1,
          on: day1,
          at: t(2),
        ),
      );
      expect(l.totalXp, 0);
    });

    test('a focus session is 5 XP and max(2, mins/5) focus XP', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.focusSessionLogged(
          l,
          sessionId: 's1',
          workMinutes: 25,
          on: day1,
          at: t(1),
        ),
      );
      expect(l.totalXp, 5);
      expect(l.statXp(RpgStat.focus), 5);
    });

    test(
      'the hour bonus lands once per day when the day reaches 60 minutes',
      () {
        var l = AwardLedger.empty;
        l = apply(
          l,
          AwardEngine.focusSessionLogged(
            l,
            sessionId: 's1',
            workMinutes: 25,
            on: day1,
            at: t(1),
            focusMinutesOnDay: 25,
          ),
        );
        expect(l.countEffective(AwardKind.focus1h), 0);
        l = apply(
          l,
          AwardEngine.focusSessionLogged(
            l,
            sessionId: 's2',
            workMinutes: 40,
            on: day1,
            at: t(2),
            focusMinutesOnDay: 65,
          ),
        );
        expect(l.countEffective(AwardKind.focus1h), 1);
        l = apply(
          l,
          AwardEngine.focusSessionLogged(
            l,
            sessionId: 's3',
            workMinutes: 30,
            on: day1,
            at: t(3),
            focusMinutesOnDay: 95,
          ),
        );
        expect(l.countEffective(AwardKind.focus1h), 1);
        expect(l.totalXp, 5 + 5 + 20 + 5);
      },
    );

    test('daily login is once per local day', () {
      var l = AwardLedger.empty;
      l = apply(l, AwardEngine.dailyLogin(l, on: day1, at: t(1)));
      expect(AwardEngine.dailyLogin(l, on: day1, at: t(2)), isEmpty);
      l = apply(l, AwardEngine.dailyLogin(l, on: day2, at: t(3)));
      expect(l.totalXp, 10);
    });

    test('streak milestones award 50 / 200 / 500 once', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.streakMilestones(
          l,
          streakSourceId: 'h',
          streakLength: 7,
          on: day1,
          at: t(1),
        ),
      );
      expect(l.totalXp, 50);
      l = apply(
        l,
        AwardEngine.streakMilestones(
          l,
          streakSourceId: 'h',
          streakLength: 31,
          on: day1,
          at: t(2),
        ),
      );
      expect(l.totalXp, 250);
      l = apply(
        l,
        AwardEngine.streakMilestones(
          l,
          streakSourceId: 'h',
          streakLength: 120,
          on: day1,
          at: t(3),
        ),
      );
      expect(l.totalXp, 750);
      expect(
        AwardEngine.streakMilestones(
          l,
          streakSourceId: 'h',
          streakLength: 120,
          on: day1,
          at: t(4),
        ),
        isEmpty,
      );
      expect(
        AwardEngine.streakMilestones(
          AwardLedger.empty,
          streakSourceId: 'h',
          streakLength: 6,
          on: day1,
          at: t(4),
        ),
        isEmpty,
      );
    });

    test('sprint 80, key result 20, routine 8, weekly challenge 100', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.sprintCompleted(l, sprintId: 's', on: day1, at: t(1)),
      );
      l = apply(
        l,
        AwardEngine.goalKrProgressed(
          l,
          keyResultId: 'k',
          progressStepId: 'p1',
          on: day1,
          at: t(2),
        ),
      );
      l = apply(
        l,
        AwardEngine.routineStepDone(
          l,
          stepId: 'r',
          stepDate: day1,
          on: day1,
          at: t(3),
        ),
      );
      l = apply(
        l,
        AwardEngine.weeklyChallengeCompleted(
          l,
          weekId: '2026-W10',
          on: day1,
          at: t(4),
        ),
      );
      expect(l.totalXp, 80 + 20 + 8 + 100);
    });

    test('program check-in is 20 XP and 5 discipline, once per day', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.programCheckedIn(
          l,
          programId: 'p',
          day: 3,
          on: day1,
          at: t(1),
        ),
      );
      expect(l.totalXp, 20);
      expect(l.statXp(RpgStat.discipline), 5);
      expect(
        AwardEngine.programCheckedIn(
          l,
          programId: 'p',
          day: 3,
          on: day1,
          at: t(2),
        ),
        isEmpty,
      );
    });

    test('badge 10 and card 15 once each', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.badgeEarned(l, badgeKey: 'first_task', on: day1, at: t(1)),
      );
      l = apply(
        l,
        AwardEngine.cardEarned(l, cardKey: 'first_light', on: day1, at: t(2)),
      );
      expect(l.totalXp, 25);
      expect(
        AwardEngine.badgeEarned(l, badgeKey: 'first_task', on: day1, at: t(3)),
        isEmpty,
      );
    });

    test('shields: none to spend, then spend one, never below zero', () {
      var l = AwardLedger.empty;
      expect(
        AwardEngine.shieldUsed(l, sourceId: 'x', on: day1, at: t(1)),
        isEmpty,
      );
      l = apply(
        l,
        AwardEngine.shieldGranted(l, sourceId: 'g1', on: day1, at: t(2)),
      );
      expect(l.shields, 1);
      l = apply(
        l,
        AwardEngine.shieldUsed(l, sourceId: 'x', on: day1, at: t(3)),
      );
      expect(l.shields, 0);
      expect(
        AwardEngine.shieldUsed(l, sourceId: 'y', on: day1, at: t(4)),
        isEmpty,
      );
    });
  });

  group('ledger folds', () {
    test('a penalty is subtracted and the total never goes below zero', () {
      final l = AwardLedger([
        AwardRecord(
          kind: AwardKind.hardModePenalty,
          sourceKind: 'hardmode_day',
          sourceId: '2026-03-02',
          occurredOn: day1,
          occurredAtMs: 1,
        ),
      ]);
      expect(l.totalXp, 0);
      expect(l.level, 1);
    });

    test('season-style sums count gains only', () {
      var l = AwardLedger.empty;
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 'a', on: day1, at: t(1)),
      );
      l = AwardLedger([
        ...l.records,
        AwardRecord(
          kind: AwardKind.hardModePenalty,
          sourceKind: 'hardmode_day',
          sourceId: '2026-03-02',
          occurredOn: day1,
          occurredAtMs: 2,
        ),
      ]);
      expect(l.xpEarnedOn(day1), 10);
      expect(l.totalXp, 0);
    });

    test('totalXpThrough reads a past level', () {
      var l = AwardLedger.empty;
      for (var i = 0; i < 6; i++) {
        l = apply(
          l,
          AwardEngine.taskCompleted(
            l,
            taskId: 'a$i',
            on: i < 3 ? day1 : day2,
            at: t(i),
          ),
        );
      }
      expect(l.totalXpThrough(day1), 30);
      expect(l.totalXpThrough(day1.addDays(-1)), 0);
    });

    test('recent lists newest first and skips markers', () {
      var l = AwardLedger.empty;
      l = apply(l, AwardEngine.dailyLogin(l, on: day1, at: t(1)));
      l = apply(
        l,
        AwardEngine.shieldGranted(l, sourceId: 'g', on: day1, at: t(2)),
      );
      l = apply(
        l,
        AwardEngine.taskCompleted(l, taskId: 'a', on: day1, at: t(3)),
      );
      final recent = l.recent(5);
      expect(recent.first.kind, AwardKind.taskComplete);
      expect(recent.any((r) => r.kind == AwardKind.shieldGranted), isFalse);
    });
  });
}
