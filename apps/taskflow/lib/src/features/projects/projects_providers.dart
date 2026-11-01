/// Project streams: the grouped overview, one project, and its derived counts.
library;

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/providers.dart';

part 'projects_providers.g.dart';

/// Projects grouped by area (empty areas kept, unassigned group last).
@riverpod
Stream<List<ProjectGroup>> projectsGrouped(Ref ref) =>
    ref.watch(projectRepositoryProvider).watchGroupedByArea();

/// Every live project, flat.
@riverpod
Stream<List<ProjectRow>> projectsAll(Ref ref) =>
    ref.watch(projectRepositoryProvider).watchAll();

/// One project, or null when it is missing or deleted (a stale route shows a
/// calm "gone" state).
@riverpod
AsyncValue<ProjectRow?> projectById(Ref ref, String id) => ref
    .watch(projectsAllProvider)
    .whenData((all) => all.where((p) => p.id == id).firstOrNull);

/// Derived open, done and overdue counts of one project, live.
@riverpod
Stream<ProjectTaskCounts> projectCounts(Ref ref, String projectId) => ref
    .watch(projectRepositoryProvider)
    .watchTaskCounts(projectId, ref.watch(todayProvider));
