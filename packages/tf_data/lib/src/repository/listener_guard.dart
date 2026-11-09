/// A listener may fail; the write that raised it may not (P7 wiring).
///
/// The award pipeline, the automation runner and the activity log are called
/// from the repositories inside the writing transaction. Before this guard a
/// listener that threw rolled the person's write back: completing a task could
/// fail because a badge query did. Now every call to a listener runs in its
/// own nested transaction (a savepoint) and is caught:
///
/// * what the listener had written before it failed is undone, so no half-done
///   award or log line is left behind;
/// * the failure is recorded in a [ListenerFailureLog] (bounded, in memory,
///   with a stream) and reaches the app's `onFailure`;
/// * the write, and any outer transaction it is part of, carries on.
///
/// A save that really cannot be stored (a constraint, a full disk) still
/// fails: that is the repository's own write, not a listener's.
library;

import 'dart:async';

import 'package:tf_domain/tf_domain.dart';

import '../database.dart';

/// One listener call that threw.
final class ListenerFailure {
  const ListenerFailure({
    required this.source,
    required this.error,
    required this.stackTrace,
    required this.at,
  });

  /// What was running, for example `RpgAwarder.onTaskChanged`.
  final String source;
  final Object error;
  final StackTrace stackTrace;
  final DateTime at;

  @override
  String toString() => 'ListenerFailure($source: $error)';
}

/// The most recent failures, newest last.
final class ListenerFailureLog {
  ListenerFailureLog({this.capacity = 50, this.onFailure});

  final int capacity;

  /// Called for each failure, for example to print it in debug builds.
  final void Function(ListenerFailure failure)? onFailure;

  final List<ListenerFailure> _failures = [];
  final StreamController<ListenerFailure> _stream =
      StreamController<ListenerFailure>.broadcast();
  int _total = 0;

  /// The failures still held (at most [capacity]).
  List<ListenerFailure> get failures => List.unmodifiable(_failures);

  /// Failures since this log was made, including those no longer held.
  int get total => _total;

  Stream<ListenerFailure> get stream => _stream.stream;

  void record(ListenerFailure failure) {
    _total++;
    _failures.add(failure);
    while (_failures.length > capacity) {
      _failures.removeAt(0);
    }
    if (!_stream.isClosed) _stream.add(failure);
    try {
      onFailure?.call(failure);
    } on Object {
      // Reporting must never be the second failure.
    }
  }

  Future<void> dispose() => _stream.close();
}

/// Runs listener work so that its failure costs nothing.
final class ListenerGuard {
  ListenerGuard(this._db, {ListenerFailureLog? log})
      : log = log ?? ListenerFailureLog();

  final TaskFlowDatabase _db;
  final ListenerFailureLog log;

  /// Runs [body] in a nested transaction. Returns its result, or null after
  /// recording the failure (and undoing [body]'s writes) when it threw.
  Future<T?> attempt<T>(String source, Future<T> Function() body) async {
    try {
      return await _db.transaction(body);
    } on Object catch (e, st) {
      note(source, e, st);
      return null;
    }
  }

  /// [attempt] for work with no result.
  Future<void> run(String source, Future<void> Function() body) =>
      attempt<void>(source, body);

  /// Records a failure that was already survived (for example a badge fact
  /// that could not be measured while the award itself went through).
  void note(String source, Object error, StackTrace stackTrace) =>
      log.record(ListenerFailure(
        source: source,
        error: error,
        stackTrace: stackTrace,
        at: DateTime.now(),
      ));
}

/// Hooks of the repositories that are not about tasks into the award
/// pipeline (habits, focus sessions, key results). `RpgAwarder` implements it;
/// a repository given one calls it inside its own write, through a
/// [ListenerGuard], so a failing award never undoes the habit, the session or
/// the progress.
abstract interface class ProgressListener {
  /// A habit was ticked for [date] (a new tick, not a repeat).
  Future<void> onHabitCompleted(String habitId, LocalDate date);

  /// A habit tick for [date] was taken back.
  Future<void> onHabitUncompleted(String habitId, LocalDate date);

  /// A finished work phase of [workMinutes] was recorded.
  Future<void> onFocusLogged(String sessionId, int workMinutes);

  /// A recorded session was deleted.
  Future<void> onFocusRemoved(String sessionId);

  /// A key result moved forward; [stepId] names the step reached.
  Future<void> onKeyResultProgressed(String keyResultId, String stepId);
}
