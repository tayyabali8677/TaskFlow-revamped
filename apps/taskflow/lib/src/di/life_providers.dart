/// Repositories of the habits and routine features (P4).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider: widgets
/// receive the repositories, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Habits, their completions, skips and challenges.
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Routine items and what was logged for them each day.
final routineRepositoryProvider = Provider<RoutineRepository>(
  (ref) => RoutineRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// One mood per day.
final moodRepositoryProvider = Provider<MoodRepository>(
  (ref) => MoodRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// One night of sleep per day.
final sleepRepositoryProvider = Provider<SleepRepository>(
  (ref) => SleepRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Gratitude lines.
final gratitudeRepositoryProvider = Provider<GratitudeRepository>(
  (ref) => GratitudeRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Water and steps per day.
final wellnessDayRepositoryProvider = Provider<WellnessDayRepository>(
  (ref) => WellnessDayRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Goals, key results and links.
final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => GoalRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Milestones of projects.
final milestoneRepositoryProvider = Provider<MilestoneRepository>(
  (ref) => MilestoneRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);
