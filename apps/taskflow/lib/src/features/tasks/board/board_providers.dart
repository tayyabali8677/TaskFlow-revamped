/// The closed tasks behind the board's Done and Cancelled columns.
///
/// The Tasks list shows open tasks only, so its stream cannot fill those two
/// columns. They come from their own live query: closed tasks of the last
/// [boardClosedDays] days that pass the same filters as the list (search,
/// project, tag, priority, status). The smart view does not narrow them: a
/// finished task belongs to the board whichever tab it was open under.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../../di/providers.dart';
import '../../people/people_providers.dart';
import '../task_list_state.dart';
import 'board_model.dart';

final _closedStream = StreamProvider.autoDispose
    .family<List<TaskRow>, ({TaskFilter filter, int sinceMillis})>(
  (ref, key) => ref
      .watch(taskRepositoryProvider)
      .watchRecentlyClosed(sinceMillis: key.sinceMillis, filter: key.filter),
);

final boardClosedTasksProvider =
    Provider.autoDispose<AsyncValue<List<TaskRow>>>((ref) {
  final filters = ref.watch(taskListFiltersProvider);
  final today = ref.watch(todayProvider);
  // Local midnight, so the window only moves once a day (and the family key
  // stays stable between rebuilds).
  final since = today.addDays(-boardClosedDays);
  final sinceMillis =
      DateTime(since.year, since.month, since.day).millisecondsSinceEpoch;
  final closed = ref.watch(
    _closedStream((
      filter: filters.toRepositoryFilter(),
      sinceMillis: sinceMillis,
    )),
  );
  // The person filter narrows the closed columns too (P7-T07).
  final person = ref.watch(peopleFilterProvider).assigneeId;
  if (person == null) return closed;
  return closed.whenData(
    (rows) => [
      for (final r in rows)
        if (r.assigneeId == person) r,
    ],
  );
});
