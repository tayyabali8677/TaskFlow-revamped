/// XP values, the account level curve and the five character stats.
///
/// Ported exactly from the old app's `lib/gamification.ts` (`XP_TABLE`,
/// `xpToLevel`, `xpForNextLevel`) and `lib/db/rpg.ts` (`statLevel`,
/// `statProgress`, `statForCategory`). Everything here is a pure function of
/// numbers: totals are never stored, they are folded from award records (see
/// `award_ledger.dart` and `docs/specs/04-SYNC-READINESS.md` class 3).
library;

/// The XP value of every award source (the old `XP_TABLE`).
abstract final class XpTable {
  static const int taskComplete = 10;

  /// Replaces [taskComplete] (it is not a bonus on top) when the task is done
  /// on or before its due date, as the old `TaskRow` did.
  static const int taskCompleteOnTime = 15;
  static const int habitComplete = 5;
  static const int streakDay = 10;
  static const int streak7 = 50;
  static const int streak30 = 200;
  static const int streak100 = 500;
  static const int sprintComplete = 80;
  static const int goalKrProgress = 20;
  static const int focusSession = 5;
  static const int focus1h = 20;
  static const int dailyLogin = 5;
  static const int weeklyChallenge = 100;
  static const int combo5 = 25;
  static const int combo10 = 75;
  static const int badgeEarned = 10;

  /// Routine step done today (old `lib/db/routine.ts`).
  static const int routineStep = 8;

  /// A newly unlocked collectible card (old `checkAndAwardCards`).
  static const int cardEarned = 15;

  /// One 66-day program check-in (old `checkInProgramDay`).
  static const int programCheckIn = 20;

  /// Hard mode: XP lost when the last life goes.
  static const int hardModePenalty = 30;
}

/// The highest account level.
const int maxLevel = 100;

/// The highest stat level.
const int maxStatLevel = 99;

/// Where a total sits on a level curve.
final class LevelProgress {
  const LevelProgress({
    required this.level,
    required this.current,
    required this.needed,
  });

  final int level;

  /// XP earned inside this level.
  final int current;

  /// XP this level costs. At the cap [current] keeps growing, matching the old
  /// app.
  final int needed;

  /// 0..1 progress to the next level, clamped.
  double get fraction => needed <= 0 ? 0 : (current / needed).clamp(0.0, 1.0);

  @override
  bool operator ==(Object other) =>
      other is LevelProgress &&
      other.level == level &&
      other.current == current &&
      other.needed == needed;

  @override
  int get hashCode => Object.hash(level, current, needed);

  @override
  String toString() => 'LevelProgress(L$level $current/$needed)';
}

int _levelFor(int xp, int unit, int cap) {
  if (xp < 0) return 1;
  var level = 1;
  var threshold = 0;
  while (xp >= threshold + level * unit) {
    threshold += level * unit;
    level++;
    if (level >= cap) break;
  }
  return level;
}

LevelProgress _progressFor(int xp, int unit, int cap) {
  final safe = xp < 0 ? 0 : xp;
  final level = _levelFor(safe, unit, cap);
  var base = 0;
  for (var i = 1; i < level; i++) {
    base += i * unit;
  }
  return LevelProgress(
    level: level,
    current: safe - base,
    needed: level * unit,
  );
}

/// The account level for [xp]. Level n costs n * 50: L1 = 0, L2 = 50,
/// L3 = 150, L4 = 300, L5 = 500. Capped at [maxLevel]. Negative input reads as
/// zero, so a level can never be below 1.
int xpToLevel(int xp) => _levelFor(xp, 50, maxLevel);

/// Level, XP inside the level and XP the level costs (old `xpForNextLevel`).
LevelProgress xpProgress(int xp) => _progressFor(xp, 50, maxLevel);

/// The stat level for [statXp]. Level n costs n * 30, capped at
/// [maxStatLevel].
int statLevel(int statXp) => _levelFor(statXp, 30, maxStatLevel);

/// Stat level, XP inside it and what it costs (old `statProgress`).
LevelProgress statProgress(int statXp) =>
    _progressFor(statXp, 30, maxStatLevel);

/// The five character stats. The order is the display order.
///
/// The names are the spec's (`S-70`), not the reference image's (decision
/// D-04): strength, intelligence, discipline, wisdom, focus.
enum RpgStat {
  strength('strength', 'Health, fitness & physical habits'),
  intelligence('intelligence', 'Learning, reading & growth'),
  discipline('discipline', 'Tasks done & work shipped'),
  wisdom('wisdom', 'Planning, finance & reflection'),
  focus('focus', 'Deep work & focus sessions');

  const RpgStat(this.dbValue, this.blurb);

  /// Stable string written to storage. Never derive it from [name].
  final String dbValue;

  /// What trains this stat, for the stat detail sheet.
  final String blurb;

  static RpgStat? tryFromDb(String? value) {
    for (final s in values) {
      if (s.dbValue == value) return s;
    }
    return null;
  }
}

/// The stat a task or habit category trains (old `statForCategory`).
RpgStat statForCategory(String? category) {
  switch ((category ?? '').toLowerCase()) {
    case 'health':
      return RpgStat.strength;
    case 'growth':
      return RpgStat.intelligence;
    case 'work':
      return RpgStat.discipline;
    case 'finance':
      return RpgStat.wisdom;
    case 'home':
      return RpgStat.focus;
    default:
      return RpgStat.discipline;
  }
}

/// Stat XP a finished task earns.
const int taskStatXp = 4;

/// Stat XP a completed habit earns (always discipline).
const int habitStatXp = 3;

/// Stat XP a 66-day check-in earns (always discipline).
const int programStatXp = 5;

/// Stat XP a focus session of [workMinutes] earns: `max(2, round(mins / 5))`.
int focusStatXp(int workMinutes) {
  final v = (workMinutes / 5).round();
  return v < 2 ? 2 : v;
}
