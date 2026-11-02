import 'focus_presence.dart';

/// In-memory [FocusPresence] for tests: records what would be on screen.
final class FakeFocusPresence implements FocusPresence {
  /// Makes [show] throw (a refused service start), for failure-path tests.
  Object? failShow;

  /// Makes [stop] throw.
  Object? failStop;

  /// The view on screen now, or null when the service is not running.
  FocusPresenceView? current;

  /// Every view passed to [show], oldest first.
  final List<FocusPresenceView> shown = [];

  int showCalls = 0;
  int stopCalls = 0;

  @override
  bool get isAvailable => true;

  /// Whether the (fake) foreground service is running.
  bool get isRunning => current != null;

  @override
  Future<void> show(FocusPresenceView view) async {
    showCalls++;
    final error = failShow;
    if (error != null) throw error;
    current = view;
    shown.add(view);
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    final error = failStop;
    if (error != null) throw error;
    current = null;
  }
}
