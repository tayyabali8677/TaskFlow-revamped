// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The working database. Closed when the provider scope is disposed.

@ProviderFor(database)
final databaseProvider = DatabaseProvider._();

/// The working database. Closed when the provider scope is disposed.

final class DatabaseProvider extends $FunctionalProvider<
        AsyncValue<TaskFlowDatabase>,
        TaskFlowDatabase,
        FutureOr<TaskFlowDatabase>>
    with $FutureModifier<TaskFlowDatabase>, $FutureProvider<TaskFlowDatabase> {
  /// The working database. Closed when the provider scope is disposed.
  DatabaseProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'databaseProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$databaseHash();

  @$internal
  @override
  $FutureProviderElement<TaskFlowDatabase> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<TaskFlowDatabase> create(Ref ref) {
    return database(ref);
  }
}

String _$databaseHash() => r'dc30a807308012911e161bd439b34bb8b54c0d6f';

/// This install's [DeviceId]: generated on first launch, read back afterwards.

@ProviderFor(device)
final deviceProvider = DeviceProvider._();

/// This install's [DeviceId]: generated on first launch, read back afterwards.

final class DeviceProvider extends $FunctionalProvider<AsyncValue<DeviceId>,
        DeviceId, FutureOr<DeviceId>>
    with $FutureModifier<DeviceId>, $FutureProvider<DeviceId> {
  /// This install's [DeviceId]: generated on first launch, read back afterwards.
  DeviceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'deviceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$deviceHash();

  @$internal
  @override
  $FutureProviderElement<DeviceId> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<DeviceId> create(Ref ref) {
    return device(ref);
  }
}

String _$deviceHash() => r'83c17fadcbd24da6091ec6533a19452a93a495b2';

/// The one clock that stamps every write on this install.

@ProviderFor(syncContext)
final syncContextProvider = SyncContextProvider._();

/// The one clock that stamps every write on this install.

final class SyncContextProvider extends $FunctionalProvider<
        AsyncValue<SyncContext>, SyncContext, FutureOr<SyncContext>>
    with $FutureModifier<SyncContext>, $FutureProvider<SyncContext> {
  /// The one clock that stamps every write on this install.
  SyncContextProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'syncContextProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$syncContextHash();

  @$internal
  @override
  $FutureProviderElement<SyncContext> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SyncContext> create(Ref ref) {
    return syncContext(ref);
  }
}

String _$syncContextHash() => r'488b98b883c5e91be0c4d1bb4078177d3a497495';

@ProviderFor(tombstoneService)
final tombstoneServiceProvider = TombstoneServiceProvider._();

final class TombstoneServiceProvider extends $FunctionalProvider<
    TombstoneService,
    TombstoneService,
    TombstoneService> with $Provider<TombstoneService> {
  TombstoneServiceProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tombstoneServiceProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tombstoneServiceHash();

  @$internal
  @override
  $ProviderElement<TombstoneService> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TombstoneService create(Ref ref) {
    return tombstoneService(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TombstoneService value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TombstoneService>(value),
    );
  }
}

String _$tombstoneServiceHash() => r'fb8ae7af21361fde5efe7eb2e7132a908a13c0b4';

@ProviderFor(taskRepository)
final taskRepositoryProvider = TaskRepositoryProvider._();

final class TaskRepositoryProvider
    extends $FunctionalProvider<TaskRepository, TaskRepository, TaskRepository>
    with $Provider<TaskRepository> {
  TaskRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'taskRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$taskRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaskRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaskRepository create(Ref ref) {
    return taskRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskRepository>(value),
    );
  }
}

String _$taskRepositoryHash() => r'309c9fd6c23db70e9054234aca42d7ff925ecc92';

@ProviderFor(areaRepository)
final areaRepositoryProvider = AreaRepositoryProvider._();

final class AreaRepositoryProvider
    extends $FunctionalProvider<AreaRepository, AreaRepository, AreaRepository>
    with $Provider<AreaRepository> {
  AreaRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'areaRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$areaRepositoryHash();

  @$internal
  @override
  $ProviderElement<AreaRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AreaRepository create(Ref ref) {
    return areaRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AreaRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AreaRepository>(value),
    );
  }
}

String _$areaRepositoryHash() => r'd345829ad217ee7718ee15271aef1966c4eb82cd';

@ProviderFor(projectRepository)
final projectRepositoryProvider = ProjectRepositoryProvider._();

final class ProjectRepositoryProvider extends $FunctionalProvider<
    ProjectRepository,
    ProjectRepository,
    ProjectRepository> with $Provider<ProjectRepository> {
  ProjectRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'projectRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectRepositoryHash();

  @$internal
  @override
  $ProviderElement<ProjectRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ProjectRepository create(Ref ref) {
    return projectRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProjectRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProjectRepository>(value),
    );
  }
}

String _$projectRepositoryHash() => r'54f5e1a6c7d643544766d4012fa8c98658c5b407';

@ProviderFor(subtaskRepository)
final subtaskRepositoryProvider = SubtaskRepositoryProvider._();

final class SubtaskRepositoryProvider extends $FunctionalProvider<
    SubtaskRepository,
    SubtaskRepository,
    SubtaskRepository> with $Provider<SubtaskRepository> {
  SubtaskRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'subtaskRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtaskRepositoryHash();

  @$internal
  @override
  $ProviderElement<SubtaskRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SubtaskRepository create(Ref ref) {
    return subtaskRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SubtaskRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SubtaskRepository>(value),
    );
  }
}

String _$subtaskRepositoryHash() => r'41fbef5428b369aa4acb23e9e506a49e20b24f5a';

@ProviderFor(tagRepository)
final tagRepositoryProvider = TagRepositoryProvider._();

final class TagRepositoryProvider
    extends $FunctionalProvider<TagRepository, TagRepository, TagRepository>
    with $Provider<TagRepository> {
  TagRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'tagRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tagRepositoryHash();

  @$internal
  @override
  $ProviderElement<TagRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TagRepository create(Ref ref) {
    return tagRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TagRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TagRepository>(value),
    );
  }
}

String _$tagRepositoryHash() => r'8e5af1501276e9a51654b464ea8e70a759dee35a';

@ProviderFor(taskTagRepository)
final taskTagRepositoryProvider = TaskTagRepositoryProvider._();

final class TaskTagRepositoryProvider extends $FunctionalProvider<
    TaskTagRepository,
    TaskTagRepository,
    TaskTagRepository> with $Provider<TaskTagRepository> {
  TaskTagRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'taskTagRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$taskTagRepositoryHash();

  @$internal
  @override
  $ProviderElement<TaskTagRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaskTagRepository create(Ref ref) {
    return taskTagRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskTagRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskTagRepository>(value),
    );
  }
}

String _$taskTagRepositoryHash() => r'5031ccb273ef0437e0eefabc6c7d2df4ee7baa29';

@ProviderFor(recurrenceRuleRepository)
final recurrenceRuleRepositoryProvider = RecurrenceRuleRepositoryProvider._();

final class RecurrenceRuleRepositoryProvider extends $FunctionalProvider<
    RecurrenceRuleRepository,
    RecurrenceRuleRepository,
    RecurrenceRuleRepository> with $Provider<RecurrenceRuleRepository> {
  RecurrenceRuleRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'recurrenceRuleRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recurrenceRuleRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecurrenceRuleRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RecurrenceRuleRepository create(Ref ref) {
    return recurrenceRuleRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecurrenceRuleRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecurrenceRuleRepository>(value),
    );
  }
}

String _$recurrenceRuleRepositoryHash() =>
    r'3ffdcb7a9b12ed6515e93322c401b2c694bd65f9';

@ProviderFor(recurrenceOverrideRepository)
final recurrenceOverrideRepositoryProvider =
    RecurrenceOverrideRepositoryProvider._();

final class RecurrenceOverrideRepositoryProvider extends $FunctionalProvider<
    RecurrenceOverrideRepository,
    RecurrenceOverrideRepository,
    RecurrenceOverrideRepository> with $Provider<RecurrenceOverrideRepository> {
  RecurrenceOverrideRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'recurrenceOverrideRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$recurrenceOverrideRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecurrenceOverrideRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  RecurrenceOverrideRepository create(Ref ref) {
    return recurrenceOverrideRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecurrenceOverrideRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecurrenceOverrideRepository>(value),
    );
  }
}

String _$recurrenceOverrideRepositoryHash() =>
    r'b1dca3b8e19a63f01add8d5222c52548ba928343';

@ProviderFor(reminderRepository)
final reminderRepositoryProvider = ReminderRepositoryProvider._();

final class ReminderRepositoryProvider extends $FunctionalProvider<
    ReminderRepository,
    ReminderRepository,
    ReminderRepository> with $Provider<ReminderRepository> {
  ReminderRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderRepositoryHash();

  @$internal
  @override
  $ProviderElement<ReminderRepository> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderRepository create(Ref ref) {
    return reminderRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderRepository>(value),
    );
  }
}

String _$reminderRepositoryHash() =>
    r'a6b6130c54c682a3a0b886bc826262b466efdf77';

/// The task form's atomic save (task, subtasks, tags, reminders in one
/// transaction).

@ProviderFor(taskSaveCoordinator)
final taskSaveCoordinatorProvider = TaskSaveCoordinatorProvider._();

/// The task form's atomic save (task, subtasks, tags, reminders in one
/// transaction).

final class TaskSaveCoordinatorProvider extends $FunctionalProvider<
    TaskSaveCoordinator,
    TaskSaveCoordinator,
    TaskSaveCoordinator> with $Provider<TaskSaveCoordinator> {
  /// The task form's atomic save (task, subtasks, tags, reminders in one
  /// transaction).
  TaskSaveCoordinatorProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'taskSaveCoordinatorProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$taskSaveCoordinatorHash();

  @$internal
  @override
  $ProviderElement<TaskSaveCoordinator> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  TaskSaveCoordinator create(Ref ref) {
    return taskSaveCoordinator(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TaskSaveCoordinator value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TaskSaveCoordinator>(value),
    );
  }
}

String _$taskSaveCoordinatorHash() =>
    r'9aa008ede859d1a369bd1d58ef6205f6642d342c';

/// OS registrations of reminders. Local-only: no stamping, no tombstones, and
/// excluded from backups (the reconciler rebuilds it from `reminders`).

@ProviderFor(reminderRegistrationStore)
final reminderRegistrationStoreProvider = ReminderRegistrationStoreProvider._();

/// OS registrations of reminders. Local-only: no stamping, no tombstones, and
/// excluded from backups (the reconciler rebuilds it from `reminders`).

final class ReminderRegistrationStoreProvider extends $FunctionalProvider<
    ReminderRegistrationStore,
    ReminderRegistrationStore,
    ReminderRegistrationStore> with $Provider<ReminderRegistrationStore> {
  /// OS registrations of reminders. Local-only: no stamping, no tombstones, and
  /// excluded from backups (the reconciler rebuilds it from `reminders`).
  ReminderRegistrationStoreProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'reminderRegistrationStoreProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$reminderRegistrationStoreHash();

  @$internal
  @override
  $ProviderElement<ReminderRegistrationStore> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  ReminderRegistrationStore create(Ref ref) {
    return reminderRegistrationStore(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReminderRegistrationStore value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReminderRegistrationStore>(value),
    );
  }
}

String _$reminderRegistrationStoreHash() =>
    r'126d2db84920d6c13414c9bb98e241faf45d2e98';

/// Wall-clock source for [today]. Override in tests.

@ProviderFor(clock)
final clockProvider = ClockProvider._();

/// Wall-clock source for [today]. Override in tests.

final class ClockProvider extends $FunctionalProvider<
    DateTime Function(),
    DateTime Function(),
    DateTime Function()> with $Provider<DateTime Function()> {
  /// Wall-clock source for [today]. Override in tests.
  ClockProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'clockProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$clockHash();

  @$internal
  @override
  $ProviderElement<DateTime Function()> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  DateTime Function() create(Ref ref) {
    return clock(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateTime Function() value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateTime Function()>(value),
    );
  }
}

String _$clockHash() => r'3f65ad34ac6fcd532de9004042bdf2ed2bd85b13';

/// Today's calendar date in the device's local time zone.
///
/// Recomputed at the next local midnight, so a screen left open overnight rolls
/// over to the new day instead of showing yesterday as "today".

@ProviderFor(today)
final todayProvider = TodayProvider._();

/// Today's calendar date in the device's local time zone.
///
/// Recomputed at the next local midnight, so a screen left open overnight rolls
/// over to the new day instead of showing yesterday as "today".

final class TodayProvider
    extends $FunctionalProvider<LocalDate, LocalDate, LocalDate>
    with $Provider<LocalDate> {
  /// Today's calendar date in the device's local time zone.
  ///
  /// Recomputed at the next local midnight, so a screen left open overnight rolls
  /// over to the new day instead of showing yesterday as "today".
  TodayProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'todayProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$todayHash();

  @$internal
  @override
  $ProviderElement<LocalDate> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  LocalDate create(Ref ref) {
    return today(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(LocalDate value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<LocalDate>(value),
    );
  }
}

String _$todayHash() => r'b4aa080891224ce3164457423cdcb08497cdf13b';
