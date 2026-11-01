/// State for the Today screen (app scaffold spec section 6): live task streams
/// from `TaskRepository`, folded into one [TodayData] value.
///
/// Everything keys off [todayProvider], so a screen left open past midnight
/// re-queries for the new date, and tests pin the date by overriding it.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';

part 'today_providers.g.dart';

/// Which of the three canonical empty states applies (SCR S-01 and OVR 4.1).
enum TodayEmpty {
  /// No live task exists at all: first use, teach and offer to add one.
  firstUse,

  /// Tasks exist, none is due or late, and nothing was finished today.
  nothingDue,

  /// Work due by today was finished today and nothing is left.
  allDone,
}

/// What the Today screen shows, already grouped and ordered.
final class TodayData {
  const TodayData({
    required this.overdue,
    required this.dueToday,
    required this.hasAnyTask,
    required this.completedToday,
  });

  /// Splits [open] (already ordered by the repository: due date, priority,
  /// position) into overdue and due-today, keeping that order inside each.
  factory TodayData.group({
    required List<TaskRow> open,
    required LocalDate today,
    required bool hasAnyTask,
    required int completedToday,
  }) {
    final overdue = <TaskRow>[];
    final dueToday = <TaskRow>[];
    for (final task in open) {
      final due = task.dueDate;
      if (due == null) continue;
      (due < today ? overdue : dueToday).add(task);
    }
    return TodayData(
      overdue: overdue,
      dueToday: dueToday,
      hasAnyTask: hasAnyTask,
      completedToday: completedToday,
    );
  }

  /// Open tasks due before today, oldest due date first.
  final List<TaskRow> overdue;

  /// Open tasks due today, most urgent first.
  final List<TaskRow> dueToday;

  final bool hasAnyTask;

  /// Tasks due by today that were completed since the start of today.
  final int completedToday;

  bool get isEmpty => overdue.isEmpty && dueToday.isEmpty;

  /// The empty state to show, or null when there is something to list.
  TodayEmpty? get empty {
    if (!isEmpty) return null;
    if (!hasAnyTask) return TodayEmpty.firstUse;
    return completedToday > 0 ? TodayEmpty.allDone : TodayEmpty.nothingDue;
  }
}

/// Open tasks due today or earlier, live.
@riverpod
Stream<List<TaskRow>> openDueTasks(Ref ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(taskRepositoryProvider).watchDueOrOverdue(today);
}

/// Count of tasks due by today that were completed since local midnight.
@riverpod
Stream<int> completedTodayCount(Ref ref) {
  final today = ref.watch(todayProvider);
  // The local start of the day as an instant. Built from the calendar date
  // with the local-time constructor, so it is right in every timezone.
  final startOfDay = DateTime(today.year, today.month, today.day);
  return ref.watch(taskRepositoryProvider).watchCompletedSince(
        dueOnOrBefore: today,
        sinceMillis: startOfDay.millisecondsSinceEpoch,
      );
}

/// Whether any live task exists.
@riverpod
Stream<bool> hasAnyTask(Ref ref) =>
    ref.watch(taskRepositoryProvider).watchHasAnyTask();

/// The display name of a project, or null if it is missing or deleted (the
/// row then simply shows no project, never an error: OVR 4.3).
@riverpod
Future<String?> projectName(Ref ref, String projectId) async {
  final project = await ref.watch(projectRepositoryProvider).find(projectId);
  return project?.name;
}

/// The three streams folded into one value. Loading until all three have
/// produced, an error if any failed, so the screen never flashes a false
/// "nothing due" (OVR 4.2: never show a false zero).
@riverpod
AsyncValue<TodayData> todayData(Ref ref) {
  final open = ref.watch(openDueTasksProvider);
  final done = ref.watch(completedTodayCountProvider);
  final any = ref.watch(hasAnyTaskProvider);
  final today = ref.watch(todayProvider);

  for (final value in [open, done, any]) {
    if (value.hasError && !value.hasValue && !value.isLoading) {
      return AsyncError(value.error!, value.stackTrace!);
    }
  }
  if (!open.hasValue || !done.hasValue || !any.hasValue) {
    return const AsyncLoading();
  }
  return AsyncData(
    TodayData.group(
      open: open.requireValue,
      today: today,
      hasAnyTask: any.requireValue,
      completedToday: done.requireValue,
    ),
  );
}
