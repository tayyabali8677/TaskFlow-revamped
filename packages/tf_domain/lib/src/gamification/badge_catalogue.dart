/// The badge catalogue and its evaluator.
///
/// The catalogue is code, not a table (plan P7-T17): 56 badges ported from the
/// old `BADGE_META` with name, description, emoji and tier, each given a
/// measurable condition so the screen can show progress toward it (S-74).
///
/// A badge is earned when `measure(facts) >= target`. The facts are plain
/// aggregates the data layer counts; the evaluator never reads a database and
/// never reads a clock.
library;

/// The four badge tiers. Shown with a shape and a label, never colour alone.
enum BadgeTier {
  bronze('bronze'),
  silver('silver'),
  gold('gold'),
  diamond('diamond');

  const BadgeTier(this.wire);
  final String wire;
}

/// Plain aggregates a badge condition is measured against.
///
/// Every field is a count or a total the data layer can compute with a single
/// query. All default to zero, so a new user earns nothing.
final class BadgeFacts {
  const BadgeFacts({
    this.tasksCompleted = 0,
    this.totalXp = 0,
    this.level = 1,
    this.notesCreated = 0,
    this.habitsCreated = 0,
    this.goalsCreated = 0,
    this.goalsCompleted = 0,
    this.projectsCreated = 0,
    this.sprintsCreated = 0,
    this.sprintsCompleted = 0,
    this.focusSessions = 0,
    this.totalFocusMinutes = 0,
    this.bestFocusDayMinutes = 0,
    this.longestFocusSessionMinutes = 0,
    this.longestStreak = 0,
    this.maxTasksInDay = 0,
    this.perfectWeeks = 0,
    this.nightCompletions = 0,
    this.earlyCompletions = 0,
    this.longestBreakResumedDays = 0,
    this.timeBlockingDays = 0,
    this.inboxZeroDays = 0,
    this.bestDailyGoalPercent = 0,
    this.weekendsWithCompletion = 0,
    this.projectsFullyDone = 0,
    this.veryHighTasksCompleted = 0,
    this.distinctTagsUsed = 0,
    this.sectionsCreated = 0,
    this.templatesUsed = 0,
    this.readingItems = 0,
    this.moodDays = 0,
    this.sleepDays = 0,
    this.bestCombo = 0,
    this.weeklyChallengesCompleted = 0,
    this.monthlyChampionMonths = 0,
    this.habitChallengesCompleted = 0,
    this.perfectHabitDays = 0,
    this.longestPerfectHabitRun = 0,
    this.shieldsUsed = 0,
    this.automationsCreated = 0,
    this.activeDays = 0,
    this.badgesEarned = 0,
  });

  final int tasksCompleted;
  final int totalXp;
  final int level;
  final int notesCreated;
  final int habitsCreated;
  final int goalsCreated;
  final int goalsCompleted;
  final int projectsCreated;
  final int sprintsCreated;
  final int sprintsCompleted;
  final int focusSessions;
  final int totalFocusMinutes;
  final int bestFocusDayMinutes;
  final int longestFocusSessionMinutes;
  final int longestStreak;
  final int maxTasksInDay;

  /// Weeks in which every task due was completed.
  final int perfectWeeks;

  /// Completions after 22:00 local time.
  final int nightCompletions;

  /// Completions before 07:00 local time.
  final int earlyCompletions;

  /// The longest gap, in days, after which the user came back.
  final int longestBreakResumedDays;
  final int timeBlockingDays;
  final int inboxZeroDays;

  /// The best day's completed tasks as a percent of that day's goal.
  final int bestDailyGoalPercent;
  final int weekendsWithCompletion;
  final int projectsFullyDone;
  final int veryHighTasksCompleted;
  final int distinctTagsUsed;
  final int sectionsCreated;
  final int templatesUsed;
  final int readingItems;
  final int moodDays;
  final int sleepDays;
  final int bestCombo;
  final int weeklyChallengesCompleted;
  final int monthlyChampionMonths;
  final int habitChallengesCompleted;
  final int perfectHabitDays;
  final int longestPerfectHabitRun;
  final int shieldsUsed;
  final int automationsCreated;
  final int activeDays;

  /// Badges already owned (feeds the "Sage Mind" card).
  final int badgesEarned;

  /// These facts with the named counts replaced; the rest are kept.
  BadgeFacts copyWith({
    int? tasksCompleted,
    int? totalXp,
    int? level,
    int? notesCreated,
    int? habitsCreated,
    int? goalsCreated,
    int? goalsCompleted,
    int? projectsCreated,
    int? sprintsCreated,
    int? sprintsCompleted,
    int? focusSessions,
    int? totalFocusMinutes,
    int? bestFocusDayMinutes,
    int? longestFocusSessionMinutes,
    int? longestStreak,
    int? maxTasksInDay,
    int? perfectWeeks,
    int? nightCompletions,
    int? earlyCompletions,
    int? longestBreakResumedDays,
    int? timeBlockingDays,
    int? inboxZeroDays,
    int? bestDailyGoalPercent,
    int? weekendsWithCompletion,
    int? projectsFullyDone,
    int? veryHighTasksCompleted,
    int? distinctTagsUsed,
    int? sectionsCreated,
    int? templatesUsed,
    int? readingItems,
    int? moodDays,
    int? sleepDays,
    int? bestCombo,
    int? weeklyChallengesCompleted,
    int? monthlyChampionMonths,
    int? habitChallengesCompleted,
    int? perfectHabitDays,
    int? longestPerfectHabitRun,
    int? shieldsUsed,
    int? automationsCreated,
    int? activeDays,
    int? badgesEarned,
  }) => BadgeFacts(
    tasksCompleted: tasksCompleted ?? this.tasksCompleted,
    totalXp: totalXp ?? this.totalXp,
    level: level ?? this.level,
    notesCreated: notesCreated ?? this.notesCreated,
    habitsCreated: habitsCreated ?? this.habitsCreated,
    goalsCreated: goalsCreated ?? this.goalsCreated,
    goalsCompleted: goalsCompleted ?? this.goalsCompleted,
    projectsCreated: projectsCreated ?? this.projectsCreated,
    sprintsCreated: sprintsCreated ?? this.sprintsCreated,
    sprintsCompleted: sprintsCompleted ?? this.sprintsCompleted,
    focusSessions: focusSessions ?? this.focusSessions,
    totalFocusMinutes: totalFocusMinutes ?? this.totalFocusMinutes,
    bestFocusDayMinutes: bestFocusDayMinutes ?? this.bestFocusDayMinutes,
    longestFocusSessionMinutes:
        longestFocusSessionMinutes ?? this.longestFocusSessionMinutes,
    longestStreak: longestStreak ?? this.longestStreak,
    maxTasksInDay: maxTasksInDay ?? this.maxTasksInDay,
    perfectWeeks: perfectWeeks ?? this.perfectWeeks,
    nightCompletions: nightCompletions ?? this.nightCompletions,
    earlyCompletions: earlyCompletions ?? this.earlyCompletions,
    longestBreakResumedDays:
        longestBreakResumedDays ?? this.longestBreakResumedDays,
    timeBlockingDays: timeBlockingDays ?? this.timeBlockingDays,
    inboxZeroDays: inboxZeroDays ?? this.inboxZeroDays,
    bestDailyGoalPercent: bestDailyGoalPercent ?? this.bestDailyGoalPercent,
    weekendsWithCompletion:
        weekendsWithCompletion ?? this.weekendsWithCompletion,
    projectsFullyDone: projectsFullyDone ?? this.projectsFullyDone,
    veryHighTasksCompleted:
        veryHighTasksCompleted ?? this.veryHighTasksCompleted,
    distinctTagsUsed: distinctTagsUsed ?? this.distinctTagsUsed,
    sectionsCreated: sectionsCreated ?? this.sectionsCreated,
    templatesUsed: templatesUsed ?? this.templatesUsed,
    readingItems: readingItems ?? this.readingItems,
    moodDays: moodDays ?? this.moodDays,
    sleepDays: sleepDays ?? this.sleepDays,
    bestCombo: bestCombo ?? this.bestCombo,
    weeklyChallengesCompleted:
        weeklyChallengesCompleted ?? this.weeklyChallengesCompleted,
    monthlyChampionMonths: monthlyChampionMonths ?? this.monthlyChampionMonths,
    habitChallengesCompleted:
        habitChallengesCompleted ?? this.habitChallengesCompleted,
    perfectHabitDays: perfectHabitDays ?? this.perfectHabitDays,
    longestPerfectHabitRun:
        longestPerfectHabitRun ?? this.longestPerfectHabitRun,
    shieldsUsed: shieldsUsed ?? this.shieldsUsed,
    automationsCreated: automationsCreated ?? this.automationsCreated,
    activeDays: activeDays ?? this.activeDays,
    badgesEarned: badgesEarned ?? this.badgesEarned,
  );

  /// These facts with the ledger-derived figures replaced.
  BadgeFacts withDerived({
    required int totalXp,
    required int level,
    required int badgesEarned,
  }) => BadgeFacts(
    tasksCompleted: tasksCompleted,
    totalXp: totalXp,
    level: level,
    notesCreated: notesCreated,
    habitsCreated: habitsCreated,
    goalsCreated: goalsCreated,
    goalsCompleted: goalsCompleted,
    projectsCreated: projectsCreated,
    sprintsCreated: sprintsCreated,
    sprintsCompleted: sprintsCompleted,
    focusSessions: focusSessions,
    totalFocusMinutes: totalFocusMinutes,
    bestFocusDayMinutes: bestFocusDayMinutes,
    longestFocusSessionMinutes: longestFocusSessionMinutes,
    longestStreak: longestStreak,
    maxTasksInDay: maxTasksInDay,
    perfectWeeks: perfectWeeks,
    nightCompletions: nightCompletions,
    earlyCompletions: earlyCompletions,
    longestBreakResumedDays: longestBreakResumedDays,
    timeBlockingDays: timeBlockingDays,
    inboxZeroDays: inboxZeroDays,
    bestDailyGoalPercent: bestDailyGoalPercent,
    weekendsWithCompletion: weekendsWithCompletion,
    projectsFullyDone: projectsFullyDone,
    veryHighTasksCompleted: veryHighTasksCompleted,
    distinctTagsUsed: distinctTagsUsed,
    sectionsCreated: sectionsCreated,
    templatesUsed: templatesUsed,
    readingItems: readingItems,
    moodDays: moodDays,
    sleepDays: sleepDays,
    bestCombo: bestCombo,
    weeklyChallengesCompleted: weeklyChallengesCompleted,
    monthlyChampionMonths: monthlyChampionMonths,
    habitChallengesCompleted: habitChallengesCompleted,
    perfectHabitDays: perfectHabitDays,
    longestPerfectHabitRun: longestPerfectHabitRun,
    shieldsUsed: shieldsUsed,
    automationsCreated: automationsCreated,
    activeDays: activeDays,
    badgesEarned: badgesEarned,
  );
}

/// One badge: identity, display data and a measurable condition.
final class BadgeDef {
  const BadgeDef({
    required this.key,
    required this.name,
    required this.description,
    required this.emoji,
    required this.tier,
    required this.target,
    required this.measure,
  });

  /// Stable id, also the natural key of the earned-badge row.
  final String key;
  final String name;

  /// The exact condition, shown for an unearned badge.
  final String description;
  final String emoji;
  final BadgeTier tier;

  /// The value [measure] must reach.
  final int target;
  final int Function(BadgeFacts facts) measure;
}

/// Progress toward one badge.
final class BadgeProgress {
  const BadgeProgress({
    required this.current,
    required this.target,
    required this.earned,
  });

  /// The measured value, clamped to [target] so a bar never overflows.
  final int current;
  final int target;
  final bool earned;

  double get fraction => target <= 0 ? 1 : current / target;
}

/// Counts for the achievements header.
final class BadgeSummary {
  const BadgeSummary({
    required this.earnedByTier,
    required this.totalByTier,
    required this.earned,
    required this.total,
  });

  final Map<BadgeTier, int> earnedByTier;
  final Map<BadgeTier, int> totalByTier;
  final int earned;
  final int total;

  /// Overall completion, 0..100.
  int get percent => total == 0 ? 0 : (earned * 100 ~/ total);
}

BadgeDef _b(
  String key,
  String name,
  String description,
  String emoji,
  BadgeTier tier,
  int target,
  int Function(BadgeFacts) measure,
) => BadgeDef(
  key: key,
  name: name,
  description: description,
  emoji: emoji,
  tier: tier,
  target: target,
  measure: measure,
);

const _bronze = BadgeTier.bronze;
const _silver = BadgeTier.silver;
const _gold = BadgeTier.gold;
const _diamond = BadgeTier.diamond;

/// The catalogue, in display order.
final List<BadgeDef> badgeCatalogue = List.unmodifiable([
  _b(
    'first_task',
    'First Step',
    'Complete your first task',
    '🎯',
    _bronze,
    1,
    (f) => f.tasksCompleted,
  ),
  _b(
    'streak_3',
    'On a Roll',
    '3-day streak',
    '🔥',
    _bronze,
    3,
    (f) => f.longestStreak,
  ),
  _b(
    'streak_7',
    'Week Warrior',
    '7-day streak',
    '⚡',
    _silver,
    7,
    (f) => f.longestStreak,
  ),
  _b(
    'streak_14',
    'Fortnight Force',
    '14-day streak',
    '💪',
    _silver,
    14,
    (f) => f.longestStreak,
  ),
  _b(
    'streak_30',
    'Month Master',
    '30-day streak',
    '🏆',
    _gold,
    30,
    (f) => f.longestStreak,
  ),
  _b(
    'streak_100',
    'Century Club',
    '100-day streak',
    '💎',
    _diamond,
    100,
    (f) => f.longestStreak,
  ),
  _b(
    'century',
    'Century',
    'Complete 100 tasks',
    '💯',
    _gold,
    100,
    (f) => f.tasksCompleted,
  ),
  _b(
    'speed_demon',
    'Speed Demon',
    'Complete 5 tasks in one day',
    '⚡',
    _silver,
    5,
    (f) => f.maxTasksInDay,
  ),
  _b(
    'perfectionist',
    'Perfectionist',
    'Complete all tasks for a week',
    '✨',
    _gold,
    1,
    (f) => f.perfectWeeks,
  ),
  _b(
    'night_owl',
    'Night Owl',
    'Complete tasks after 10pm, 7 times',
    '🦉',
    _silver,
    7,
    (f) => f.nightCompletions,
  ),
  _b(
    'early_bird',
    'Early Bird',
    'Complete tasks before 7am, 5 times',
    '🌅',
    _silver,
    5,
    (f) => f.earlyCompletions,
  ),
  _b(
    'comeback_king',
    'Comeback King',
    'Resume after 7+ day break',
    '👑',
    _gold,
    7,
    (f) => f.longestBreakResumedDays,
  ),
  _b(
    'the_planner',
    'The Planner',
    'Use time blocking for 7 days',
    '📅',
    _silver,
    7,
    (f) => f.timeBlockingDays,
  ),
  _b(
    'focus_master',
    'Focus Master',
    '50 Pomodoro sessions',
    '⏱️',
    _gold,
    50,
    (f) => f.focusSessions,
  ),
  _b(
    'habit_hero',
    'Habit Hero',
    'Complete all habits for 14 days',
    '🌟',
    _gold,
    14,
    (f) => f.longestPerfectHabitRun,
  ),
  _b(
    'goal_crusher',
    'Goal Crusher',
    'Complete 3 OKR goals',
    '🎯',
    _gold,
    3,
    (f) => f.goalsCompleted,
  ),
  _b(
    'sprint_champion',
    'Sprint Champion',
    'Complete 3 sprints',
    '🏃',
    _silver,
    3,
    (f) => f.sprintsCompleted,
  ),
  _b(
    'notes_wizard',
    'Notes Wizard',
    'Create 20 notes',
    '📝',
    _silver,
    20,
    (f) => f.notesCreated,
  ),
  _b(
    'inbox_zero',
    'Inbox Zero',
    'Clear your entire inbox',
    '📭',
    _gold,
    1,
    (f) => f.inboxZeroDays,
  ),
  _b(
    'overachiever',
    'Overachiever',
    'Complete 200% of daily goal',
    '🚀',
    _gold,
    200,
    (f) => f.bestDailyGoalPercent,
  ),
  _b(
    'first_habit',
    'Creature of Habit',
    'Create your first habit',
    '💧',
    _bronze,
    1,
    (f) => f.habitsCreated,
  ),
  _b(
    'first_goal',
    'Dream Big',
    'Set your first OKR goal',
    '🎯',
    _bronze,
    1,
    (f) => f.goalsCreated,
  ),
  _b(
    'first_project',
    'Project Starter',
    'Create your first project',
    '🗂️',
    _bronze,
    1,
    (f) => f.projectsCreated,
  ),
  _b(
    'first_sprint',
    'Agile Start',
    'Plan your first sprint',
    '🏃',
    _bronze,
    1,
    (f) => f.sprintsCreated,
  ),
  _b(
    'first_note',
    'Note Taker',
    'Create your first note',
    '📝',
    _bronze,
    1,
    (f) => f.notesCreated,
  ),
  _b(
    'task_50',
    '50 Tasks Done',
    'Complete 50 tasks',
    '✅',
    _bronze,
    50,
    (f) => f.tasksCompleted,
  ),
  _b(
    'task_200',
    '200 Tasks Done',
    'Complete 200 tasks',
    '🎖️',
    _silver,
    200,
    (f) => f.tasksCompleted,
  ),
  _b(
    'task_500',
    '500 Tasks Done',
    'Complete 500 tasks',
    '🏆',
    _gold,
    500,
    (f) => f.tasksCompleted,
  ),
  _b(
    'focus_1h',
    'Hour of Power',
    '1 hour of focus in a day',
    '⏰',
    _bronze,
    60,
    (f) => f.bestFocusDayMinutes,
  ),
  _b(
    'focus_10h',
    'Deep Diver',
    '10 total hours of focus',
    '🧘',
    _silver,
    600,
    (f) => f.totalFocusMinutes,
  ),
  _b(
    'focus_50h',
    'Flow State God',
    '50 total hours of focus',
    '🔮',
    _gold,
    3000,
    (f) => f.totalFocusMinutes,
  ),
  _b(
    'deep_worker',
    'Deep Worker',
    'Complete a 90-min focus session',
    '🧠',
    _silver,
    90,
    (f) => f.longestFocusSessionMinutes,
  ),
  _b(
    'consistent',
    'Consistent',
    '30 days active',
    '📆',
    _gold,
    30,
    (f) => f.activeDays,
  ),
  _b(
    'weekend_warrior',
    'Weekend Warrior',
    'Complete tasks on 5 weekends',
    '🎉',
    _silver,
    5,
    (f) => f.weekendsWithCompletion,
  ),
  _b(
    'all_done',
    'All Done!',
    'Complete all tasks in a project',
    '✅',
    _gold,
    1,
    (f) => f.projectsFullyDone,
  ),
  _b(
    'priority_master',
    'Priority Master',
    'Complete 20 Very High tasks',
    '🔥',
    _silver,
    20,
    (f) => f.veryHighTasksCompleted,
  ),
  _b(
    'tag_lover',
    'Tag Lover',
    'Use 10 different tags',
    '🏷️',
    _bronze,
    10,
    (f) => f.distinctTagsUsed,
  ),
  _b(
    'section_boss',
    'Section Boss',
    'Create 5 task sections',
    '📋',
    _bronze,
    5,
    (f) => f.sectionsCreated,
  ),
  _b(
    'template_user',
    'Template Pro',
    'Use 5 templates',
    '📐',
    _bronze,
    5,
    (f) => f.templatesUsed,
  ),
  _b(
    'reading_nerd',
    'Reading Nerd',
    'Add 10 reading items',
    '📚',
    _silver,
    10,
    (f) => f.readingItems,
  ),
  _b(
    'mood_tracker',
    'Mood Aware',
    'Track mood for 7 days',
    '😊',
    _bronze,
    7,
    (f) => f.moodDays,
  ),
  _b(
    'sleep_tracker',
    'Sleep Optimizer',
    'Log sleep for 7 days',
    '😴',
    _bronze,
    7,
    (f) => f.sleepDays,
  ),
  _b(
    'xp_100',
    '100 XP',
    'Earn 100 XP total',
    '✨',
    _bronze,
    100,
    (f) => f.totalXp,
  ),
  _b(
    'xp_500',
    '500 XP',
    'Earn 500 XP total',
    '💫',
    _silver,
    500,
    (f) => f.totalXp,
  ),
  _b(
    'xp_1000',
    '1000 XP',
    'Earn 1000 XP total',
    '🌟',
    _gold,
    1000,
    (f) => f.totalXp,
  ),
  _b(
    'level_10',
    'Level 10',
    'Reach level 10',
    '🎮',
    _silver,
    10,
    (f) => f.level,
  ),
  _b('level_25', 'Level 25', 'Reach level 25', '🎮', _gold, 25, (f) => f.level),
  _b(
    'level_50',
    'Level 50',
    'Reach level 50',
    '👾',
    _diamond,
    50,
    (f) => f.level,
  ),
  _b(
    'combo_5',
    'Combo x5',
    'Complete 5 tasks in a row',
    '🔥',
    _bronze,
    5,
    (f) => f.bestCombo,
  ),
  _b(
    'combo_10',
    'Combo x10',
    'Complete 10 tasks in a row',
    '💥',
    _silver,
    10,
    (f) => f.bestCombo,
  ),
  _b(
    'weekly_champion',
    'Weekly Champion',
    'Complete a weekly challenge',
    '🏆',
    _silver,
    1,
    (f) => f.weeklyChallengesCompleted,
  ),
  _b(
    'monthly_champion',
    'Monthly Champion',
    'Top completion rate this month',
    '👑',
    _gold,
    1,
    (f) => f.monthlyChampionMonths,
  ),
  _b(
    'challenge_complete',
    'Challenger',
    'Complete a 30-day habit challenge',
    '⚔️',
    _gold,
    1,
    (f) => f.habitChallengesCompleted,
  ),
  _b(
    'all_habits_done',
    'Perfect Day',
    'Complete all habits in one day',
    '🌈',
    _silver,
    1,
    (f) => f.perfectHabitDays,
  ),
  _b(
    'streak_shield_used',
    'Shield Bearer',
    'Use a streak shield',
    '🛡️',
    _bronze,
    1,
    (f) => f.shieldsUsed,
  ),
  _b(
    'automation_builder',
    'Automation Builder',
    'Create your first automation',
    '⚡',
    _silver,
    1,
    (f) => f.automationsCreated,
  ),
]);

/// Evaluates the catalogue. Pure: facts in, answers out.
abstract final class BadgeEvaluator {
  /// The definition with [key], or null.
  static BadgeDef? byKey(String key) {
    for (final b in badgeCatalogue) {
      if (b.key == key) return b;
    }
    return null;
  }

  /// Badges whose condition holds and that are not in [owned], in catalogue
  /// order.
  static List<BadgeDef> newlyEarned(BadgeFacts facts, Set<String> owned) => [
    for (final b in badgeCatalogue)
      if (!owned.contains(b.key) && b.measure(facts) >= b.target) b,
  ];

  /// Progress toward [def]. An owned badge reads as complete even if the
  /// facts have since fallen (a badge is never taken away).
  static BadgeProgress progress(
    BadgeDef def,
    BadgeFacts facts, {
    bool owned = false,
  }) {
    final raw = def.measure(facts);
    final clamped = raw < 0 ? 0 : (raw > def.target ? def.target : raw);
    return BadgeProgress(
      current: owned ? def.target : clamped,
      target: def.target,
      earned: owned || raw >= def.target,
    );
  }

  /// Counts by tier and overall completion.
  static BadgeSummary summary(Set<String> owned) {
    final earnedBy = {for (final t in BadgeTier.values) t: 0};
    final totalBy = {for (final t in BadgeTier.values) t: 0};
    var earned = 0;
    for (final b in badgeCatalogue) {
      totalBy[b.tier] = totalBy[b.tier]! + 1;
      if (owned.contains(b.key)) {
        earnedBy[b.tier] = earnedBy[b.tier]! + 1;
        earned++;
      }
    }
    return BadgeSummary(
      earnedByTier: earnedBy,
      totalByTier: totalBy,
      earned: earned,
      total: badgeCatalogue.length,
    );
  }
}
