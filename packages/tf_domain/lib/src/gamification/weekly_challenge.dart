/// The weekly challenge (old `getCurrentWeeklyChallenge`).
///
/// The challenge of a week is a pure function of its ISO year and week number,
/// so every device shows the same one with no stored state.
library;

import '../time/week_math.dart';
import '../value_objects/local_date.dart';

/// What a challenge measures.
enum ChallengeType {
  tasks,
  focus,
  habits,
  highPriority,
  sprint,
  notes,
  categories,
  streak,
}

/// One challenge.
final class WeeklyChallenge {
  const WeeklyChallenge({
    required this.description,
    required this.target,
    required this.type,
  });

  final String description;

  /// The count to reach (minutes for [ChallengeType.focus]).
  final int target;
  final ChallengeType type;

  /// Whether [progress] meets the target.
  bool isComplete(int progress) => progress >= target;
}

/// The eight challenges, in the old app's order. The order matters: it is what
/// the week number indexes into.
const List<WeeklyChallenge> weeklyChallenges = [
  WeeklyChallenge(
    description: 'Complete 15 tasks this week',
    target: 15,
    type: ChallengeType.tasks,
  ),
  WeeklyChallenge(
    description: 'Log 5 hours of focus time this week',
    target: 300,
    type: ChallengeType.focus,
  ),
  WeeklyChallenge(
    description: 'Complete all habits for 5 days',
    target: 5,
    type: ChallengeType.habits,
  ),
  WeeklyChallenge(
    description: 'Complete 3 high priority tasks',
    target: 3,
    type: ChallengeType.highPriority,
  ),
  WeeklyChallenge(
    description: 'Create and complete a sprint',
    target: 1,
    type: ChallengeType.sprint,
  ),
  WeeklyChallenge(
    description: 'Write 5 notes this week',
    target: 5,
    type: ChallengeType.notes,
  ),
  WeeklyChallenge(
    description: 'Complete tasks in 5 different categories',
    target: 5,
    type: ChallengeType.categories,
  ),
  WeeklyChallenge(
    description: 'Achieve a 7-day streak',
    target: 7,
    type: ChallengeType.streak,
  ),
];

/// The challenge of the week containing [date], with its id (`YYYY-Www`, the
/// ISO year and week, so 31 December can belong to next year's week 1).
({String weekId, WeeklyChallenge challenge}) weeklyChallengeFor(
  LocalDate date,
) {
  final w = weekNumber(date);
  final id = '${w.year}-W${w.week.toString().padLeft(2, '0')}';
  final index = (w.year * 52 + w.week) % weeklyChallenges.length;
  return (weekId: id, challenge: weeklyChallenges[index]);
}
