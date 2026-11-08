import 'package:test/test.dart';
import 'package:tf_domain/tf_domain.dart';

LocalDate d(String iso) => LocalDate.parse(iso);
DateTime t(int ms) => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
final day = d('2026-03-02');

/// Facts that exactly meet one badge, built by field.
BadgeFacts factsFor(String key) {
  switch (key) {
    case 'first_task':
      return const BadgeFacts(tasksCompleted: 1);
    case 'streak_3':
      return const BadgeFacts(longestStreak: 3);
    case 'streak_7':
      return const BadgeFacts(longestStreak: 7);
    case 'streak_14':
      return const BadgeFacts(longestStreak: 14);
    case 'streak_30':
      return const BadgeFacts(longestStreak: 30);
    case 'streak_100':
      return const BadgeFacts(longestStreak: 100);
    case 'century':
      return const BadgeFacts(tasksCompleted: 100);
    case 'speed_demon':
      return const BadgeFacts(maxTasksInDay: 5);
    case 'perfectionist':
      return const BadgeFacts(perfectWeeks: 1);
    case 'night_owl':
      return const BadgeFacts(nightCompletions: 7);
    case 'early_bird':
      return const BadgeFacts(earlyCompletions: 5);
    case 'comeback_king':
      return const BadgeFacts(longestBreakResumedDays: 7);
    case 'the_planner':
      return const BadgeFacts(timeBlockingDays: 7);
    case 'focus_master':
      return const BadgeFacts(focusSessions: 50);
    case 'habit_hero':
      return const BadgeFacts(longestPerfectHabitRun: 14);
    case 'goal_crusher':
      return const BadgeFacts(goalsCompleted: 3);
    case 'sprint_champion':
      return const BadgeFacts(sprintsCompleted: 3);
    case 'notes_wizard':
      return const BadgeFacts(notesCreated: 20);
    case 'inbox_zero':
      return const BadgeFacts(inboxZeroDays: 1);
    case 'overachiever':
      return const BadgeFacts(bestDailyGoalPercent: 200);
    case 'first_habit':
      return const BadgeFacts(habitsCreated: 1);
    case 'first_goal':
      return const BadgeFacts(goalsCreated: 1);
    case 'first_project':
      return const BadgeFacts(projectsCreated: 1);
    case 'first_sprint':
      return const BadgeFacts(sprintsCreated: 1);
    case 'first_note':
      return const BadgeFacts(notesCreated: 1);
    case 'task_50':
      return const BadgeFacts(tasksCompleted: 50);
    case 'task_200':
      return const BadgeFacts(tasksCompleted: 200);
    case 'task_500':
      return const BadgeFacts(tasksCompleted: 500);
    case 'focus_1h':
      return const BadgeFacts(bestFocusDayMinutes: 60);
    case 'focus_10h':
      return const BadgeFacts(totalFocusMinutes: 600);
    case 'focus_50h':
      return const BadgeFacts(totalFocusMinutes: 3000);
    case 'deep_worker':
      return const BadgeFacts(longestFocusSessionMinutes: 90);
    case 'consistent':
      return const BadgeFacts(activeDays: 30);
    case 'weekend_warrior':
      return const BadgeFacts(weekendsWithCompletion: 5);
    case 'all_done':
      return const BadgeFacts(projectsFullyDone: 1);
    case 'priority_master':
      return const BadgeFacts(veryHighTasksCompleted: 20);
    case 'tag_lover':
      return const BadgeFacts(distinctTagsUsed: 10);
    case 'section_boss':
      return const BadgeFacts(sectionsCreated: 5);
    case 'template_user':
      return const BadgeFacts(templatesUsed: 5);
    case 'reading_nerd':
      return const BadgeFacts(readingItems: 10);
    case 'mood_tracker':
      return const BadgeFacts(moodDays: 7);
    case 'sleep_tracker':
      return const BadgeFacts(sleepDays: 7);
    case 'xp_100':
      return const BadgeFacts(totalXp: 100);
    case 'xp_500':
      return const BadgeFacts(totalXp: 500);
    case 'xp_1000':
      return const BadgeFacts(totalXp: 1000);
    case 'level_10':
      return const BadgeFacts(level: 10);
    case 'level_25':
      return const BadgeFacts(level: 25);
    case 'level_50':
      return const BadgeFacts(level: 50);
    case 'combo_5':
      return const BadgeFacts(bestCombo: 5);
    case 'combo_10':
      return const BadgeFacts(bestCombo: 10);
    case 'weekly_champion':
      return const BadgeFacts(weeklyChallengesCompleted: 1);
    case 'monthly_champion':
      return const BadgeFacts(monthlyChampionMonths: 1);
    case 'challenge_complete':
      return const BadgeFacts(habitChallengesCompleted: 1);
    case 'all_habits_done':
      return const BadgeFacts(perfectHabitDays: 1);
    case 'streak_shield_used':
      return const BadgeFacts(shieldsUsed: 1);
    case 'automation_builder':
      return const BadgeFacts(automationsCreated: 1);
  }
  throw StateError('no fixture for $key');
}

void main() {
  group('badge catalogue', () {
    test('has 56 unique badges across all four tiers', () {
      expect(badgeCatalogue.length, 56);
      expect(badgeCatalogue.map((b) => b.key).toSet().length, 56);
      for (final tier in BadgeTier.values) {
        expect(badgeCatalogue.where((b) => b.tier == tier), isNotEmpty);
      }
    });

    test('names, descriptions and emoji are never blank', () {
      for (final b in badgeCatalogue) {
        expect(b.name, isNotEmpty, reason: b.key);
        expect(b.description, isNotEmpty, reason: b.key);
        expect(b.emoji, isNotEmpty, reason: b.key);
        expect(b.target, greaterThan(0), reason: b.key);
      }
    });

    test('tiers follow the old BADGE_META for known badges', () {
      BadgeTier tier(String k) => BadgeEvaluator.byKey(k)!.tier;
      expect(tier('first_task'), BadgeTier.bronze);
      expect(tier('streak_7'), BadgeTier.silver);
      expect(tier('streak_30'), BadgeTier.gold);
      expect(tier('streak_100'), BadgeTier.diamond);
      expect(tier('level_50'), BadgeTier.diamond);
    });
  });

  group('every badge condition, positive and negative', () {
    for (final b in badgeCatalogue) {
      test('${b.key}: earned at the target, not on empty facts', () {
        final facts = factsFor(b.key);
        expect(
          b.measure(facts),
          greaterThanOrEqualTo(b.target),
          reason: 'meets target',
        );
        expect(
          BadgeEvaluator.newlyEarned(facts, const {}).map((x) => x.key),
          contains(b.key),
        );
        // Negative: a brand new user (level 1, nothing else) never earns it.
        expect(
          BadgeEvaluator.newlyEarned(
            const BadgeFacts(),
            const {},
          ).map((x) => x.key),
          isNot(contains(b.key)),
        );
        // Already owned: not offered again.
        expect(
          BadgeEvaluator.newlyEarned(facts, {b.key}).map((x) => x.key),
          isNot(contains(b.key)),
        );
      });
    }

    test('one short of the target is not enough', () {
      bool earned(String key, BadgeFacts f) =>
          BadgeEvaluator.newlyEarned(f, const {}).any((b) => b.key == key);
      expect(earned('task_50', const BadgeFacts(tasksCompleted: 49)), isFalse);
      expect(earned('task_50', const BadgeFacts(tasksCompleted: 50)), isTrue);
      expect(earned('streak_7', const BadgeFacts(longestStreak: 6)), isFalse);
      expect(
        earned('focus_1h', const BadgeFacts(bestFocusDayMinutes: 59)),
        isFalse,
      );
      expect(
        earned('focus_10h', const BadgeFacts(totalFocusMinutes: 599)),
        isFalse,
      );
      expect(earned('level_10', const BadgeFacts(level: 9)), isFalse);
      expect(earned('xp_1000', const BadgeFacts(totalXp: 999)), isFalse);
      expect(
        earned('deep_worker', const BadgeFacts(longestFocusSessionMinutes: 89)),
        isFalse,
      );
      expect(
        earned('overachiever', const BadgeFacts(bestDailyGoalPercent: 199)),
        isFalse,
      );
      expect(
        earned('notes_wizard', const BadgeFacts(notesCreated: 19)),
        isFalse,
      );
    });

    test('level badges use the level, not XP', () {
      expect(
        BadgeEvaluator.newlyEarned(
          const BadgeFacts(totalXp: 99999),
          const {},
        ).map((b) => b.key),
        isNot(contains('level_10')),
      );
    });
  });

  group('progress and summary', () {
    test('progress is clamped to the target', () {
      final b = BadgeEvaluator.byKey('task_50')!;
      final p = BadgeEvaluator.progress(
        b,
        const BadgeFacts(tasksCompleted: 20),
      );
      expect((p.current, p.target, p.earned), (20, 50, false));
      expect(p.fraction, 0.4);
      final over = BadgeEvaluator.progress(
        b,
        const BadgeFacts(tasksCompleted: 900),
      );
      expect((over.current, over.earned), (50, true));
    });

    test('an owned badge stays complete when facts fall', () {
      final b = BadgeEvaluator.byKey('task_50')!;
      final p = BadgeEvaluator.progress(b, const BadgeFacts(), owned: true);
      expect((p.current, p.earned), (50, true));
    });

    test('summary counts by tier and a percentage', () {
      final s = BadgeEvaluator.summary({'first_task', 'streak_3', 'streak_7'});
      expect(s.earned, 3);
      expect(s.total, 56);
      expect(s.earnedByTier[BadgeTier.bronze], 2);
      expect(s.earnedByTier[BadgeTier.silver], 1);
      expect(s.percent, 5);
      expect(s.totalByTier.values.fold<int>(0, (a, b) => a + b), 56);
    });

    test('unknown key', () {
      expect(BadgeEvaluator.byKey('nope'), isNull);
    });
  });

  group('card catalogue', () {
    test('has 14 unique cards, every one with a hint', () {
      expect(cardCatalogue.length, 14);
      expect(cardCatalogue.map((c) => c.key).toSet().length, 14);
      for (final c in cardCatalogue) {
        expect(c.hint, isNotEmpty, reason: c.key);
        expect(c.description, isNotEmpty, reason: c.key);
      }
    });

    CardContext ctx({
      int level = 1,
      int tasks = 0,
      int badges = 0,
      int streak = 0,
      int seasons = 0,
      int program = 0,
      Map<RpgStat, int> stats = const {},
    }) => CardContext(
      level: level,
      tasksCompleted: tasks,
      badges: badges,
      longestStreak: streak,
      seasonsCompleted: seasons,
      programDays: program,
      stats: stats,
    );

    List<String> unlocked(CardContext c) =>
        CardUnlocker.newlyUnlocked(c, const {}).map((x) => x.key).toList();

    test('a fresh character unlocks nothing', () {
      expect(unlocked(ctx()), isEmpty);
    });

    test('each rule at its boundary', () {
      expect(unlocked(ctx(level: 2)), ['first_light']);
      expect(unlocked(ctx(tasks: 24)), isEmpty);
      expect(unlocked(ctx(tasks: 25)), ['iron_will']);
      // Intelligence level 5 needs 30+60+90+120 = 300 stat XP... level n costs
      // n*30, so level 5 starts at 300.
      expect(unlocked(ctx(stats: {RpgStat.intelligence: 299})), isEmpty);
      expect(unlocked(ctx(stats: {RpgStat.intelligence: 300})), ['bookworm']);
      expect(unlocked(ctx(stats: {RpgStat.focus: 300})), ['deep_diver']);
      // Strength level 6 starts at 30+60+90+120+150 = 450.
      expect(unlocked(ctx(stats: {RpgStat.strength: 449})), isEmpty);
      expect(unlocked(ctx(stats: {RpgStat.strength: 450})), ['titan']);
      expect(unlocked(ctx(streak: 7)), ['streak_keeper']);
      expect(unlocked(ctx(badges: 15)), ['sage_mind']);
      expect(unlocked(ctx(seasons: 1)), ['season_victor']);
      expect(unlocked(ctx(program: 66)), ['reset_complete']);
      expect(unlocked(ctx(program: 65)), isEmpty);
    });

    test('high levels unlock the epics and legendary in order', () {
      expect(unlocked(ctx(level: 10)), ['first_light', 'awakened']);
      expect(unlocked(ctx(level: 20)), ['first_light', 'awakened', 'monarch']);
      expect(unlocked(ctx(level: 50)), [
        'first_light',
        'awakened',
        'monarch',
        'ascendant',
      ]);
      expect(unlocked(ctx(streak: 30)), ['streak_keeper', 'unbroken']);
    });

    test('polymath needs all five stats at level 8', () {
      // Level 8 starts at 30 * (1+2+...+7) = 840.
      final four = {for (final s in RpgStat.values.take(4)) s: 840};
      expect(unlocked(ctx(stats: four)).contains('polymath'), isFalse);
      final five = {for (final s in RpgStat.values) s: 840};
      expect(unlocked(ctx(stats: five)).contains('polymath'), isTrue);
    });

    test('owned cards are not offered again', () {
      expect(
        CardUnlocker.newlyUnlocked(ctx(level: 2), {'first_light'}),
        isEmpty,
      );
    });

    test('progress by rarity', () {
      final p = CardUnlocker.progressByRarity({'first_light', 'awakened'});
      expect(p[CardRarity.common], (owned: 1, total: 3));
      expect(p[CardRarity.epic]!.owned, 1);
      expect(p.values.fold<int>(0, (a, b) => a + b.total), 14);
    });
  });

  group('settle', () {
    test('a first completed task earns First Step and its 10 XP', () {
      final l0 = AwardLedger(
        AwardEngine.taskCompleted(
          AwardLedger.empty,
          taskId: 't',
          on: day,
          at: t(1),
        ),
      );
      final r = settle(
        ledger: l0,
        facts: const BadgeFacts(tasksCompleted: 1),
        ownedBadges: const {},
        ownedCards: const {},
        on: day,
        at: t(2),
      );
      expect(r.newBadges, ['first_task']);
      expect(r.ledger.totalXp, 10 + 10);
      expect(r.records.single.kind, AwardKind.badgeEarned);
    });

    test('XP from a badge can cascade into the next badge and a card', () {
      // 90 XP and level 2 (50 XP). One badge (+10) reaches 100 XP, which earns
      // xp_100 (+10), and Level 2 already gave First Light.
      final l0 = AwardLedger([
        AwardRecord(
          kind: AwardKind.sprintComplete,
          sourceKind: 'sprint',
          sourceId: 's',
          occurredOn: day,
          occurredAtMs: 1,
          xp: 90,
        ),
      ]);
      final r = settle(
        ledger: l0,
        facts: const BadgeFacts(tasksCompleted: 1),
        ownedBadges: const {},
        ownedCards: const {},
        on: day,
        at: t(2),
      );
      expect(r.newBadges, containsAll(['first_task', 'xp_100']));
      expect(r.newCards, contains('first_light'));
      // Settling the result again finds nothing.
      final again = settle(
        ledger: r.ledger,
        facts: const BadgeFacts(tasksCompleted: 1),
        ownedBadges: r.newBadges.toSet(),
        ownedCards: r.newCards.toSet(),
        on: day,
        at: t(3),
      );
      expect(again.isEmpty, isTrue);
    });

    test('a settled ledger already holding the awards writes nothing new', () {
      final l0 = AwardLedger.empty;
      final first = settle(
        ledger: l0,
        facts: const BadgeFacts(tasksCompleted: 60),
        ownedBadges: const {},
        ownedCards: const {},
        on: day,
        at: t(1),
      );
      final other = settle(
        ledger: first.ledger,
        facts: const BadgeFacts(tasksCompleted: 60),
        ownedBadges: const {}, // the badge rows have not synced yet
        ownedCards: const {},
        on: day,
        at: t(9),
      );
      // Same keys are offered, but the XP records already exist.
      expect(other.records, isEmpty);
      expect(other.ledger.totalXp, first.ledger.totalXp);
    });
  });
}
