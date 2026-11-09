/// Change streams and repositories of the activity log and automation screens
/// (P7-T25, P7-T28).
///
/// A new file rather than an edit of `rpg_providers.dart` (which already holds
/// the activity and automation repositories the write listener needs) or
/// `providers.dart`. Like those it may read the database provider: widgets
/// receive repositories and a plain `Stream<void>` that fires when anything
/// they show was written (by this device, an import or sync).
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../notifications/automation_notifier.dart';
import '../notifications/notification_providers.dart';
import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;

/// Fires when the activity log, or a row an entry can point at, changes (so a
/// deleted task turns its entries into "no longer exists" at once).
final activityChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.activityLog,
          db.tasks,
          db.habits,
          db.projects,
          db.sprints,
        ]),
      )
      .map((_) {});
});

/// Fires when a rule, a log entry, a scheduled trigger or a task changes (the
/// preview count and the log read tasks too).
final automationChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.automationRules,
          db.automationLogs,
          db.scheduledTriggers,
          db.tasks,
          db.taskTags,
          db.tags,
        ]),
      )
      .map((_) {});
});

/// Scheduled triggers. The day one last fired is a per-device preference.
final scheduledTriggerRepositoryProvider = Provider<ScheduledTriggerRepository>(
  (ref) {
    final sync = ref.watch(syncContextProvider).requireValue;
    return ScheduledTriggerRepository(
      _db(ref),
      sync,
      ref.watch(tombstoneServiceProvider),
      DevicePreferencesStore(_db(ref), sync.deviceId),
    );
  },
);

/// Shows what automation notifies: a rule's action and a trigger's message,
/// through the notification scheduler (the fake in tests).
final automationNotifierProvider = Provider<AutomationNotifier>(
  (ref) => AutomationNotifier(
    scheduler: ref.watch(notificationSchedulerProvider),
    now: ref.watch(clockProvider),
  ),
);
