/// Virtual time for the simulator: one global timeline, and per-device wall
/// clocks that may be skewed, drifting, frozen or jumped backwards.
library;

/// The simulation's true time, in milliseconds. Only the world advances it.
final class SimTime {
  SimTime([this.nowMs = simEpochMs]);

  /// A fixed start so runs do not depend on the real date.
  static const int simEpochMs = 1790000000000;

  int nowMs;

  void advance(int ms) {
    if (ms < 0) throw ArgumentError.value(ms, 'ms', 'time only moves forward');
    nowMs += ms;
  }
}

/// One device's idea of the wall clock.
final class SimClock {
  SimClock(this.time, {this.offsetMs = 0, this.driftPpm = 0})
      : _origin = time.nowMs;

  final SimTime time;
  int _origin;

  /// Constant error against true time.
  int offsetMs;

  /// Gain in parts per million (positive runs fast).
  int driftPpm;

  int? _frozenAt;

  /// The wall clock reading right now.
  int now() {
    final f = _frozenAt;
    if (f != null) return f;
    final elapsed = time.nowMs - _origin;
    return time.nowMs + offsetMs + (elapsed * driftPpm) ~/ 1000000;
  }

  /// Stops the clock at its current reading.
  void freeze() => _frozenAt ??= now();

  void unfreeze() {
    final f = _frozenAt;
    if (f == null) return;
    // Resume from where it stopped, so unfreezing looks like a backward step
    // against true time, which is what a stuck clock does to a device.
    offsetMs =
        f - time.nowMs - (((time.nowMs - _origin) * driftPpm) ~/ 1000000);
    _frozenAt = null;
  }

  /// Sets the clock right again: true time, no drift, running. What a user
  /// does when the phone's date was wrong.
  void setRight() {
    _frozenAt = null;
    offsetMs = 0;
    driftPpm = 0;
    _origin = time.nowMs;
  }

  /// Steps the reading by [deltaMs]; negative is a clock set backwards.
  void jump(int deltaMs) {
    if (_frozenAt != null) {
      _frozenAt = _frozenAt! + deltaMs;
    } else {
      offsetMs += deltaMs;
    }
  }
}
