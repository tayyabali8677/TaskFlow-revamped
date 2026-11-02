/// Live data and optimistic state of the routine screens (S-39).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/life_providers.dart';
import '../../di/providers.dart';
import 'routine_model.dart';

/// The day the Routine screen shows. Lives in a provider so leaving the
/// screen and coming back finds the same day; null means today.
class RoutineDateNotifier extends Notifier<LocalDate?> {
  @override
  LocalDate? build() => null;

  void goTo(LocalDate? date) => state = date;
}

final routineDateProvider =
    NotifierProvider<RoutineDateNotifier, LocalDate?>(RoutineDateNotifier.new);

/// The routine of [date], live. Rebuilds when an item or a value changes.
final routineBoardProvider =
    StreamProvider.autoDispose.family<RoutineBoard, LocalDate>((ref, date) {
  final repo = ref.watch(routineRepositoryProvider);
  final today = ref.watch(todayProvider);
  return repo
      .watchDay(date)
      .asyncMap((_) => RoutineBoard.load(repo, date, today));
});

/// A value the screen shows before its write has finished.
final class PendingRoutineValue {
  const PendingRoutineValue({required this.value, required this.inFlight});

  final int value;

  /// How many writes for this item and day have not returned.
  final int inFlight;
}

/// The key of one item-day in [PendingRoutine].
String routineKey(String itemId, LocalDate date) => '$itemId|$date';

/// Optimistic values (SI S-39: a failed increment reverts visibly).
///
/// A tap sets the value the screen shows at once. A failed write removes the
/// entry, so the row reads from the data again, which is the revert. A
/// successful one keeps the entry until live data arrives, so the row never
/// flickers back for a frame.
class PendingRoutine extends Notifier<Map<String, PendingRoutineValue>> {
  @override
  Map<String, PendingRoutineValue> build() => const {};

  void begin(String key, int value) {
    final inFlight = (state[key]?.inFlight ?? 0) + 1;
    state = {
      ...state,
      key: PendingRoutineValue(value: value, inFlight: inFlight),
    };
  }

  void succeeded(String key) {
    final e = state[key];
    if (e == null) return;
    state = {
      ...state,
      key: PendingRoutineValue(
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

final pendingRoutineProvider =
    NotifierProvider<PendingRoutine, Map<String, PendingRoutineValue>>(
  PendingRoutine.new,
);

/// Whether the archived list is open.
class ShowArchivedRoutineNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final showArchivedRoutineProvider =
    NotifierProvider<ShowArchivedRoutineNotifier, bool>(
  ShowArchivedRoutineNotifier.new,
);

/// Whether the history strips show on a phone (wide layouts always show them).
class ShowRoutineHistoryNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final showRoutineHistoryProvider =
    NotifierProvider<ShowRoutineHistoryNotifier, bool>(
  ShowRoutineHistoryNotifier.new,
);
