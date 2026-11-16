/// Projects with progress bars (P12-T01): active projects that still have
/// open work, each with its colour dot (the project's own colour, or none),
/// "3 of 4" and a thin bar in the accent.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show TodayProjectProgress;
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show projectsPath;
import '../../projects/entity_style.dart' show entityColour;
import '../today_board_providers.dart';
import 'panel_frame.dart';

class ProjectsPanel extends ConsumerWidget {
  const ProjectsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-projects'),
      title: l10n.dashwKindProjects,
      linkLabel: l10n
          .tdashOpenNamed(destinationLabel(context, TfDestination.projects)),
      linkPath: projectsPath,
      child: ErrorBoundary<List<TodayProjectProgress>>(
        value: ref.watch(todayProjectsProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayProjects',
        onRetry: () => ref.invalidate(todayProjectsProvider),
        loading: (_) => const PanelLoading(),
        data: (context, projects) {
          if (projects.isEmpty) return PanelMessage(l10n.tdashProjectsEmpty);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final p in projects) _ProjectLine(project: p),
            ],
          );
        },
      ),
    );
  }
}

class _ProjectLine extends StatelessWidget {
  const _ProjectLine({required this.project});

  final TodayProjectProgress project;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final colour = entityColour(project.colour);
    return Semantics(
      container: true,
      label: l10n.tdashProjectSemantics(
        project.name,
        project.done,
        project.total,
        project.percent,
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: TfSpacing.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: colour ?? c.textMuted,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Text(
                    project.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium,
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Text(
                  l10n.tdashProjectLine(project.done, project.total),
                  style: TfTextStyles.numerals(
                    context,
                    size: 14,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s2),
            PanelBar(value: project.percent / 100),
          ],
        ),
      ),
    );
  }
}
