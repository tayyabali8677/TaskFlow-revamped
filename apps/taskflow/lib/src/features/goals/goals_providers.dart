/// Live data and optimistic state of the Goals screen (S-29).
///
/// The board is recomputed whenever a goal, a key result or a link changes
/// (including a change that arrived from another device), so a key result edit
/// moves the progress it feeds without any screen refreshing by hand.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../wellness/wellbeing_providers.dart' show anyChange;
import 'goals_model.dart';

/// The quarter the screen shows; null means the current one. Lives in a
/// provider so leaving the screen and coming back finds the same quarter.
class QuarterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void goTo(String? quarter) => state = quarter;
}

final goalsQuarterProvider =
    NotifierProvider<QuarterNotifier, String?>(QuarterNotifier.new);

/// The current quarter, from today.
final currentQuarterProvider =
    Provider.autoDispose<String>((ref) => quarterOf(ref.watch(todayProvider)));

/// Resolves a link to a name, or null when its target is deleted.
Future<GoalLinkItem?> Function(GoalLinkRow link) _resolver(Ref ref) {
  final tasks = ref.watch(taskRepositoryProvider);
  final habits = ref.watch(habitRepositoryProvider);
  final projects = ref.watch(projectRepositoryProvider);
  return (link) async {
    switch (link.targetType) {
      case 'task':
        final t = await tasks.find(link.targetId);
        return t == null
            ? null
            : GoalLinkItem(
                type: 'task',
                id: t.id,
                name: t.title,
                done: t.status == TaskStatus.completed,
              );
      case 'habit':
        final h = await habits.find(link.targetId);
        return h == null
            ? null
            : GoalLinkItem(
                type: 'habit',
                id: h.id,
                name: h.name,
                done: h.archived,
              );
      case 'project':
        final p = await projects.find(link.targetId);
        return p == null
            ? null
            : GoalLinkItem(
                type: 'project',
                id: p.id,
                name: p.name,
                done: p.status == ProjectStatus.completed.dbValue,
              );
    }
    return null;
  };
}

/// The goals of one quarter, live.
final goalsBoardProvider =
    StreamProvider.autoDispose.family<GoalsBoard, String>((ref, quarter) {
  final repo = ref.watch(goalRepositoryProvider);
  final resolve = _resolver(ref);
  return anyChange([
    repo.watchList(),
    ref.watch(goalChangesProvider),
  ]).asyncMap((_) => GoalsBoard.load(repo, quarter, resolve));
});

/// One goal's card, live; null once the goal is deleted.
final goalCardProvider =
    StreamProvider.autoDispose.family<GoalCardModel?, String>((ref, id) {
  final repo = ref.watch(goalRepositoryProvider);
  final resolve = _resolver(ref);
  return anyChange([
    repo.watchList(),
    ref.watch(goalChangesProvider),
  ]).asyncMap((_) async {
    final goal = await repo.find(id);
    return goal == null ? null : GoalsBoard.loadCard(repo, goal, resolve);
  });
});

/// A candidate for the link picker.
final class LinkCandidate {
  const LinkCandidate(
      {required this.type, required this.id, required this.name});

  final String type;
  final String id;
  final String name;
}

/// Tasks, habits or projects matching [query] that are not yet linked to
/// [goalId], for the link picker. Tasks need a query; habits and projects list
/// in full and are filtered by it.
final linkCandidatesProvider = FutureProvider.autoDispose
    .family<List<LinkCandidate>, ({String goalId, String type, String query})>(
        (ref, key) async {
  // Re-run when the goal's links change: its card is recomputed on any change.
  ref.watch(goalCardProvider(key.goalId));
  final goals = ref.watch(goalRepositoryProvider);
  final linked = {
    for (final l in await goals.linksOf(key.goalId))
      if (l.targetType == key.type) l.targetId,
  };
  final q = key.query.trim().toLowerCase();
  bool matches(String name) => q.isEmpty || name.toLowerCase().contains(q);
  switch (key.type) {
    case 'task':
      if (q.isEmpty) return const [];
      final rows = await ref.watch(taskRepositoryProvider).search(key.query);
      return [
        for (final t in rows)
          if (!linked.contains(t.id))
            LinkCandidate(type: 'task', id: t.id, name: t.title),
      ];
    case 'habit':
      final rows = await ref.watch(habitRepositoryProvider).list();
      return [
        for (final h in rows)
          if (!linked.contains(h.id) && matches(h.name))
            LinkCandidate(type: 'habit', id: h.id, name: h.name),
      ];
    default:
      final rows = await ref.watch(projectRepositoryProvider).watchAll().first;
      return [
        for (final p in rows)
          if (!linked.contains(p.id) && matches(p.name))
            LinkCandidate(type: 'project', id: p.id, name: p.name),
      ];
  }
});

// ── the weekly check-in ─────────────────────────────────────────────────

const String _checkInKey = 'goals.lastCheckIn';

/// The Monday of the week of the last weekly check-in, kept on this device (a
/// reminder, not data: it is never synced). Null when there was none.
class CheckInNotifier extends AsyncNotifier<LocalDate?> {
  @override
  Future<LocalDate?> build() async {
    final prefs = await ref.watch(preferenceStoreProvider.future);
    final raw = await prefs.get(_checkInKey);
    return raw == null ? null : LocalDate.tryParse(raw);
  }

  /// Records a check-in on [day].
  Future<void> done(LocalDate day) async {
    final prefs = await ref.read(preferenceStoreProvider.future);
    await prefs.set(_checkInKey, day.toString());
    state = AsyncData(day);
  }
}

final goalCheckInProvider =
    AsyncNotifierProvider<CheckInNotifier, LocalDate?>(CheckInNotifier.new);

// ── optimistic key result values ────────────────────────────────────────

/// A value the screen shows before its write has finished.
final class PendingKeyResult {
  const PendingKeyResult({required this.value, required this.inFlight});

  final double value;
  final int inFlight;
}

/// Optimistic key result values (a failed write reverts visibly), keyed by key
/// result id. Same rules as the routine and water counters: a tap shows the
/// new value at once, a failure removes the entry so the card reads from the
/// data again, a success keeps the entry until live data arrives.
class PendingKeyResults extends Notifier<Map<String, PendingKeyResult>> {
  @override
  Map<String, PendingKeyResult> build() => const {};

  void begin(String id, double value) {
    final inFlight = (state[id]?.inFlight ?? 0) + 1;
    state = {...state, id: PendingKeyResult(value: value, inFlight: inFlight)};
  }

  void succeeded(String id) {
    final e = state[id];
    if (e == null) return;
    state = {
      ...state,
      id: PendingKeyResult(
        value: e.value,
        inFlight: e.inFlight > 0 ? e.inFlight - 1 : 0,
      ),
    };
  }

  void failed(String id) {
    if (!state.containsKey(id)) return;
    state = {...state}..remove(id);
  }

  void settle() {
    final keep = {
      for (final e in state.entries)
        if (e.value.inFlight > 0) e.key: e.value,
    };
    if (keep.length != state.length) state = keep;
  }
}

final pendingKeyResultsProvider =
    NotifierProvider<PendingKeyResults, Map<String, PendingKeyResult>>(
  PendingKeyResults.new,
);

/// Which cards have their key results open on a phone (they start collapsed).
class ExpandedGoalsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) =>
      state = state.contains(id) ? ({...state}..remove(id)) : {...state, id};
}

final expandedGoalsProvider =
    NotifierProvider<ExpandedGoalsNotifier, Set<String>>(
  ExpandedGoalsNotifier.new,
);
