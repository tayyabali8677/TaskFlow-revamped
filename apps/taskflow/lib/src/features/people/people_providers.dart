/// Live people (assignees), their task counts and vote counts (P7-T07).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../core/live/live_query.dart';
import '../../di/p7_providers.dart';

/// The people list with how many tasks each has.
final class PeopleList {
  const PeopleList(this.people, this.taskCounts);

  final List<AssigneeRow> people;
  final Map<String, int> taskCounts;

  AssigneeRow? byId(String? id) {
    if (id == null) return null;
    for (final p in people) {
      if (p.id == id) return p;
    }
    return null;
  }

  static const empty = PeopleList([], {});
}

final peopleProvider = StreamProvider.autoDispose<PeopleList>((ref) {
  final repo = ref.watch(assigneeRepositoryProvider);
  return liveQuery(ref.watch(assigneeChangesProvider), () async {
    return PeopleList(await repo.list(), await repo.taskCounts());
  });
});

/// Vote counts of every task that has any (derived, never stored).
final voteCountsProvider = StreamProvider.autoDispose<Map<String, int>>((ref) {
  final repo = ref.watch(voteRepositoryProvider);
  return liveQuery(ref.watch(voteChangesProvider), repo.counts);
});

/// A task's votes and whether this device has voted.
typedef TaskVotes = ({int count, bool mine});

final taskVotesProvider =
    StreamProvider.autoDispose.family<TaskVotes, String>((ref, taskId) {
  final repo = ref.watch(voteRepositoryProvider);
  return liveQuery(ref.watch(voteChangesProvider), () async {
    return (
      count: await repo.countFor(taskId),
      mine: await repo.hasVoted(taskId)
    );
  });
});

/// Session filter of the Tasks workspace: only tasks given to this person
/// (null: everyone), and whether the most voted come first.
final class PeopleFilter {
  const PeopleFilter({this.assigneeId, this.byVotes = false});

  final String? assigneeId;
  final bool byVotes;

  bool get isActive => assigneeId != null || byVotes;

  PeopleFilter copyWith({
    Object? assigneeId = _keep,
    bool? byVotes,
  }) =>
      PeopleFilter(
        assigneeId: identical(assigneeId, _keep)
            ? this.assigneeId
            : assigneeId as String?,
        byVotes: byVotes ?? this.byVotes,
      );

  static const Object _keep = Object();

  @override
  bool operator ==(Object other) =>
      other is PeopleFilter &&
      other.assigneeId == assigneeId &&
      other.byVotes == byVotes;

  @override
  int get hashCode => Object.hash(assigneeId, byVotes);
}

class PeopleFilterNotifier extends Notifier<PeopleFilter> {
  @override
  PeopleFilter build() => const PeopleFilter();

  void set(PeopleFilter value) => state = value;
}

final peopleFilterProvider =
    NotifierProvider<PeopleFilterNotifier, PeopleFilter>(
  PeopleFilterNotifier.new,
);
