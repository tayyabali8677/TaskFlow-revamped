/// Live data and optimistic state of the wellness screens (S-40 to S-45).
///
/// Every metric has its own window provider, so a failure in one card is
/// that card's error and the others keep showing (SI S-40 "per-card
/// isolation"). The screens read rows and derive every figure on each read
/// (`wellness_model.dart`); nothing derived is stored.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import 'wellness_model.dart';

// ── windows: the last [wellnessWindowDays] days of each log ─────────────

final moodWindowProvider = StreamProvider.autoDispose<List<MoodLogRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(moodRepositoryProvider)
      .watchBetween(windowStart(today), today);
});

final sleepWindowProvider =
    StreamProvider.autoDispose<List<SleepLogRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(sleepRepositoryProvider)
      .watchBetween(windowStart(today), today);
});

final wellnessDaysWindowProvider =
    StreamProvider.autoDispose<List<WellnessDayRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(wellnessDayRepositoryProvider)
      .watchBetween(windowStart(today), today);
});

final gratitudeWindowProvider =
    StreamProvider.autoDispose<List<GratitudeEntryRow>>((ref) {
  final today = ref.watch(todayProvider);
  return ref
      .watch(gratitudeRepositoryProvider)
      .watchBetween(windowStart(today), today);
});

// ── one day ─────────────────────────────────────────────────────────────

/// The mood of one day, live; null when none is logged.
final moodOnDayProvider =
    StreamProvider.autoDispose.family<MoodLogRow?, LocalDate>((ref, date) {
  return ref
      .watch(moodRepositoryProvider)
      .watchBetween(date, date)
      .map((rows) => rows.isEmpty ? null : rows.first);
});

/// The night ending on one day, live; null when none is logged.
final sleepOnDayProvider =
    StreamProvider.autoDispose.family<SleepLogRow?, LocalDate>((ref, date) {
  return ref
      .watch(sleepRepositoryProvider)
      .watchBetween(date, date)
      .map((rows) => rows.isEmpty ? null : rows.first);
});

/// Water and steps of one day, live; null when none is logged.
final wellnessOnDayProvider =
    StreamProvider.autoDispose.family<WellnessDayRow?, LocalDate>((ref, date) {
  return ref
      .watch(wellnessDayRepositoryProvider)
      .watchBetween(date, date)
      .map((rows) => rows.isEmpty ? null : rows.first);
});

/// The gratitude lines of one day, live, by slot.
final gratitudeOnDayProvider = StreamProvider.autoDispose
    .family<List<GratitudeEntryRow>, LocalDate>((ref, date) {
  return ref.watch(gratitudeRepositoryProvider).watchBetween(date, date);
});

// ── the day a detail screen shows ───────────────────────────────────────

/// The day a wellness detail screen shows; null means today. Lives in a
/// provider so leaving a screen and coming back finds the same day.
class WellnessDateNotifier extends Notifier<LocalDate?> {
  @override
  LocalDate? build() => null;

  void goTo(LocalDate? date) => state = date;
}

final moodDateProvider = NotifierProvider<WellnessDateNotifier, LocalDate?>(
    WellnessDateNotifier.new);

final sleepDateProvider = NotifierProvider<WellnessDateNotifier, LocalDate?>(
    WellnessDateNotifier.new);

// ── goals ───────────────────────────────────────────────────────────────

const String _waterKey = 'wellness.goal.water';
const String _stepsKey = 'wellness.goal.steps';
const String _sleepKey = 'wellness.goal.sleepMinutes';

/// Largest goal accepted for water (glasses) and steps.
const int maxWaterGoal = 99;
const int maxStepsGoal = 200000;

/// Longest sleep goal accepted, in minutes.
const int maxSleepGoalMinutes = 16 * 60;

/// The daily goals, kept on this device in `device_preferences` (the plan's
/// `app_settings` table does not exist yet, so they are not synced).
class WellnessGoalsNotifier extends AsyncNotifier<WellnessGoals> {
  @override
  Future<WellnessGoals> build() async {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    Future<int?> read(String key) async =>
        int.tryParse(await prefs.get(key) ?? '');
    int pick(int? v, int max, int fallback) =>
        v == null || v < 1 || v > max ? fallback : v;
    return WellnessGoals(
      waterGlasses: pick(
        await read(_waterKey),
        maxWaterGoal,
        WellnessGoals.defaultWater,
      ),
      steps: pick(
        await read(_stepsKey),
        maxStepsGoal,
        WellnessGoals.defaultSteps,
      ),
      sleepMinutes: pick(
        await read(_sleepKey),
        maxSleepGoalMinutes,
        WellnessGoals.defaultSleepMinutes,
      ),
    );
  }

  /// Stores [goals]. Throws when the preference store fails, so the caller can
  /// say so.
  Future<void> save(WellnessGoals goals) async {
    final prefs = await ref.read(preferenceStoreProvider.future);
    await prefs.set(_waterKey, '${goals.waterGlasses}');
    await prefs.set(_stepsKey, '${goals.steps}');
    await prefs.set(_sleepKey, '${goals.sleepMinutes}');
    state = AsyncData(goals);
  }
}

final wellnessGoalsProvider =
    AsyncNotifierProvider<WellnessGoalsNotifier, WellnessGoals>(
  WellnessGoalsNotifier.new,
);

/// The goals, or the defaults while they load or when they cannot be read, so
/// a card never waits on a preference.
final goalsOrDefaultProvider = Provider.autoDispose<WellnessGoals>(
  (ref) => ref.watch(wellnessGoalsProvider).value ?? const WellnessGoals(),
);

// ── optimistic counters ─────────────────────────────────────────────────

/// A value the screen shows before its write has finished.
final class PendingCount {
  const PendingCount({required this.value, required this.inFlight});

  final int value;

  /// How many writes for this counter have not returned.
  final int inFlight;
}

/// The key of one counter-day in [PendingCounts].
String countKey(String metric, LocalDate date) => '$metric|$date';

/// Optimistic water and steps (a failed write reverts visibly).
///
/// A tap sets the value the screen shows at once. A failed write removes the
/// entry, so the card reads from the data again, which is the revert. A
/// successful one keeps the entry until live data arrives, so the card never
/// flickers back for a frame.
class PendingCounts extends Notifier<Map<String, PendingCount>> {
  @override
  Map<String, PendingCount> build() => const {};

  void begin(String key, int value) {
    final inFlight = (state[key]?.inFlight ?? 0) + 1;
    state = {...state, key: PendingCount(value: value, inFlight: inFlight)};
  }

  void succeeded(String key) {
    final e = state[key];
    if (e == null) return;
    state = {
      ...state,
      key: PendingCount(
        value: e.value,
        inFlight: e.inFlight > 0 ? e.inFlight - 1 : 0,
      ),
    };
  }

  /// A write failed: show the data again.
  void failed(String key) {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
  }

  /// Live data arrived: finished entries have done their job.
  void settle() {
    final keep = {
      for (final e in state.entries)
        if (e.value.inFlight > 0) e.key: e.value,
    };
    if (keep.length != state.length) state = keep;
  }
}

final pendingCountsProvider =
    NotifierProvider<PendingCounts, Map<String, PendingCount>>(
  PendingCounts.new,
);
