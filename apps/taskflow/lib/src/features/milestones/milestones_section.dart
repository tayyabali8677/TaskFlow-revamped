/// The milestones of one project (S-28), as a section of the project detail.
///
/// A public widget with one input, the project id: the project detail embeds
/// it without knowing anything about milestones. It shows the project's own
/// order (a person can move a milestone up or down), the state of each in words,
/// the days remaining or overdue and how many of its linked tasks are done. On
/// a wide window a timeline strip of the dated ones sits above the list; on a
/// phone it is the vertical list alone, with the dates prominent.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'milestone_actions.dart';
import 'milestone_forms.dart';
import 'milestone_widgets.dart';
import 'milestones_model.dart';
import 'milestones_providers.dart';

/// Width from which the timeline strip is shown above the list.
const double milestoneTimelineBreakpoint = 720;

class MilestonesSection extends ConsumerStatefulWidget {
  const MilestonesSection({super.key, required this.projectId});

  final String projectId;

  @override
  ConsumerState<MilestonesSection> createState() => _MilestonesSectionState();
}

class _MilestonesSectionState extends ConsumerState<MilestonesSection> {
  late final MilestoneActions _actions = MilestoneActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final today = ref.watch(todayProvider);
    final views = ref.watch(projectMilestonesProvider(widget.projectId));
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Column(
      key: const ValueKey('milestones-section'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.milesTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s2,
              children: [
                TfButton.tertiary(
                  label: l10n.milesAllLink,
                  onPressed: () => const MilestonesRoute().go(context),
                ),
                TfButton.secondary(
                  label: l10n.milesAdd,
                  onPressed: () =>
                      openMilestoneForm(context, projectId: widget.projectId),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        views.when(
          skipLoadingOnReload: true,
          loading: () => TfSkeletonList(
            semanticLabel: l10n.commonLoading,
            rows: 2,
            twoLines: true,
          ),
          error: (e, _) => TfErrorState.component(
            title: l10n.milesLoadErrorTitle,
            message: l10n.milesLoadError,
            retryLabel: l10n.milesRetry,
            onRetry: () =>
                ref.invalidate(projectMilestonesProvider(widget.projectId)),
          ),
          data: (data) {
            if (data.isEmpty) {
              return Text(
                key: const ValueKey('milestones-empty'),
                l10n.milesEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              );
            }
            final ids = [for (final v in data) v.milestone.id];
            return LayoutBuilder(
              builder: (context, box) {
                final nodes = timelineNodes(data, today: today);
                final strip = box.maxWidth >= milestoneTimelineBreakpoint &&
                    scale <= 1.35 &&
                    nodes.length >= 2;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (strip) ...[
                      MilestoneTimeline(nodes: nodes, today: today),
                      const SizedBox(height: TfSpacing.s4),
                    ],
                    for (var i = 0; i < data.length; i++) ...[
                      if (i > 0) Divider(height: 1, color: c.borderDivider),
                      MilestoneTile(
                        key: ValueKey('milestone-${data[i].milestone.id}'),
                        view: data[i],
                        actions: _actions,
                        ordered: ids,
                        index: i,
                      ),
                    ],
                  ],
                );
              },
            );
          },
        ),
      ],
    );
  }
}
