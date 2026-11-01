// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'projects_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Projects grouped by area (empty areas kept, unassigned group last).

@ProviderFor(projectsGrouped)
final projectsGroupedProvider = ProjectsGroupedProvider._();

/// Projects grouped by area (empty areas kept, unassigned group last).

final class ProjectsGroupedProvider extends $FunctionalProvider<
        AsyncValue<List<ProjectGroup>>,
        List<ProjectGroup>,
        Stream<List<ProjectGroup>>>
    with
        $FutureModifier<List<ProjectGroup>>,
        $StreamProvider<List<ProjectGroup>> {
  /// Projects grouped by area (empty areas kept, unassigned group last).
  ProjectsGroupedProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'projectsGroupedProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectsGroupedHash();

  @$internal
  @override
  $StreamProviderElement<List<ProjectGroup>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<ProjectGroup>> create(Ref ref) {
    return projectsGrouped(ref);
  }
}

String _$projectsGroupedHash() => r'3ea7422cecd40e5279544395603bffd24d9c3b81';

/// Every live project, flat.

@ProviderFor(projectsAll)
final projectsAllProvider = ProjectsAllProvider._();

/// Every live project, flat.

final class ProjectsAllProvider extends $FunctionalProvider<
        AsyncValue<List<ProjectRow>>,
        List<ProjectRow>,
        Stream<List<ProjectRow>>>
    with $FutureModifier<List<ProjectRow>>, $StreamProvider<List<ProjectRow>> {
  /// Every live project, flat.
  ProjectsAllProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'projectsAllProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectsAllHash();

  @$internal
  @override
  $StreamProviderElement<List<ProjectRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<ProjectRow>> create(Ref ref) {
    return projectsAll(ref);
  }
}

String _$projectsAllHash() => r'9d2d99d6092d23a72cdc91468d48719fe87c1779';

/// One project, or null when it is missing or deleted (a stale route shows a
/// calm "gone" state).

@ProviderFor(projectById)
final projectByIdProvider = ProjectByIdFamily._();

/// One project, or null when it is missing or deleted (a stale route shows a
/// calm "gone" state).

final class ProjectByIdProvider extends $FunctionalProvider<
    AsyncValue<ProjectRow?>,
    AsyncValue<ProjectRow?>,
    AsyncValue<ProjectRow?>> with $Provider<AsyncValue<ProjectRow?>> {
  /// One project, or null when it is missing or deleted (a stale route shows a
  /// calm "gone" state).
  ProjectByIdProvider._(
      {required ProjectByIdFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'projectByIdProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectByIdHash();

  @override
  String toString() {
    return r'projectByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $ProviderElement<AsyncValue<ProjectRow?>> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  AsyncValue<ProjectRow?> create(Ref ref) {
    final argument = this.argument as String;
    return projectById(
      ref,
      argument,
    );
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<ProjectRow?> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<ProjectRow?>>(value),
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProjectByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$projectByIdHash() => r'1a073b8d6172f936e740737c7c21ba24118831d3';

/// One project, or null when it is missing or deleted (a stale route shows a
/// calm "gone" state).

final class ProjectByIdFamily extends $Family
    with $FunctionalFamilyOverride<AsyncValue<ProjectRow?>, String> {
  ProjectByIdFamily._()
      : super(
          retry: null,
          name: r'projectByIdProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// One project, or null when it is missing or deleted (a stale route shows a
  /// calm "gone" state).

  ProjectByIdProvider call(
    String id,
  ) =>
      ProjectByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'projectByIdProvider';
}

/// Derived open, done and overdue counts of one project, live.

@ProviderFor(projectCounts)
final projectCountsProvider = ProjectCountsFamily._();

/// Derived open, done and overdue counts of one project, live.

final class ProjectCountsProvider extends $FunctionalProvider<
        AsyncValue<ProjectTaskCounts>,
        ProjectTaskCounts,
        Stream<ProjectTaskCounts>>
    with
        $FutureModifier<ProjectTaskCounts>,
        $StreamProvider<ProjectTaskCounts> {
  /// Derived open, done and overdue counts of one project, live.
  ProjectCountsProvider._(
      {required ProjectCountsFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'projectCountsProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectCountsHash();

  @override
  String toString() {
    return r'projectCountsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<ProjectTaskCounts> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<ProjectTaskCounts> create(Ref ref) {
    final argument = this.argument as String;
    return projectCounts(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProjectCountsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$projectCountsHash() => r'5b4b09029ab8e25c222714cb3ee88beed40e48ba';

/// Derived open, done and overdue counts of one project, live.

final class ProjectCountsFamily extends $Family
    with $FunctionalFamilyOverride<Stream<ProjectTaskCounts>, String> {
  ProjectCountsFamily._()
      : super(
          retry: null,
          name: r'projectCountsProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Derived open, done and overdue counts of one project, live.

  ProjectCountsProvider call(
    String projectId,
  ) =>
      ProjectCountsProvider._(argument: projectId, from: this);

  @override
  String toString() => r'projectCountsProvider';
}
