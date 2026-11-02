/// Milestones across all projects (S-28 cross-project view): what is missed,
/// what is coming up soonest, and what is done, each with its project.
///
/// Computed from the milestones and their tasks on each read. A project is a
/// link to its detail, where the milestone can be edited in place.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'milestone_actions.dart';
import 'milestone_widgets.dart';
import 'milestones_model.dart';
import 'milestones_providers.dart';

const double _maxWidth = 1000;

class MilestonesOverviewScreen extends ConsumerStatefulWidget {
  const MilestonesOverviewScreen({super.key});

  @override
  ConsumerState<MilestonesOverviewScreen> createState() =>
      _MilestonesOverviewScreenState();
}

class _MilestonesOverviewScreenState
    extends ConsumerState<MilestonesOverviewScreen> {
  late final MilestoneActions _actions = MilestoneActions(context, ref);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final overview = ref.watch(milestoneOverviewProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('milestones'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s8),
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.milesOverviewTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                TfButton.tertiary(
                  label: l10n.milesProjectsLink,
                  onPressed: () => goBackOr(context, const ProjectsRoute()),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s5),
            overview.when(
              skipLoadingOnReload: true,
              loading: () => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
                twoLines: true,
              ),
              error: (e, _) => TfErrorState.component(
                title: l10n.milesLoadErrorTitle,
                message: l10n.milesLoadError,
                retryLabel: l10n.milesRetry,
                onRetry: () => ref.invalidate(milestoneOverviewProvider),
              ),
              data: (data) {
                final groups = MilestoneGroups.of(data.views);
                if (groups.isEmpty) {
                  return TfEmptyState.firstUse(
                    key: const ValueKey('milestones-overview-empty'),
                    title: l10n.milesOverviewEmptyTitle,
                    message: l10n.milesOverviewEmptyBody,
                    actionLabel: l10n.milesProjectsLink,
                    onAction: () => const ProjectsRoute().go(context),
                  );
                }
                Widget group(String title, List<MilestoneView> views) {
                  if (views.isEmpty) return const SizedBox.shrink();
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(title, style: theme.textTheme.titleMedium),
                      ),
                      for (final v in views)
                        MilestoneTile(
                          key: ValueKey('milestone-${v.milestone.id}'),
                          view: v,
                          actions: _actions,
                          projectName: data.projectName(v),
                          onOpenProject: () =>
                              ProjectDetailRoute(v.milestone.projectId)
                                  .go(context),
                        ),
                      const SizedBox(height: TfSpacing.s5),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    group(l10n.milesGroupMissed, groups.missed),
                    group(l10n.milesGroupOpen, groups.open),
                    group(l10n.milesGroupCompleted, groups.completed),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
