/// Areas (S-27): the life buckets projects belong to. `/areas` is the list;
/// `/areas/:id` is one area with its projects.
///
/// Desktop edits inline in the list, Android in a sheet. Reorder works by drag
/// and by Move up / Move down buttons (03 section 7.1: every drag has a tap
/// alternative).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../../shell/page_column.dart';
import '../projects/entity_menu.dart';
import '../projects/entity_style.dart';
import '../projects/project_form.dart';
import '../projects/project_tile.dart';
import '../projects/projects_providers.dart';
import '../projects/projects_view_state.dart';
import 'area_actions.dart';
import 'area_form.dart';
import 'areas_providers.dart';

class AreasScreen extends ConsumerWidget {
  const AreasScreen({super.key, this.areaId});

  /// The area the route named, if any.
  final String? areaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = areaId;
    if (id == null) return const _AreaList(key: ValueKey('areas'));
    final l10n = context.l10n;
    void toList() => const AreasRoute().go(context);
    Widget unavailable() => UnavailableRouteState(
          actionLabel: l10n.areasGoToAreas,
          onAction: toList,
        );
    final valid = validRouteId(id);
    if (valid == null) return unavailable();
    return ErrorBoundary(
      value: ref.watch(areaByIdProvider(valid)),
      reportAs: 'AreaDetail',
      onRetry: () => ref.invalidate(areasAllProvider),
      onBack: toList,
      data: (context, area) => area == null
          ? unavailable()
          : _AreaDetail(key: ValueKey('area:$valid'), area: area),
    );
  }
}

double _gutter(BuildContext context) =>
    MediaQuery.sizeOf(context).width < 600 ? TfSpacing.s5 : TfSpacing.s6;

double _bottom(BuildContext context) => MediaQuery.sizeOf(context).width < 600
    ? androidFabSize + TfSpacing.s6 + TfSpacing.s5
    : TfSpacing.s7;

// ─── List ───────────────────────────────────────────────────────────────────

class _AreaList extends ConsumerStatefulWidget {
  const _AreaList({super.key});

  @override
  ConsumerState<_AreaList> createState() => _AreaListState();
}

class _AreaListState extends ConsumerState<_AreaList> {
  /// Id of the area being edited inline, or [_creating].
  String? _editing;
  static const String _creating = '\u0000new';

  Future<void> _startEdit(AreaRow? area) async {
    if (tfIsTouchPlatform(context)) {
      await showAreaSheet(context, area: area);
      return;
    }
    setState(() => _editing = area?.id ?? _creating);
  }

  void _stopEdit() => setState(() => _editing = null);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final g = _gutter(context);
    final areas = ref.watch(areasWithCountsProvider);
    return PageColumn(
      child: ListView(
        padding: EdgeInsets.fromLTRB(g, g, g, _bottom(context)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: UnconstrainedBox(
                alignment: Alignment.centerLeft,
                child: TfButton.tertiary(
                  label: l10n.areasBack,
                  onPressed: () => goBackOr(context, const ProjectsRoute()),
                )),
          ),
          Wrap(
            spacing: TfSpacing.s5,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.areasTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              UnconstrainedBox(
                  alignment: Alignment.centerLeft,
                  child: TfButton.primary(
                    label: l10n.areasAdd,
                    onPressed: () => _startEdit(null),
                  )),
            ],
          ),
          const SizedBox(height: TfSpacing.s3),
          Text(
            l10n.areasIntro,
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: TfColorSet.of(context).textSecondary),
          ),
          const SizedBox(height: TfSpacing.s5),
          if (_editing == _creating)
            _EditCard(
              key: const ValueKey('area-new'),
              child: AreaForm(
                onDone: (_) => _stopEdit(),
                onCancel: _stopEdit,
              ),
            ),
          ErrorBoundary<List<AreaWithCounts>>(
            value: areas,
            level: ErrorBoundaryLevel.component,
            reportAs: 'AreasScreen',
            onRetry: () => ref.invalidate(areasWithCountsProvider),
            data: (context, items) {
              if (items.isEmpty) {
                return _editing == _creating
                    ? const SizedBox.shrink()
                    : TfEmptyState.firstUse(
                        title: l10n.areasEmptyTitle,
                        message: l10n.areasEmptyBody,
                        actionLabel: l10n.areasAdd,
                        onAction: () => _startEdit(null),
                      );
              }
              return ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: items.length,
                onReorderItem: (oldIndex, newIndex) {
                  final ids = [for (final a in items) a.area.id];
                  ids.insert(newIndex, ids.removeAt(oldIndex));
                  reorderAreas(context, ref, ids);
                },
                itemBuilder: (context, i) {
                  final item = items[i];
                  final editing = _editing == item.area.id;
                  return Padding(
                    key: ValueKey('area-row:${item.area.id}'),
                    padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                    child: editing
                        ? _EditCard(
                            child: AreaForm(
                              area: item.area,
                              onDone: (_) => _stopEdit(),
                              onCancel: _stopEdit,
                            ),
                          )
                        : _AreaRow(
                            items: items,
                            index: i,
                            onEdit: () => _startEdit(item.area),
                          ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EditCard extends StatelessWidget {
  const _EditCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(TfRadius.md),
          border: Border.all(color: c.borderInteractive),
        ),
        child: child,
      ),
    );
  }
}

/// Opens the Projects list narrowed to [areaId].
void _showInProjects(BuildContext context, WidgetRef ref, String areaId) {
  ref.read(projectsViewProvider.notifier)
    ..setArea(areaId)
    ..setStatus(ProjectStatusFilter.all);
  const ProjectsRoute().go(context);
}

List<TfMenuEntry> _areaMenu(
  BuildContext context,
  WidgetRef ref, {
  required List<AreaWithCounts> items,
  required int index,
  required VoidCallback onEdit,
  VoidCallback? onDeleted,
}) {
  final l10n = context.l10n;
  final item = items[index];
  return [
    TfMenuItem(
      label: l10n.areasMenuEdit,
      icon: TfIcons.edit,
      onSelected: onEdit,
    ),
    TfMenuItem(
      label: l10n.areasMenuShowProjects,
      icon: TfIcons.filter,
      onSelected: () => _showInProjects(context, ref, item.area.id),
    ),
    TfMenuItem(
      label: l10n.areasMenuMoveUp,
      icon: TfIcons.arrowUp,
      onSelected:
          index == 0 ? null : () => moveAreaBy(context, ref, items, index, -1),
      disabledReason: index == 0 ? l10n.areasMoveFirst : null,
    ),
    TfMenuItem(
      label: l10n.areasMenuMoveDown,
      icon: TfIcons.arrowDown,
      onSelected: index == items.length - 1
          ? null
          : () => moveAreaBy(context, ref, items, index, 1),
      disabledReason: index == items.length - 1 ? l10n.areasMoveLast : null,
    ),
    const TfMenuDivider(),
    TfMenuItem(
      label: l10n.areasMenuDelete,
      icon: TfIcons.delete,
      destructive: true,
      onSelected: () async {
        final deleted = await deleteAreaFlow(context, ref, item);
        if (deleted) onDeleted?.call();
      },
    ),
  ];
}

class _AreaRow extends ConsumerWidget {
  const _AreaRow({
    required this.items,
    required this.index,
    required this.onEdit,
  });

  final List<AreaWithCounts> items;
  final int index;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final item = items[index];
    final area = item.area;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final description = area.description?.trim() ?? '';

    return Material(
      color: c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TfRadius.md),
        side: BorderSide(color: c.borderDivider),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: () => AreasRoute(area.id).go(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s2,
          ),
          child: Row(
            children: [
              ReorderableDragStartListener(
                index: index,
                child: Semantics(
                  label: l10n.areasDragHandle(area.name),
                  child: SizedBox(
                    width: TfSize.l,
                    height: TfSize.l,
                    child: Icon(
                      TfIcons.dragHandle,
                      size: TfIcons.dense,
                      color: c.textMuted,
                    ),
                  ),
                ),
              ),
              ColourDot(colour: entityColour(area.colour)),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        area.name,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (description.isNotEmpty)
                        Text(
                          description,
                          style:
                              text.bodySmall?.copyWith(color: c.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        '${l10n.areasCountProjects(item.projectCount)} · '
                        '${l10n.areasCountOpenTasks(item.openTaskCount)}',
                        style: text.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ],
                  ),
                ),
              ),
              if (wide) ...[
                TfIconButton(
                  icon: TfIcons.arrowUp,
                  semanticLabel: l10n.areasMoveUpLabel(area.name),
                  tooltip: l10n.areasMenuMoveUp,
                  disabledReason: index == 0 ? l10n.areasMoveFirst : null,
                  onPressed: index == 0
                      ? null
                      : () => moveAreaBy(context, ref, items, index, -1),
                ),
                TfIconButton(
                  icon: TfIcons.arrowDown,
                  semanticLabel: l10n.areasMoveDownLabel(area.name),
                  tooltip: l10n.areasMenuMoveDown,
                  disabledReason:
                      index == items.length - 1 ? l10n.areasMoveLast : null,
                  onPressed: index == items.length - 1
                      ? null
                      : () => moveAreaBy(context, ref, items, index, 1),
                ),
              ],
              EntityMenuButton(
                label: l10n.areasMenuLabel(area.name),
                sheetTitle: area.name,
                entriesBuilder: () => _areaMenu(
                  context,
                  ref,
                  items: items,
                  index: index,
                  onEdit: onEdit,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Detail ─────────────────────────────────────────────────────────────────

class _AreaDetail extends ConsumerWidget {
  const _AreaDetail({super.key, required this.area});

  final AreaRow area;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final g = _gutter(context);
    final counts = ref.watch(areasWithCountsProvider).value;
    final index = counts?.indexWhere((a) => a.area.id == area.id) ?? -1;
    final item = index < 0 ? null : counts![index];
    final groups = ref.watch(projectsGroupedProvider);
    final projects = [
      for (final grp in groups.value ?? const <ProjectGroup>[])
        if (grp.area?.id == area.id)
          for (final p in grp.projects)
            if (p.projectStatus != ProjectStatus.archived) p,
    ];
    final description = area.description?.trim() ?? '';

    return PageColumn(
      child: ListView(
        padding: EdgeInsets.fromLTRB(g, g, g, _bottom(context)),
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: UnconstrainedBox(
                alignment: Alignment.centerLeft,
                child: TfButton.tertiary(
                  label: l10n.areasBack,
                  onPressed: () => goBackOr(context, const AreasRoute()),
                )),
          ),
          Row(
            children: [
              ColourDot(colour: entityColour(area.colour), size: 16),
              const SizedBox(width: TfSpacing.s4),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(area.name, style: text.headlineMedium),
                ),
              ),
              if (item != null)
                EntityMenuButton(
                  label: l10n.areasMenuLabel(area.name),
                  sheetTitle: area.name,
                  entriesBuilder: () => _areaMenu(
                    context,
                    ref,
                    items: counts!,
                    index: index,
                    onEdit: () => showAreaSheet(context, area: area),
                    onDeleted: () => const AreasRoute().go(context),
                  ),
                ),
            ],
          ),
          if (description.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(
              description,
              style: text.bodyLarge?.copyWith(color: c.textSecondary),
            ),
          ],
          if (item != null) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              '${l10n.areasCountProjects(item.projectCount)} · '
              '${l10n.areasCountOpenTasks(item.openTaskCount)}',
              style: text.bodySmall?.copyWith(color: c.textMuted),
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              UnconstrainedBox(
                  alignment: Alignment.centerLeft,
                  child: TfButton.primary(
                    label: l10n.areasDetailAddProject,
                    onPressed: () =>
                        openProjectForm(context, ref, areaId: area.id),
                  )),
              UnconstrainedBox(
                  alignment: Alignment.centerLeft,
                  child: TfButton.secondary(
                    label: l10n.areasDetailEdit,
                    onPressed: () => showAreaSheet(context, area: area),
                  )),
              UnconstrainedBox(
                  alignment: Alignment.centerLeft,
                  child: TfButton.tertiary(
                    label: l10n.areasMenuShowProjects,
                    onPressed: () => _showInProjects(context, ref, area.id),
                  )),
            ],
          ),
          const SizedBox(height: TfSpacing.s6),
          if (projects.isEmpty)
            TfEmptyState.notConfigured(
              title: l10n.areasDetailEmptyTitle,
              message: l10n.areasDetailEmptyBody,
              actionLabel: l10n.areasDetailAddProject,
              onAction: () => openProjectForm(context, ref, areaId: area.id),
            )
          else
            for (final p in projects)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: ProjectTile(project: p, card: false),
              ),
        ],
      ),
    );
  }
}
