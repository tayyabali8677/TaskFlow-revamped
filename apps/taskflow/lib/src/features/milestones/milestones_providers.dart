/// Live data of the milestone screens (S-28).
///
/// Each list is recomputed whenever a milestone or a task changes (also when
/// sync writes one), so a task finished in the Tasks screen moves the progress
/// of its milestone without a refresh.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';

import '../../di/life_providers.dart';
import '../../di/providers.dart';
import '../wellness/wellbeing_providers.dart' show anyChange;
import 'milestones_model.dart';

/// The milestones of one project with their derived state, in the order the
/// person set.
final projectMilestonesProvider = StreamProvider.autoDispose
    .family<List<MilestoneView>, String>((ref, projectId) {
  final repo = ref.watch(milestoneRepositoryProvider);
  final today = ref.watch(todayProvider);
  return anyChange([
    repo.watchForProject(projectId),
    ref.watch(milestoneChangesProvider),
  ]).asyncMap((_) => repo.viewsForProject(projectId, today));
});

/// Every project's milestones, soonest due first, with the project names.
final milestoneOverviewProvider =
    StreamProvider.autoDispose<MilestoneOverview>((ref) {
  final repo = ref.watch(milestoneRepositoryProvider);
  final projects = ref.watch(projectRepositoryProvider);
  final today = ref.watch(todayProvider);
  return anyChange([
    projects.watchAll(),
    ref.watch(milestoneChangesProvider),
  ]).asyncMap((_) async {
    final names = {
      for (final p in await projects.watchAll().first) p.id: p.name,
    };
    return MilestoneOverview(
      views: await repo.viewsAll(today),
      projectNames: names,
    );
  });
});

/// The project's tasks with whether each is linked to [milestoneId], for the
/// task linker.
final linkableTasksProvider = StreamProvider.autoDispose
    .family<List<LinkableTask>, String>((ref, milestoneId) async* {
  final repo = ref.watch(milestoneRepositoryProvider);
  final tasks = ref.watch(taskRepositoryProvider);
  Future<List<LinkableTask>> load() async {
    final milestone = await repo.find(milestoneId);
    if (milestone == null) return const [];
    final names = {
      for (final m in await repo.listForProject(milestone.projectId))
        m.id: m.name,
    };
    return [
      for (final t in await tasks.listForProject(milestone.projectId))
        LinkableTask(
          task: t,
          linkedHere: t.milestoneId == milestoneId,
          otherMilestone: t.milestoneId == null || t.milestoneId == milestoneId
              ? null
              : names[t.milestoneId],
        ),
    ];
  }

  yield await load();
  await for (final _ in ref.watch(milestoneChangesProvider)) {
    yield await load();
  }
});
