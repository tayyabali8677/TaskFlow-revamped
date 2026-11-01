// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tasks_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Open tasks of one smart view, live. Re-queries at local midnight because it
/// watches [todayProvider].

@ProviderFor(smartViewTasks)
final smartViewTasksProvider = SmartViewTasksFamily._();

/// Open tasks of one smart view, live. Re-queries at local midnight because it
/// watches [todayProvider].

final class SmartViewTasksProvider extends $FunctionalProvider<
        AsyncValue<List<TaskRow>>, List<TaskRow>, Stream<List<TaskRow>>>
    with $FutureModifier<List<TaskRow>>, $StreamProvider<List<TaskRow>> {
  /// Open tasks of one smart view, live. Re-queries at local midnight because it
  /// watches [todayProvider].
  SmartViewTasksProvider._(
      {required SmartViewTasksFamily super.from,
      required (
        SmartView, {
        TaskFilter filter,
        TaskSort? sort,
      })
          super.argument})
      : super(
          retry: null,
          name: r'smartViewTasksProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$smartViewTasksHash();

  @override
  String toString() {
    return r'smartViewTasksProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<TaskRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TaskRow>> create(Ref ref) {
    final argument = this.argument as (
      SmartView, {
      TaskFilter filter,
      TaskSort? sort,
    });
    return smartViewTasks(
      ref,
      argument.$1,
      filter: argument.filter,
      sort: argument.sort,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SmartViewTasksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$smartViewTasksHash() => r'46f316288e3f53d9b5f79bc6f448b350a6161e86';

/// Open tasks of one smart view, live. Re-queries at local midnight because it
/// watches [todayProvider].

final class SmartViewTasksFamily extends $Family
    with
        $FunctionalFamilyOverride<
            Stream<List<TaskRow>>,
            (
              SmartView, {
              TaskFilter filter,
              TaskSort? sort,
            })> {
  SmartViewTasksFamily._()
      : super(
          retry: null,
          name: r'smartViewTasksProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Open tasks of one smart view, live. Re-queries at local midnight because it
  /// watches [todayProvider].

  SmartViewTasksProvider call(
    SmartView view, {
    TaskFilter filter = TaskFilter.none,
    TaskSort? sort,
  }) =>
      SmartViewTasksProvider._(argument: (
        view,
        filter: filter,
        sort: sort,
      ), from: this);

  @override
  String toString() => r'smartViewTasksProvider';
}

/// Open task count per smart view, derived in SQL and never stored.

@ProviderFor(smartViewCounts)
final smartViewCountsProvider = SmartViewCountsProvider._();

/// Open task count per smart view, derived in SQL and never stored.

final class SmartViewCountsProvider extends $FunctionalProvider<
        AsyncValue<Map<SmartView, int>>,
        Map<SmartView, int>,
        Stream<Map<SmartView, int>>>
    with
        $FutureModifier<Map<SmartView, int>>,
        $StreamProvider<Map<SmartView, int>> {
  /// Open task count per smart view, derived in SQL and never stored.
  SmartViewCountsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'smartViewCountsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$smartViewCountsHash();

  @$internal
  @override
  $StreamProviderElement<Map<SmartView, int>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<Map<SmartView, int>> create(Ref ref) {
    return smartViewCounts(ref);
  }
}

String _$smartViewCountsHash() => r'5f371cdbfbda60aa401e81b5e03a4a4ff9d37717';

/// Live tasks of a project, or the project-less ones for a null id.

@ProviderFor(projectTasks)
final projectTasksProvider = ProjectTasksFamily._();

/// Live tasks of a project, or the project-less ones for a null id.

final class ProjectTasksProvider extends $FunctionalProvider<
        AsyncValue<List<TaskRow>>, List<TaskRow>, Stream<List<TaskRow>>>
    with $FutureModifier<List<TaskRow>>, $StreamProvider<List<TaskRow>> {
  /// Live tasks of a project, or the project-less ones for a null id.
  ProjectTasksProvider._(
      {required ProjectTasksFamily super.from,
      required (
        String?, {
        TaskFilter filter,
        TaskSort? sort,
      })
          super.argument})
      : super(
          retry: null,
          name: r'projectTasksProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$projectTasksHash();

  @override
  String toString() {
    return r'projectTasksProvider'
        ''
        '$argument';
  }

  @$internal
  @override
  $StreamProviderElement<List<TaskRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TaskRow>> create(Ref ref) {
    final argument = this.argument as (
      String?, {
      TaskFilter filter,
      TaskSort? sort,
    });
    return projectTasks(
      ref,
      argument.$1,
      filter: argument.filter,
      sort: argument.sort,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is ProjectTasksProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$projectTasksHash() => r'755d0b7a0cd459caeba51ee52c9a2c6d0027a394';

/// Live tasks of a project, or the project-less ones for a null id.

final class ProjectTasksFamily extends $Family
    with
        $FunctionalFamilyOverride<
            Stream<List<TaskRow>>,
            (
              String?, {
              TaskFilter filter,
              TaskSort? sort,
            })> {
  ProjectTasksFamily._()
      : super(
          retry: null,
          name: r'projectTasksProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// Live tasks of a project, or the project-less ones for a null id.

  ProjectTasksProvider call(
    String? projectId, {
    TaskFilter filter = TaskFilter.none,
    TaskSort? sort = TaskSort.manual,
  }) =>
      ProjectTasksProvider._(argument: (
        projectId,
        filter: filter,
        sort: sort,
      ), from: this);

  @override
  String toString() => r'projectTasksProvider';
}

/// One task, or null once it is deleted (a detail route must show a calm
/// "gone" state, never crash on a stale id).

@ProviderFor(taskById)
final taskByIdProvider = TaskByIdFamily._();

/// One task, or null once it is deleted (a detail route must show a calm
/// "gone" state, never crash on a stale id).

final class TaskByIdProvider extends $FunctionalProvider<AsyncValue<TaskRow?>,
        TaskRow?, Stream<TaskRow?>>
    with $FutureModifier<TaskRow?>, $StreamProvider<TaskRow?> {
  /// One task, or null once it is deleted (a detail route must show a calm
  /// "gone" state, never crash on a stale id).
  TaskByIdProvider._(
      {required TaskByIdFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'taskByIdProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$taskByIdHash();

  @override
  String toString() {
    return r'taskByIdProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<TaskRow?> $createElement($ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<TaskRow?> create(Ref ref) {
    final argument = this.argument as String;
    return taskById(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TaskByIdProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$taskByIdHash() => r'bed4168d7bc9a9be62ee30c2e89d1c8c32af2f35';

/// One task, or null once it is deleted (a detail route must show a calm
/// "gone" state, never crash on a stale id).

final class TaskByIdFamily extends $Family
    with $FunctionalFamilyOverride<Stream<TaskRow?>, String> {
  TaskByIdFamily._()
      : super(
          retry: null,
          name: r'taskByIdProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  /// One task, or null once it is deleted (a detail route must show a calm
  /// "gone" state, never crash on a stale id).

  TaskByIdProvider call(
    String id,
  ) =>
      TaskByIdProvider._(argument: id, from: this);

  @override
  String toString() => r'taskByIdProvider';
}

@ProviderFor(subtasksOf)
final subtasksOfProvider = SubtasksOfFamily._();

final class SubtasksOfProvider extends $FunctionalProvider<
        AsyncValue<List<SubtaskRow>>,
        List<SubtaskRow>,
        Stream<List<SubtaskRow>>>
    with $FutureModifier<List<SubtaskRow>>, $StreamProvider<List<SubtaskRow>> {
  SubtasksOfProvider._(
      {required SubtasksOfFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'subtasksOfProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtasksOfHash();

  @override
  String toString() {
    return r'subtasksOfProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<SubtaskRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<SubtaskRow>> create(Ref ref) {
    final argument = this.argument as String;
    return subtasksOf(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SubtasksOfProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$subtasksOfHash() => r'b97b6d2ad36444c764a3e32ab43c46e26c2cee3d';

final class SubtasksOfFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<SubtaskRow>>, String> {
  SubtasksOfFamily._()
      : super(
          retry: null,
          name: r'subtasksOfProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  SubtasksOfProvider call(
    String taskId,
  ) =>
      SubtasksOfProvider._(argument: taskId, from: this);

  @override
  String toString() => r'subtasksOfProvider';
}

@ProviderFor(subtaskProgress)
final subtaskProgressProvider = SubtaskProgressFamily._();

final class SubtaskProgressProvider extends $FunctionalProvider<
        AsyncValue<SubtaskProgress>, SubtaskProgress, Stream<SubtaskProgress>>
    with $FutureModifier<SubtaskProgress>, $StreamProvider<SubtaskProgress> {
  SubtaskProgressProvider._(
      {required SubtaskProgressFamily super.from,
      required String super.argument})
      : super(
          retry: null,
          name: r'subtaskProgressProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$subtaskProgressHash();

  @override
  String toString() {
    return r'subtaskProgressProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<SubtaskProgress> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<SubtaskProgress> create(Ref ref) {
    final argument = this.argument as String;
    return subtaskProgress(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is SubtaskProgressProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$subtaskProgressHash() => r'6fc9bc7a4fdd028e934e43d2453a44ebce948ed4';

final class SubtaskProgressFamily extends $Family
    with $FunctionalFamilyOverride<Stream<SubtaskProgress>, String> {
  SubtaskProgressFamily._()
      : super(
          retry: null,
          name: r'subtaskProgressProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  SubtaskProgressProvider call(
    String taskId,
  ) =>
      SubtaskProgressProvider._(argument: taskId, from: this);

  @override
  String toString() => r'subtaskProgressProvider';
}

@ProviderFor(tagsOfTask)
final tagsOfTaskProvider = TagsOfTaskFamily._();

final class TagsOfTaskProvider extends $FunctionalProvider<
        AsyncValue<List<TagRow>>, List<TagRow>, Stream<List<TagRow>>>
    with $FutureModifier<List<TagRow>>, $StreamProvider<List<TagRow>> {
  TagsOfTaskProvider._(
      {required TagsOfTaskFamily super.from, required String super.argument})
      : super(
          retry: null,
          name: r'tagsOfTaskProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$tagsOfTaskHash();

  @override
  String toString() {
    return r'tagsOfTaskProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $StreamProviderElement<List<TagRow>> $createElement(
          $ProviderPointer pointer) =>
      $StreamProviderElement(pointer);

  @override
  Stream<List<TagRow>> create(Ref ref) {
    final argument = this.argument as String;
    return tagsOfTask(
      ref,
      argument,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is TagsOfTaskProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$tagsOfTaskHash() => r'73ebd5e713586fd8ff45ce49f5440add93e45848';

final class TagsOfTaskFamily extends $Family
    with $FunctionalFamilyOverride<Stream<List<TagRow>>, String> {
  TagsOfTaskFamily._()
      : super(
          retry: null,
          name: r'tagsOfTaskProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  TagsOfTaskProvider call(
    String taskId,
  ) =>
      TagsOfTaskProvider._(argument: taskId, from: this);

  @override
  String toString() => r'tagsOfTaskProvider';
}
