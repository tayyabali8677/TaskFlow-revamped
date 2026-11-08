/// When sync runs (P2 design D11): on start, when the app comes back, a few
/// seconds after the user's last local write, and every few minutes while the
/// app is open. There is no background service in P2.
///
/// A scheduler that is not enabled owns no timer and no subscription, so a
/// device that never set sync up does no sync work at all.
library;

import 'dart:async';

/// Decides when to call [runSync] and [runMaintenance]. Plain Dart, timers
/// only, so tests drive it with a fake clock.
final class SyncScheduler {
  SyncScheduler({
    required this.runSync,
    required this.runMaintenance,
    required this.localWrites,
    this.debounce = const Duration(seconds: 3),
    this.every = const Duration(minutes: 5),
    this.maintenanceEvery = const Duration(hours: 1),
    this.startupDelay = const Duration(seconds: 2),
  });

  /// One sync round. Must not throw.
  final Future<void> Function() runSync;

  /// The daily job; cheap when nothing is due. Must not throw.
  final Future<void> Function() runMaintenance;

  /// Emits the number of changes waiting to be published, each time it
  /// changes. Only listened to while enabled.
  final Stream<int> Function() localWrites;

  final Duration debounce;
  final Duration every;
  final Duration maintenanceEvery;
  final Duration startupDelay;

  bool _enabled = false;
  bool _running = false;
  bool _again = false;
  StreamSubscription<int>? _writes;
  Timer? _debounce;
  Timer? _startup;
  Timer? _periodic;
  Timer? _maintenance;

  bool get enabled => _enabled;

  /// Whether a timer or subscription is alive (tests assert it is not, when
  /// sync is not set up).
  bool get hasWork =>
      _writes != null ||
      _debounce != null ||
      _startup != null ||
      _periodic != null ||
      _maintenance != null;

  /// Turns scheduling on (sync is set up) or off.
  void setEnabled(bool on) {
    if (on == _enabled) return;
    _enabled = on;
    if (!on) {
      _stop();
      return;
    }
    _writes = localWrites().listen((waiting) {
      if (waiting > 0) _later();
    });
    _periodic = Timer.periodic(every, (_) => unawaited(_round()));
    _maintenance = Timer.periodic(
      maintenanceEvery,
      (_) => unawaited(_maintain()),
    );
    _startup = Timer(startupDelay, () {
      _startup = null;
      unawaited(_round().then((_) => _maintain()));
    });
  }

  /// The app came back to the foreground.
  void onResume() {
    if (_enabled) unawaited(_round());
  }

  void _later() {
    _debounce?.cancel();
    _debounce = Timer(debounce, () {
      _debounce = null;
      unawaited(_round());
    });
  }

  Future<void> _round() async {
    if (!_enabled) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    try {
      await runSync();
    } finally {
      _running = false;
      if (_again && _enabled) {
        _again = false;
        _later();
      }
    }
  }

  Future<void> _maintain() async {
    if (!_enabled || _running) return;
    _running = true;
    try {
      await runMaintenance();
    } finally {
      _running = false;
      // A sync asked for while maintenance held the scheduler is not dropped.
      if (_again && _enabled) {
        _again = false;
        _later();
      }
    }
  }

  void _stop() {
    unawaited(_writes?.cancel());
    _writes = null;
    _debounce?.cancel();
    _debounce = null;
    _startup?.cancel();
    _startup = null;
    _periodic?.cancel();
    _periodic = null;
    _maintenance?.cancel();
    _maintenance = null;
    _again = false;
  }

  void dispose() {
    _enabled = false;
    _stop();
  }
}
