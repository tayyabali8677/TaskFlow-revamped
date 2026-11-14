/// Dependency injection for the app (app scaffold spec section 5).
///
/// This file and `database_connection.dart` are the only places in `lib/` that
/// may name `TaskFlowDatabase` or import `package:drift`; the architecture test
/// enforces it. Everything a widget needs arrives as a repository or a plain
/// value.
///
/// **Async until bootstrapped, synchronous after.** Opening the database and
/// provisioning the device row are asynchronous, so [database], [device] and
/// [syncContext] are futures. `BootstrapGate` waits on [device] before it shows
/// the app, which is why the repository providers can read the resolved values
/// synchronously: nothing under the gate can run before they exist. Code that
/// runs without the gate (tests, tools) awaits `syncContextProvider.future`
/// first.
library;

import 'dart:async';
import 'dart:io';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'database_connection.dart';
import 'locale_providers.dart';
import 'platform.dart';
import 'rpg_providers.dart';

part 'providers.g.dart';

/// The working database. Closed when the provider scope is disposed.
@Riverpod(keepAlive: true)
Future<TaskFlowDatabase> database(Ref ref) async {
  // The connection opens lazily, after `db` exists, so it can ask the database
  // which schema this build migrates to (pre-update backup).
  late final TaskFlowDatabase db;
  db = TaskFlowDatabase(
    openAppConnection(
      ref.watch(appSupportDirectoryProvider),
      () => db.schemaVersion,
    ),
  );
  ref.onDispose(db.close);
  // Force the connection open now so a failure surfaces at bootstrap, where it
  // is shown as an error screen, rather than on the first query.
  await db.foreignKeysEnabled();
  return db;
}

/// This install's [DeviceId]: generated on first launch, read back afterwards.
@Riverpod(keepAlive: true)
Future<DeviceId> device(Ref ref) async {
  final db = await ref.watch(databaseProvider.future);
  final kind = ref.watch(platformKindProvider);
  return DeviceProvisioning(db).ensureDevice(
    platform: kind.deviceColumnValue,
    label: switch (kind) {
      TfPlatformKind.desktop => Platform.localHostname,
      TfPlatformKind.android => 'Android device',
    },
  );
}

/// The one clock that stamps every write on this install.
@Riverpod(keepAlive: true)
Future<SyncContext> syncContext(Ref ref) async {
  final id = await ref.watch(deviceProvider.future);
  // Seed from the newest stored HLC so a restart never stamps behind its own
  // data (04-SYNC-READINESS section 5).
  final db = await ref.watch(databaseProvider.future);
  return SyncContext(deviceId: id, last: await db.maxHlc());
}

TaskFlowDatabase _db(Ref ref) => ref.watch(databaseProvider).requireValue;
SyncContext _sync(Ref ref) => ref.watch(syncContextProvider).requireValue;

@Riverpod(keepAlive: true)
TombstoneService tombstoneService(Ref ref) =>
    TombstoneService(_db(ref), _sync(ref));

@Riverpod(keepAlive: true)
TaskRepository taskRepository(Ref ref) => TaskRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
      // Awards, automations and the activity log hear every LOCAL write; a
      // throwing member is undone and recorded, never the write (rpg_providers).
      listener: ref.watch(taskWriteListenerProvider),
      guard: ref.watch(listenerGuardProvider),
      // By-title sorts follow the language in use (P9-S5).
      collator: ref.watch(textCollatorProvider),
    );

@Riverpod(keepAlive: true)
AreaRepository areaRepository(Ref ref) => AreaRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
ProjectRepository projectRepository(Ref ref) => ProjectRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
SubtaskRepository subtaskRepository(Ref ref) => SubtaskRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
TagRepository tagRepository(Ref ref) => TagRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
TaskTagRepository taskTagRepository(Ref ref) => TaskTagRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
RecurrenceRuleRepository recurrenceRuleRepository(Ref ref) =>
    RecurrenceRuleRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
RecurrenceOverrideRepository recurrenceOverrideRepository(Ref ref) =>
    RecurrenceOverrideRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

@Riverpod(keepAlive: true)
ReminderRepository reminderRepository(Ref ref) => ReminderRepository(
      _db(ref),
      _sync(ref),
      ref.watch(tombstoneServiceProvider),
    );

/// The task form's atomic save (task, subtasks, tags, reminders in one
/// transaction).
@Riverpod(keepAlive: true)
TaskSaveCoordinator taskSaveCoordinator(Ref ref) => TaskSaveCoordinator(
      _db(ref),
      ref.watch(taskRepositoryProvider),
      ref.watch(subtaskRepositoryProvider),
      ref.watch(taskTagRepositoryProvider),
      ref.watch(reminderRepositoryProvider),
      tags: ref.watch(tagRepositoryProvider),
      projects: ref.watch(projectRepositoryProvider),
    );

/// OS registrations of reminders. Local-only: no stamping, no tombstones, and
/// excluded from backups (the reconciler rebuilds it from `reminders`).
@Riverpod(keepAlive: true)
ReminderRegistrationStore reminderRegistrationStore(Ref ref) =>
    ReminderRegistrationStore(_db(ref));

/// Wall-clock source for [today]. Override in tests.
@Riverpod(keepAlive: true)
DateTime Function() clock(Ref ref) => DateTime.now;

/// Today's calendar date in the device's local time zone.
///
/// Recomputed at the next local midnight, so a screen left open overnight rolls
/// over to the new day instead of showing yesterday as "today".
@Riverpod(keepAlive: true)
LocalDate today(Ref ref) {
  final now = ref.watch(clockProvider);
  final instant = now();
  // `DateTime(y, m, d + 1)` normalises month ends and DST days correctly.
  final nextMidnight = DateTime(instant.year, instant.month, instant.day + 1);
  final timer = Timer(nextMidnight.difference(instant), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return LocalDate.today(clock: now);
}
