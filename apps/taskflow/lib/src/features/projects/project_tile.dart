/// One project as a card or a list row: icon, name, status, quiet counts.
/// No progress ring, bar or sparkline (docs/design/README.md).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../areas/areas_providers.dart';
import 'entity_menu.dart';
import 'entity_style.dart';
import 'project_actions.dart';
import 'projects_providers.dart';

/// The localised name of a project status.
String projectStatusLabel(AppLocalizations l10n, ProjectStatus s) =>
    switch (s) {
      ProjectStatus.active => l10n.projectsStatusActive,
      ProjectStatus.paused => l10n.projectsStatusPaused,
      ProjectStatus.completed => l10n.projectsStatusCompleted,
      ProjectStatus.archived => l10n.projectsStatusArchived,
    };

/// Open / done / overdue as quiet text, live. Shows a placeholder until the
/// first count arrives (never a false zero).
class ProjectCountsLine extends ConsumerWidget {
  const ProjectCountsLine({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodySmall!;
    final counts = ref.watch(projectCountsProvider(projectId)).value;
    if (counts == null) {
      return TfLoadingValue(
        text: null,
        loadingLabel: l10n.commonLoading,
        placeholderWidth: 120,
        style: style,
      );
    }
    if (counts.open == 0 && counts.done == 0) {
      return Text(
        l10n.projectsCountsNone,
        style: style.copyWith(color: c.textMuted),
      );
    }
    return Wrap(
      spacing: TfSpacing.s3,
      children: [
        Text(
          l10n.projectsCountOpen(counts.open),
          style: style.copyWith(color: c.textSecondary),
        ),
        Text(
          l10n.projectsCountDone(counts.done),
          style: style.copyWith(color: c.textSecondary),
        ),
        if (counts.overdue > 0)
          Text(
            l10n.projectsCountOverdue(counts.overdue),
            style: style.copyWith(color: c.dangerText),
          ),
      ],
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile({required this.project});

  final ProjectRow project;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final colour = entityColour(project.colour);
    return ExcludeSemantics(
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: (colour ?? c.textMuted).withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: Icon(
          entityIcon(project.icon),
          size: TfIcons.dense,
          color: colour ?? c.textSecondary,
        ),
      ),
    );
  }
}

/// The overflow button of [project].
class ProjectMenuButton extends ConsumerWidget {
  const ProjectMenuButton({super.key, required this.project, this.onDeleted});

  final ProjectRow project;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) => EntityMenuButton(
        label: context.l10n.projectsMenuLabel(project.name),
        sheetTitle: project.name,
        entriesBuilder: () => projectMenuEntries(
          context,
          ref,
          project,
          areas: ref.read(areasAllProvider).value ?? const [],
          onDeleted: onDeleted,
        ),
      );
}

/// A project as a card (grid) or a row (list).
class ProjectTile extends ConsumerWidget {
  const ProjectTile({super.key, required this.project, required this.card});

  final ProjectRow project;
  final bool card;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final status = project.projectStatus;
    final description = project.description?.trim() ?? '';

    final title = Row(
      children: [
        Flexible(
          child: TfBidiText(
            project.name,
            style: text.titleMedium,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (status != ProjectStatus.active) ...[
          const SizedBox(width: TfSpacing.s3),
          TfBadge.label(label: projectStatusLabel(l10n, status)),
        ],
      ],
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        if (description.isNotEmpty) ...[
          const SizedBox(height: TfSpacing.s1),
          Text(
            description,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
            maxLines: card ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        const SizedBox(height: TfSpacing.s2),
        ProjectCountsLine(projectId: project.id),
      ],
    );

    return Semantics(
      container: true,
      child: TfPressTracker(
        child: Material(
          color: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TfRadius.md),
            side: BorderSide(color: c.borderDivider),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(TfRadius.md),
            onTap: () => ProjectDetailRoute(project.id).go(context),
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: TfSpacing.s4,
                top: TfSpacing.s3,
                bottom: TfSpacing.s3,
                end: TfSpacing.s2,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconTile(project: project),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(child: body),
                  ProjectMenuButton(project: project),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
