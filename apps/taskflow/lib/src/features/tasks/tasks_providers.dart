/// Shared task streams for the P1 screens (list, detail, inbox badge).
///
/// Lifetimes: repositories are `keepAlive` (see `di/providers.dart`); the
/// streams here are auto-disposed, so a screen that leaves the tree closes its
/// database query. The one exception is [smartViewCounts], which feeds chrome
/// that is always mounted (the Inbox badge, the view tabs).
///
/// Coalescing: the T02 notes ask for a 50 ms window on the All view and on the
/// counts, where a bulk write would otherwise re-run the query once per row.
/// Narrower views stay uncoalesced so a single edit shows at once.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';

part 'tasks_providers.g.dart';

/// The window applied to the All view and to the counts.
const Duration taskStreamCoalesce = Duration(milliseconds: 50);

/// Open tasks of one smart view, live. Re-queries at local midnight because it
/// watches [todayProvider].
@riverpod
Stream<List<TaskRow>> smartViewTasks(
  Ref ref,
  SmartView view, {
  TaskFilter filter = TaskFilter.none,
  TaskSort? sort,
}) {
  final today = ref.watch(todayProvider);
  return ref.watch(taskRepositoryProvider).watchSmartView(
        view,
        today: today,
        filter: filter,
        sort: sort,
        coalesce: view == SmartView.all ? taskStreamCoalesce : Duration.zero,
      );
}

/// Open task count per smart view, derived in SQL and never stored.
@Riverpod(keepAlive: true)
Stream<Map<SmartView, int>> smartViewCounts(Ref ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(taskRepositoryProvider)
      .watchCountsBySmartView(today, coalesce: taskStreamCoalesce);
}

/// Live tasks of a project, or the project-less ones for a null id.
@riverpod
Stream<List<TaskRow>> projectTasks(
  Ref ref,
  String? projectId, {
  TaskFilter filter = TaskFilter.none,
  TaskSort? sort = TaskSort.manual,
}) =>
    ref
        .watch(taskRepositoryProvider)
        .watchForProject(projectId, filter: filter, sort: sort);

/// One task, or null once it is deleted (a detail route must show a calm
/// "gone" state, never crash on a stale id).
@riverpod
Stream<TaskRow?> taskById(Ref ref, String id) =>
    ref.watch(taskRepositoryProvider).watchById(id);

@riverpod
Stream<List<SubtaskRow>> subtasksOf(Ref ref, String taskId) =>
    ref.watch(subtaskRepositoryProvider).watchForTask(taskId);

@riverpod
Stream<SubtaskProgress> subtaskProgress(Ref ref, String taskId) =>
    ref.watch(subtaskRepositoryProvider).watchProgress(taskId);

@riverpod
Stream<List<TagRow>> tagsOfTask(Ref ref, String taskId) =>
    ref.watch(taskTagRepositoryProvider).watchTagsForTask(taskId);
