/// State and live data of the year heatmap (S-23): the period and metric the
/// person chose, and the completions and focus minutes per local day behind
/// the grid.
///
/// The counts come from `AnalyticsReader.completionDays` and
/// `AnalyticsReader.focusMinutesByDay` (one query per source, the local day
/// taken in one place) and are folded by tf_domain's
/// `CompletionHeatmap`, so the grid, the totals and the table beside it are
/// the same numbers.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../core/live/live_query.dart';
import '../../../di/analytics_providers.dart';
import '../../../di/providers.dart' show todayProvider;

/// The span on show (S-23 "change the period"): this year, the last twelve
/// months or a chosen year. Starts as this year on every launch.
class HeatmapPeriodNotifier extends Notifier<HeatmapPeriod> {
  @override
  HeatmapPeriod build() => const HeatmapPeriod.thisYear();

  int get _thisYear => ref.read(todayProvider).year;

  void set(HeatmapPeriod period) => state = period;

  /// Shows [year]; the current year reads as "this year".
  void year(int year) {
    final y = year.clamp(1970, 9999);
    state =
        y == _thisYear ? const HeatmapPeriod.thisYear() : HeatmapPeriod.year(y);
  }

  /// The year before the one on show (from the last twelve months, the year
  /// before this one).
  void previous() =>
      year((state.yearOn(ref.read(todayProvider)) ?? _thisYear) - 1);

  void next() =>
      year((state.yearOn(ref.read(todayProvider)) ?? _thisYear - 1) + 1);
}

final heatmapPeriodProvider =
    NotifierProvider<HeatmapPeriodNotifier, HeatmapPeriod>(
  HeatmapPeriodNotifier.new,
);

/// What the grid counts. Starts with every completion.
class HeatmapMetricNotifier extends Notifier<CompletionMetric> {
  @override
  CompletionMetric build() => CompletionMetric.all;

  void set(CompletionMetric metric) => state = metric;
}

final heatmapMetricProvider =
    NotifierProvider<HeatmapMetricNotifier, CompletionMetric>(
  HeatmapMetricNotifier.new,
);

/// The days of a heatmap, both ends included.
typedef HeatmapRange = ({LocalDate from, LocalDate to});

/// What one range of days holds: completions per day (tasks and habit days)
/// and focus minutes per day.
typedef HeatmapCounts = ({
  Map<LocalDate, int> tasks,
  Map<LocalDate, int> habits,
  Map<LocalDate, int> focus,
});

/// The counts of [range], live: tasks, habit days and focus minutes.
final heatmapCountsProvider =
    StreamProvider.autoDispose.family<HeatmapCounts, HeatmapRange>(
  (ref, range) {
    final reader = ref.watch(analyticsReaderProvider);
    return liveQuery(
      ref.watch(analyticsChangesProvider),
      () async {
        final done = await reader.completionDays(range.from, range.to);
        final focus = await reader.focusMinutesByDay(range.from, range.to);
        return (tasks: done.tasks, habits: done.habits, focus: focus);
      },
    );
  },
);

/// The heatmap of the chosen period and metric. Loading until the counts
/// arrive (never a false empty year); an error if the read failed.
final completionHeatmapProvider =
    Provider.autoDispose<AsyncValue<CompletionHeatmap>>((ref) {
  final range =
      ref.watch(heatmapPeriodProvider).range(ref.watch(todayProvider));
  final metric = ref.watch(heatmapMetricProvider);
  final counts = ref.watch(heatmapCountsProvider(range));
  if (counts.hasError && !counts.hasValue) {
    return AsyncError(counts.error!, counts.stackTrace ?? StackTrace.empty);
  }
  final value = counts.asData?.value;
  if (value == null) return const AsyncLoading();
  return AsyncData(
    CompletionHeatmap.build(
      from: range.from,
      to: range.to,
      tasks: value.tasks,
      habits: value.habits,
      focus: value.focus,
      metric: metric,
    ),
  );
});
