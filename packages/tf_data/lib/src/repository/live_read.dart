/// A live query over several tables, for reads that are not one Drift select
/// (a join of a few queries, a snapshot).
///
/// Emits [read] once on listen and again after every write to any of
/// [tables]. Reads never overlap: a write that lands while one runs makes
/// exactly one more read after it. Cancelling the subscription stops at once
/// (an `async*` generator waiting on table updates would not), and an error in
/// [read] reaches the listener without ending the stream.
library;

import 'dart:async';

import 'package:drift/drift.dart';

import '../database.dart';

Stream<T> liveRead<T>(
  TaskFlowDatabase db,
  List<TableInfo<Table, Object?>> tables,
  Future<T> Function() read,
) {
  // ignore: close_sinks, closed by the listener cancelling (onCancel below).
  late final StreamController<T> controller;
  StreamSubscription<Set<TableUpdate>>? updates;
  var running = false;
  var again = false;

  Future<void> run() async {
    if (running) {
      again = true;
      return;
    }
    running = true;
    try {
      do {
        again = false;
        try {
          final value = await read();
          if (!controller.isClosed) controller.add(value);
        } on Object catch (error, stack) {
          if (!controller.isClosed) controller.addError(error, stack);
        }
      } while (again && !controller.isClosed);
    } finally {
      running = false;
    }
  }

  controller = StreamController<T>(
    onListen: () {
      updates = db
          .tableUpdates(TableUpdateQuery.onAllTables(tables))
          .listen((_) => unawaited(run()));
      unawaited(run());
    },
    onCancel: () async {
      await updates?.cancel();
      updates = null;
    },
  );
  return controller.stream;
}
