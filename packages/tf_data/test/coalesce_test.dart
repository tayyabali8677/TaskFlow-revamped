import 'dart:async';

import 'package:test/test.dart';
import 'package:tf_data/tf_data.dart';

/// Manually driven timers: nothing fires until the test says so.
final class FakeTimers {
  final List<_Fake> _pending = [];

  Timer call(Duration d, void Function() fire) {
    final t = _Fake(fire);
    _pending.add(t);
    return t;
  }

  /// Fires the oldest live timer (one window elapsing).
  void elapse() {
    _pending.removeWhere((t) => !t.isActive);
    if (_pending.isEmpty) return;
    _pending.removeAt(0).run();
  }
}

final class _Fake implements Timer {
  _Fake(this._fire);
  final void Function() _fire;
  bool _active = true;
  void run() {
    _active = false;
    _fire();
  }

  @override
  void cancel() => _active = false;
  @override
  bool get isActive => _active;
  @override
  int get tick => 0;
}

void main() {
  test('rapid events emit at most twice and end on the latest value', () async {
    final timers = FakeTimers();
    final source = StreamController<int>();
    final seen = <int>[];
    final sub = source.stream
        .coalesce(const Duration(milliseconds: 50), timer: timers.call)
        .listen(seen.add);

    for (var i = 1; i <= 20; i++) {
      source.add(i);
    }
    await pumpEventQueue();
    expect(seen, [1], reason: 'leading edge only until the window ends');
    timers.elapse();
    await pumpEventQueue();
    expect(seen, [1, 20]);
    timers.elapse();
    await pumpEventQueue();
    expect(seen, [1, 20], reason: 'nothing pending, nothing emitted');

    source.add(21);
    await pumpEventQueue();
    expect(seen, [1, 20, 21], reason: 'a quiet stream emits immediately');
    await sub.cancel();
    await source.close();
  });

  test('done flushes the pending value; errors pass through', () async {
    final timers = FakeTimers();
    final source = StreamController<int>();
    final seen = <Object>[];
    final done = Completer<void>();
    source.stream
        .coalesce(const Duration(milliseconds: 50), timer: timers.call)
        .listen(seen.add, onError: seen.add, onDone: done.complete);
    source
      ..add(1)
      ..add(2)
      ..addError('bad');
    await source.close();
    timers.elapse();
    await done.future;
    expect(seen, contains('bad'));
    expect(seen.whereType<int>().last, 2);
  });

  test('zero window is a pass-through', () async {
    final s = Stream.fromIterable([1, 2, 3]);
    expect(await s.coalesce(Duration.zero).toList(), [1, 2, 3]);
  });
}
