/// Live sprints (S-30): the list with each sprint's numbers, one sprint's
/// tasks, and the backlog a task picker draws from.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/p7_providers.dart';
import '../tasks/tasks_providers.dart';

/// A sprint with its phase decoded and its numbers.
final class SprintView {
  const SprintView({required this.row, required this.stats});

  final SprintRow row;
  final SprintStats stats;

  String get id => row.id;

  /// An unknown status (a newer version) reads as planned so the row stays
  /// listed and editable; the repository refuses transitions it does not know.
  SprintPhase get phase =>
      SprintPhase.fromDb(row.status) ?? SprintPhase.planned;
}

/// Every live sprint, newest start first, with its numbers.
final sprintListProvider = StreamProvider.autoDispose<List<SprintView>>((ref) {
  final repo = ref.watch(sprintRepositoryProvider);
  return liveQuery(ref.watch(sprintChangesProvider), () async {
    final rows = await repo.list();
    return [
      for (final r in rows) SprintView(row: r, stats: await repo.statsOf(r.id)),
    ];
  });
});

/// One sprint's tasks (by position).
final sprintTasksProvider =
    StreamProvider.autoDispose.family<List<TaskRow>, String>((ref, id) {
  final repo = ref.watch(sprintRepositoryProvider);
  return liveQuery(ref.watch(sprintChangesProvider), () => repo.tasksOf(id));
});

/// Ids of the tasks that sit in a sprint that is not completed.
final tasksInOpenSprintsProvider =
    StreamProvider.autoDispose<Set<String>>((ref) {
  final repo = ref.watch(sprintRepositoryProvider);
  return liveQuery(ref.watch(sprintChangesProvider), () async {
    final ids = <String>{};
    for (final s in await repo.list()) {
      if (s.status == 'completed') continue;
      for (final t in await repo.tasksOf(s.id)) {
        ids.add(t.id);
      }
    }
    return ids;
  });
});

/// Open tasks that are in no open sprint: what a sprint can still take.
final sprintBacklogProvider =
    Provider.autoDispose<AsyncValue<List<TaskRow>>>((ref) {
  final open = ref.watch(smartViewTasksProvider(SmartView.all));
  final taken = ref.watch(tasksInOpenSprintsProvider);
  if (open.hasError) {
    return AsyncError(open.error!, open.stackTrace ?? StackTrace.empty);
  }
  if (taken.hasError) {
    return AsyncError(taken.error!, taken.stackTrace ?? StackTrace.empty);
  }
  final rows = open.value;
  final ids = taken.value;
  if (rows == null || ids == null) return const AsyncLoading();
  return AsyncData([
    for (final r in rows)
      if (!ids.contains(r.id)) r,
  ]);
});

/// The facts the burndown needs from [rows].
List<SprintTaskFact> sprintFacts(List<TaskRow> rows) => [
      for (final t in rows)
        SprintTaskFact(
          points: t.storyPoints ?? 0,
          done: t.status == TaskStatus.completed,
          completedOn: t.completedAt == null
              ? null
              : _localDate(
                  DateTime.fromMillisecondsSinceEpoch(t.completedAt!),
                ),
        ),
    ];

LocalDate _localDate(DateTime d) => LocalDate(d.year, d.month, d.day);

/// What each completed sprint delivered, oldest first (velocity history).
final sprintHistoryProvider = Provider.autoDispose<List<SprintResult>>((ref) {
  final all = ref.watch(sprintListProvider).value ?? const [];
  final done = [
    for (final s in all)
      if (s.phase == SprintPhase.completed) s,
  ]..sort((a, b) => a.row.endDate.compareTo(b.row.endDate));
  return [
    for (final s in done)
      SprintResult(
        id: s.id,
        name: s.row.name,
        committedPoints: s.stats.points,
        donePoints: s.stats.donePoints,
        committedTasks: s.stats.taskCount,
        doneTasks: s.stats.doneCount,
      ),
  ];
});
