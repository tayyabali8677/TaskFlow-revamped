/// Projects (S-25): every project, grouped by area. Plain on purpose: quiet
/// counts, no progress rings, no quote, no stat row (docs/design/README.md).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import 'entity_style.dart';
import 'project_form.dart';
import 'project_tile.dart';
import 'projects_providers.dart';
import 'projects_view_state.dart';
import 'starter_templates.dart';

/// Widest the page grows; three card columns fit in it.
const double _maxWidth = 1200;

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final bottom = width < 600
        ? androidFabSize +
            TfSpacing.s6 +
            TfSpacing.s5 +
            MediaQuery.paddingOf(context).bottom
        : TfSpacing.s7;
    final view = ref.watch(projectsViewProvider);
    final groups = ref.watch(projectsGroupedProvider);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: ListView(
          key: const ValueKey('projects-list'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, bottom),
          children: [
            const _Header(),
            const SizedBox(height: TfSpacing.s5),
            ErrorBoundary<List<ProjectGroup>>(
              value: groups,
              reportAs: 'ProjectsScreen',
              level: ErrorBoundaryLevel.component,
              onRetry: () => ref.invalidate(projectsGroupedProvider),
              loading: (context) => TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 4,
                twoLines: true,
              ),
              data: (context, all) => _Body(all: all, view: view),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          header: true,
          child: Text(
            l10n.projectsTitle,
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        IntrinsicWidth(
            child: TfButton.primary(
          label: l10n.projectsAdd,
          onPressed: () => openProjectForm(context, ref),
        )),
        IntrinsicWidth(
            child: TfButton.tertiary(
          label: l10n.projectsAreasLink,
          onPressed: () => const AreasRoute().go(context),
        )),
        IntrinsicWidth(
            child: TfButton.tertiary(
          label: l10n.projectsTagsLink,
          onPressed: () => const TagsRoute().go(context),
        )),
        IntrinsicWidth(
            child: TfButton.tertiary(
          key: const ValueKey('projects-sprints-link'),
          label: l10n.sprintLink,
          onPressed: () => const SprintsRoute().go(context),
        )),
        IntrinsicWidth(
            child: TfButton.tertiary(
          key: const ValueKey('projects-student-link'),
          label: l10n.studentLink,
          onPressed: () => const StudentRoute().go(context),
        )),
      ],
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.all, required this.view});

  final List<ProjectGroup> all;
  final ProjectsView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final notifier = ref.read(projectsViewProvider.notifier);
    final hasAny = all.any((g) => g.projects.isNotEmpty);
    if (!hasAny) {
      return Padding(
        padding: const EdgeInsets.only(top: TfSpacing.s6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfEmptyState.firstUse(
              icon: TfIcons.project,
              title: l10n.projectsEmptyTitle,
              message: l10n.projectsEmptyBody,
              actionLabel: l10n.projectsAdd,
              onAction: () => openProjectForm(context, ref),
              secondaryLabel: l10n.projectsEmptySetUpAreas,
              onSecondary: () => const AreasRoute().go(context),
            ),
            const SizedBox(height: TfSpacing.s6),
            // P16-K4: or begin from a built-in project template.
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: const StarterTemplates(),
              ),
            ),
          ],
        ),
      );
    }
    final groups = visibleGroups(all, view);
    final nothing = groups.every((g) => g.projects.isEmpty) &&
        (view.query.trim().isNotEmpty || view.areaId != null || groups.isEmpty);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Filters(view: view, all: all),
        const SizedBox(height: TfSpacing.s5),
        if (nothing)
          TfEmptyState.noResults(
            title: l10n.projectsNoResultsTitle,
            message: l10n.projectsNoResultsBody,
            clearLabel: l10n.projectsNoResultsClear,
            onClear: notifier.clearFilters,
          )
        else
          for (final g in groups) _Group(group: g, view: view),
      ],
    );
  }
}

class _Filters extends ConsumerStatefulWidget {
  const _Filters({required this.view, required this.all});

  final ProjectsView view;
  final List<ProjectGroup> all;

  @override
  ConsumerState<_Filters> createState() => _FiltersState();
}

class _FiltersState extends ConsumerState<_Filters> {
  late final TextEditingController _search =
      TextEditingController(text: widget.view.query);

  @override
  void didUpdateWidget(_Filters old) {
    super.didUpdateWidget(old);
    // Clear filters resets the query from outside.
    if (widget.view.query != _search.text && widget.view.query.isEmpty) {
      _search.clear();
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final notifier = ref.read(projectsViewProvider.notifier);
    final view = widget.view;
    final areas = [
      for (final g in widget.all)
        if (g.area != null) g.area!,
    ];
    final hasLoose = widget.all.any((g) => g.area == null);
    const allAreas = '';
    final areaOptions = [
      TfSelectOption<String>(
          value: allAreas, label: l10n.projectsFilterAllAreas),
      for (final a in areas) TfSelectOption<String>(value: a.id, label: a.name),
      if (hasLoose)
        TfSelectOption<String>(
            value: noAreaFilter, label: l10n.projectsAreaNone),
    ];
    final labels = {
      ProjectStatusFilter.active: l10n.projectsStatusActive,
      ProjectStatusFilter.paused: l10n.projectsStatusPaused,
      ProjectStatusFilter.completed: l10n.projectsStatusCompleted,
      ProjectStatusFilter.archived: l10n.projectsStatusArchived,
      ProjectStatusFilter.all: l10n.projectsFilterAll,
    };
    return LayoutBuilder(builder: (context, box) {
      final narrow = box.maxWidth < 600;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: narrow ? box.maxWidth : 280,
                child: TfSearchField(
                  controller: _search,
                  hintText: l10n.projectsSearchHint,
                  semanticLabel: l10n.projectsSearchLabel,
                  clearLabel: l10n.projectsClearSearch,
                  onChanged: notifier.setQuery,
                  onCleared: () => notifier.setQuery(''),
                ),
              ),
              if (areas.isNotEmpty)
                SizedBox(
                  width: narrow ? box.maxWidth : 200,
                  child: TfSelect<String>(
                    options: areaOptions,
                    value: view.areaId ?? allAreas,
                    semanticLabel: l10n.projectsFilterAreaLabel,
                    sheetTitle: l10n.projectsFilterAreaLabel,
                    emptyMessage: l10n.projectsAreaNone,
                    reserveErrorSpace: false,
                    onChanged: (v) =>
                        notifier.setArea(v == allAreas ? null : v),
                  ),
                ),
              SizedBox(
                  width: narrow ? box.maxWidth : 200,
                  child: TfSegmentedControl<ProjectsLayout>(
                    semanticLabel: l10n.projectsLayoutLabel,
                    value: view.layout,
                    onChanged: notifier.setLayout,
                    segments: [
                      TfSegment(
                        value: ProjectsLayout.cards,
                        label: l10n.projectsLayoutCards,
                      ),
                      TfSegment(
                        value: ProjectsLayout.list,
                        label: l10n.projectsLayoutList,
                      ),
                    ],
                  )),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          Semantics(
            container: true,
            label: l10n.projectsFilterStatusLabel,
            child: Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                for (final f in ProjectStatusFilter.values)
                  TfChip.selectable(
                    label: labels[f]!,
                    selected: view.status == f,
                    onSelectedChanged: (_) => notifier.setStatus(f),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}

class _Group extends ConsumerWidget {
  const _Group({required this.group, required this.view});

  final VisibleGroup group;
  final ProjectsView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final collapsed = view.collapsed.contains(group.key);
    final name = group.area?.name ?? l10n.projectsAreaNone;
    final area = group.area;

    final header = Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            expanded: !collapsed,
            label: l10n.projectsGroupToggle(name),
            child: ExcludeSemantics(
              child: InkWell(
                borderRadius: BorderRadius.circular(TfRadius.md),
                onTap: () => ref
                    .read(projectsViewProvider.notifier)
                    .toggleCollapsed(group.key),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: TfSize.l),
                  child: Row(
                    children: [
                      AnimatedRotation(
                        turns: collapsed ? -0.25 : 0,
                        duration: TfMotion.of(context).fast,
                        child:
                            const Icon(TfIcons.expandMore, size: TfIcons.dense),
                      ),
                      const SizedBox(width: TfSpacing.s3),
                      if (area != null) ...[
                        ColourDot(colour: entityColour(area.colour)),
                        const SizedBox(width: TfSpacing.s3),
                      ],
                      Flexible(
                        child: Text.rich(
                          TextSpan(
                            text: name,
                            style: text.labelLarge,
                            children: [
                              TextSpan(
                                text:
                                    '  ${l10n.projectsGroupCount(group.projects.length)}',
                                style: text.bodySmall
                                    ?.copyWith(color: c.textMuted),
                              ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        if (area != null)
          TfIconButton(
            icon: TfIcons.add,
            semanticLabel: l10n.projectsGroupAddProject(name),
            tooltip: l10n.projectsGroupAddProject(name),
            onPressed: () => openProjectForm(context, ref, areaId: area.id),
          ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          header,
          if (!collapsed) ...[
            const SizedBox(height: TfSpacing.s3),
            if (group.projects.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: TfSpacing.s6),
                child: Text(
                  group.total == 0
                      ? l10n.projectsGroupEmpty
                      : l10n.projectsGroupEmptyFiltered,
                  style: text.bodyMedium?.copyWith(color: c.textSecondary),
                ),
              )
            else
              _Projects(projects: group.projects, layout: view.layout),
          ],
        ],
      ),
    );
  }
}

class _Projects extends StatelessWidget {
  const _Projects({required this.projects, required this.layout});

  final List<ProjectRow> projects;
  final ProjectsLayout layout;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final columns = layout == ProjectsLayout.list
              ? 1
              : w >= 880
                  ? 3
                  : w >= 560
                      ? 2
                      : 1;
          const gap = TfSpacing.s4;
          final itemWidth = (w - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final p in projects)
                SizedBox(
                  width: itemWidth,
                  child: ProjectTile(
                    key: ValueKey('project:${p.id}'),
                    project: p,
                    card: layout == ProjectsLayout.cards,
                  ),
                ),
            ],
          );
        },
      );
}
