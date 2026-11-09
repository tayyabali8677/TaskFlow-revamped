/// State of the analytics screen (S-77): the period, the data sections and the
/// charts the person chose to show.
///
/// **One provider per data section.** A chart reads only the sections it
/// needs, so a failing read (mood logs, say) leaves every chart that does not
/// use it rendering; each chart reports its own error and retries on its own.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/analytics_providers.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart' show localPreferencesProvider;

/// What the period selector holds.
final class PeriodChoice {
  const PeriodChoice(this.kind, {this.start, this.end});

  final PeriodKind kind;

  /// Only for [PeriodKind.custom].
  final LocalDate? start;
  final LocalDate? end;

  AnalyticsPeriod resolve(LocalDate today) => kind == PeriodKind.custom
      ? AnalyticsPeriod.custom(
          start ?? today.addDays(-29),
          end ?? today,
        )
      : AnalyticsPeriod.preset(kind, today: today);
}

class PeriodChoiceNotifier extends Notifier<PeriodChoice> {
  @override
  PeriodChoice build() => const PeriodChoice(PeriodKind.last30);

  void preset(PeriodKind kind) => state = PeriodChoice(kind);

  void custom(LocalDate start, LocalDate end) {
    final ordered = end.isBefore(start) ? (end, start) : (start, end);
    state = PeriodChoice(PeriodKind.custom, start: ordered.$1, end: ordered.$2);
  }
}

final periodChoiceProvider =
    NotifierProvider<PeriodChoiceNotifier, PeriodChoice>(
  PeriodChoiceNotifier.new,
);

/// The period in days of the local calendar, following midnight.
final analyticsPeriodProvider = Provider<AnalyticsPeriod>(
  (ref) => ref.watch(periodChoiceProvider).resolve(ref.watch(todayProvider)),
);

/// Where the mood and habit reads start: the previous period (for the
/// comparison) or the first day of the month the period ends in (for the
/// monthly report), whichever is earlier.
LocalDate reportFrom(AnalyticsPeriod period) {
  final month = LocalMonth.of(period.end).start;
  return month.isBefore(period.previous.start) ? month : period.previous.start;
}

// ── data sections ───────────────────────────────────────────────────────────

final analyticsTasksProvider =
    StreamProvider.autoDispose<List<AnalyticsTask>>((ref) {
  final reader = ref.watch(analyticsReaderProvider);
  final now = ref.read(clockProvider);
  return liveQuery(
    ref.watch(analyticsChangesProvider),
    () => reader.tasks(now: now()),
  );
});

final analyticsFocusProvider = StreamProvider.autoDispose<FocusData>((ref) {
  final reader = ref.watch(analyticsReaderProvider);
  return liveQuery(ref.watch(analyticsChangesProvider), reader.focus);
});

final analyticsMoodsProvider =
    StreamProvider.autoDispose<List<AnalyticsMood>>((ref) {
  final reader = ref.watch(analyticsReaderProvider);
  final period = ref.watch(analyticsPeriodProvider);
  final from = reportFrom(period);
  return liveQuery(
    ref.watch(analyticsChangesProvider),
    () => reader.moods(from, period.end),
  );
});

final analyticsHabitDaysProvider =
    StreamProvider.autoDispose<List<AnalyticsHabitDay>>((ref) {
  final reader = ref.watch(analyticsReaderProvider);
  final period = ref.watch(analyticsPeriodProvider);
  final today = ref.watch(todayProvider);
  final from = reportFrom(period);
  return liveQuery(
    ref.watch(analyticsChangesProvider),
    () => reader.habitDays(from, period.end, today: today),
  );
});

final analyticsGoalsProvider =
    StreamProvider.autoDispose<List<AnalyticsGoal>>((ref) {
  final reader = ref.watch(analyticsReaderProvider);
  return liveQuery(ref.watch(analyticsChangesProvider), reader.goals);
});

/// Id to name for `project`, `area` or `habit`.
final analyticsNamesProvider =
    StreamProvider.autoDispose.family<Map<String, String>, String>((ref, kind) {
  final reader = ref.watch(analyticsReaderProvider);
  return liveQuery(
    ref.watch(analyticsChangesProvider),
    () => reader.names(kind),
  );
});

// ── which charts are shown ──────────────────────────────────────────────────

/// Every chart and figure the screen can show, in screen order.
enum AnalyticsChart {
  trend,
  velocity,
  status,
  priority,
  timePerPriority,
  estimates,
  heatmap,
  burndown,
  timePerProject,
  timePerArea,
  focus,
  habits,
  mood,
  goals,
  monthly,
}

const String hiddenChartsKey = 'analytics.hidden_charts';

/// The charts the person switched off, kept per device (a phone and a PC may
/// want different grids). Unknown names are ignored, so a chart removed in a
/// later version never breaks the read.
class HiddenChartsNotifier extends AsyncNotifier<Set<AnalyticsChart>> {
  @override
  Future<Set<AnalyticsChart>> build() async {
    try {
      final raw =
          await ref.watch(localPreferencesProvider).get(hiddenChartsKey);
      if (raw == null || raw.isEmpty) return const {};
      return {
        for (final name in raw.split(','))
          for (final c in AnalyticsChart.values)
            if (c.name == name) c,
      };
    } on Object {
      return const {};
    }
  }

  /// Stores the new set and publishes it. Throws when the store fails; then
  /// nothing changed.
  Future<void> setVisible(AnalyticsChart chart, bool visible) async {
    final current = state.asData?.value ?? const <AnalyticsChart>{};
    final next = {
      for (final c in AnalyticsChart.values)
        if (c == chart ? !visible : current.contains(c)) c,
    };
    await ref.read(localPreferencesProvider).set(
          hiddenChartsKey,
          [for (final c in next) c.name].join(','),
        );
    state = AsyncData(next);
  }

  Future<void> showAll() async {
    await ref.read(localPreferencesProvider).remove(hiddenChartsKey);
    state = const AsyncData({});
  }
}

final hiddenChartsProvider =
    AsyncNotifierProvider<HiddenChartsNotifier, Set<AnalyticsChart>>(
  HiddenChartsNotifier.new,
);

// ── helpers ─────────────────────────────────────────────────────────────────

/// Combines two sections: loading while either loads, the first error if
/// either failed.
AsyncValue<R> joinAsync2<A, B, R>(
  AsyncValue<A> a,
  AsyncValue<B> b,
  R Function(A a, B b) f,
) {
  if (a.hasError && !a.hasValue) {
    return AsyncError(a.error!, a.stackTrace ?? StackTrace.empty);
  }
  if (b.hasError && !b.hasValue) {
    return AsyncError(b.error!, b.stackTrace ?? StackTrace.empty);
  }
  final av = a.asData?.value;
  final bv = b.asData?.value;
  if (!a.hasValue || !b.hasValue) return const AsyncLoading();
  return AsyncData(f(av as A, bv as B));
}

/// Maps one section.
AsyncValue<R> mapAsync<A, R>(AsyncValue<A> a, R Function(A a) f) {
  if (a.hasError && !a.hasValue) {
    return AsyncError(a.error!, a.stackTrace ?? StackTrace.empty);
  }
  if (!a.hasValue) return const AsyncLoading();
  return AsyncData(f(a.requireValue));
}

/// Loading while any part loads, the first error if any part failed, else
/// [f] (which reads the parts' values).
AsyncValue<R> joinAll<R>(List<AsyncValue<Object?>> parts, R Function() f) {
  for (final p in parts) {
    if (p.hasError && !p.hasValue) {
      return AsyncError(p.error!, p.stackTrace ?? StackTrace.empty);
    }
  }
  if (parts.any((p) => !p.hasValue)) return const AsyncLoading();
  return AsyncData(f());
}
