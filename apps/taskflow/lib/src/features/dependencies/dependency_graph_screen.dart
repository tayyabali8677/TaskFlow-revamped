/// The dependency graph (S-32): the "blocked by" links between the tasks of a
/// project, laid out in columns, with status colours and icons, the critical
/// path, an explicit warning for a cycle, and the details of the selected
/// task (what blocks it, what it blocks).
///
/// Links are made and removed from lists, not by dragging: "Add dependency"
/// asks which task and what it waits for. That one path serves the keyboard,
/// the screen reader and the phone.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/canvas_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../canvas/canvas_labels.dart';
import '../projects/projects_providers.dart';
import '../tasks/task_display.dart' show statusTone;
import 'dependency_actions.dart';
import 'dependency_model.dart';
import 'package:taskflow/src/core/layout/capped_header.dart';

const double _nodeW = 184;
const double _nodeH = 60;

class DependencyGraphScreen extends ConsumerStatefulWidget {
  const DependencyGraphScreen({this.projectId, super.key});

  /// The project to show; null picks the first one.
  final String? projectId;

  @override
  ConsumerState<DependencyGraphScreen> createState() =>
      _DependencyGraphScreenState();
}

class _DependencyGraphScreenState extends ConsumerState<DependencyGraphScreen> {
  final TfCanvasController _controller = TfCanvasController();
  late final DependencyActions _actions = DependencyActions(() => context, ref);
  String? _picked;
  bool _critical = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _projectOf(List<ProjectRow> projects) {
    final id = _picked ?? widget.projectId;
    if (id == 'none') return null;
    if (id != null && projects.any((p) => p.id == id)) return id;
    return projects.isEmpty ? null : projects.first.id;
  }

  Future<void> _add(
      {String? blockedId, required Map<String, TaskRow> tasks}) async {
    final l10n = context.l10n;
    final list = tasks.values.toList()
      ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final blocked = blockedId == null
        ? await _pickTask(l10n.depgPickBlocked, list)
        : tasks[blockedId];
    if (blocked == null || !mounted) return;
    final blockers = [
      for (final t in list)
        if (t.id != blocked.id) t,
    ];
    final blocker =
        await _pickTask(l10n.depgPickBlocker(blocked.title), blockers);
    if (blocker == null || !mounted) return;
    await _actions.add(
      blocked.id,
      blocker.id,
      blockedTitle: blocked.title,
      blockerTitle: blocker.title,
    );
  }

  Future<TaskRow?> _pickTask(String title, List<TaskRow> tasks) =>
      showTfSheet<TaskRow>(
        context,
        title: title,
        dismissLabel: context.l10n.commonClose,
        builder: (ctx) => _TaskPicker(tasks: tasks),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final projectsAsync = ref.watch(projectsAllProvider);
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s5),
      child: ErrorBoundary<List<ProjectRow>>(
        value: projectsAsync,
        reportAs: 'Dependencies',
        onRetry: () => ref.invalidate(projectsAllProvider),
        data: (context, projects) {
          final projectId = _projectOf(projects);
          final name = projectId == null
              ? l10n.depgNoProject
              : projects.firstWhere((p) => p.id == projectId).name;
          final tasksAsync = ref.watch(projectGraphTasksProvider(projectId));
          final edges = ref.watch(blockedByEdgesProvider);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CappedHeader(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                            l10n.depgTitle,
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                        ),
                        TfButton.tertiary(
                          key: const ValueKey('depg-projects-link'),
                          label: l10n.depgProjectsLink,
                          onPressed: () =>
                              goBackOr(context, const ProjectsRoute()),
                        ),
                      ],
                    ),
                    const SizedBox(height: TfSpacing.s3),
                    Builder(
                      builder: (ctx) => Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: IntrinsicWidth(
                          child: TfButton.secondary(
                            key: const ValueKey('depg-project'),
                            label: l10n.depgProjectButton(name),
                            onPressed: () => showTfMenu(
                              ctx,
                              semanticLabel: l10n.depgProjectMenu,
                              entries: [
                                for (final p in projects)
                                  TfMenuItem(
                                    label: p.name,
                                    checked: p.id == projectId,
                                    onSelected: () => setState(() {
                                      _picked = p.id;
                                      _controller.clearSelection();
                                    }),
                                  ),
                                TfMenuItem(
                                  label: l10n.depgNoProject,
                                  checked: projectId == null,
                                  onSelected: () => setState(() {
                                    _picked = 'none';
                                    _controller.clearSelection();
                                  }),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ])),
              const SizedBox(height: TfSpacing.s4),
              Expanded(
                child: ErrorBoundary<List<TaskRow>>(
                  value: tasksAsync,
                  level: ErrorBoundaryLevel.component,
                  reportAs: 'DependenciesTasks',
                  onRetry: () =>
                      ref.invalidate(projectGraphTasksProvider(projectId)),
                  data: (context, tasks) =>
                      _graph(context, tasks, edges, projectId),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _graph(
    BuildContext context,
    List<TaskRow> tasks,
    AsyncValue<List<TaskEdge>> edges,
    String? projectId,
  ) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final byId = {for (final t in tasks) t.id: t};
    final model = buildDependencyModel(
      tasks: tasks,
      edges: edges.value ?? const [],
    );
    if (tasks.isEmpty) {
      return TfEmptyState.unavailable(
        title: l10n.depgNoTasksTitle,
        message: l10n.depgNoTasksMessage,
      );
    }
    if (!model.hasArcs) {
      return SingleChildScrollView(
        child: Column(
          children: [
            if (edges.hasError)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: Text(
                  l10n.depgLinksFailed,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            TfEmptyState.firstUse(
              key: const ValueKey('depg-empty'),
              title: l10n.depgEmptyTitle,
              message: l10n.depgEmptyMessage,
              actionLabel: l10n.depgAdd,
              onAction: () => unawaited(_add(tasks: byId)),
            ),
          ],
        ),
      );
    }

    final items = [
      for (final n in model.nodes.values)
        if (model.layout.spots[n.id] case final spot?)
          TfCanvasItem(
            id: n.id,
            rect: Rect.fromLTWH(spot.x, spot.y, _nodeW, _nodeH),
            movable: false,
            resizable: false,
            semanticLabel: _nodeLabel(l10n, n),
            child: _NodeFace(
              node: n,
              showCritical: _critical,
              dim: false,
            ),
          ),
    ];

    void paintArcs(Canvas canvas, Rect visible, double scale) {
      final cyc = model.cycles.expand((x) => x).toSet();
      for (final a in model.arcs) {
        final from = model.layout.spots[a.from];
        final to = model.layout.spots[a.to];
        if (from == null || to == null) continue;
        final onCycle = cyc.contains(a.from) && cyc.contains(a.to);
        final hot = _critical &&
            (model.nodes[a.from]?.critical ?? false) &&
            (model.nodes[a.to]?.critical ?? false);
        final paint = Paint()
          ..color = onCycle || hot ? c.dangerFill : c.textMuted
          ..style = PaintingStyle.stroke
          ..strokeWidth = (onCycle || hot ? 2.5 : 1.5) / scale.clamp(0.6, 2);
        final s = Offset(from.x + _nodeW, from.y + _nodeH / 2);
        final e = Offset(to.x, to.y + _nodeH / 2);
        final mid = (s.dx + e.dx) / 2;
        canvas.drawPath(
          Path()
            ..moveTo(s.dx, s.dy)
            ..cubicTo(mid, s.dy, mid, e.dy, e.dx, e.dy),
          paint,
        );
        canvas.drawPath(
          Path()
            ..moveTo(e.dx, e.dy)
            ..relativeLineTo(-9, -5)
            ..relativeLineTo(0, 10)
            ..close(),
          paint..style = PaintingStyle.fill,
        );
      }
    }

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final focusedId = _controller.focusedId;
        final focused = focusedId == null ? null : model.nodes[focusedId];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, box) => ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: box.hasBoundedHeight ? box.maxHeight * 0.45 : 320,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (model.cycles.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                          child: TfBanner(
                            key: const ValueKey('depg-cycle-warning'),
                            kind: TfBannerKind.warning,
                            title: l10n.depgCycleTitle,
                            message: [
                              l10n.depgCycleMessage(model.cycles.length),
                              for (final cyc in model.cycles)
                                cyc
                                    .map((id) => model.nodes[id]?.title ?? id)
                                    .join(' → '),
                            ].join('\n'),
                          ),
                        ),
                      Wrap(
                        spacing: TfSpacing.s3,
                        runSpacing: TfSpacing.s2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          TfButton.primary(
                            key: const ValueKey('depg-add'),
                            label: l10n.depgAdd,
                            onPressed: () => unawaited(
                              _add(blockedId: focusedId, tasks: byId),
                            ),
                          ),
                          SizedBox(
                            width: 240,
                            child: TfToggle(
                              key: const ValueKey('depg-critical'),
                              value: _critical,
                              label: l10n.depgCritical,
                              onChanged: (v) => setState(() => _critical = v),
                            ),
                          ),
                          if (_critical && model.criticalChain.isNotEmpty)
                            Text(
                              l10n.depgCriticalSummary(
                                model.criticalChain.length,
                                model.lengthDays,
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                      if (edges.hasError)
                        Text(
                          l10n.depgLinksFailed,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      if (focused != null)
                        _Details(
                          key: const ValueKey('depg-details'),
                          node: focused,
                          model: model,
                          onOpen: () =>
                              TaskDetailRoute(focused.id).push(context),
                          onRemove: (blockerId) => unawaited(
                            _actions.remove(
                              focused.id,
                              blockerId,
                              blockedTitle: focused.title,
                              blockerTitle: model.nodes[blockerId]!.title,
                            ),
                          ),
                        ),
                      const SizedBox(height: TfSpacing.s3),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: c.borderDivider),
                  borderRadius: BorderRadius.circular(TfRadius.md),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(TfRadius.md),
                  child: TfCanvasViewport(
                    key: const ValueKey('depg-canvas'),
                    items: items,
                    controller: _controller,
                    labels: canvasLabelsOf(
                      l10n,
                      canvasLabel: l10n.depgCanvasLabel,
                      emptyTitle: l10n.depgEmptyTitle,
                      emptyMessage: l10n.depgEmptyMessage,
                      errorTitle: l10n.depgErrorTitle,
                    ),
                    summary: l10n.depgSummary(items.length, model.arcs.length),
                    autoFit: true,
                    showGrid: false,
                    showMinimap: items.length > 12,
                    snapper: TfCanvasSnapper.none,
                    paintBackdrop: paintArcs,
                    onItemActivated: (id) => TaskDetailRoute(id).push(context),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _nodeLabel(AppLocalizations l10n, DependencyNode n) {
    final parts = [
      l10n.depgNodeLabel(n.title, _statusName(l10n, n.status)),
      if (n.blockedByCount > 0) l10n.depgNodeBlockedBy(n.blockedByCount),
      if (n.blocksCount > 0) l10n.depgNodeBlocks(n.blocksCount),
      if (n.cyclic) l10n.depgNodeCyclic,
      if (_critical && n.critical) l10n.depgNodeCritical,
    ];
    return parts.join(', ');
  }
}

String _statusName(AppLocalizations l10n, TaskStatus s) => switch (s) {
      TaskStatus.completed => l10n.depgStatusCompleted,
      TaskStatus.inProgress => l10n.depgStatusInProgress,
      TaskStatus.pending => l10n.depgStatusPending,
      TaskStatus.notStarted => l10n.depgStatusNotStarted,
      TaskStatus.onHold => l10n.depgStatusOnHold,
      TaskStatus.cancelled => l10n.depgStatusCancelled,
    };

class _NodeFace extends StatelessWidget {
  const _NodeFace({
    required this.node,
    required this.showCritical,
    required this.dim,
  });

  final DependencyNode node;
  final bool showCritical;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final tone = statusTone(node.status);
    final color = tone.colorFor(c.brightness);
    final hot = node.cyclic || (showCritical && node.critical);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(
          color: hot ? c.dangerFill : color,
          width: hot ? 2.5 : 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
        child: Row(
          children: [
            Icon(TfIcons.status[tone], size: TfIcons.dense, color: color),
            const SizedBox(width: TfSpacing.s3),
            Expanded(
              child: Text(
                node.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.node,
    required this.model,
    required this.onOpen,
    required this.onRemove,
    super.key,
  });

  final DependencyNode node;
  final DependencyModel model;
  final VoidCallback onOpen;
  final void Function(String blockerId) onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final blockers = model.blockersOf(node.id);
    final blocks = model.blockedBy(node.id);
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(node.title, style: theme.textTheme.titleMedium),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(l10n.depgBlockedByHeading, style: theme.textTheme.labelLarge),
          if (blockers.isEmpty)
            Text(l10n.depgNone, style: theme.textTheme.bodySmall)
          else
            for (final id in blockers)
              Row(
                children: [
                  Expanded(
                    child: Text(model.nodes[id]?.title ?? id),
                  ),
                  TfIconButton(
                    key: ValueKey('depg-remove-$id'),
                    icon: TfIcons.close,
                    semanticLabel:
                        l10n.depgRemoveLabel(model.nodes[id]?.title ?? id),
                    onPressed: () => onRemove(id),
                  ),
                ],
              ),
          const SizedBox(height: TfSpacing.s2),
          Text(l10n.depgBlocksHeading, style: theme.textTheme.labelLarge),
          if (blocks.isEmpty)
            Text(l10n.depgNone, style: theme.textTheme.bodySmall)
          else
            for (final id in blocks) Text(model.nodes[id]?.title ?? id),
          const SizedBox(height: TfSpacing.s3),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('depg-open'),
                label: l10n.depgOpenTask,
                onPressed: onOpen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskPicker extends StatefulWidget {
  const _TaskPicker({required this.tasks});

  final List<TaskRow> tasks;

  @override
  State<_TaskPicker> createState() => _TaskPickerState();
}

class _TaskPickerState extends State<_TaskPicker> {
  final TextEditingController _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = _query.text.trim().toLowerCase();
    final shown = [
      for (final t in widget.tasks)
        if (q.isEmpty || t.title.toLowerCase().contains(q)) t,
    ];
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSearchField(
            controller: _query,
            clearLabel: l10n.depgClearSearch,
            hintText: l10n.depgSearch,
            semanticLabel: l10n.depgSearch,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: TfSpacing.s3),
          Flexible(
            child: shown.isEmpty
                ? Text(l10n.depgNoMatch)
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: shown.length,
                    itemBuilder: (context, i) => ListTile(
                      key: ValueKey('depg-pick-${shown[i].id}'),
                      title: Text(shown[i].title),
                      onTap: () => Navigator.of(context).pop(shown[i]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
