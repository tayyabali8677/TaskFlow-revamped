/// Streams behind the lists that show occurrences. Hand-written (no code
/// generation): they only compose `RecurrenceRuleRepository.watchSeries` and
/// the pure functions of `occurrence_model.dart`.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../tasks/task_list_providers.dart';
import '../tasks/task_list_state.dart';
import '../tasks/tasks_providers.dart';
import 'occurrence_model.dart';

/// Every live rule with its template and overrides, live. Kept alive: the tab
/// counts that read it are always mounted.
final recurrenceSeriesProvider = StreamProvider<List<RecurrenceSeries>>(
  (ref) => ref.watch(recurrenceRuleRepositoryProvider).watchSeries(),
);

/// The occurrences [view] shows, with no filter (Today and the counts).
final occurrenceListProvider =
    Provider.autoDispose.family<AsyncValue<OccurrenceList>, SmartView>(
  (ref, view) {
    final series = ref.watch(recurrenceSeriesProvider);
    final today = ref.watch(todayProvider);
    return series.whenData(
      (s) => occurrencesFor(series: s, view: view, today: today),
    );
  },
);

/// The occurrences of the Tasks list's current view, narrowed by its filters.
final taskListOccurrencesProvider =
    Provider.autoDispose<AsyncValue<OccurrenceList>>((ref) {
  final prefs = ref.watch(taskListPrefsProvider).value;
  if (prefs == null) return const AsyncLoading();
  final series = ref.watch(recurrenceSeriesProvider);
  final today = ref.watch(todayProvider);
  final filters = ref.watch(taskListFiltersProvider);
  Set<String>? tagTaskIds;
  if (filters.tagId != null) {
    final byTask = ref.watch(taskTagsByTaskProvider).value;
    if (byTask == null) return const AsyncLoading();
    tagTaskIds = {
      for (final e in byTask.entries)
        if (e.value.any((t) => t.id == filters.tagId)) e.key,
    };
  }
  final filter = OccurrenceFilter(
    text: filters.text,
    projectId: filters.projectId,
    tagTaskIds: tagTaskIds,
    priorities: filters.priorities,
    statuses: filters.statuses,
  );
  return series.whenData(
    (s) => occurrencesFor(
      series: s,
      view: prefs.view,
      today: today,
      filter: filter,
    ),
  );
});

/// Open occurrences per smart view, from the same function the lists use.
final occurrenceCountsProvider =
    Provider.autoDispose<AsyncValue<Map<SmartView, int>>>((ref) {
  final series = ref.watch(recurrenceSeriesProvider);
  final today = ref.watch(todayProvider);
  return series.whenData((s) => {
        for (final v in SmartView.values)
          v: occurrencesFor(series: s, view: v, today: today).openCount,
      });
});

/// Task counts per smart view plus the occurrences each view shows. Null until
/// both are known, so a tab never shows a count that is about to change.
final combinedCountsProvider =
    Provider.autoDispose<Map<SmartView, int>?>((ref) {
  final tasks = ref.watch(smartViewCountsProvider).value;
  final occ = ref.watch(occurrenceCountsProvider).value;
  if (tasks == null || occ == null) return null;
  return {
    for (final v in SmartView.values) v: (tasks[v] ?? 0) + (occ[v] ?? 0),
  };
});
