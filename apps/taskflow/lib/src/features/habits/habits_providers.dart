/// Live data and optimistic state of the habits screens (S-36, S-37).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/life_providers.dart';
import '../../di/providers.dart';
import 'habit_model.dart';

/// Every habit with its figures, live. Rebuilds when a habit, a completion or
/// a skip changes. Challenges have no stream of their own, so the code that
/// writes one invalidates this provider (see `habit_actions.dart`).
final habitBoardProvider = StreamProvider.autoDispose<HabitBoard>((ref) {
  final repo = ref.watch(habitRepositoryProvider);
  final today = ref.watch(todayProvider);
  return repo
      .watchWithToday(today)
      .asyncMap((_) => HabitBoard.load(repo, today));
});

/// One habit with its figures, live; null once it is deleted.
final habitDetailProvider =
    StreamProvider.autoDispose.family<HabitRowModel?, String>((ref, id) {
  final repo = ref.watch(habitRepositoryProvider);
  final today = ref.watch(todayProvider);
  return repo.watchWithToday(today).asyncMap((_) async {
    final habit = await repo.find(id);
    if (habit == null) return null;
    final done = await repo.completionsBetween(
      id,
      LocalDate(2000, 1, 1),
      today,
    );
    final skipped = await repo.skipsBetween(id, LocalDate(2000, 1, 1), today);
    return HabitRowModel.build(
      habit: habit,
      completions: {for (final c in done) c.date},
      skips: {for (final s in skipped) s.date},
      challenges: await repo.challengesOf(id),
      today: today,
    );
  });
});

/// The skips of one habit with their reasons (the detail screen's history).
final habitSkipsProvider =
    FutureProvider.autoDispose.family<List<HabitSkipRow>, String>((ref, id) {
  // Re-read whenever the habit's figures change.
  ref.watch(habitDetailProvider(id));
  return ref
      .watch(habitRepositoryProvider)
      .skipsBetween(id, LocalDate(2000, 1, 1), ref.watch(todayProvider));
});

/// A check-off the screen shows before the write has finished.
final class PendingCheck {
  const PendingCheck({required this.desired, required this.inFlight});

  /// Whether the day should read as done.
  final bool desired;

  /// The write has not returned yet.
  final bool inFlight;
}

/// The key of one habit-day in [PendingChecks].
String pendingCheckKey(String habitId, LocalDate date) => '$habitId|$date';

/// Optimistic check-offs (SI S-36: a failed check-off must not show as
/// checked; the UI reverts visibly).
///
/// An entry is added when a toggle starts, so the row changes at once. If the
/// write fails the entry is removed and the row reads from the data again,
/// which is the revert. After a write succeeds the entry stays until the live
/// data arrives, so the row never flickers back for a frame.
class PendingChecks extends Notifier<Map<String, PendingCheck>> {
  @override
  Map<String, PendingCheck> build() => const {};

  /// Starts a toggle. Returns false when one is already running for the day
  /// (a double tap must not write twice).
  bool begin(String key, bool desired) {
    if (state[key]?.inFlight ?? false) return false;
    state = {...state, key: PendingCheck(desired: desired, inFlight: true)};
    return true;
  }

  /// The write returned. [matchesData] says whether the live data already
  /// shows [desired], in which case the entry is dropped.
  void succeeded(String key, {required bool matchesData}) {
    final entry = state[key];
    if (entry == null) return;
    if (matchesData) {
      _remove(key);
    } else {
      state = {
        ...state,
        key: PendingCheck(desired: entry.desired, inFlight: false),
      };
    }
  }

  /// The write failed: show the data again.
  void failed(String key) => _remove(key);

  void _remove(String key) {
    if (!state.containsKey(key)) return;
    state = {...state}..remove(key);
  }

  /// Live data arrived: every finished entry has done its job. The screens
  /// that show habits call this when their data changes.
  void settle() {
    final keep = {
      for (final e in state.entries)
        if (e.value.inFlight) e.key: e.value,
    };
    if (keep.length != state.length) state = keep;
  }
}

final pendingChecksProvider =
    NotifierProvider<PendingChecks, Map<String, PendingCheck>>(
  PendingChecks.new,
);

/// Re-reads everything that shows [habitId]. Challenges have no stream of
/// their own, so the code that writes one calls this.
void refreshHabitViews(ProviderContainer container, String habitId) {
  container.invalidate(habitBoardProvider);
  container.invalidate(habitDetailProvider(habitId));
}

/// Whether the archived list is open (kept across a visit to a habit).
class ShowArchivedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final showArchivedHabitsProvider =
    NotifierProvider<ShowArchivedNotifier, bool>(ShowArchivedNotifier.new);
