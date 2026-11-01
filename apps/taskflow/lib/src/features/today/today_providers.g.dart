// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'today_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Open tasks due today or earlier, live.

@ProviderFor(openDueTasks)
final openDueTasksProvider = OpenDueTasksProvider._();

/// Open tasks due today or earlier, live.

final class OpenDueTasksProvider extends $FunctionalProvider<
        AsyncValue<List<TaskRow>>, List<TaskRow>, Stream<List<TaskRow>>>
    with $FutureModifier<List<TaskRow>>, $StreamProvider<List<TaskRow>> {
  /// Open tasks due today or earlier, live.
  OpenDueTasksProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'openDueTasksProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$openDueTasksHash();

  @$internal
  @override
  $StreamProviderElement<List<TaskRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TaskRow>> create(Ref ref) {
    return openDueTasks(ref);
  }
}

String _$openDueTasksHash() => r'0429ad20b64855f3893917369d57ee7bfa78c02e';

/// Count of tasks due by today that were completed since local midnight.

@ProviderFor(completedTodayCount)
final completedTodayCountProvider = CompletedTodayCountProvider._();

/// Count of tasks due by today that were completed since local midnight.

final class CompletedTodayCountProvider
    extends $FunctionalProvider<AsyncValue<int>, int, Stream<int>>
    with $FutureModifier<int>, $StreamProvider<int> {
  /// Count of tasks due by today that were completed since local midnight.
  CompletedTodayCountProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'completedTodayCountProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$completedTodayCountHash();

  @$internal
  @override
  $StreamProviderElement<int> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<int> create(Ref ref) {
    return completedTodayCount(ref);
  }
}

String _$completedTodayCountHash() =>
    r'38b4cb0c7bd47417de0006770ff1c179ff700d50';

/// Whether any live task exists.

@ProviderFor(hasAnyTask)
final hasAnyTaskProvider = HasAnyTaskProvider._();

/// Whether any live task exists.

final class HasAnyTaskProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, Stream<bool>>
    with $FutureModifier<bool>, $StreamProvider<bool> {
  /// Whether any live task exists.
  HasAnyTaskProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'hasAnyTaskProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$hasAnyTaskHash();

  @$internal
  @override
  $StreamProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<bool> create(Ref ref) {
    return hasAnyTask(ref);
  }
}

String _$hasAnyTaskHash() => r'bab5a3c467c80aa589c178764c61cdf97727b22c';

/// The display name of a project, or null if it is missing or deleted (the
/// row then simply shows no project, never an error: OVR 4.3).

@ProviderFor(projectName)
final projectNameProvider = ProjectNameFamily._();

/// The display name of a project, or null if it is missing or deleted (the
/// row then simply shows no project, never an error: OVR 4.3).

final class ProjectNameProvider
    extends $FunctionalProvider<AsyncValue<String?>, String?, FutureOr<String?>>
    with $FutureModifier<String?>, $FutureProvider<String?> {
  /// The display name of a project, or null if it is missing or deleted (the
  /// row then simply shows no project, never an error: OVR 4.3).
  ProjectNameProvider._(
      {required ProjectNameFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'projectNameProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectNameHash();

  @override
  String toString() {
    return r'projectNameProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<String?> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<String?> create(Ref ref) {
    final argument = this.argument as String;
    return projectName(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProjectNameProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$projectNameHash() => r'6ff8e8eb77da3a1b6ae9e43826e7ed306e0a6684';

/// The display name of a project, or null if it is missing or deleted (the
/// row then simply shows no project, never an error: OVR 4.3).

final class ProjectNameFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<String?>, String> {
  ProjectNameFamily._()
      : super(
          retry: null,
          name: r'projectNameProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// The display name of a project, or null if it is missing or deleted (the
  /// row then simply shows no project, never an error: OVR 4.3).

  ProjectNameProvider call(
    String projectId,
  ) =>
      ProjectNameProvider._(argument: projectId, from: this);

  @override
  String toString() => r'projectNameProvider';
}

/// The three streams folded into one value. Loading until all three have
/// produced, an error if any failed, so the screen never flashes a false
/// "nothing due" (OVR 4.2: never show a false zero).

@ProviderFor(todayData)
final todayDataProvider = TodayDataProvider._();

/// The three streams folded into one value. Loading until all three have
/// produced, an error if any failed, so the screen never flashes a false
/// "nothing due" (OVR 4.2: never show a false zero).

final class TodayDataProvider extends $FunctionalProvider<
    AsyncValue<TodayData>,
    AsyncValue<TodayData>,
    AsyncValue<TodayData>> with $Provider<AsyncValue<TodayData>> {
  /// The three streams folded into one value. Loading until all three have
  /// produced, an error if any failed, so the screen never flashes a false
  /// "nothing due" (OVR 4.2: never show a false zero).
  TodayDataProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'todayDataProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$todayDataHash();

  @$internal
  @override
  $ProviderElement<AsyncValue<TodayData>> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AsyncValue<TodayData> create(Ref ref) {
    return todayData(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<TodayData> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<TodayData>>(value),
    );
  }
}

String _$todayDataHash() => r'04ece5e36b547a2445bd3bd7715a3fd2886ad5ee';
