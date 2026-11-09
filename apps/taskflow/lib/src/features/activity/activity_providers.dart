/// State of the activity log screen (S-78): the filters, the entries of the
/// chosen range with which referenced rows still exist, and the grouped view.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../core/live/live_query.dart';
import '../../di/automation_providers.dart';
import '../../di/providers.dart';
import '../../di/rpg_providers.dart' show activityRepositoryProvider;
import '../analytics/analytics_providers.dart' show mapAsync;

/// How far back the screen reads. The log only grows, so the screen reads a
/// range and never the whole table unless asked.
enum ActivityRange {
  week(7),
  month(30),
  quarter(90),
  all(null);

  const ActivityRange(this.days);

  /// Null for everything.
  final int? days;
}

/// The most entries one read returns; the screen says when it was reached.
const int activityReadLimit = 2000;

final class ActivityFilter {
  const ActivityFilter({
    this.actions = const {},
    this.types = const {},
    this.search = '',
    this.range = ActivityRange.month,
  });

  final Set<ActivityAction> actions;
  final Set<String> types;
  final String search;
  final ActivityRange range;

  bool get isFiltered =>
      actions.isNotEmpty || types.isNotEmpty || search.trim().isNotEmpty;

  ActivityFilter copyWith({
    Set<ActivityAction>? actions,
    Set<String>? types,
    String? search,
    ActivityRange? range,
  }) =>
      ActivityFilter(
        actions: actions ?? this.actions,
        types: types ?? this.types,
        search: search ?? this.search,
        range: range ?? this.range,
      );
}

class ActivityFilterNotifier extends Notifier<ActivityFilter> {
  @override
  ActivityFilter build() => const ActivityFilter();

  void toggleAction(ActivityAction a) => state = state.copyWith(
        actions: {
          for (final x in ActivityAction.values)
            if (x == a ? !state.actions.contains(a) : state.actions.contains(x))
              x,
        },
      );

  void toggleType(String type) {
    final next = {...state.types};
    if (!next.remove(type)) next.add(type);
    state = state.copyWith(types: next);
  }

  void setSearch(String value) => state = state.copyWith(search: value);

  void setRange(ActivityRange range) => state = state.copyWith(range: range);

  /// Clears the action, type and search filters; the range stays.
  void clearFilters() => state = ActivityFilter(range: state.range);
}

final activityFilterProvider =
    NotifierProvider<ActivityFilterNotifier, ActivityFilter>(
  ActivityFilterNotifier.new,
);

/// The entries of the range and, per entity type, which ids still exist.
final class ActivityData {
  const ActivityData({required this.entries, required this.existing});

  final List<ActivityLogEntry> entries;
  final Map<String, Set<String>> existing;

  /// Whether the read stopped at [activityReadLimit].
  bool get truncated => entries.length >= activityReadLimit;

  bool exists(ActivityLogEntry e) =>
      existing[e.entityType]?.contains(e.entityId) ?? false;

  /// Whether this version can tell if an entry's row still exists (it cannot
  /// for a type it has no table for, and then says nothing either way).
  bool canTell(ActivityLogEntry e) => existing.containsKey(e.entityType);
}

final activityDataProvider = StreamProvider.autoDispose<ActivityData>((ref) {
  final repo = ref.watch(activityRepositoryProvider);
  final range = ref.watch(activityFilterProvider.select((f) => f.range));
  final today = ref.watch(todayProvider);
  final days = range.days;
  final from = days == null ? null : today.addDays(1 - days);
  return liveQuery(ref.watch(activityChangesProvider), () async {
    final entries =
        await repo.entriesBetween(from: from, limit: activityReadLimit);
    final ids = <String, Set<String>>{};
    for (final e in entries) {
      (ids[e.entityType] ??= {}).add(e.entityId);
    }
    final existing = <String, Set<String>>{};
    for (final t in ids.entries) {
      final found = await repo.existing(t.key, t.value);
      if (found != null) existing[t.key] = found;
    }
    return ActivityData(entries: entries, existing: existing);
  });
});

/// The grouped, filtered view the list shows.
final class ActivityView {
  const ActivityView({
    required this.data,
    required this.days,
    required this.total,
    required this.byAction,
    required this.types,
  });

  final ActivityData data;
  final List<ActivityDay> days;

  /// Entries after the filters.
  final int total;

  /// Counts by action over the entries that match the search and type filters
  /// (so a chip's number is what turning it on would show).
  final Map<ActivityAction, int> byAction;

  /// Every entity type present in the range, for the type chips.
  final List<String> types;
}

final activityViewProvider = Provider.autoDispose<AsyncValue<ActivityView>>((
  ref,
) {
  final filter = ref.watch(activityFilterProvider);
  return mapAsync<ActivityData, ActivityView>(
    ref.watch(activityDataProvider),
    (data) {
      final days = groupActivityByDay(
        data.entries,
        actions: filter.actions,
        entityTypes: filter.types,
        search: filter.search,
      );
      final scoped = groupActivityByDay(
        data.entries,
        entityTypes: filter.types,
        search: filter.search,
      ).expand((d) => d.entries);
      final byAction = <ActivityAction, int>{
        for (final a in ActivityAction.values) a: 0,
      };
      for (final e in scoped) {
        byAction[e.action] = byAction[e.action]! + 1;
      }
      final types = {for (final e in data.entries) e.entityType}.toList()
        ..sort();
      return ActivityView(
        data: data,
        days: days,
        total: days.fold<int>(0, (a, d) => a + d.entries.length),
        byAction: byAction,
        types: types,
      );
    },
  );
});
