/// When to reconcile (P1-T20): app start, resume, after writes (debounced),
/// at local midnight, and when the clock or time zone changes.
///
/// Reboot is not handled here: the platform's boot receiver re-registers the
/// OS alarms (docs/spikes/P0-android-notification.md), and the next launch
/// heals anything it missed because the reconciler compares with
/// `pendingIds()`.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

final class ReminderTriggers with WidgetsBindingObserver {
  ReminderTriggers({
    required this.reconcile,
    required this.changes,
    required this.now,
    this.debounce = const Duration(milliseconds: 500),
    this.tick = const Duration(minutes: 1),
    this.clockJump = const Duration(minutes: 2),
  });

  /// Runs one reconcile pass (`ReminderReconciler.reconcile`).
  final Future<void> Function() reconcile;

  /// Emits after any task, reminder, rule or override write.
  final Stream<void> changes;
  final DateTime Function() now;
  final Duration debounce;

  /// How often the clock and zone are compared with what was seen last.
  final Duration tick;

  /// A wall-clock difference from the expected time larger than this counts
  /// as the user (or the network) changing the clock.
  final Duration clockJump;

  StreamSubscription<void>? _changes;
  Timer? _debounce;
  Timer? _midnight;
  Timer? _ticker;
  DateTime? _lastTick;
  String? _zone;
  bool _started = false;
  bool _disposed = false;

  /// Starts watching and reconciles once now.
  void start() {
    if (_started || _disposed) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    _changes = changes.listen((_) => _schedule());
    _remember();
    _armMidnight();
    _ticker = Timer.periodic(tick, (_) => _checkClock());
    unawaited(reconcile());
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(debounce, () => unawaited(reconcile()));
  }

  void _remember() {
    final t = now();
    _lastTick = t;
    _zone = '${t.timeZoneName}|${t.timeZoneOffset.inMinutes}';
  }

  void _armMidnight() {
    _midnight?.cancel();
    final t = now();
    final next = DateTime(t.year, t.month, t.day + 1);
    // A second past midnight, so "today" has certainly rolled over.
    _midnight = Timer(next.difference(t) + const Duration(seconds: 1), () {
      _armMidnight();
      unawaited(reconcile());
    });
  }

  /// Compares the clock with the last look. Public for tests.
  void _checkClock() {
    final t = now();
    final expected = _lastTick?.add(tick);
    final zone = '${t.timeZoneName}|${t.timeZoneOffset.inMinutes}';
    final jumped = expected != null && t.difference(expected).abs() > clockJump;
    final zoneChanged = _zone != null && zone != _zone;
    _remember();
    if (jumped || zoneChanged) {
      _armMidnight();
      unawaited(reconcile());
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkClock();
      _armMidnight();
      unawaited(reconcile());
    }
  }

  void dispose() {
    _disposed = true;
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_changes?.cancel());
    _debounce?.cancel();
    _midnight?.cancel();
    _ticker?.cancel();
  }
}
