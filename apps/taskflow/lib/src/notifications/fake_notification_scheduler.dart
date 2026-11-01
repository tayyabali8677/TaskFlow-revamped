import 'dart:async';

import 'notification_scheduler.dart';

/// One reminder held by [FakeNotificationScheduler].
class FakeReminder {
  FakeReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
    this.payload,
    this.actions = const [],
  });

  final int id;
  final String title;
  final String body;
  final DateTime when;
  final String? payload;
  final List<ReminderAction> actions;
}

/// In-memory [NotificationScheduler] with a controllable clock.
///
/// Mirrors the contract the real implementations must honour: scheduling an
/// existing id replaces it, a reminder in the past is rejected, a cancelled
/// reminder never fires, and a fired reminder is no longer pending.
class FakeNotificationScheduler implements NotificationScheduler {
  FakeNotificationScheduler({
    DateTime? now,
    this.permission = NotificationPermission.granted,
  }) : _now = now ?? DateTime.now();

  /// What [requestPermission] answers.
  NotificationPermission permission;

  /// What [canScheduleExact] answers.
  bool exactAllowed = true;

  /// Makes [scheduleOnce] throw (a platform failure), for failure-path tests.
  Object? failScheduling;

  /// Calls recorded for idempotency tests.
  int scheduleCalls = 0;
  int cancelCalls = 0;

  @override
  bool supportsActions = true;

  DateTime _now;
  bool initialized = false;

  /// The OS-visible text passed to the last [initialize].
  NotificationStrings? lastStrings;
  final Map<int, FakeReminder> _pending = {};
  final List<FakeReminder> shown = [];
  final StreamController<NotificationActivation> _activations =
      StreamController<NotificationActivation>.broadcast();
  NotificationActivation? _launch;

  DateTime get now => _now;

  /// The reminders scheduled and not yet shown, by id (for assertions).
  Map<int, FakeReminder> get pendingReminders => Map.unmodifiable(_pending);

  /// Moves the clock forward and "shows" every reminder that has come due, in
  /// time order. Returns the reminders shown by this call.
  List<FakeReminder> advance(Duration by) {
    _now = _now.add(by);
    final due = _pending.values.where((r) => !r.when.isAfter(_now)).toList()
      ..sort((a, b) => a.when.compareTo(b.when));
    for (final reminder in due) {
      _pending.remove(reminder.id);
      shown.add(reminder);
    }
    return due;
  }

  /// Simulates a tap on a shown reminder while the app runs.
  void tap({String? payload, String? actionId}) => _activations.add(
        NotificationActivation(payload: payload, actionId: actionId),
      );

  /// Simulates the app having been launched by a tap.
  set launchedBy(NotificationActivation? activation) => _launch = activation;

  @override
  Future<void> initialize({required NotificationStrings strings}) async {
    initialized = true;
    lastStrings = strings;
  }

  @override
  Future<NotificationPermission> requestPermission() async => permission;

  @override
  Future<NotificationPermission> permissionStatus() async => permission;

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<void> scheduleOnce({
    required int id,
    required String title,
    required String body,
    required DateTime when,
    String? payload,
    List<ReminderAction> actions = const [],
  }) async {
    _requireInitialized();
    validateSchedule(id: id, when: when, now: _now);
    scheduleCalls++;
    final failure = failScheduling;
    if (failure != null) throw failure;
    _pending[id] = FakeReminder(
      id: id,
      title: title,
      body: body,
      when: when,
      payload: payload,
      actions: actions,
    );
  }

  @override
  Future<void> cancel(int id) async {
    _requireInitialized();
    cancelCalls++;
    _pending.remove(id);
  }

  @override
  Future<List<int>> pendingIds() async => (_pending.keys.toList()..sort());

  @override
  Future<NotificationActivation?> launchActivation() async => _launch;

  @override
  Stream<NotificationActivation> get activations => _activations.stream;

  void _requireInitialized() {
    if (!initialized) {
      throw StateError('NotificationScheduler.initialize() was not called');
    }
  }
}
