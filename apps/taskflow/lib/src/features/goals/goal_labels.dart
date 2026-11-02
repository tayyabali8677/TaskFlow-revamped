/// Text of the Goals screens that is decided in code but spelled in the ARB.
library;

import 'package:tf_data/tf_data.dart';

import '../../l10n/l10n.dart';
import 'goals_model.dart';

/// "2026 Q4" for `2026-Q4`.
String quarterLabel(AppLocalizations l10n, String quarter) {
  final year = quarterYear(quarter);
  return switch (quarterNumber(quarter)) {
    1 => l10n.goalsQuarterFirst(year),
    2 => l10n.goalsQuarterSecond(year),
    3 => l10n.goalsQuarterThird(year),
    _ => l10n.goalsQuarterFourth(year),
  };
}

/// The name of a goal status.
String goalStatusName(AppLocalizations l10n, String status) => switch (status) {
      'achieved' => l10n.goalsStatusAchieved,
      'abandoned' => l10n.goalsStatusAbandoned,
      _ => l10n.goalsStatusActive,
    };

/// "3 of 10 books" for a key result showing [current].
String keyResultText(AppLocalizations l10n, KeyResultRow kr, double current) {
  final unit = kr.unit;
  return unit == null || unit.isEmpty
      ? l10n.goalsKrValue(current, kr.targetValue)
      : l10n.goalsKrValueUnit(current, kr.targetValue, unit);
}

/// The name of a link type, plural-aware: "2 tasks".
String linkCountText(AppLocalizations l10n, String type, int count) =>
    switch (type) {
      'task' => l10n.goalsCountTasks(count),
      'habit' => l10n.goalsCountHabits(count),
      _ => l10n.goalsCountProjects(count),
    };
