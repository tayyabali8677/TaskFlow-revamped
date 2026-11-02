/// Providers behind the Tasks list. Hand-written (no code generation): they
/// only compose the existing repositories and `smartViewTasksProvider`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../projects/projects_providers.dart';
import '../tags/tags_providers.dart';
import '../today/today_providers.dart';
import 'task_list_state.dart';
import 'tasks_providers.dart';

/// The rows of the current view with the current filters and sort, live.
final taskListTasksProvider =
    Provider.autoDispose<AsyncValue<List<TaskRow>>>((ref) {
  final prefs = ref.watch(taskListPrefsProvider);
  final filters = ref.watch(taskListFiltersProvider);
  final p = prefs.value;
  if (p == null) {
    return prefs.hasError
        ? AsyncError(prefs.error!, prefs.stackTrace ?? StackTrace.empty)
        : const AsyncLoading();
  }
  return ref.watch(
    smartViewTasksProvider(
      p.view,
      filter: filters.toRepositoryFilter(),
      sort: p.sort,
    ),
  );
});

/// Live tags of every task, for row chips and tag grouping.
final taskTagsByTaskProvider =
    StreamProvider.autoDispose<Map<String, List<TagRow>>>(
  (ref) => ref.watch(taskTagRepositoryProvider).watchTagsByTask(),
);

/// Projects by id (rows show the name; empty while loading).
final taskListProjectsProvider =
    Provider.autoDispose<Map<String, ProjectRow>>((ref) {
  final all = ref.watch(projectsAllProvider).value ?? const <ProjectRow>[];
  return {for (final p in all) p.id: p};
});

final taskListTagsProvider = FutureProvider.autoDispose<List<TagRow>>(
  (ref) => ref.watch(tagsAllProvider.future),
);

/// Whether the person has ever created a task (never a false "first use").
final taskListHasAnyProvider = hasAnyTaskProvider;

/// Open tasks of the view ignoring filters, for the "N tasks are hidden" line.
final taskListViewTotalProvider = Provider.autoDispose.family<int?, SmartView>(
  (ref, view) => ref.watch(smartViewCountsProvider).value?[view],
);
