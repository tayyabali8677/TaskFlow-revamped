/// Live data of the weekly review (S-31) and the weekly ritual.
///
/// One provider per section of the summary, each keyed by the week's Monday,
/// so a section that is slow or fails does not hold up or break the others.
/// The summary is read when the week is opened and again after something on
/// this screen changes it (carrying tasks forward); a task completed on
/// another screen while the review is open shows up on the next refresh.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../di/time_providers.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import 'review_model.dart';

/// The week stored under [monday], laid out from the first day of the week
/// the person chose (P17-N3): reviews stay keyed by the Monday inside it.
WeekRange _week(Ref ref, LocalDate monday) =>
    WeekRange.forKey(monday, weekStart: ref.watch(weekStartProvider));

final weekTasksProvider =
    FutureProvider.autoDispose.family<WeekTasks, LocalDate>(
  (ref, monday) => loadWeekTasks(
    ref.watch(taskRepositoryProvider),
    _week(ref, monday),
  ),
);

final carryCandidatesProvider =
    FutureProvider.autoDispose.family<List<TaskRow>, LocalDate>(
  (ref, monday) => loadCarryCandidates(
    ref.watch(taskRepositoryProvider),
    _week(ref, monday),
  ),
);

final weekHabitsProvider =
    FutureProvider.autoDispose.family<WeekHabits, LocalDate>(
  (ref, monday) => loadWeekHabits(
    ref.watch(habitRepositoryProvider),
    _week(ref, monday),
    ref.watch(todayProvider),
  ),
);

final weekFocusProvider =
    FutureProvider.autoDispose.family<WeekFocus, LocalDate>(
  (ref, monday) => loadWeekFocus(
    ref.watch(focusSessionRepositoryProvider),
    _week(ref, monday),
  ),
);

final weekWellnessProvider =
    FutureProvider.autoDispose.family<WeekWellness, LocalDate>(
  (ref, monday) => loadWeekWellness(
    ref.watch(moodRepositoryProvider),
    ref.watch(sleepRepositoryProvider),
    _week(ref, monday),
  ),
);

final weekGoalsProvider =
    FutureProvider.autoDispose.family<List<WeekGoal>, LocalDate>(
  (ref, monday) => loadWeekGoals(
    ref.watch(goalRepositoryProvider),
    _week(ref, monday),
  ),
);

/// The review of a week, live; null until something is written for it.
final reviewRowProvider =
    StreamProvider.autoDispose.family<WeeklyReviewRow?, LocalDate>(
  (ref, monday) => ref.watch(weeklyReviewRepositoryProvider).watch(monday),
);

/// Completed reviews, newest week first.
final pastReviewsProvider = FutureProvider.autoDispose<List<WeeklyReviewRow>>(
  (ref) => ref.watch(weeklyReviewRepositoryProvider).pastReviews(),
);

/// Re-reads the sections that a change to tasks can alter.
void refreshWeekTasks(ProviderContainer container, LocalDate monday) {
  container.invalidate(weekTasksProvider(monday));
  container.invalidate(carryCandidatesProvider(monday));
}
