/// Notification settings (S-87): which reminders are on, quiet hours and the
/// default reminder time. Kept per install in `device_preferences` (a phone
/// and a PC may want different quiet hours), never synced.
///
/// The reconciler reads these through a synchronous getter, so the controller
/// holds the current value in memory and persists it behind the scenes.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../../di/data_providers.dart' show preferenceStoreProvider;
import '../../reminders/reminder_service_providers.dart';

/// The "before due" choices for the default reminder, in minutes. 0 is "at the
/// due time".
const List<int> defaultReminderChoices = [0, 5, 15, 30, 60, 120, 1440, 2880];

/// Preference keys, namespaced so they never clash with view state.
abstract final class NotificationSettingsKeys {
  static const taskReminders = 'notifications.taskReminders';
  static const quietEnabled = 'notifications.quietEnabled';
  static const quietStart = 'notifications.quietStartMinute';
  static const quietEnd = 'notifications.quietEndMinute';
  static const defaultOffset = 'notifications.defaultOffsetMinutes';
}

final class NotificationSettings {
  const NotificationSettings({
    this.taskReminders = true,
    this.quietEnabled = false,
    this.quietStartMinute = 22 * 60,
    this.quietEndMinute = 7 * 60,
    this.defaultOffsetMinutes = 0,
  });

  /// Whether task reminders are scheduled at all.
  final bool taskReminders;
  final bool quietEnabled;
  final int quietStartMinute;
  final int quietEndMinute;

  /// Minutes before the due time that a new reminder starts at; 0 = at due.
  final int defaultOffsetMinutes;

  /// Equal start and end is an empty window, which the planner treats as "no
  /// quiet hours". The UI refuses it so the toggle never silently does
  /// nothing.
  bool get isValid => !quietEnabled || quietStartMinute != quietEndMinute;

  /// What the planner receives, or null when quiet hours are off.
  QuietHours? get quietHours =>
      quietEnabled && quietStartMinute != quietEndMinute
          ? QuietHours(startMinute: quietStartMinute, endMinute: quietEndMinute)
          : null;

  NotificationSettings copyWith({
    bool? taskReminders,
    bool? quietEnabled,
    int? quietStartMinute,
    int? quietEndMinute,
    int? defaultOffsetMinutes,
  }) =>
      NotificationSettings(
        taskReminders: taskReminders ?? this.taskReminders,
        quietEnabled: quietEnabled ?? this.quietEnabled,
        quietStartMinute: quietStartMinute ?? this.quietStartMinute,
        quietEndMinute: quietEndMinute ?? this.quietEndMinute,
        defaultOffsetMinutes: defaultOffsetMinutes ?? this.defaultOffsetMinutes,
      );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      other.taskReminders == taskReminders &&
      other.quietEnabled == quietEnabled &&
      other.quietStartMinute == quietStartMinute &&
      other.quietEndMinute == quietEndMinute &&
      other.defaultOffsetMinutes == defaultOffsetMinutes;

  @override
  int get hashCode => Object.hash(taskReminders, quietEnabled, quietStartMinute,
      quietEndMinute, defaultOffsetMinutes);
}

int _minute(String? raw, int fallback) {
  final n = int.tryParse(raw ?? '');
  return n == null || n < 0 || n >= 1440 ? fallback : n;
}

/// Reads the settings; a missing or damaged value falls back to its default.
Future<NotificationSettings> loadNotificationSettings(PreferenceStore p) async {
  const d = NotificationSettings();
  final offset =
      int.tryParse(await p.get(NotificationSettingsKeys.defaultOffset) ?? '');
  return NotificationSettings(
    taskReminders:
        await p.get(NotificationSettingsKeys.taskReminders) != 'false',
    quietEnabled: await p.get(NotificationSettingsKeys.quietEnabled) == 'true',
    quietStartMinute: _minute(
        await p.get(NotificationSettingsKeys.quietStart), d.quietStartMinute),
    quietEndMinute: _minute(
        await p.get(NotificationSettingsKeys.quietEnd), d.quietEndMinute),
    defaultOffsetMinutes:
        offset != null && defaultReminderChoices.contains(offset)
            ? offset
            : d.defaultOffsetMinutes,
  );
}

Future<void> saveNotificationSettings(
  PreferenceStore p,
  NotificationSettings s,
) async {
  await p.set(NotificationSettingsKeys.taskReminders, '${s.taskReminders}');
  await p.set(NotificationSettingsKeys.quietEnabled, '${s.quietEnabled}');
  await p.set(NotificationSettingsKeys.quietStart, '${s.quietStartMinute}');
  await p.set(NotificationSettingsKeys.quietEnd, '${s.quietEndMinute}');
  await p.set(
      NotificationSettingsKeys.defaultOffset, '${s.defaultOffsetMinutes}');
}

/// Holds the current settings. Starts with the defaults and replaces them with
/// the stored values as soon as the database is open; [ready] completes then.
class NotificationSettingsController extends Notifier<NotificationSettings> {
  late final Completer<void> _ready;
  bool _touched = false;

  /// Completes once the stored settings were read (or reading failed and the
  /// defaults stay). The reconciler waits for it so a first pass never plans
  /// with settings the user has already changed.
  Future<void> get ready => _ready.future;

  @override
  NotificationSettings build() {
    _ready = Completer<void>();
    unawaited(_load());
    return const NotificationSettings();
  }

  Future<void> _load() async {
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      final loaded = await loadNotificationSettings(store);
      if (!_touched && ref.mounted) {
        state = loaded;
        // A stored quiet window or switch changes the plan.
        unawaited(ref.read(reminderReconcilerProvider).reconcile());
      }
    } on Object {
      // Keep the defaults; the next change writes them out.
    } finally {
      if (!_ready.isCompleted) _ready.complete();
    }
  }

  /// Applies [next] now and persists it. Returns false, changing nothing, for
  /// a value that fails [NotificationSettings.isValid]. Throws when the write
  /// fails, after putting the previous value back.
  Future<bool> update(NotificationSettings next) async {
    if (!next.isValid) return false;
    final before = state;
    _touched = true;
    state = next;
    try {
      final store = await ref.read(preferenceStoreProvider.future);
      await saveNotificationSettings(store, next);
    } on Object {
      if (ref.mounted) state = before;
      rethrow;
    }
    if (ref.mounted) {
      unawaited(ref.read(reminderReconcilerProvider).reconcile());
    }
    return true;
  }
}

final notificationSettingsProvider =
    NotifierProvider<NotificationSettingsController, NotificationSettings>(
  NotificationSettingsController.new,
);
