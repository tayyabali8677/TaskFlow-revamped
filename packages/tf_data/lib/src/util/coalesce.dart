/// Rate limiting for live queries.
///
/// Every write to `tasks` re-runs every active query that reads it, so a burst
/// of writes (bulk edit, import, drag-reorder restamping rows) multiplies. A
/// coalesced stream emits the first event at once (the UI never waits to see a
/// first value) and then at most one event per [window], always ending with the
/// latest value, so the final state is never lost.
library;

import 'dart:async';

/// Creates a one-shot timer; injectable so tests run on fake time.
typedef TimerFactory = Timer Function(Duration d, void Function() fire);

extension CoalesceStream<T> on Stream<T> {
  /// Leading-edge emit, then trailing-edge emit of the newest pending event
  /// per [window]. A zero [window] returns the stream unchanged. Errors pass
  /// straight through; on done, a pending event is flushed first.
  Stream<T> coalesce(Duration window, {TimerFactory timer = Timer.new}) {
    if (window <= Duration.zero) return this;
    late StreamController<T> controller;
    StreamSubscription<T>? sub;
    Timer? active;
    var hasPending = false;
    T? pending;
    var done = false;

    void startWindow() {
      active = timer(window, () {
        if (hasPending) {
          final value = pending as T;
          hasPending = false;
          pending = null;
          controller.add(value);
          startWindow();
        } else {
          active = null;
          if (done) controller.close();
        }
      });
    }

    controller = StreamController<T>(
      onListen: () {
        sub = listen(
          (event) {
            if (active == null) {
              controller.add(event);
              startWindow();
            } else {
              pending = event;
              hasPending = true;
            }
          },
          onError: controller.addError,
          onDone: () {
            done = true;
            if (hasPending) {
              final value = pending as T;
              hasPending = false;
              controller.add(value);
            }
            if (active == null) controller.close();
          },
        );
      },
      onPause: () => sub?.pause(),
      onResume: () => sub?.resume(),
      onCancel: () {
        active?.cancel();
        active = null;
        return sub?.cancel();
      },
    );
    return controller.stream;
  }
}
