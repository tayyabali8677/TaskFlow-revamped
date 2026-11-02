/// The reminder reconciler (P1-T20): makes the operating system's scheduled
/// notifications equal to what `ReminderPlanner` says they should be.
///
/// Pure Dart over two seams, so it is tested without a device: the
/// `NotificationScheduler` (platform code lives only behind it) and the
/// repositories. A pass is idempotent: planning twice and reconciling twice
/// makes no scheduler call the second time.
///
/// What a pass does:
///  1. Plans (14 days, planner cap 100) from the database and the injected
///     clock.
///  2. Diffs the plan against `reminder_registrations` by registration id
///     (`reminderId|occurrence`): registers new ones, re-registers changed
///     ones (another fire time, or the OS lost it), cancels stale ones.
///  3. Records `registered`, `failed` (with a short sanitised code, never a
///     raw exception), `cancelled` or `fired` per registration.
///
/// Never throws and never blocks the UI: a failure becomes a status the
/// reminders screen (S-24) reads from [status].
///
/// ## Per-occurrence dismissal (DECISIONS T04-7)
/// `reminders.dismissed_at` is for one-off reminders. Dismissing ONE occurrence
/// of a recurring task is a `fired` registration for that occurrence: the diff
/// treats a `fired` registration with the same fire time as handled, so the
/// next occurrence is still registered.
///
/// ## OS limits
/// Android keeps about 500 alarms per app. The planner already caps at 100;
/// [osCap] is the second line (snoozes and future growth). Anything beyond it
/// is counted in [ReminderServiceStatus.overflow] and registered on a later
/// pass once earlier ones have fired.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../notifications/notification_link.dart';
import '../../notifications/notification_scheduler.dart';

/// Localised text for one notification, built outside any widget tree.
final class ReminderText {
  const ReminderText({
    required this.title,
    required this.body,
    this.actions = const [],
  });

  final String title;
  final String body;
  final List<ReminderAction> actions;
}

/// Builds the text for a task's reminder from its title.
typedef ReminderTextBuilder = ReminderText Function(String taskTitle);

/// Button ids on a reminder, as they come back in
/// `NotificationActivation.actionId` (or the `action` query on Windows).
const String reminderActionDone = 'done';
const String reminderActionSnooze = 'snooze';

/// Prefix of the registration id of a snoozed reminder.
const String snoozeIdPrefix = 'snooze|';

/// Short, stable codes stored in `reminder_registrations.error`. The reminders
/// screen localises them; none carries user data or an exception message.
abstract final class ReminderErrorCode {
  static const permissionDenied = 'permission_denied';
  static const pastTime = 'past_time';
  static const invalidId = 'invalid_id';
  static const idCollision = 'id_collision';
  static const platform = 'platform_error';
  static const cancelFailed = 'cancel_failed';
}

/// What the reminders screen shows about the service.
@immutable
final class ReminderServiceStatus {
  const ReminderServiceStatus({
    this.permission = NotificationPermission.granted,
    this.exactAlarms = true,
    this.registered = 0,
    this.failed = 0,
    this.overflow = 0,
    this.lastRun,
    this.running = false,
    this.lastFailureCode,
  });

  final NotificationPermission permission;

  /// False on Android when exact alarms are not allowed: reminders still fire,
  /// but may be a few minutes late ("approximate").
  final bool exactAlarms;
  final int registered;
  final int failed;

  /// Planned reminders not registered because of [ReminderReconciler.osCap].
  final int overflow;
  final DateTime? lastRun;
  final bool running;

  /// The most recent failure code of the last pass, if any.
  final String? lastFailureCode;

  bool get blocked => !permission.allowsNotifications;

  ReminderServiceStatus copyWith({bool? running}) => ReminderServiceStatus(
        permission: permission,
        exactAlarms: exactAlarms,
        registered: registered,
        failed: failed,
        overflow: overflow,
        lastRun: lastRun,
        running: running ?? this.running,
        lastFailureCode: lastFailureCode,
      );

  @override
  bool operator ==(Object other) =>
      other is ReminderServiceStatus &&
      other.permission == permission &&
      other.exactAlarms == exactAlarms &&
      other.registered == registered &&
      other.failed == failed &&
      other.overflow == overflow &&
      other.lastRun == lastRun &&
      other.running == running &&
      other.lastFailureCode == lastFailureCode;

  @override
  int get hashCode => Object.hash(permission, exactAlarms, registered, failed,
      overflow, lastRun, running, lastFailureCode);
}

/// `reminderId|occurrence` (or `reminderId|-`).
String registrationIdFor(String reminderId, LocalDate? occurrence) =>
    '$reminderId|${occurrence ?? '-'}';

/// `snooze|taskId|occurrence`.
String snoozeRegistrationId(String taskId, LocalDate? occurrence) =>
    '$snoozeIdPrefix$taskId|${occurrence ?? '-'}';

/// The OS id of a snooze: stable per (task, occurrence), 31 bits.
int snoozeOsId(String taskId, LocalDate? occurrence) {
  var hash = 0x811c9dc5;
  for (final unit in 'snooze|$taskId|${occurrence ?? '-'}'.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}

final class ReminderReconciler {
  ReminderReconciler({
    required this.reminders,
    required this.registrations,
    required this.scheduler,
    required this.now,
    required this.text,
    this.quietHours,
    this.enabled,
    this.zone = platformZone,
    this.horizon = const Duration(days: 14),
    this.plannerCap = 100,
    this.osCap = 400,
    this.retention = const Duration(days: 7),
  });

  final ReminderRepository reminders;
  final ReminderRegistrationStore registrations;
  final NotificationScheduler scheduler;
  final DateTime Function() now;
  final ReminderTextBuilder text;
  final QuietHours? Function()? quietHours;

  /// Whether task reminders are switched on (Settings > Notifications). Off
  /// plans nothing, so everything registered is cancelled on the next pass.
  /// Null means always on.
  final bool Function()? enabled;
  final ZoneResolver zone;
  final Duration horizon;
  final int plannerCap;

  /// Most registrations kept with the OS at once (Android allows ~500).
  final int osCap;

  /// How long `cancelled` and `fired` rows stay for the status screen.
  final Duration retention;

  final ValueNotifier<ReminderServiceStatus> _status =
      ValueNotifier(const ReminderServiceStatus());

  /// The latest status. Listen to it; never null.
  ValueListenable<ReminderServiceStatus> get status => _status;

  Future<void>? _inFlight;
  bool _again = false;

  /// Reconciles now. Calls made while a pass runs are coalesced into exactly
  /// one more pass afterwards. Completes when the state is up to date.
  Future<void> reconcile() {
    if (_inFlight != null) {
      _again = true;
      return _inFlight!;
    }
    return _inFlight = _loop().whenComplete(() => _inFlight = null);
  }

  Future<void> _loop() async {
    do {
      _again = false;
      _status.value = _status.value.copyWith(running: true);
      try {
        _status.value = await _pass();
      } on Object {
        // A pass must never throw into the app. The next trigger retries.
        _status.value = ReminderServiceStatus(
          permission: _status.value.permission,
          exactAlarms: _status.value.exactAlarms,
          registered: _status.value.registered,
          failed: _status.value.failed,
          lastRun: now(),
          lastFailureCode: ReminderErrorCode.platform,
        );
      }
    } while (_again);
  }

  Future<ReminderServiceStatus> _pass() async {
    final clock = now();
    final nowMs = clock.millisecondsSinceEpoch;

    final permission = await _safe(
      scheduler.permissionStatus,
      NotificationPermission.granted,
    );
    final exact = await _safe(scheduler.canScheduleExact, true);

    final input = await reminders.loadPlanInput();
    final planned = [
      if (enabled?.call() ?? true)
        ...ReminderPlanner.plan(
          reminders: input.reminders,
          tasks: input.tasks,
          rules: input.rules,
          overrides: input.overrides,
          now: clock,
          horizon: horizon,
          cap: plannerCap,
          quietHours: quietHours?.call(),
          zone: zone,
        ),
    ]..sort((a, b) {
        final byTime = a.fireAtUtc.compareTo(b.fireAtUtc);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });

    final existing = {
      for (final r in await registrations.listAll()) r.id: r,
    };

    // The OS's own view: lets a registration the OS lost (cleared data on
    // some ROMs, a reboot without the boot receiver) heal on the next pass.
    Set<int>? pending;
    try {
      pending = (await scheduler.pendingIds()).toSet();
    } on Object {
      pending = null;
    }

    final upserts = <ReminderRegistration>[];
    final deletes = <String>[];
    String? lastFailure;
    ReminderRegistration put(ReminderRegistration r) {
      upserts.add(r);
      existing[r.id] = r;
      return r;
    }

    // ── what should exist ────────────────────────────────────────────────
    final live = <PlannedNotification>[];
    for (final n in planned) {
      final reg = existing[registrationIdFor(n.reminderId, n.occurrenceDate)];
      final handled = reg != null &&
          reg.status == RegistrationStatus.fired &&
          reg.fireAtUtcMs == n.fireAtUtc.millisecondsSinceEpoch;
      if (!handled) live.add(n);
    }

    final snoozes = [
      for (final r in existing.values)
        if (r.id.startsWith(snoozeIdPrefix) &&
            r.status == RegistrationStatus.registered)
          r,
    ];
    final budget = (osCap - snoozes.length).clamp(0, osCap);
    final desired = live.take(budget).toList();
    final overflow = live.length - desired.length;

    final desiredIds = {
      for (final n in desired)
        registrationIdFor(n.reminderId, n.occurrenceDate),
    };
    final takenOsIds = <int>{};

    for (final n in desired) {
      final id = registrationIdFor(n.reminderId, n.occurrenceDate);
      final fireMs = n.fireAtUtc.millisecondsSinceEpoch;
      final current = existing[id];

      ReminderRegistration regWith(
        RegistrationStatus status, {
        String? error,
      }) =>
          ReminderRegistration(
            id: id,
            reminderId: n.reminderId,
            occurrenceDate: n.occurrenceDate,
            fireAtUtcMs: fireMs,
            osId: n.id,
            status: status,
            error: error,
            registeredAt: nowMs,
          );

      if (!takenOsIds.add(n.id)) {
        lastFailure = ReminderErrorCode.idCollision;
        put(regWith(RegistrationStatus.failed,
            error: ReminderErrorCode.idCollision));
        continue;
      }
      if (!permission.allowsNotifications) {
        lastFailure = ReminderErrorCode.permissionDenied;
        if (current == null ||
            current.status != RegistrationStatus.failed ||
            current.error != ReminderErrorCode.permissionDenied ||
            current.fireAtUtcMs != fireMs) {
          put(regWith(RegistrationStatus.failed,
              error: ReminderErrorCode.permissionDenied));
        }
        continue;
      }

      final inSync = current != null &&
          current.status == RegistrationStatus.registered &&
          current.fireAtUtcMs == fireMs &&
          current.osId == n.id &&
          (pending == null || pending.contains(n.id));
      if (inSync) continue;

      try {
        final built = text(n.title);
        await scheduler.scheduleOnce(
          id: n.id,
          title: built.title,
          body: built.body,
          when: n.fireAtUtc,
          payload: NotificationLink.forTask(
            n.taskId,
            occurrence: n.occurrenceDate?.toString(),
          ),
          actions: scheduler.supportsActions ? built.actions : const [],
        );
        put(regWith(RegistrationStatus.registered));
      } on Object catch (e) {
        lastFailure = _codeFor(e);
        put(regWith(RegistrationStatus.failed, error: lastFailure));
      }
    }

    // ── what should no longer exist ──────────────────────────────────────
    final plannedTaskIds = (enabled?.call() ?? true)
        ? {for (final t in input.tasks) t.id}
        : <String>{};
    for (final r in List.of(existing.values)) {
      if (desiredIds.contains(r.id)) continue;
      final isSnooze = r.id.startsWith(snoozeIdPrefix);
      final open = r.status == RegistrationStatus.registered ||
          r.status == RegistrationStatus.failed;

      if (!open) {
        final age = nowMs - r.fireAtUtcMs;
        if (age > retention.inMilliseconds) deletes.add(r.id);
        continue;
      }
      if (r.fireAtUtcMs <= nowMs) {
        // The time has passed: the OS showed it (or it was lost; either way
        // there is nothing left to cancel).
        put(r.copyWith(status: RegistrationStatus.fired, clearError: true));
        continue;
      }
      if (isSnooze && plannedTaskIds.contains(_snoozeTask(r.id))) {
        continue; // a live snooze of a task that still has a reminder
      }
      try {
        await scheduler.cancel(r.osId);
        put(r.copyWith(status: RegistrationStatus.cancelled, clearError: true));
      } on Object {
        lastFailure = ReminderErrorCode.cancelFailed;
        put(r.copyWith(
            status: RegistrationStatus.failed,
            error: ReminderErrorCode.cancelFailed));
      }
    }

    if (upserts.isNotEmpty || deletes.isNotEmpty) {
      await registrations.applyBatch(deleteIds: deletes, upserts: upserts);
    }

    var registered = 0;
    var failed = 0;
    for (final r in existing.values) {
      if (deletes.contains(r.id)) continue;
      if (r.status == RegistrationStatus.registered) registered++;
      if (r.status == RegistrationStatus.failed) failed++;
    }
    return ReminderServiceStatus(
      permission: permission,
      exactAlarms: exact,
      registered: registered,
      failed: failed,
      overflow: overflow,
      lastRun: clock,
      lastFailureCode: lastFailure,
    );
  }

  String _snoozeTask(String id) => id.split('|')[1];

  static String _codeFor(Object e) => switch (e) {
        RangeError() => ReminderErrorCode.invalidId,
        ArgumentError() => ReminderErrorCode.pastTime,
        _ => ReminderErrorCode.platform,
      };

  Future<T> _safe<T>(Future<T> Function() read, T fallback) async {
    try {
      return await read();
    } on Object {
      return fallback;
    }
  }

  // ── actions ───────────────────────────────────────────────────────────

  /// Marks one reminder (for one occurrence, when recurring) as dealt with.
  ///
  /// One-off: `reminders.dismissed_at`. Recurring: a `fired` registration for
  /// that occurrence only, so later occurrences keep their reminders.
  Future<void> dismiss({
    required String reminderId,
    required String taskId,
    LocalDate? occurrence,
  }) async {
    if (occurrence == null) {
      await reminders.markDismissed(reminderId);
    } else {
      final id = registrationIdFor(reminderId, occurrence);
      final existing = await registrations.find(id);
      if (existing != null) {
        if (existing.status == RegistrationStatus.registered) {
          await _safe(() => scheduler.cancel(existing.osId), null);
        }
        await registrations.upsert(existing.copyWith(
            status: RegistrationStatus.fired, clearError: true));
      } else {
        final input = await reminders.loadPlanInput();
        final match = ReminderPlanner.plan(
          reminders: input.reminders,
          tasks: input.tasks,
          rules: input.rules,
          overrides: input.overrides,
          now: now(),
          horizon: horizon,
          cap: plannerCap,
          quietHours: quietHours?.call(),
          zone: zone,
        ).where((n) =>
            n.reminderId == reminderId && n.occurrenceDate == occurrence);
        for (final n in match) {
          await registrations.upsert(ReminderRegistration(
            id: id,
            reminderId: reminderId,
            occurrenceDate: occurrence,
            fireAtUtcMs: n.fireAtUtc.millisecondsSinceEpoch,
            osId: n.id,
            status: RegistrationStatus.fired,
            registeredAt: now().millisecondsSinceEpoch,
          ));
        }
      }
    }
    await reconcile();
  }

  /// Registers a one-off reminder [by] from now for a task the user snoozed.
  /// Returns false when it could not be registered (the status says why).
  Future<bool> snooze({
    required String taskId,
    required ReminderText built,
    LocalDate? occurrence,
    Duration by = const Duration(minutes: 10),
  }) async {
    final when = now().add(by);
    final id = snoozeRegistrationId(taskId, occurrence);
    final osId = snoozeOsId(taskId, occurrence);
    String? error;
    try {
      await scheduler.scheduleOnce(
        id: osId,
        title: built.title,
        body: built.body,
        when: when,
        payload: NotificationLink.forTask(
          taskId,
          occurrence: occurrence?.toString(),
        ),
        actions: scheduler.supportsActions ? built.actions : const [],
      );
    } on Object catch (e) {
      error = _codeFor(e);
    }
    await registrations.upsert(ReminderRegistration(
      id: id,
      reminderId: id,
      occurrenceDate: occurrence,
      fireAtUtcMs: when.millisecondsSinceEpoch,
      osId: osId,
      status: error == null
          ? RegistrationStatus.registered
          : RegistrationStatus.failed,
      error: error,
      registeredAt: now().millisecondsSinceEpoch,
    ));
    await reconcile();
    return error == null;
  }
}
