/// The mind map mode of the Tasks workspace (S-07): the tasks of the current
/// view as a tree on the canvas, projects and parent tasks as branches.
///
/// Reaching every action without a pointer: arrow keys move between nodes,
/// Enter opens a task, and the toolbar acts on the focused node: expand or
/// collapse, add a child, "Move to…" (the touch and keyboard way to re-parent;
/// dragging a node onto another is the pointer shortcut), save as image.
/// The collapse state is a per-device preference, never synced.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/export/boundary_png.dart';
import '../../../core/view_state/view_state_store.dart';
import '../../../di/canvas_providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../canvas/canvas_labels.dart';
import '../../projects/projects_providers.dart';
import '../task_display.dart' show statusTone;
import 'mindmap_actions.dart';
import 'mindmap_model.dart';

const String mindmapViewStateScreen = 'mindmap';
const double _nodeW = 176;
const double _nodeH = 44;

class MindMapPanel extends ConsumerStatefulWidget {
  const MindMapPanel({required this.tasks, super.key});

  final List<TaskRow> tasks;

  @override
  ConsumerState<MindMapPanel> createState() => _MindMapPanelState();
}

class _MindMapPanelState extends ConsumerState<MindMapPanel> {
  final TfCanvasController _controller = TfCanvasController();
  final GlobalKey _boundary = GlobalKey(debugLabel: 'mindmap-boundary');
  late final MindMapActions _actions = MindMapActions(() => context, ref);
  Set<String> _collapsed = {};
  bool _loadedPrefs = false;
  MindMapModel _model = MindMapModel.empty;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPrefs());
  }

  Future<void> _loadPrefs() async {
    final store = await ref.read(viewStateStoreProvider.future);
    final raw = await store.readField(mindmapViewStateScreen, 'collapsed');
    if (!mounted) return;
    setState(() {
      _collapsed = {
        for (final k in (raw ?? '').split('\n'))
          if (k.isNotEmpty) k,
      };
      _loadedPrefs = true;
    });
  }

  Future<void> _saveCollapsed() async {
    final store = await ref.read(viewStateStoreProvider.future);
    store.writeField(
      mindmapViewStateScreen,
      'collapsed',
      _collapsed.isEmpty ? null : _collapsed.join('\n'),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    final node = _model.nodes[id];
    if (node == null || (node.childCount == 0 && !node.collapsed)) return;
    setState(() {
      if (!_collapsed.remove(id)) _collapsed.add(id);
    });
    unawaited(_saveCollapsed());
  }

  void _open(String nodeId) {
    final node = _model.nodes[nodeId];
    if (node == null) return;
    if (node.isTask) {
      TaskDetailRoute(node.refId!).push(context);
    } else {
      _toggle(nodeId);
    }
  }

  /// A node was dropped at [rect]: re-parent it under the node it landed on.
  Future<void> _dropped(String nodeId, Rect rect) async {
    final node = _model.nodes[nodeId];
    if (node == null || !node.isTask) return;
    final point = rect.center;
    final blocked = {nodeId, ..._model.descendantsOf(nodeId)};
    for (final target in _model.nodes.values) {
      if (blocked.contains(target.id)) continue;
      final spot = _model.layout.spots[target.id];
      if (spot == null) continue;
      if (Rect.fromLTWH(spot.x, spot.y, _nodeW, _nodeH).contains(point)) {
        if (target.isTask) {
          await _actions.reparent(node.refId!, target.refId, title: node.title);
        } else if (target.kind == MindKind.root ||
            target.kind == MindKind.project) {
          await _actions.reparent(node.refId!, null, title: node.title);
        }
        return;
      }
    }
  }

  Future<void> _addChild(MindNode? at) async {
    final l10n = context.l10n;
    final controller = TextEditingController();
    final title = await showTfDialog<String>(
      context,
      builder: (ctx) => TfDialog(
        title: l10n.mmapAddChildTitle,
        actions: [
          TfButton.tertiary(
            label: l10n.mmapCancel,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TfButton.primary(
            key: const ValueKey('mmap-add-confirm'),
            label: l10n.mmapAddChild,
            onPressed: () => Navigator.of(ctx).pop(controller.text),
          ),
        ],
        body: TfTextField(
          key: const ValueKey('mmap-add-field'),
          controller: controller,
          autofocus: true,
          hintText: l10n.mmapAddChildHint,
          semanticLabel: l10n.mmapAddChildHint,
          reserveErrorSpace: false,
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
      ),
    );
    // Not disposed: the dialog is still animating out and reads it.
    if (title == null || title.trim().isEmpty || !mounted) return;
    final parentTask = at != null && at.isTask ? at.refId : null;
    final project = at?.kind == MindKind.project ? at!.refId : null;
    await _actions.addChild(title,
        parentTaskId: parentTask, projectId: project);
  }

  Future<void> _moveTo(MindNode node) async {
    final l10n = context.l10n;
    final blocked = {node.id, ..._model.descendantsOf(node.id)};
    final candidates = [
      for (final n in _model.nodes.values)
        if (n.isTask && !blocked.contains(n.id)) n,
    ]..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    final result = await showTfSheet<_MoveChoice>(
      context,
      title: l10n.mmapMoveTitle(node.title),
      dismissLabel: l10n.commonClose,
      builder: (ctx) => _MovePicker(candidates: candidates),
    );
    if (result == null || !mounted) return;
    await _actions.reparent(node.refId!, result.parentTaskId,
        title: node.title);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final edges = ref.watch(parentOfEdgesProvider);
    final projects = ref.watch(projectsAllProvider).value ?? const [];
    // Checklist items only for tasks that are open on the map.
    final ids = taskIdsKey([for (final t in widget.tasks) t.id]);
    final checklists = ref.watch(checklistsProvider(ids)).value ?? const {};
    _model = buildMindMap(
      tasks: widget.tasks,
      parentEdges: edges.value ?? const [],
      rootLabel: l10n.mmapRoot,
      noProjectLabel: l10n.mmapNoProject,
      projectNames: {for (final p in projects) p.id: p.name},
      checklists: checklists,
      collapsed: _collapsed,
    );
    final model = _model;
    final items = [
      for (final n in model.nodes.values)
        if (model.layout.spots[n.id] case final spot?)
          TfCanvasItem(
            id: n.id,
            rect: Rect.fromLTWH(spot.x, spot.y, _nodeW, _nodeH),
            movable: n.isTask,
            resizable: false,
            semanticLabel: _semanticLabel(l10n, n),
            child: _NodeFace(node: n),
          ),
    ];
    final links = model.parentOf.length;

    void paintEdges(Canvas canvas, Rect visible, double scale) {
      final paint = Paint()
        ..color = c.borderStrong
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 / scale.clamp(0.5, 2.0);
      for (final e in model.parentOf.entries) {
        final a = model.layout.spots[e.value];
        final b = model.layout.spots[e.key];
        if (a == null || b == null) continue;
        final start = Offset(a.x + _nodeW, a.y + _nodeH / 2);
        final end = Offset(b.x, b.y + _nodeH / 2);
        final midX = (start.dx + end.dx) / 2;
        canvas.drawPath(
          Path()
            ..moveTo(start.dx, start.dy)
            ..cubicTo(midX, start.dy, midX, end.dy, end.dx, end.dy),
          paint,
        );
      }
    }

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final focused = _controller.focusedId == null
            ? null
            : model.nodes[_controller.focusedId];
        final canToggle =
            focused != null && (focused.childCount > 0 || focused.collapsed);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, box) => ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: box.hasBoundedHeight ? box.maxHeight * 0.4 : 300,
                ),
                child: SingleChildScrollView(
                  child: Wrap(
                    spacing: TfSpacing.s3,
                    runSpacing: TfSpacing.s2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TfButton.secondary(
                        key: const ValueKey('mmap-toggle'),
                        label: focused?.collapsed ?? false
                            ? l10n.mmapExpand
                            : l10n.mmapCollapse,
                        disabledReason: l10n.mmapPickNodeFirst,
                        onPressed: canToggle ? () => _toggle(focused.id) : null,
                      ),
                      TfButton.secondary(
                        key: const ValueKey('mmap-add'),
                        label: l10n.mmapAddChild,
                        disabledReason: l10n.mmapPickNodeFirst,
                        onPressed: focused != null &&
                                focused.kind != MindKind.checklist
                            ? () => unawaited(_addChild(focused))
                            : null,
                      ),
                      TfButton.secondary(
                        key: const ValueKey('mmap-move'),
                        label: l10n.mmapMoveTo,
                        disabledReason: l10n.mmapPickTaskFirst,
                        onPressed: focused != null && focused.isTask
                            ? () => unawaited(_moveTo(focused))
                            : null,
                      ),
                      TfButton.tertiary(
                        key: const ValueKey('mmap-save'),
                        label: l10n.mmapSaveImage,
                        onPressed: () => unawaited(
                          saveBoundaryAsPng(
                            context,
                            ref,
                            boundaryKey: _boundary,
                            dialogTitle: l10n.mmapSaveImageTitle,
                            fileName: l10n.mmapImageName,
                            doneMessage: l10n.mmapImageSaved,
                            failedMessage: l10n.mmapImageFailed,
                            where: 'mindmap.png',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (edges.hasError) ...[
              const SizedBox(height: TfSpacing.s2),
              Text(
                l10n.mmapRelationsFailed,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: TfSpacing.s3),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: c.borderDivider),
                  borderRadius: BorderRadius.circular(TfRadius.md),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(TfRadius.md),
                  child: RepaintBoundary(
                    key: _boundary,
                    child: ColoredBox(
                      color: c.background,
                      child: TfCanvasViewport(
                        key: const ValueKey('mindmap-canvas'),
                        items: items,
                        controller: _controller,
                        labels: canvasLabelsOf(
                          l10n,
                          canvasLabel: l10n.mmapCanvasLabel,
                          emptyTitle: l10n.mmapEmptyTitle,
                          emptyMessage: l10n.mmapEmptyMessage,
                          errorTitle: l10n.mmapErrorTitle,
                        ),
                        summary: l10n.mmapSummary(items.length, links),
                        status: _loadedPrefs
                            ? TfCanvasStatus.ready
                            : TfCanvasStatus.loading,
                        autoFit: true,
                        showGrid: false,
                        showMinimap: items.length > 12,
                        snapper: TfCanvasSnapper.none,
                        paintBackdrop: paintEdges,
                        onItemActivated: _open,
                        onItemsMoved: (moved) {
                          for (final e in moved.entries) {
                            unawaited(_dropped(e.key, e.value));
                          }
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _semanticLabel(AppLocalizations l10n, MindNode n) {
    final more = n.childCount > 0
        ? (n.collapsed
            ? l10n.mmapNodeCollapsed(n.childCount)
            : l10n.mmapNodeExpanded(n.childCount))
        : null;
    final base = switch (n.kind) {
      MindKind.root => l10n.mmapNodeRoot(n.title),
      MindKind.project => l10n.mmapNodeProject(n.title),
      MindKind.task => l10n.mmapNodeTask(n.title),
      MindKind.checklist =>
        n.done ? l10n.mmapNodeItemDone(n.title) : l10n.mmapNodeItem(n.title),
    };
    return more == null ? base : '$base, $more';
  }
}

class _NodeFace extends StatelessWidget {
  const _NodeFace({required this.node});

  final MindNode node;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final isRoot = node.kind == MindKind.root;
    final tone = node.status == null ? null : statusTone(node.status!);
    final color = tone?.colorFor(c.brightness);
    final style = (isRoot || node.kind == MindKind.project
            ? theme.textTheme.labelLarge
            : theme.textTheme.bodyMedium)
        ?.copyWith(
      color: c.textPrimary,
      decoration: node.done ? TextDecoration.lineThrough : null,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isRoot ? c.surfaceSubtle : c.surface,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(
          color: node.kind == MindKind.task
              ? (color ?? c.borderStrong)
              : c.borderDivider,
          width: node.kind == MindKind.task ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
        child: Row(
          children: [
            if (tone != null) ...[
              Icon(TfIcons.status[tone], size: TfIcons.inline, color: color),
              const SizedBox(width: TfSpacing.s2),
            ] else if (node.kind == MindKind.checklist) ...[
              Icon(
                node.done ? Icons.check_box : Icons.check_box_outline_blank,
                size: TfIcons.inline,
                color: c.textSecondary,
              ),
              const SizedBox(width: TfSpacing.s2),
            ],
            Expanded(
              child: Text(
                node.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: style,
              ),
            ),
            if (node.collapsed)
              Text(
                '+${node.childCount}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The result of the "Move to…" picker: a parent task, or none (top level).
final class _MoveChoice {
  const _MoveChoice(this.parentTaskId);

  final String? parentTaskId;
}

class _MovePicker extends StatefulWidget {
  const _MovePicker({required this.candidates});

  final List<MindNode> candidates;

  @override
  State<_MovePicker> createState() => _MovePickerState();
}

class _MovePickerState extends State<_MovePicker> {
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
      for (final n in widget.candidates)
        if (q.isEmpty || n.title.toLowerCase().contains(q)) n,
    ];
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfSearchField(
            controller: _query,
            clearLabel: l10n.mmapClear,
            hintText: l10n.mmapMoveSearch,
            semanticLabel: l10n.mmapMoveSearch,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: TfSpacing.s3),
          TfButton.secondary(
            key: const ValueKey('mmap-move-none'),
            label: l10n.mmapMoveNone,
            onPressed: () => Navigator.of(context).pop(const _MoveChoice(null)),
          ),
          const SizedBox(height: TfSpacing.s3),
          Flexible(
            child: shown.isEmpty
                ? Text(
                    l10n.mmapMoveNoMatch,
                    style: Theme.of(context).textTheme.bodyMedium,
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: shown.length,
                    itemBuilder: (context, i) => ListTile(
                      key: ValueKey('mmap-move-${shown[i].refId}'),
                      title: Text(shown[i].title),
                      onTap: () => Navigator.of(context).pop(
                        _MoveChoice(shown[i].refId),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
