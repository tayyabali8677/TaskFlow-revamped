/// Wiring for the reminder reconciler (P1-T20). Hand-written providers: the
/// service holds timers and a platform object, which codegen adds nothing to.
library;

import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../notifications/notification_providers.dart';
import '../../notifications/notification_scheduler.dart';
import '../settings/notifications/notification_settings.dart';
import 'reminder_actions.dart';
import 'reminder_reconciler.dart';
import 'reminder_triggers.dart';

/// Whether the app starts the reminder service at launch. `false` in widget
/// tests that mount the real app, so they have no background timers.
final reminderServiceEnabledProvider = Provider<bool>((ref) => true);

AppLocalizations _l10n() {
  try {
    return lookupAppLocalizations(PlatformDispatcher.instance.locale);
  } on Object {
    return lookupAppLocalizations(const Locale('en'));
  }
}

/// Notification text in the device language, outside any widget tree.
ReminderText buildReminderText(String taskTitle) {
  final l10n = _l10n();
  return ReminderText(
    title: taskTitle,
    body: l10n.reminderNotificationBody,
    actions: [
      ReminderAction(id: reminderActionDone, label: l10n.reminderActionDone),
      ReminderAction(
          id: reminderActionSnooze, label: l10n.reminderActionSnooze),
    ],
  );
}

final reminderReconcilerProvider = Provider<ReminderReconciler>((ref) {
  return ReminderReconciler(
    reminders: ref.watch(reminderRepositoryProvider),
    registrations: ref.watch(reminderRegistrationStoreProvider),
    scheduler: ref.watch(notificationSchedulerProvider),
    now: ref.watch(clockProvider),
    text: buildReminderText,
    // Read lazily, on every pass: the settings change while the app runs.
    quietHours: () => ref.read(notificationSettingsProvider).quietHours,
    enabled: () => ref.read(notificationSettingsProvider).taskReminders,
  );
});

/// The service status the reminders screen (S-24) reads.
class ReminderStatusNotifier extends Notifier<ReminderServiceStatus> {
  @override
  ReminderServiceStatus build() {
    final reconciler = ref.watch(reminderReconcilerProvider);
    void update() => state = reconciler.status.value;
    reconciler.status.addListener(update);
    ref.onDispose(() => reconciler.status.removeListener(update));
    return reconciler.status.value;
  }
}

final reminderStatusProvider =
    NotifierProvider<ReminderStatusNotifier, ReminderServiceStatus>(
  ReminderStatusNotifier.new,
);

final reminderTriggersProvider = Provider<ReminderTriggers>((ref) {
  final reconciler = ref.watch(reminderReconcilerProvider);
  final triggers = ReminderTriggers(
    // The first pass waits for the stored settings (quiet hours, switch), so
    // it never registers what the user already turned off.
    reconcile: () async {
      await ref.read(notificationSettingsProvider.notifier).ready;
      await reconciler.reconcile();
    },
    changes: ref.watch(reminderRepositoryProvider).changes(),
    now: ref.watch(clockProvider),
  );
  ref.onDispose(triggers.dispose);
  return triggers;
});

final reminderActionHandlerProvider = Provider<ReminderActionHandler>((ref) {
  return ReminderActionHandler(
    tasks: ref.watch(taskRepositoryProvider),
    rules: ref.watch(recurrenceRuleRepositoryProvider),
    overrides: ref.watch(recurrenceOverrideRepositoryProvider),
    reconciler: ref.watch(reminderReconcilerProvider),
    text: buildReminderText,
  );
});
