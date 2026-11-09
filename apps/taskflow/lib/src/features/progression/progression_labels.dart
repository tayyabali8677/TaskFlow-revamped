/// Text of the progression screens that is decided in code but spelled in the
/// ARB: attribute names, award names.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../l10n/l10n.dart';

String statName(AppLocalizations l10n, RpgStat stat) => switch (stat) {
      RpgStat.strength => l10n.rpgStatStrength,
      RpgStat.intelligence => l10n.rpgStatIntelligence,
      RpgStat.discipline => l10n.rpgStatDiscipline,
      RpgStat.wisdom => l10n.rpgStatWisdom,
      RpgStat.focus => l10n.rpgStatFocus,
    };

String statBlurb(AppLocalizations l10n, RpgStat stat) => switch (stat) {
      RpgStat.strength => l10n.rpgStatBlurbStrength,
      RpgStat.intelligence => l10n.rpgStatBlurbIntelligence,
      RpgStat.discipline => l10n.rpgStatBlurbDiscipline,
      RpgStat.wisdom => l10n.rpgStatBlurbWisdom,
      RpgStat.focus => l10n.rpgStatBlurbFocus,
    };

/// How the attribute is trained, for the detail sheet.
String statRules(AppLocalizations l10n, RpgStat stat) => switch (stat) {
      RpgStat.focus => l10n.rpgStatRulesFocus,
      RpgStat.discipline => l10n.rpgStatRulesDiscipline,
      _ => l10n.rpgStatRulesOther,
    };

String awardKindName(AppLocalizations l10n, AwardKind kind) => switch (kind) {
      AwardKind.taskComplete => l10n.rpgKindTaskComplete,
      AwardKind.habitComplete => l10n.rpgKindHabitComplete,
      AwardKind.routineStep => l10n.rpgKindRoutineStep,
      AwardKind.streakDay => l10n.rpgKindStreakDay,
      AwardKind.streak7 => l10n.rpgKindStreak7,
      AwardKind.streak30 => l10n.rpgKindStreak30,
      AwardKind.streak100 => l10n.rpgKindStreak100,
      AwardKind.sprintComplete => l10n.rpgKindSprintComplete,
      AwardKind.goalKrProgress => l10n.rpgKindGoalKrProgress,
      AwardKind.focusSession => l10n.rpgKindFocusSession,
      AwardKind.focus1h => l10n.rpgKindFocus1h,
      AwardKind.dailyLogin => l10n.rpgKindDailyLogin,
      AwardKind.weeklyChallenge => l10n.rpgKindWeeklyChallenge,
      AwardKind.combo5 => l10n.rpgKindCombo5,
      AwardKind.combo10 => l10n.rpgKindCombo10,
      AwardKind.badgeEarned => l10n.rpgKindBadgeEarned,
      AwardKind.cardEarned => l10n.rpgKindCardEarned,
      AwardKind.programCheckIn => l10n.rpgKindProgramCheckIn,
      AwardKind.hardModePenalty => l10n.rpgKindHardModePenalty,
      _ => l10n.rpgKindOther,
    };
