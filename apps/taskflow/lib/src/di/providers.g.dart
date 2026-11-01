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

String _$databaseHash() => r'e304692862dde1b9a36e1ad1eff0a9966a6be04c';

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

String _$syncContextHash() => r'0335dba05d24ad3bd5615ff2bdfb67d25a0a0a5c';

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
