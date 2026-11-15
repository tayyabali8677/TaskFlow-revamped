/// State and live data of the year heatmap (S-23): the year and metric the
/// person chose, and the completions per local day behind the grid.
///
/// The counts come from `AnalyticsReader.completionDays` (one query per
/// source, the local day taken in one place) and are folded by tf_domain's
/// `CompletionHeatmap`, so the grid, the totals and the table beside it are
/// the same numbers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../core/live/live_query.dart';
import '../../../di/analytics_providers.dart';
import '../../../di/providers.dart' show todayProvider;

/// The calendar year on show. Starts as the current year on every launch.
class HeatmapYearNotifier extends Notifier<int> {
  @override
  int build() => ref.read(todayProvider).year;

  void set(int year) => state = year.clamp(1970, 9999);
  void previous() => set(state - 1);
  void next() => set(state + 1);
}

final heatmapYearProvider = NotifierProvider<HeatmapYearNotifier, int>(
  HeatmapYearNotifier.new,
);

/// Which completions the grid counts. Starts with everything.
class HeatmapMetricNotifier extends Notifier<CompletionMetric> {
  @override
  CompletionMetric build() => CompletionMetric.all;

  void set(CompletionMetric metric) => state = metric;
}

final heatmapMetricProvider =
    NotifierProvider<HeatmapMetricNotifier, CompletionMetric>(
  HeatmapMetricNotifier.new,
);

/// Completions per day of [year], live: tasks and habit days.
final heatmapCountsProvider = StreamProvider.autoDispose
    .family<({Map<LocalDate, int> tasks, Map<LocalDate, int> habits}), int>(
  (ref, year) {
    final reader = ref.watch(analyticsReaderProvider);
    return liveQuery(
      ref.watch(analyticsChangesProvider),
      () => reader.completionDays(
        LocalDate(year, 1, 1),
        LocalDate(year, 12, 31),
      ),
    );
  },
);

/// The heatmap of the chosen year and metric. Loading until the counts
/// arrive (never a false empty year); an error if the read failed.
final completionHeatmapProvider =
    Provider.autoDispose<AsyncValue<CompletionHeatmap>>((ref) {
  final year = ref.watch(heatmapYearProvider);
  final metric = ref.watch(heatmapMetricProvider);
  final counts = ref.watch(heatmapCountsProvider(year));
  if (counts.hasError && !counts.hasValue) {
    return AsyncError(counts.error!, counts.stackTrace ?? StackTrace.empty);
  }
  final value = counts.asData?.value;
  if (value == null) return const AsyncLoading();
  return AsyncData(
    CompletionHeatmap.build(
      from: LocalDate(year, 1, 1),
      to: LocalDate(year, 12, 31),
      tasks: value.tasks,
      habits: value.habits,
      metric: metric,
    ),
  );
});
