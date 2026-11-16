/// Live data of the Today v2 panels (P12-T02) and the chosen layout (P12-T06).
///
/// Every panel provider is auto-disposed and watched only by its panel, so a
/// panel that is not on the layout reads nothing (lazy). Each one is a live
/// stream: the schedule, markers and projects through `TodayBoardReader`
/// (each with its own trigger SQL), the money card through the finance
/// screens' own ledger snapshot and budget rows, folded by `MoneyGlance`.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart' show preferenceStoreProvider;
import '../../di/providers.dart';
import '../../di/today_board_providers.dart';
import '../finance/finance_providers.dart';
import '../finance/planning_providers.dart';
import '../recurrence/occurrence_providers.dart';
import '../today/today_providers.dart';
import 'dashboard_model.dart';
import 'dashboard_providers.dart';

// ─── The layout choice ────────────────────────────────────────────────────

/// Device preference key of the Today layout: `simple`, `balanced`, `full`
/// or `custom`. Per install, never synced (like the theme).
const String todayLayoutPreferenceKey = 'today.layout';

/// The layout chosen on this device, or null when none was ever chosen (then
/// [resolveTodayLayout] decides). A value that cannot be read is null.
class TodayLayoutNotifier extends AsyncNotifier<TodayLayout?> {
  @override
  Future<TodayLayout?> build() async {
    try {
      final store = await ref.watch(preferenceStoreProvider.future);
      return TodayLayout.fromName(await store.get(todayLayoutPreferenceKey));
    } on Object {
      return null;
    }
  }

  /// Shows [layout] at once and stores it. A failed write puts the old value
  /// back and rethrows, so the caller can say so.
  Future<void> set(TodayLayout layout) async {
    final before = state;
    state = AsyncData(layout);
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      await store.set(todayLayoutPreferenceKey, layout.name);
    } catch (_) {
      state = before;
      rethrow;
    }
  }
}

final todayLayoutProvider =
    AsyncNotifierProvider<TodayLayoutNotifier, TodayLayout?>(
  TodayLayoutNotifier.new,
);

/// What Today shows now: the resolved layout, the layout to draw, and the
/// stored (Custom) layout the editor arranges.
typedef TodayBoard = ({
  TodayLayout layout,
  DashboardLayout shown,
  DashboardLayout custom,
});

final todayBoardProvider = Provider.autoDispose<TodayBoard>((ref) {
  final custom =
      ref.watch(dashboardLayoutProvider).value ?? DashboardLayout.defaults();
  final chosen = ref.watch(todayLayoutProvider).value;
  final layout = resolveTodayLayout(chosen, stored: custom.stored);
  return (
    layout: layout,
    shown: layout.isPreset ? presetLayout(layout) : custom,
    custom: custom,
  );
});

// ─── The minute ticker ────────────────────────────────────────────────────

/// Starts the one-shot timer that wakes the schedule's now line at the next
/// wall-clock minute (P16-K1). Tests replace it to count or fire wake-ups.
typedef MinuteTimer = Timer Function(Duration wait, void Function() fire);

final minuteTimerProvider = Provider<MinuteTimer>((ref) => Timer.new);

/// How long from [now] until the next whole minute: never zero, so a wake-up
/// that lands exactly on the boundary waits for the following one instead of
/// spinning.
Duration untilNextMinute(DateTime now) {
  final into = now.second * 1000 + now.millisecond;
  return Duration(milliseconds: 60000 - into);
}

// ─── Panel data ───────────────────────────────────────────────────────────

/// Today's timed tasks, planned blocks and focus phases, by start.
final todayScheduleProvider =
    StreamProvider.autoDispose<List<TodayScheduleEntry>>((ref) {
  final today = ref.watch(todayProvider);
  return ref.watch(todayBoardReaderProvider).watchSchedule(today);
});

/// Open items per day of [month], for the mini calendar.
final todayMonthMarkersProvider = StreamProvider.autoDispose
    .family<Map<LocalDate, TodayDayMarker>, LocalMonth>((ref, month) {
  return ref
      .watch(todayBoardReaderProvider)
      .watchMonthMarkers(month.start, month.end);
});

/// How many projects the projects panel lists.
const int todayProjectLimit = 5;

/// Active projects with open work and their progress.
final todayProjectsProvider =
    StreamProvider.autoDispose<List<TodayProjectProgress>>((ref) {
  return ref
      .watch(todayBoardReaderProvider)
      .watchProjectProgress(limit: todayProjectLimit);
});

/// This month's money in the finance screens' currency.
final todayMoneyProvider = Provider.autoDispose<AsyncValue<MoneyGlance>>((ref) {
  final month = LocalMonth.of(ref.watch(todayProvider));
  final currency = ref.watch(financeCurrencyProvider);
  return combineAsync(
    ref.watch(ledgerSnapshotProvider),
    ref.watch(budgetRowsProvider),
    (snapshot, rows) => MoneyGlance.of(
      entries: snapshot.ledger.allEntries,
      rows: rows,
      currency: currency,
      month: month,
    ),
  );
});

/// The lead card's figures: the day's open and done items (tasks and open
/// repeating occurrences) and the next timed entry. Loading until the tasks
/// are known; the schedule only adds the "next" line, so it never holds the
/// card back.
final todayLeadProvider = Provider.autoDispose<AsyncValue<TodayLead>>((ref) {
  final data = ref.watch(todayDataProvider);
  final occurrences = ref.watch(occurrenceListProvider(SmartView.today));
  final schedule = ref.watch(todayScheduleProvider).value;
  if (data.hasError && !data.hasValue) {
    return AsyncError(data.error!, data.stackTrace ?? StackTrace.empty);
  }
  final today = data.value;
  if (today == null) return const AsyncLoading();
  final now = ref.watch(clockProvider)();
  final next = schedule == null
      ? null
      : nextScheduled(
          [
            for (final e in schedule)
              (start: e.startMinute, title: e.title, done: e.done),
          ],
          now.hour * 60 + now.minute,
        );
  return AsyncData(TodayLead(
    open: today.overdue.length +
        today.dueToday.length +
        (occurrences.value?.openCount ?? 0),
    done: today.completedToday,
    overdue: today.overdue.length,
    nextStartMinute: next?.start,
    nextTitle: next?.title,
  ));
});
