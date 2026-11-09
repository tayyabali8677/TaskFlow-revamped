/// The game layer and the write listeners (P7 wiring).
///
/// Like `providers.dart` this is a place that may read the database provider:
/// widgets receive repositories and plain values, never the database.
///
/// **One listener for every local task write.** [taskWriteListenerProvider] is
/// a `CompositeTaskListener` of the award pipeline, the automation runner and
/// the activity log, each member in its own savepoint, so a member that throws
/// is undone and recorded (see [listenerFailureLogProvider]) and neither the
/// others nor the person's write are affected.
///
/// **Local writes only.** The listener is handed to `TaskRepository`, which
/// calls it from its own methods. A change that arrives by sync is applied by
/// the replica store with raw SQL and never goes through a repository, so a
/// synced-in completion never celebrates and an automation never runs twice.
///
/// **The runner writes through its own repository.** The runner needs a
/// `TaskRepository` to apply an action, and the app's `TaskRepository` needs
/// the runner as a listener. The runner therefore gets a second repository
/// whose listener is the awarder and the recorder only: its writes still earn
/// XP and are logged, and cannot re-enter the runner.
library;

import 'package:drift/drift.dart' show TableUpdateQuery;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart' show LocalDate;

import '../l10n/l10n.dart';
import 'automation_providers.dart';
import 'providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Failures of the listeners, kept in memory (bounded) and printed in debug
/// builds. Read by tests and by the health screen.
final listenerFailureLogProvider = Provider<ListenerFailureLog>((ref) {
  final log = ListenerFailureLog(
    onFailure: (f) => debugPrint('Listener failed: $f'),
  );
  ref.onDispose(log.dispose);
  return log;
});

final listenerGuardProvider = Provider<ListenerGuard>(
  (ref) => ListenerGuard(
    _db(ref),
    log: ref.watch(listenerFailureLogProvider),
  ),
);

/// Per-install preferences, built without waiting (the device exists once the
/// bootstrap gate has opened).
final localPreferencesProvider = Provider<PreferenceStore>(
  (ref) => DevicePreferencesStore(_db(ref), _sync(ref).deviceId),
);

final rpgAwardRepositoryProvider = Provider<RpgAwardRepository>(
  (ref) => RpgAwardRepository(_db(ref), _sync(ref)),
);

final badgeFactsReaderProvider = Provider<BadgeFactsReader>(
  (ref) => BadgeFactsReader(
    _db(ref),
    ref.watch(rpgAwardRepositoryProvider),
    today: () {
      final n = ref.read(clockProvider)();
      return LocalDate(n.year, n.month, n.day);
    },
  ),
);

/// The award pipeline, with the measured badge facts.
final rpgAwarderProvider = Provider<RpgAwarder>((ref) {
  final awarder = RpgAwarder(
    _db(ref),
    ref.watch(rpgAwardRepositoryProvider),
    now: ref.watch(clockProvider),
    guard: ref.watch(listenerGuardProvider),
    extraFacts: ref.watch(badgeFactsReaderProvider).measure,
  );
  ref.onDispose(awarder.dispose);
  return awarder;
});

final activityRepositoryProvider = Provider<ActivityRepository>(
  (ref) => ActivityRepository(_db(ref), _sync(ref)),
);

final activityRecorderProvider = Provider<ActivityRecorder>(
  (ref) => ActivityRecorder(ref.watch(activityRepositoryProvider)),
);

final automationRuleRepositoryProvider = Provider<AutomationRuleRepository>(
  (ref) => AutomationRuleRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

final automationLogRepositoryProvider = Provider<AutomationLogRepository>(
  (ref) => AutomationLogRepository(_db(ref), _sync(ref)),
);

/// The repository the runner applies its actions through: the awarder and the
/// activity log hear it, the runner itself does not (no re-entry).
final automationTaskRepositoryProvider = Provider<TaskRepository>(
  (ref) => TaskRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    listener: CompositeTaskListener(
      [
        ref.watch(rpgAwarderProvider),
        ref.watch(activityRecorderProvider),
      ],
      guard: ref.watch(listenerGuardProvider),
    ),
    guard: ref.watch(listenerGuardProvider),
  ),
);

final automationRunnerProvider = Provider<AutomationRunner>(
  (ref) => AutomationRunner(
    _db(ref),
    _sync(ref),
    rules: ref.watch(automationRuleRepositoryProvider),
    logs: ref.watch(automationLogRepositoryProvider),
    tasks: ref.watch(automationTaskRepositoryProvider),
    tags: ref.watch(tagRepositoryProvider),
    taskTags: ref.watch(taskTagRepositoryProvider),
    preferences: ref.watch(localPreferencesProvider),
    now: ref.watch(clockProvider),
    // A "send notification" action goes through the notification scheduler;
    // a refusal makes the action FAILED in the run log (never the write).
    onNotification: (rule, message) =>
        ref.read(automationNotifierProvider).notify(
              title: rule,
              body: message.trim().isEmpty
                  ? deviceL10n().autoNotifyDefaultBody
                  : message,
            ),
  ),
);

/// What every local task write tells: awards, automations, activity log.
final taskWriteListenerProvider = Provider<TaskWriteListener>(
  (ref) => CompositeTaskListener(
    [
      ref.watch(rpgAwarderProvider),
      ref.watch(automationRunnerProvider),
      ref.watch(activityRecorderProvider),
    ],
    guard: ref.watch(listenerGuardProvider),
  ),
);

/// The facts behind the personal records and the yearly wrapped.
final progressHistoryReaderProvider = Provider<ProgressHistoryReader>(
  (ref) => ProgressHistoryReader(_db(ref)),
);

/// The 66-day programs, awarding XP for a check-in.
final rpgProgramRepositoryProvider = Provider<RpgProgramRepository>(
  (ref) => RpgProgramRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    awarder: ref.watch(rpgAwarderProvider),
  ),
);

/// Emits when anything the game reads changes (also when sync writes it), so
/// the screens recompute. Tasks, focus sessions and habit completions feed the
/// personal records and the wrapped summary.
final rpgChangesProvider = Provider<Stream<void>>((ref) {
  final db = _db(ref);
  return db
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          db.xpEvents,
          db.badges,
          db.rpgCards,
          db.rpgProfiles,
          db.rpgPrograms,
          db.rpgProgramDays,
          db.tasks,
          db.focusSessions,
          db.habitCompletions,
        ]),
      )
      .map((_) {});
});
