import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
DateTime t(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

CelebrationEvent ev(CelebrationKind k, String key, [int amount = 0]) =>
    CelebrationEvent(kind: k, key: key, amount: amount);

void main() {
  group('celebration queue', () {
    test('four simultaneous events show one at a time, in priority order', () {
      var q = CelebrationQueue();
      q = q.enqueue([
        ev(CelebrationKind.xp, 'xp', 25),
        ev(CelebrationKind.card, 'card:a'),
        ev(CelebrationKind.badge, 'badge:b'),
        ev(CelebrationKind.levelUp, 'level:3', 3),
      ], now: t(0));
      expect(q.visible.map((e) => e.kind), [CelebrationKind.levelUp]);
      expect(q.pending.map((e) => e.kind), [
        CelebrationKind.badge,
        CelebrationKind.card,
        CelebrationKind.xp,
      ]);
      // They all appear, in order, as each expires.
      final shown = <CelebrationKind>[q.visible.single.kind];
      var now = 0;
      while (!q.isIdle) {
        now += 4000;
        q = q.tick(t(now));
        shown.addAll(q.visible.map((e) => e.kind));
      }
      expect(shown, [
        CelebrationKind.levelUp,
        CelebrationKind.badge,
        CelebrationKind.card,
        CelebrationKind.xp,
      ]);
    });

    test('the full priority order', () {
      var q = CelebrationQueue(maxVisible: 8, maxPending: 20);
      q = q.enqueue([
        ev(CelebrationKind.xp, 'a', 5),
        ev(CelebrationKind.combo, 'b', 5),
        ev(CelebrationKind.streak, 'c', 7),
        ev(CelebrationKind.challenge, 'd'),
        ev(CelebrationKind.card, 'e'),
        ev(CelebrationKind.badge, 'f'),
        ev(CelebrationKind.seasonEnded, 'g'),
        ev(CelebrationKind.levelUp, 'h', 2),
      ], now: t(0));
      expect(q.visible.map((e) => e.kind), CelebrationKind.values);
    });

    test('each celebration dismisses itself after the display time', () {
      var q = CelebrationQueue(visibleFor: const Duration(seconds: 3))
          .enqueue([ev(CelebrationKind.badge, 'badge:x')], now: t(1000));
      expect(q.visible, hasLength(1));
      expect(q.nextExpiry, t(4000));
      q = q.tick(t(3999));
      expect(q.visible, hasLength(1));
      q = q.tick(t(4000));
      expect(q.isIdle, isTrue);
    });

    test('it never blocks: a UI that never dismisses is cleared by time', () {
      var q = CelebrationQueue().enqueue([
        for (var i = 0; i < 30; i++) ev(CelebrationKind.badge, 'badge:$i'),
      ], now: t(0));
      var now = 0;
      var rounds = 0;
      while (!q.isIdle && rounds < 100) {
        now += 4000;
        q = q.tick(t(now));
        rounds++;
      }
      expect(q.isIdle, isTrue);
      expect(rounds, lessThanOrEqualTo(13)); // max pending 12 + the visible
    });

    test('plain XP events coalesce into one with the sum', () {
      final q = CelebrationQueue(maxVisible: 1).enqueue([
        ev(CelebrationKind.levelUp, 'level:2', 2),
        ev(CelebrationKind.xp, 'xp', 10),
        ev(CelebrationKind.xp, 'xp', 15),
        ev(CelebrationKind.xp, 'xp', 5),
      ], now: t(0));
      expect(q.pending.single.amount, 30);
    });

    test('XP arriving while XP is on screen still queues', () {
      var q = CelebrationQueue().enqueue([
        ev(CelebrationKind.xp, 'xp', 10),
      ], now: t(0));
      q = q.enqueue([ev(CelebrationKind.xp, 'xp', 7)], now: t(100));
      expect(q.visible.single.amount, 10);
      expect(q.pending.single.amount, 7);
    });

    test('level-ups keep the highest, combos keep the highest', () {
      final q = CelebrationQueue(maxVisible: 1).enqueue([
        ev(CelebrationKind.badge, 'badge:a'),
        ev(CelebrationKind.levelUp, 'level:4', 4),
        ev(CelebrationKind.levelUp, 'level:6', 6),
        ev(CelebrationKind.levelUp, 'level:5', 5),
        ev(CelebrationKind.combo, 'combo:5', 5),
        ev(CelebrationKind.combo, 'combo:10', 10),
      ], now: t(0));
      expect(q.visible.single.amount, 6);
      expect(
        q.pending.where((e) => e.kind == CelebrationKind.combo).single.amount,
        10,
      );
    });

    test('a duplicate key is dropped', () {
      var q = CelebrationQueue().enqueue([
        ev(CelebrationKind.badge, 'badge:a'),
      ], now: t(0));
      q = q.enqueue([ev(CelebrationKind.badge, 'badge:a')], now: t(1));
      expect(q.visible, hasLength(1));
      expect(q.pending, isEmpty);
    });

    test(
      'disabled in settings: nothing ever shows, and turning off clears',
      () {
        var q = CelebrationQueue(enabled: false)
            .enqueue([ev(CelebrationKind.badge, 'badge:a')], now: t(0));
        expect(q.isIdle, isTrue);
        var on = CelebrationQueue().enqueue([
          ev(CelebrationKind.badge, 'badge:a'),
        ], now: t(0));
        on = on.withEnabled(false);
        expect(on.isIdle, isTrue);
        on = on.enqueue([ev(CelebrationKind.card, 'card:a')], now: t(5));
        expect(on.isIdle, isTrue);
        q = q.withEnabled(true).enqueue([
          ev(CelebrationKind.card, 'c'),
        ], now: t(0));
        expect(q.visible, hasLength(1));
      },
    );

    test('sync-applied events never celebrate', () {
      final q = CelebrationQueue().enqueue(
        [ev(CelebrationKind.badge, 'badge:a')],
        now: t(0),
        fromSync: true,
      );
      expect(q.isIdle, isTrue);
    });

    test('dismiss promotes the next waiting one', () {
      var q = CelebrationQueue().enqueue([
        ev(CelebrationKind.badge, 'badge:a'),
        ev(CelebrationKind.card, 'card:b'),
      ], now: t(0));
      q = q.dismiss('badge:a', t(500));
      expect(q.visible.single.key, 'card:b');
      expect(q.clear().isIdle, isTrue);
    });

    test('overflow drops the lowest priority waiting events', () {
      final q = CelebrationQueue(maxPending: 3).enqueue([
        ev(CelebrationKind.badge, 'b1'),
        ev(CelebrationKind.badge, 'b2'),
        ev(CelebrationKind.badge, 'b3'),
        ev(CelebrationKind.badge, 'b4'),
        ev(CelebrationKind.levelUp, 'level:9', 9),
      ], now: t(0));
      // One visible slot is filled after the cap is applied.
      expect(q.visible.single.kind, CelebrationKind.levelUp);
      expect(q.pending.length, 2);
    });

    test('zero XP is not celebrated', () {
      final q = CelebrationQueue().enqueue([
        ev(CelebrationKind.xp, 'xp', 0),
      ], now: t(0));
      expect(q.isIdle, isTrue);
    });

    test('the factory turns an award pass into events', () {
      final before = AwardLedger.empty;
      final records = AwardEngine.sprintCompleted(
        before,
        sprintId: 's',
        on: d('2026-03-02'),
        at: t(1),
      );
      final after = before.plus(records);
      final events = CelebrationFactory.fromAwards(
        before: before,
        after: after,
        newRecords: records,
        newBadges: const ['first_task'],
        newCards: const ['first_light'],
      );
      expect(events.map((e) => e.kind), [
        CelebrationKind.levelUp, // 80 XP is level 2
        CelebrationKind.badge,
        CelebrationKind.card,
        CelebrationKind.xp,
      ]);
      expect(events.last.amount, 80);
      expect(
        CelebrationFactory.seasonEnded(2, 'Gold').kind,
        CelebrationKind.seasonEnded,
      );
    });

    test('the factory reports combo, streak and challenge awards', () {
      var l = AwardLedger.empty;
      final recs = [
        ...AwardEngine.streakMilestones(
          l,
          streakSourceId: 'h',
          streakLength: 30,
          on: d('2026-03-02'),
          at: t(1),
        ),
        ...AwardEngine.weeklyChallengeCompleted(
          l,
          weekId: '2026-W10',
          on: d('2026-03-02'),
          at: t(2),
        ),
      ];
      final events = CelebrationFactory.fromAwards(
        before: l,
        after: l.plus(recs),
        newRecords: recs,
      );
      expect(events.where((e) => e.kind == CelebrationKind.streak).length, 2);
      expect(
        events.where((e) => e.kind == CelebrationKind.challenge),
        hasLength(1),
      );
      l = l.plus(recs);
    });
  });

  group('weekly challenge', () {
    test('matches the old formula for known weeks', () {
      // 2026-03-02 is a Monday in ISO week 10 of 2026: (2026*52+10) % 8.
      final r = weeklyChallengeFor(d('2026-03-04'));
      expect(r.weekId, '2026-W10');
      expect(weeklyChallenges.indexOf(r.challenge), (2026 * 52 + 10) % 8);
    });

    test('the whole week shares one challenge, next week differs', () {
      final a = weeklyChallengeFor(d('2026-03-02'));
      final b = weeklyChallengeFor(d('2026-03-08'));
      final c = weeklyChallengeFor(d('2026-03-09'));
      expect(a.weekId, b.weekId);
      expect(c.weekId, '2026-W11');
      expect(identical(a.challenge, c.challenge), isFalse);
    });

    test('year end belongs to the ISO year of its Thursday', () {
      expect(weeklyChallengeFor(d('2026-12-31')).weekId, '2026-W53');
      expect(weeklyChallengeFor(d('2027-01-01')).weekId, '2026-W53');
      expect(weeklyChallengeFor(d('2024-12-30')).weekId, '2025-W01');
    });

    test('completion is progress at or above the target', () {
      final c = weeklyChallenges.first;
      expect(c.isComplete(14), isFalse);
      expect(c.isComplete(15), isTrue);
      expect(weeklyChallenges.length, 8);
    });
  });

  group('personal records', () {
    List<TaskDoneFact> tasksOn(String date, int n, {int hour = 10}) => [
      for (var i = 0; i < n; i++) TaskDoneFact(date: d(date), hour: hour),
    ];

    test('empty history is insufficient and says what is needed', () {
      final r = personalRecords();
      expect(r.isInsufficient, isTrue);
      expect(r.needs, contains('7 days'));
      expect(r.mostTasksInDay, isNull);
      expect(r.bestMonth, isNull);
    });

    test('three active days is still insufficient', () {
      final r = personalRecords(
        tasks: [...tasksOn('2026-03-02', 2), ...tasksOn('2026-03-03', 1)],
        focus: [FocusDoneFact(date: d('2026-03-04'), minutes: 25)],
      );
      expect(r.activeDays, 3);
      expect(r.isInsufficient, isTrue);
      expect(r.needs, contains('You have 3'));
    });

    test('records over a fortnight of data', () {
      final tasks = [
        ...tasksOn('2026-03-02', 3, hour: 9), // Monday
        ...tasksOn('2026-03-03', 6, hour: 9), // Tuesday, the best day
        ...tasksOn('2026-03-04', 1, hour: 22),
        ...tasksOn('2026-03-05', 2, hour: 9),
        ...tasksOn('2026-03-06', 1, hour: 9),
        ...tasksOn('2026-03-09', 2, hour: 9),
        ...tasksOn('2026-03-10', 4, hour: 15), // Tuesday again
        ...tasksOn('2026-04-01', 1, hour: 9),
      ];
      final focus = [
        FocusDoneFact(date: d('2026-03-02'), minutes: 50),
        FocusDoneFact(date: d('2026-03-02'), minutes: 40),
        FocusDoneFact(date: d('2026-03-04'), minutes: 30),
        FocusDoneFact(date: d('2026-03-10'), minutes: 80),
      ];
      final r = personalRecords(tasks: tasks, focus: focus);
      expect(r.isInsufficient, isFalse);
      expect(r.needs, isNull);
      expect(r.mostTasksInDay!.value, 6);
      expect(r.mostTasksInDay!.date, d('2026-03-03'));
      expect(r.mostProductiveWeekday!.weekday, 2); // Tuesday: 6 + 4
      expect(r.mostProductiveWeekday!.count, 10);
      expect(r.mostProductiveHour!.hour, 9);
      expect(r.bestMonth!.month, LocalMonth(2026, 3));
      expect(r.bestMonth!.count, 19);
      expect(r.mostFocusMinutesInDay!.value, 90);
      expect(r.mostFocusMinutesInDay!.date, d('2026-03-02'));
      // Week of Monday 2 March: 50 + 40 + 30 = 120 beats 80.
      expect(r.mostFocusMinutesInWeek!.value, 120);
      expect(r.mostFocusMinutesInWeek!.date, d('2026-03-02'));
      expect(r.totalTasks, 20);
      expect(r.totalFocusMinutes, 200);
    });

    test('longest run counts consecutive active days across month ends', () {
      expect(
        longestRun({
          d('2026-02-27'),
          d('2026-02-28'),
          d('2026-03-01'),
          d('2026-03-03'),
        }),
        3,
      );
      expect(longestRun(const {}), 0);
      expect(longestRun({d('2026-03-01')}), 1);
    });

    test('ties go to the earliest date, so the answer is stable', () {
      final r = personalRecords(
        tasks: [...tasksOn('2026-03-09', 2), ...tasksOn('2026-03-02', 2)],
      );
      expect(r.mostTasksInDay!.date, d('2026-03-02'));
    });

    test('habit completions make a day active', () {
      final r = personalRecords(
        habits: [
          for (var i = 0; i < 7; i++)
            HabitDoneFact(habitId: 'h', date: d('2026-03-02').addDays(i)),
        ],
      );
      expect(r.activeDays, 7);
      expect(r.isInsufficient, isFalse);
      expect(r.longestActivityStreak, 7);
      expect(r.totalHabitCompletions, 7);
    });
  });

  group('yearly wrapped', () {
    AwardLedger ledgerOf(List<(String, int)> items) {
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

    test('three days of data says there is not enough history', () {
      final w = yearlyWrapped(
        year: 2026,
        ledger: AwardLedger.empty,
        tasks: [
          TaskDoneFact(date: d('2026-03-02')),
          TaskDoneFact(date: d('2026-03-03')),
          TaskDoneFact(date: d('2026-03-04')),
        ],
      );
      expect(w.isInsufficient, isTrue);
      expect(w.needs, contains('2026'));
      expect(w.activeDays, 3);
    });

    test('a full year: totals, levels gained and the best month', () {
      final tasks = <TaskDoneFact>[
        for (var i = 0; i < 20; i++)
          TaskDoneFact(date: d('2026-03-01').addDays(i), hour: 9),
        // Outside the year: must be ignored.
        TaskDoneFact(date: d('2025-12-31')),
        TaskDoneFact(date: d('2027-01-01')),
      ];
      final ledger = ledgerOf([
        ('2025-12-20', 120), // before the year: level 2 at the start
        ('2026-03-05', 300), // 420 total: level 4 (300..)
        ('2027-01-05', 5000), // after the year
      ]);
      final w = yearlyWrapped(
        year: 2026,
        ledger: ledger,
        tasks: tasks,
        focus: [FocusDoneFact(date: d('2026-03-01'), minutes: 90)],
        habits: [HabitDoneFact(habitId: 'h', date: d('2026-03-02'))],
      );
      expect(w.isInsufficient, isFalse);
      expect(w.daysInYear, 365);
      expect(w.tasksCompleted, 20);
      expect(w.focusMinutes, 90);
      expect(w.habitCompletions, 1);
      expect(w.xpEarned, 300);
      expect(w.startLevel, 2);
      expect(w.endLevel, 4);
      expect(w.levelsGained, 2);
      expect(w.busiestMonth!.month, LocalMonth(2026, 3));
      expect(w.longestActiveRun, 20);
    });

    test('a leap year has 366 days and counts 29 February', () {
      final w = yearlyWrapped(
        year: 2028,
        ledger: AwardLedger.empty,
        tasks: [
          for (var i = 0; i < 8; i++)
            TaskDoneFact(date: d('2028-02-25').addDays(i)),
        ],
      );
      expect(w.daysInYear, 366);
      expect(w.tasksCompleted, 8);
      expect(w.activeDays, 8);
      expect(w.longestActiveRun, 8); // 25 Feb .. 3 Mar crossing the leap day
    });

    test('badges and cards earned in the year are counted', () {
      var l = AwardLedger.empty;
      l = l.plus(
        AwardEngine.badgeEarned(
          l,
          badgeKey: 'first_task',
          on: d('2026-03-02'),
          at: t(1),
        ),
      );
      l = l.plus(
        AwardEngine.badgeEarned(
          l,
          badgeKey: 'streak_3',
          on: d('2025-03-02'),
          at: t(2),
        ),
      );
      l = l.plus(
        AwardEngine.cardEarned(
          l,
          cardKey: 'first_light',
          on: d('2026-04-02'),
          at: t(3),
        ),
      );
      final w = yearlyWrapped(year: 2026, ledger: l);
      expect(w.badgesEarned, 1);
      expect(w.cardsEarned, 1);
    });
  });

  group('from an award outcome', () {
    test('levels and unlocks become events without ledgers', () {
      final events = CelebrationFactory.fromOutcome(
        levelBefore: 2,
        levelAfter: 3,
        newRecords: const [],
        newBadges: const ['first_task'],
        newCards: const ['first_light'],
      );
      expect(events.map((e) => e.kind), [
        CelebrationKind.levelUp,
        CelebrationKind.badge,
        CelebrationKind.card,
      ]);
      expect(events.first.key, 'level:3');
    });

    test('no level change and nothing new is no event', () {
      expect(
        CelebrationFactory.fromOutcome(
          levelBefore: 2,
          levelAfter: 2,
          newRecords: const [],
        ),
        isEmpty,
      );
    });
  });

  group('BadgeFacts.copyWith', () {
    test('replaces only the named counts', () {
      final f = const BadgeFacts(
        tasksCompleted: 4,
        notesCreated: 2,
      ).copyWith(goalsCompleted: 3);
      expect(f.tasksCompleted, 4);
      expect(f.notesCreated, 2);
      expect(f.goalsCompleted, 3);
      expect(f.level, 1);
    });
  });
}
