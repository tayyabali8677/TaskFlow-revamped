/// What the milestone screens show (S-28), derived from milestones and their
/// linked tasks on each read.
///
/// A milestone's stored status is only ever `upcoming`, `in_progress` or
/// `completed`. "Missed" is derived (a due date in the past on a milestone that
/// is not completed), as are the days remaining or overdue and how complete
/// the linked tasks make it; none of those is a column.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// How a due date reads: [days] is negative when overdue.
enum MilestoneDue { none, today, future, overdue }

/// The due state of [view] for display.
MilestoneDue milestoneDue(MilestoneView view) {
  final d = view.daysRemaining;
  if (d == null) return MilestoneDue.none;
  if (d == 0) return MilestoneDue.today;
  return d > 0 ? MilestoneDue.future : MilestoneDue.overdue;
}

/// Milestones of one project (or all), split for display. A completed
/// milestone is listed apart from the open ones; open ones keep the person's
/// own order within a project.
final class MilestoneGroups {
  const MilestoneGroups({
    required this.missed,
    required this.open,
    required this.completed,
  });

  factory MilestoneGroups.of(List<MilestoneView> views) => MilestoneGroups(
        missed: [
          for (final v in views)
            if (v.state == MilestoneState.missed) v,
        ],
        open: [
          for (final v in views)
            if (v.state == MilestoneState.upcoming ||
                v.state == MilestoneState.inProgress)
              v,
        ],
        completed: [
          for (final v in views)
            if (v.state == MilestoneState.completed) v,
        ],
      );

  final List<MilestoneView> missed;
  final List<MilestoneView> open;
  final List<MilestoneView> completed;

  bool get isEmpty => missed.isEmpty && open.isEmpty && completed.isEmpty;
}

/// The milestones of every project with the project names, for the
/// cross-project view.
final class MilestoneOverview {
  const MilestoneOverview({required this.views, required this.projectNames});

  final List<MilestoneView> views;

  /// Project id to name.
  final Map<String, String> projectNames;

  String projectName(MilestoneView v) =>
      projectNames[v.milestone.projectId] ?? '';
}

/// A project's task as the milestone linker shows it.
final class LinkableTask {
  const LinkableTask({
    required this.task,
    required this.linkedHere,
    required this.otherMilestone,
  });

  final TaskRow task;

  /// Already linked to this milestone.
  final bool linkedHere;

  /// The name of another milestone it is linked to, or null.
  final String? otherMilestone;
}

/// The nodes of the timeline strip: dated milestones in date order, at most
/// [max] of them, the nearest to [today] first when there are more.
List<MilestoneView> timelineNodes(
  List<MilestoneView> views, {
  required LocalDate today,
  int max = 6,
}) {
  final dated = [
    for (final v in views)
      if (v.milestone.dueDate != null) v,
  ]..sort((a, b) {
      final byDate = a.milestone.dueDate!.compareTo(b.milestone.dueDate!);
      return byDate != 0 ? byDate : a.milestone.position - b.milestone.position;
    });
  if (dated.length <= max) return dated;
  // More than fit: keep the ones around today (by distance), then re-sort.
  final byDistance = [...dated]..sort((a, b) {
      int dist(MilestoneView v) =>
          (v.milestone.dueDate!.epochDay - today.epochDay).abs();
      return dist(a).compareTo(dist(b));
    });
  final kept = byDistance.take(max).toSet();
  return [
    for (final v in dated)
      if (kept.contains(v)) v,
  ];
}
