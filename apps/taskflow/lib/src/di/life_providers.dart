/// Repositories of the habits, routine, wellness, goals and ritual features
/// (P4).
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

/// Mood, one reading a day (the weekly review's mood average).
final moodRepositoryProvider = Provider<MoodRepository>(
  (ref) => MoodRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Sleep, one night a day (the weekly review's sleep average).
final sleepRepositoryProvider = Provider<SleepRepository>(
  (ref) => SleepRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Goals with their key results (the weekly review's goals section).
final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => GoalRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// The morning and evening rituals.
final ritualRepositoryProvider = Provider<RitualRepository>(
  (ref) => RitualRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// The weekly reviews (also the weekly ritual: one flow, decision D-9).
final weeklyReviewRepositoryProvider = Provider<WeeklyReviewRepository>(
  (ref) => WeeklyReviewRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    ref.watch(taskRepositoryProvider),
  ),
);
