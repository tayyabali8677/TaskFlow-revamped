/// A query that re-runs whenever the tables it reads change.
///
/// Drift's `tableUpdates` only says "something changed"; the repositories of
/// the P7 extensions answer with futures. [liveQuery] joins the two: it
/// emits once at the start and again after every change. A change that
/// arrives while a load runs makes exactly one more load follow it, so a
/// burst of writes (a bulk move touches many rows) is not one reload each.
///
/// A failing load is delivered as an error event and the stream keeps going,
/// so a later change can recover; a screen that already has data keeps
/// showing it (see `ErrorBoundary`).
library;

import 'dart:async';

/// Emits `load()` now and after each event of [changes].
Stream<T> liveQuery<T>(
  Stream<void> changes,
  Future<T> Function() load, {
  Duration coalesce = Duration.zero,
}) {
  // The listener cancelling ends the controller's stream; nothing else holds it.
  // ignore: close_sinks
  late StreamController<T> controller;
  StreamSubscription<void>? sub;
  Timer? timer;
  var running = false;
  var again = false;
  var closed = false;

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
          final value = await load();
          if (!closed) controller.add(value);
        } on Object catch (error, stack) {
          if (!closed) controller.addError(error, stack);
        }
      } while (again && !closed);
    } finally {
      running = false;
    }
  }

  controller = StreamController<T>(
    onListen: () {
      sub = changes.listen((_) {
        if (coalesce == Duration.zero) {
          unawaited(run());
          return;
        }
        timer?.cancel();
        timer = Timer(coalesce, run);
      });
      unawaited(run());
    },
    onCancel: () async {
      closed = true;
      timer?.cancel();
      await sub?.cancel();
    },
  );
  return controller.stream;
}
