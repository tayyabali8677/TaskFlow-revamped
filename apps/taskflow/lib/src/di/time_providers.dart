/// Repositories of the time features (calendar, daily plan, energy zones).
///
/// Kept apart from `providers.dart` so parallel lanes do not both edit that
/// file. Like it, this is a place that may read the database provider:
/// widgets receive the repositories, never the database.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import 'data_providers.dart' show preferenceStoreProvider;
import 'providers.dart';
import 'rpg_providers.dart';

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

/// Time blocks: schedule, move, resize and unschedule a task.
final schedulingRepositoryProvider = Provider<SchedulingRepository>(
  (ref) => SchedulingRepository(_db(ref), _sync(ref)),
);

/// The energy profile (zones of the day).
final energyZoneRepositoryProvider = Provider<EnergyZoneRepository>(
  (ref) => EnergyZoneRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
  ),
);

/// Finished focus phases, shown as neutral blocks on the calendar.
final focusSessionRepositoryProvider = Provider<FocusSessionRepository>(
  (ref) => FocusSessionRepository(
    _db(ref),
    _sync(ref),
    ref.watch(tombstoneServiceProvider),
    progress: ref.watch(rpgAwarderProvider),
    guard: ref.watch(listenerGuardProvider),
  ),
);

/// The persisted focus timer and the recording of its finished phases (one
/// transaction per transition).
final focusTimerStateStoreProvider = Provider<FocusTimerStateStore>(
  (ref) => FocusTimerStateStore(
    _db(ref),
    ref.watch(focusSessionRepositoryProvider),
  ),
);

/// Focus presets and the daily goal (per-install preferences).
final focusSettingsStoreProvider = FutureProvider<FocusSettingsStore>(
  (ref) async =>
      FocusSettingsStore(await ref.watch(preferenceStoreProvider.future)),
);
