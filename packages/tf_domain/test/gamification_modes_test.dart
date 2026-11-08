import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
DateTime t(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

HardModeToggle on(String date, [int ms = 0]) =>
    HardModeToggle(enabled: true, on: d(date), atMs: ms);
HardModeToggle off(String date, [int ms = 0]) =>
    HardModeToggle(enabled: false, on: d(date), atMs: ms);

void main() {
  group('hard mode', () {
    test('never switched on: nothing is judged', () {
      final s = deriveHardMode(
        toggles: const [],
        activeDates: const {},
        today: d('2026-03-10'),
      );
      expect(s.enabled, isFalse);
      expect(s.lives, 3);
      expect(s.days, isEmpty);
      expect(s.penaltyXp, 0);
    });

    test('the switch-on day and today are not judged', () {
      final s = deriveHardMode(
        toggles: [on('2026-03-01', 1)],
        activeDates: const {},
        today: d('2026-03-02'),
      );
      expect(s.days, isEmpty);
      expect(s.lives, 3);
    });

    test('a missed day costs a life and resets the clean streak', () {
      final s = deriveHardMode(
        toggles: [on('2026-03-01', 1)],
        activeDates: {d('2026-03-02'), d('2026-03-03')},
        today: d('2026-03-05'),
      );
      // 2nd and 3rd clean, 4th missed.
      expect(s.days.map((x) => x.active), [true, true, false]);
      expect(s.lives, 2);
      expect(s.cleanDayStreak, 0);
      expect(s.missedDays, [d('2026-03-04')]);
    });

    test('clean days build the streak', () {
      final s = deriveHardMode(
        toggles: [on('2026-03-01', 1)],
        activeDates: {for (var i = 2; i <= 6; i++) d('2026-03-0$i')},
        today: d('2026-03-07'),
      );
      expect(s.cleanDayStreak, 5);
      expect(s.lives, 3);
    });

    test('the third missed day costs 30 XP and lives reset', () {
      final s = deriveHardMode(
        toggles: [on('2026-03-01', 1)],
        activeDates: const {},
        today: d('2026-03-05'), // 2nd, 3rd, 4th missed
      );
      expect(s.days.length, 3);
      expect(s.days.last.penaltyApplied, isTrue);
      expect(s.lives, 3);
      expect(s.penaltyCount, 1);
      expect(s.penaltyXp, 30);
    });

    test('a long absence keeps cycling', () {
      final s = deriveHardMode(
        toggles: [on('2026-01-01', 1)],
        activeDates: const {},
        today: d('2026-01-11'), // 9 missed days = 3 penalties
      );
      expect(s.penaltyCount, 3);
      expect(s.lives, 3);
    });

    test('switching off stops judging; switching on resets lives only', () {
      final s = deriveHardMode(
        toggles: [
          on('2026-03-01', 1),
          off('2026-03-04', 2),
          on('2026-03-10', 3),
        ],
        activeDates: {d('2026-03-02'), d('2026-03-03'), d('2026-03-11')},
        today: d('2026-03-13'),
      );
      // Judged: 2nd, 3rd (clean), then 11th clean, 12th missed.
      expect(s.days.map((x) => x.date.toString()), [
        '2026-03-02',
        '2026-03-03',
        '2026-03-11',
        '2026-03-12',
      ]);
      expect(s.lives, 2);
      // The streak was 2, carried through the off period and the 11th, then
      // reset by the miss.
      expect(s.cleanDayStreak, 0);
      expect(s.enabled, isTrue);
    });

    test('the off switch day itself is not judged', () {
      final s = deriveHardMode(
        toggles: [on('2026-03-01', 1), off('2026-03-03', 2)],
        activeDates: const {},
        today: d('2026-03-20'),
      );
      expect(s.days.map((x) => x.date.toString()), ['2026-03-02']);
      expect(s.enabled, isFalse);
    });

    test('toggle order and duplicates do not matter', () {
      final a = deriveHardMode(
        toggles: [
          on('2026-03-01', 1),
          on('2026-03-01', 1),
          off('2026-03-04', 5),
        ],
        activeDates: const {},
        today: d('2026-03-09'),
      );
      final b = deriveHardMode(
        toggles: [off('2026-03-04', 5), on('2026-03-01', 1)],
        activeDates: const {},
        today: d('2026-03-09'),
      );
      expect(a.days.length, b.days.length);
      expect(a.lives, b.lives);
    });

    test(
      'records: a sweep run twice, or on two devices, writes each fact once',
      () {
        final state = deriveHardMode(
          toggles: [on('2026-03-01', 1)],
          activeDates: const {},
          today: d('2026-03-05'),
        );
        final first = HardModeRecords.forDays(
          AwardLedger.empty,
          state,
          at: t(100),
        );
        // 3 missed days -> 3 life_lost + 1 penalty.
        expect(first.where((r) => r.kind == AwardKind.lifeLost).length, 3);
        expect(
          first.where((r) => r.kind == AwardKind.hardModePenalty).length,
          1,
        );
        final ledger = AwardLedger(first);
        expect(HardModeRecords.forDays(ledger, state, at: t(200)), isEmpty);
        final otherDevice = HardModeRecords.forDays(
          AwardLedger.empty,
          state,
          at: t(300),
        );
        expect(AwardLedger([...first, ...otherDevice]).records.length, 4);
      },
    );

    test('the penalty reduces XP and floors at zero', () {
      var ledger = AwardLedger.empty;
      ledger = ledger.plus(
        AwardEngine.sprintCompleted(
          ledger,
          sprintId: 's',
          on: d('2026-03-02'),
          at: t(1),
        ),
      );
      expect(ledger.totalXp, 80);
      final state = deriveHardMode(
        toggles: [on('2026-03-01', 1)],
        activeDates: const {},
        today: d('2026-03-05'),
      );
      ledger = ledger.plus(HardModeRecords.forDays(ledger, state, at: t(5)));
      expect(ledger.totalXp, 50);
    });

    test('toggle records round trip through the ledger', () {
      var ledger = AwardLedger.empty;
      ledger = ledger.plus(
        HardModeRecords.toggled(
          ledger,
          enabled: true,
          on: d('2026-03-01'),
          at: t(10),
        ),
      );
      ledger = ledger.plus(
        HardModeRecords.toggled(
          ledger,
          enabled: false,
          on: d('2026-03-04'),
          at: t(20),
        ),
      );
      final toggles = HardModeToggle.fromLedger(ledger);
      expect(toggles.map((x) => x.enabled), [true, false]);
      expect(toggles.first.on, d('2026-03-01'));
    });
  });

  group('seasons', () {
    final anchor = d('2026-01-01');
    test('windows are 30 days, contiguous and inclusive', () {
      final c = SeasonCalendar(anchor);
      final s1 = c.window(1);
      final s2 = c.window(2);
      expect(s1.start, d('2026-01-01'));
      expect(s1.end, d('2026-01-30'));
      expect(s2.start, d('2026-01-31'));
      expect(s2.end, d('2026-03-01'));
      expect(c.seasonOn(d('2026-01-30'))!.number, 1);
      expect(c.seasonOn(d('2026-01-31'))!.number, 2);
      expect(c.seasonOn(d('2025-12-31')), isNull);
      expect(() => c.window(0), throwsArgumentError);
    });

    test('a season crosses the year end and a leap day cleanly', () {
      final c = SeasonCalendar(d('2027-12-20'));
      final s = c.window(1);
      expect(s.end, d('2028-01-18'));
      final leap = SeasonCalendar(d('2028-02-10')).window(1);
      expect(leap.end, d('2028-03-10')); // 29 Feb counted
      expect(leap.start.daysUntil(leap.end), 29);
    });

    AwardLedger xpOn(List<(String, int)> items) {
      var l = AwardLedger.empty;
      var i = 0;
      for (final (date, xp) in items) {
        l = l.plus([
          AwardRecord(
            kind: AwardKind.sprintComplete,
            sourceKind: 'sprint',
            sourceId: 's${i++}',
            occurredOn: d(date),
            occurredAtMs: i,
            xp: xp,
          ),
        ]);
      }
      return l;
    }

    test('rank thresholds', () {
      expect(rankForRatio(0.49), SeasonRank.bronze);
      expect(rankForRatio(0.5), SeasonRank.silver);
      expect(rankForRatio(0.75), SeasonRank.gold);
      expect(rankForRatio(1.0), SeasonRank.platinum);
      expect(rankForRatio(1.2), SeasonRank.diamond);
      expect(rankForRatio(1.5), SeasonRank.legend);
      expect(rankForSeason(xp: 0, rivalXp: 0), SeasonRank.bronze);
      expect(rankForSeason(xp: 5, rivalXp: 0), SeasonRank.diamond);
      expect(rankForSeason(xp: 60, rivalXp: 100), SeasonRank.silver);
    });

    test('the first season has no rival and reads as an open start', () {
      final ledger = xpOn([('2026-01-05', 100)]);
      final s = SeasonEngine.active(
        ledger,
        SeasonCalendar(anchor),
        today: d('2026-01-10'),
      )!;
      expect(s.hasRival, isFalse);
      expect(s.gap, 0);
      expect(s.window.number, 1);
      expect(s.isActive, isTrue);
      expect(s.rank, isNull);
    });

    test('active season: elapsed days, remaining, projection', () {
      final ledger = xpOn([('2026-01-03', 100), ('2026-01-09', 50)]);
      final s = SeasonEngine.active(
        ledger,
        SeasonCalendar(anchor),
        today: d('2026-01-10'),
      )!;
      expect(s.xpEarned, 150);
      expect(s.daysElapsed, 10);
      expect(s.daysRemaining, 20);
      expect(s.projectedXp, 450);
    });

    test('rival is the best earlier season and the gap is never negative', () {
      final ledger = xpOn([
        ('2026-01-05', 200), // season 1
        ('2026-02-05', 80), // season 2
        ('2026-03-05', 150), // season 3
      ]);
      final cal = SeasonCalendar(anchor);
      final s3 = SeasonEngine.summarise(ledger, cal, 3, today: d('2026-03-10'));
      expect(s3.rivalXp, 200);
      expect(s3.gap, 50);
      final s2 = SeasonEngine.summarise(ledger, cal, 2, today: d('2026-03-10'));
      expect(s2.isActive, isFalse);
      expect(s2.rank, SeasonRank.bronze); // 80/200 = 0.4
    });

    test('closed season rank uses xp over rival', () {
      final ledger = xpOn([('2026-01-05', 200), ('2026-02-05', 100)]);
      final s2 = SeasonEngine.summarise(
        ledger,
        SeasonCalendar(anchor),
        2,
        today: d('2026-03-10'),
      );
      expect(s2.rank, SeasonRank.silver); // 0.5
      expect(s2.projectedXp, 100);
    });

    test('season boundaries: the last day belongs to the old season', () {
      final ledger = xpOn([('2026-01-30', 10), ('2026-01-31', 20)]);
      final cal = SeasonCalendar(anchor);
      final s1 = SeasonEngine.summarise(ledger, cal, 1, today: d('2026-02-01'));
      final s2 = SeasonEngine.summarise(ledger, cal, 2, today: d('2026-02-01'));
      expect(s1.xpEarned, 10);
      expect(s2.xpEarned, 20);
      expect(s1.isActive, isFalse);
      expect(s2.isActive, isTrue);
      expect(s1.daysRemaining, 0);
    });

    test('the same set of records finalises the same on two devices', () {
      final a = xpOn([('2026-01-05', 200), ('2026-02-05', 100)]);
      final b = AwardLedger(a.records.reversed);
      final cal = SeasonCalendar(anchor);
      final ha = SeasonEngine.history(a, cal, today: d('2026-03-10'));
      final hb = SeasonEngine.history(b, cal, today: d('2026-03-10'));
      expect(
        ha.map((s) => (s.xpEarned, s.rank)).toList(),
        hb.map((s) => (s.xpEarned, s.rank)).toList(),
      );
      expect(ha.length, 3);
    });

    test(
      'season XP ignores deductions, tasks counted from effective awards',
      () {
        var l = AwardLedger.empty;
        for (var i = 0; i < 3; i++) {
          l = l.plus(
            AwardEngine.taskCompleted(
              l,
              taskId: 't$i',
              on: d('2026-01-05'),
              at: t(i),
            ),
          );
        }
        l = l.plus(
          AwardEngine.taskUncompleted(
            l,
            taskId: 't0',
            on: d('2026-01-06'),
            at: t(10),
          ),
        );
        final s = SeasonEngine.active(
          l,
          SeasonCalendar(anchor),
          today: d('2026-01-07'),
        )!;
        expect(s.tasksCompleted, 2);
        expect(s.xpEarned, 20);
      },
    );

    test('anchor comes from the earliest in-force award', () {
      final l = xpOn([('2026-02-05', 10), ('2026-01-20', 10)]);
      expect(SeasonCalendar.anchorFor(l), d('2026-01-20'));
      expect(SeasonCalendar.anchorFor(AwardLedger.empty), isNull);
    });

    test(
      'a season that has not started is an error; no seasons before anchor',
      () {
        final cal = SeasonCalendar(anchor);
        expect(
          () => SeasonEngine.summarise(
            AwardLedger.empty,
            cal,
            2,
            today: d('2026-01-10'),
          ),
          throwsArgumentError,
        );
        expect(
          SeasonEngine.active(AwardLedger.empty, cal, today: d('2025-12-01')),
          isNull,
        );
        expect(
          SeasonEngine.history(AwardLedger.empty, cal, today: d('2025-12-01')),
          isEmpty,
        );
        expect(SeasonEngine.completedCount(cal, today: d('2026-03-10')), 2);
        expect(cal.anchor, anchor);
      },
    );
  });

  group('66-day program', () {
    final plan = ProgramPlan(programId: 'p1', startDate: d('2026-03-01'));

    test('day numbering', () {
      expect(plan.dayNumber(d('2026-03-01')), 1);
      expect(plan.dayNumber(d('2026-03-10')), 10);
      expect(plan.dayNumber(d('2026-05-05')), 66);
      expect(plan.endDate, d('2026-05-05'));
      expect(plan.dayNumber(d('2026-02-28')), 0);
      expect(plan.dateOf(66), d('2026-05-05'));
    });

    test('check-in records a day, with a trimmed optional note', () {
      final r = checkIn(
        plan,
        const [],
        today: d('2026-03-03'),
        note: '  ran  ',
      );
      expect(r.recorded, isTrue);
      expect(r.day!.day, 3);
      expect(r.day!.note, 'ran');
      expect(
        checkIn(plan, const [], today: d('2026-03-03'), note: '   ').day!.note,
        isNull,
      );
    });

    test('a second check-in the same day is idempotent, not an error', () {
      final first = checkIn(plan, const [], today: d('2026-03-03')).day!;
      final again = checkIn(plan, [first], today: d('2026-03-03'));
      expect(again.outcome, CheckInOutcome.alreadyCheckedIn);
      expect(again.day, isNull);
      expect(again.dayNumber, 3);
    });

    test('before the start and after day 66', () {
      expect(
        checkIn(plan, const [], today: d('2026-02-28')).outcome,
        CheckInOutcome.notStarted,
      );
      expect(
        checkIn(plan, const [], today: d('2026-05-06')).outcome,
        CheckInOutcome.programEnded,
      );
    });

    test('day ids are deterministic and scoped to the program', () {
      expect(programDayId('p1', 3), programDayId('p1', 3));
      expect(programDayId('p1', 3), isNot(programDayId('p1', 4)));
      expect(programDayId('p1', 3), isNot(programDayId('p2', 3)));
    });

    List<ProgramDay> checked(List<int> days) => [
      for (final n in days) ProgramDay(day: n, date: plan.dateOf(n)),
    ];

    test('progress: missed days, streaks and today', () {
      final p = ProgramProgress.of(
        plan,
        checked([1, 2, 3, 5, 6]),
        today: d('2026-03-07'), // day 7
      );
      expect(p.status, ProgramStatus.active);
      expect(p.currentDay, 7);
      expect(p.checkedDays, 5);
      expect(p.missedDays, [4]);
      expect(p.currentStreak, 2); // 5, 6 (today open)
      expect(p.longestStreak, 3);
      expect(p.checkedInToday, isFalse);
      expect(p.daysRemaining, 59);
      expect(p.consecutiveMissesEndingYesterday, 0);
    });

    test('checking in today extends the streak', () {
      final p = ProgramProgress.of(
        plan,
        checked([5, 6, 7]),
        today: d('2026-03-07'),
      );
      expect(p.checkedInToday, isTrue);
      expect(p.currentStreak, 3);
    });

    test('consecutive misses drive the strict reset rule', () {
      final p = ProgramProgress.of(
        plan,
        checked([1, 2]),
        today: d('2026-03-08'), // day 8, days 3..7 missed
      );
      expect(p.consecutiveMissesEndingYesterday, 5);
      expect(p.shouldReset(allowedMisses: 2), isTrue);
      expect(p.shouldReset(allowedMisses: 5), isFalse);
    });

    test('not started, completed and ended', () {
      expect(
        ProgramProgress.of(plan, const [], today: d('2026-02-20')).status,
        ProgramStatus.notStarted,
      );
      final all = checked([for (var i = 1; i <= 66; i++) i]);
      final done = ProgramProgress.of(plan, all, today: d('2026-05-06'));
      expect(done.status, ProgramStatus.completed);
      expect(done.currentStreak, 66);
      expect(done.missedDays, isEmpty);
      final ended = ProgramProgress.of(
        plan,
        checked([1, 2, 3]),
        today: d('2026-06-30'),
      );
      expect(ended.status, ProgramStatus.ended);
      expect(ended.currentDay, 66);
      expect(ended.missedDays.length, 63);
      expect(ended.shouldReset(allowedMisses: 0), isFalse);
    });

    test('out of range day numbers are ignored', () {
      final p = ProgramProgress.of(plan, [
        ProgramDay(day: 0, date: d('2026-01-01')),
        ProgramDay(day: 99, date: d('2026-01-01')),
      ], today: d('2026-03-03'));
      expect(p.checkedDays, 0);
    });
  });
}
