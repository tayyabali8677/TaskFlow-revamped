/// Live figures of the Focus hub and history: today's sessions and totals, the
/// streak, the daily goal, a date range, and the tasks the picker offers.
///
/// All of them are auto-disposed streams or futures: a screen that leaves the
/// tree closes its query (the tests rely on it: nothing stays mounted).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../di/time_providers.dart';
import 'focus_history_model.dart';

/// The daily goal in minutes. A notifier so saving it from the settings sheet
/// updates the hub without a reload.
final focusGoalProvider =
    AsyncNotifierProvider<FocusGoalNotifier, int>(FocusGoalNotifier.new);

final class FocusGoalNotifier extends AsyncNotifier<int> {
  @override
  Future<int> build() async =>
      (await ref.watch(focusSettingsStoreProvider.future)).dailyGoalMinutes();

  Future<void> set(int minutes) async {
    final store = await ref.read(focusSettingsStoreProvider.future);
    await store.setDailyGoalMinutes(minutes);
    state = AsyncData(minutes);
  }
}

/// Today's focus sessions (work phases), newest first.
final focusTodayRowsProvider =
    StreamProvider.autoDispose<List<FocusSessionRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(focusSessionRepositoryProvider)
      .watchRange(today, today)
      .map((rows) => groupByDay(rows).expand((d) => d.sessions).toList());
});

/// Today's totals.
final focusTodayTotalsProvider =
    StreamProvider.autoDispose<FocusDayTotals>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(focusSessionRepositoryProvider)
      .watchTotalsByDay(today, today)
      .map(
        (byDay) =>
            byDay[today] ??
            const FocusDayTotals(
              workSeconds: 0,
              completedWorkSessions: 0,
              breakSeconds: 0,
            ),
      );
});

/// Consecutive days with a completed focus session, ending today or
/// yesterday. Live: one aggregated query over the lookback window, so a
/// session that arrives for an earlier day (from another device) or a delete
/// anywhere moves it too.
final focusStreakProvider = StreamProvider.autoDispose<int>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(focusSessionRepositoryProvider)
      .watchTotalsByDay(rangeStart(today, focusStreakLookbackDays), today)
      .map((byDay) => streakOf(byDay, today));
});

/// A window of days ending today, for the history screen.
final class FocusRange {
  const FocusRange(this.days);

  final int days;

  @override
  bool operator ==(Object other) => other is FocusRange && other.days == days;

  @override
  int get hashCode => days.hashCode;
}

/// Every session in [FocusRange], breaks included (the model filters).
final focusRangeRowsProvider = StreamProvider.autoDispose
    .family<List<FocusSessionRow>, FocusRange>((ref, range) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(focusSessionRepositoryProvider)
      .watchRange(rangeStart(today, range.days), today);
});

/// Open tasks the picker offers (capped: a picker of thousands helps nobody;
/// the search box narrows it).
final focusCandidatesProvider =
    StreamProvider.autoDispose<List<TaskRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(taskRepositoryProvider)
      .watchSmartView(SmartView.all, today: today)
      .map((rows) => rows.take(300).toList());
});
