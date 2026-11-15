/// Live data of the logbook (S-14): the newest completed tasks, a page at a
/// time. A 10,000-task history is never read whole; the list asks for more
/// when the person scrolls to its end.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/providers.dart';
import 'logbook_model.dart';

/// How many completed tasks the first read holds, and what each "more" adds.
const int logbookPageSize = 200;

/// How many completed tasks the logbook asks for now.
final class LogbookLimit extends Notifier<int> {
  @override
  int build() => logbookPageSize;

  void more() => state += logbookPageSize;
}

final logbookLimitProvider =
    NotifierProvider.autoDispose<LogbookLimit, int>(LogbookLimit.new);

/// The completed tasks, newest first, live.
final logbookRowsProvider = StreamProvider.autoDispose<List<TaskRow>>((ref) {
  final limit = ref.watch(logbookLimitProvider);
  return ref
      .watch(taskRepositoryProvider)
      .watchCompletedNewestFirst(limit: limit);
});

/// The rows grouped under local days.
final logbookProvider = Provider.autoDispose<AsyncValue<LogbookData>>((ref) {
  return ref.watch(logbookRowsProvider).whenData(buildLogbook);
});

/// True while the last read filled the limit, so an older page may exist.
final logbookHasMoreProvider = Provider.autoDispose<bool>((ref) {
  final rows = ref.watch(logbookRowsProvider).value;
  return rows != null && rows.length >= ref.watch(logbookLimitProvider);
});
