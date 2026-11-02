/// Live data of the daily rituals (S-05).
///
/// The ritual rows are watched, so the hub's "done today" marks and an open
/// flow follow what is stored. Each step's task data has its own provider; a
/// step whose provider fails falls back to manual input (SI S-05 Error) and
/// never blocks the others.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/data_providers.dart';
import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../../router/app_routes.dart';
import '../review/review_model.dart';

/// The two daily kinds, as stored.
String kindKey(RitualKind kind) => switch (kind) {
      RitualKind.morning => 'morning',
      RitualKind.evening => 'evening',
      RitualKind.weekly => throw ArgumentError('the weekly ritual is a review'),
    };

/// Which flow the hub shows. Kept so leaving and coming back finds the same
/// one; null means "pick by the time of day".
class RitualKindNotifier extends Notifier<RitualKind?> {
  @override
  RitualKind? build() => null;

  void choose(RitualKind? kind) => state = kind;
}

final ritualKindProvider =
    NotifierProvider<RitualKindNotifier, RitualKind?>(RitualKindNotifier.new);

/// The flow to open when none was chosen: the morning one until mid-afternoon,
/// the evening one after.
RitualKind defaultKind(DateTime now) =>
    now.hour < 15 ? RitualKind.morning : RitualKind.evening;

/// A daily ritual of ([kind], [date]) as stored, live; null until started.
final ritualRowProvider = StreamProvider.autoDispose
    .family<RitualLogRow?, ({String kind, LocalDate date})>(
  (ref, key) => ref.watch(ritualRepositoryProvider).watch(key.kind, key.date),
);

/// What the person did yesterday, for the morning's first step.
final class YesterdayOutcome {
  const YesterdayOutcome({required this.completed, required this.unfinished});

  final List<TaskRow> completed;

  /// Dated yesterday and still open.
  final List<TaskRow> unfinished;

  bool get isEmpty => completed.isEmpty && unfinished.isEmpty;
}

final yesterdayOutcomeProvider =
    FutureProvider.autoDispose.family<YesterdayOutcome, LocalDate>(
  (ref, today) async {
    final tasks = ref.watch(taskRepositoryProvider);
    final y = today.addDays(-1);
    return YesterdayOutcome(
      completed: await tasks.listCompletedBetween(
        fromMillis: startOfDayMillis(y),
        toMillis: startOfDayMillis(today),
      ),
      unfinished: await tasks.listOpenWithDateIn(from: y, to: y),
    );
  },
);

/// Open tasks that could be the day's Top 3: due or scheduled today, or
/// earlier.
final topCandidatesProvider =
    FutureProvider.autoDispose.family<List<TaskRow>, LocalDate>(
  (ref, today) =>
      ref.watch(taskRepositoryProvider).listOpenWithDateIn(to: today),
);

/// Completed on [today], for the evening's wins.
final completedTodayProvider =
    FutureProvider.autoDispose.family<List<TaskRow>, LocalDate>(
  (ref, today) => ref.watch(taskRepositoryProvider).listCompletedBetween(
        fromMillis: startOfDayMillis(today),
        toMillis: startOfDayMillis(today.addDays(1)),
      ),
);

/// Open tasks dated [today]: what is unfinished in the evening.
final unfinishedTodayProvider =
    FutureProvider.autoDispose.family<List<TaskRow>, LocalDate>(
  (ref, today) => ref
      .watch(taskRepositoryProvider)
      .listOpenWithDateIn(from: today, to: today),
);

/// Tasks by id, in the order given; a task that is gone is simply absent.
/// The key is the ids joined by a comma (ids never contain one).
final tasksByIdsProvider = FutureProvider.autoDispose
    .family<List<TaskRow>, String>((ref, joined) async {
  final tasks = ref.watch(taskRepositoryProvider);
  final out = <TaskRow>[];
  for (final id in joined.split(',')) {
    if (id.isEmpty) continue;
    final t = await tasks.find(id);
    if (t != null) out.add(t);
  }
  return out;
});

/// Whether the one-time explainer of [kind] was already seen on this device.
final ritualExplainedProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, kind) async {
  final store = await ref.watch(preferenceStoreProvider.future);
  return await store.get(explainedKey(kind)) == '1';
});

String explainedKey(String kind) => 'ritual.explained.$kind';

/// Remembers that the explainer of [kind] was seen.
Future<void> markExplained(WidgetRef ref, String kind) async {
  final store = await ref.read(preferenceStoreProvider.future);
  await store.set(explainedKey(kind), '1');
  ref.invalidate(ritualExplainedProvider(kind));
}
