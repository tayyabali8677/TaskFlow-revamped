/// Repositories of the habits, routine, wellness, goals and ritual features
/// (P4).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider: widgets
/// receive the repositories, never the database.
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'providers.dart';
import 'rpg_providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Habits, their completions, skips and challenges.
final habitRepositoryProvider = Provider<HabitRepository>(
  (ref) => HabitRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    progress: ref.watch(rpgAwarderProvider),
    guard: ref.watch(listenerGuardProvider),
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

/// Mood, one reading a day (also the weekly review's mood average).
final moodRepositoryProvider = Provider<MoodRepository>(
  (ref) => MoodRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Sleep, one night a day (also the weekly review's sleep average).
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

/// Goals, key results and links (also the weekly review's goals section).
final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => GoalRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    progress: ref.watch(rpgAwarderProvider),
    guard: ref.watch(listenerGuardProvider),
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

/// Emits whenever a goal, a key result or a goal link changes (also when sync
/// writes one). The goals board recomputes from it: a key result edit changes
/// a goal's progress without touching the goals table.
final goalChangesProvider = Provider<Stream<void>>(
  (ref) {
    final db = _db(ref);
    return db
        .tableUpdates(
          TableUpdateQuery.onAllTables([
            db.goals,
            db.keyResults,
            db.goalLinks,
            // A linked task, habit or project renamed or deleted changes a
            // card's names and counts.
            db.tasks,
            db.habits,
            db.projects,
          ]),
        )
        .map((_) {});
  },
);

/// Emits whenever a milestone or a task changes: a milestone's completeness
/// comes from its linked tasks.
final milestoneChangesProvider = Provider<Stream<void>>(
  (ref) {
    final db = _db(ref);
    return db
        .tableUpdates(
          TableUpdateQuery.onAllTables([db.milestones, db.tasks, db.projects]),
        )
        .map((_) {});
  },
);
