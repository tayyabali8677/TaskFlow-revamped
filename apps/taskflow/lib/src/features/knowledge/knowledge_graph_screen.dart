/// The knowledge graph (S-56): notes and the tasks they are linked to, joined
/// by links in the text, explicit links, shared tags and shared tasks. Derived
/// from the data each time, read-only: dragging a node only nudges it for the
/// session.
///
/// Without a pointer: arrow keys move between nodes (the canvas), the toolbar
/// opens the selected node, narrows the graph to its neighbours, and a search
/// field finds a node by title. A graph over 2,000 nodes shows the
/// neighbourhood of the busiest node (or of the one chosen) instead of
/// freezing the screen.
library;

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
import 'knowledge_model.dart';

const double _noteW = 168;
const double _noteH = 44;

class KnowledgeGraphScreen extends ConsumerStatefulWidget {
  const KnowledgeGraphScreen({super.key});

  @override
  ConsumerState<KnowledgeGraphScreen> createState() =>
      _KnowledgeGraphScreenState();
}

class _KnowledgeGraphScreenState extends ConsumerState<KnowledgeGraphScreen> {
  final TfCanvasController _controller = TfCanvasController();
  final TextEditingController _search = TextEditingController();
  KnowledgeCluster _cluster = KnowledgeCluster.none;
  bool _notes = true;
  bool _tasks = true;
  String? _center;

  /// Session-only nudges of nodes, in scene units.
  final Map<String, Offset> _nudged = {};

  String? _viewKey;
  KnowledgeView _view = KnowledgeView.empty;

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  KnowledgeView _viewFor(NoteGraphSnapshot snapshot) {
    final graph = graphOfSnapshot(snapshot, cluster: _cluster);
    final key = Object.hash(
      Object.hashAll([for (final n in graph.nodes) n.id]),
      Object.hashAll(graph.edges),
      Object.hashAll([for (final n in graph.nodes) n.cluster]),
      _notes,
      _tasks,
      _center,
    ).toString();
    if (key != _viewKey) {
      _viewKey = key;
      _view = buildKnowledgeView(
        graph,
        showNotes: _notes,
        showTasks: _tasks,
        center: _center,
      );
    }
    return _view;
  }

  void _open(KnowledgeNode n) {
    if (n.kind == KnowledgeNodeKind.note) {
      NoteDetailRoute(n.refId).push(context);
    } else {
      TaskDetailRoute(n.refId).push(context);
    }
  }

  void _find(KnowledgeView view) {
    final hits = searchNodes(view.graph, _search.text);
    if (hits.isEmpty) {
      setState(() {});
      return;
    }
    final id = hits.first;
    if (view.shown.node(id) == null) {
      // Not drawn (filtered or outside the neighbourhood): bring it in.
      setState(() {
        _center = id;
        _viewKey = null;
      });
    }
    _controller.select({id}, focus: id);
    final spot = _view.layout.spots[id];
    if (spot != null) {
      _controller.centerOn(Offset(spot.x + _noteW / 2, spot.y + _noteH / 2));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    final snapshot = ref.watch(noteGraphSnapshotProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s5),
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
                  l10n.kgrTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              TfButton.tertiary(
                key: const ValueKey('kgr-notes-link'),
                label: l10n.kgrNotesLink,
                onPressed: () => goBackOr(context, const NotesRoute()),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          Expanded(
            child: ErrorBoundary<NoteGraphSnapshot>(
              value: snapshot,
              level: ErrorBoundaryLevel.component,
              reportAs: 'KnowledgeGraph',
              onRetry: () => ref.invalidate(noteGraphSnapshotProvider),
              data: (context, data) => _body(context, data),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, NoteGraphSnapshot data) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    if (data.notes.isEmpty) {
      return SingleChildScrollView(
        child: TfEmptyState.firstUse(
          key: const ValueKey('kgr-empty'),
          title: l10n.kgrEmptyTitle,
          message: l10n.kgrEmptyMessage,
          actionLabel: l10n.kgrNotesLink,
          onAction: () => const NotesRoute().go(context),
        ),
      );
    }
    final view = _viewFor(data);
    final shown = view.shown;
    final clusterKeys = <String>{
      for (final n in shown.nodes)
        if (n.cluster != null) n.cluster!,
    }.toList()
      ..sort();

    Color tone(KnowledgeNode n) {
      if (n.kind == KnowledgeNodeKind.task) return c.accentFill;
      final i = n.cluster == null ? -1 : clusterKeys.indexOf(n.cluster!);
      if (i < 0) return c.borderStrong;
      final palette = [c.infoFill, c.successFill, c.warningFill, c.dangerFill];
      return palette[i % palette.length];
    }

    Rect rectOf(String id) {
      final s = view.layout.spots[id]!;
      final nudge = _nudged[id] ?? Offset.zero;
      return Rect.fromLTWH(s.x + nudge.dx, s.y + nudge.dy, _noteW, _noteH);
    }

    final items = [
      for (final n in shown.nodes)
        if (view.layout.spots.containsKey(n.id))
          TfCanvasItem(
            id: n.id,
            rect: rectOf(n.id),
            movable: true,
            resizable: false,
            semanticLabel: n.kind == KnowledgeNodeKind.note
                ? l10n.kgrNodeNote(shown.neighboursOf(n.id).length, n.title)
                : l10n.kgrNodeTask(shown.neighboursOf(n.id).length, n.title),
            child: _NodeFace(node: n, color: tone(n)),
          ),
    ];

    void paintEdges(Canvas canvas, Rect visible, double scale) {
      final w = 1.5 / scale.clamp(0.5, 2.0);
      for (final e in shown.edges) {
        if (!view.layout.spots.containsKey(e.from) ||
            !view.layout.spots.containsKey(e.to)) {
          continue;
        }
        final a = rectOf(e.from).center;
        final b = rectOf(e.to).center;
        final strong = e.kind == KnowledgeEdgeKind.link ||
            e.kind == KnowledgeEdgeKind.taskLink;
        canvas.drawLine(
          a,
          b,
          Paint()
            ..color =
                strong ? c.textSecondary : c.borderStrong.withValues(alpha: 0.7)
            ..strokeWidth = strong ? w * 1.4 : w,
        );
      }
    }

    final orphans = shown.orphans.length;
    final clusterLabel = l10n.kgrClusterButton(_clusterName(l10n, _cluster));
    // The controls take at most 45% of the screen (the Column below gives
    // them an unbounded height, so the share is read from out here).
    return LayoutBuilder(
        builder: (context, outer) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, box) => ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight:
                          outer.hasBoundedHeight ? outer.maxHeight * 0.45 : 320,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TfSearchField(
                            key: const ValueKey('kgr-search'),
                            controller: _search,
                            clearLabel: l10n.kgrSearchClear,
                            hintText: l10n.kgrSearchHint,
                            semanticLabel: l10n.kgrSearchHint,
                            onSubmitted: (_) => _find(view),
                            onChanged: (_) {},
                          ),
                          const SizedBox(height: TfSpacing.s3),
                          Wrap(
                            spacing: TfSpacing.s3,
                            runSpacing: TfSpacing.s2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TfButton.secondary(
                                key: const ValueKey('kgr-find'),
                                label: l10n.kgrFind,
                                onPressed: () => _find(view),
                              ),
                              Builder(
                                builder: (ctx) => TfButton.secondary(
                                  key: const ValueKey('kgr-cluster'),
                                  label: clusterLabel,
                                  onPressed: () => showTfMenu(
                                    ctx,
                                    semanticLabel: l10n.kgrClusterBy,
                                    entries: [
                                      for (final k in KnowledgeCluster.values)
                                        TfMenuItem(
                                          label: _clusterName(l10n, k),
                                          checked: k == _cluster,
                                          onSelected: () => setState(() {
                                            _cluster = k;
                                            _viewKey = null;
                                          }),
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(
                                width: 200,
                                child: TfToggle(
                                  key: const ValueKey('kgr-show-notes'),
                                  value: _notes,
                                  label: l10n.kgrShowNotes,
                                  onChanged: (v) => setState(() {
                                    _notes = v;
                                    _viewKey = null;
                                  }),
                                ),
                              ),
                              SizedBox(
                                width: 200,
                                child: TfToggle(
                                  key: const ValueKey('kgr-show-tasks'),
                                  value: _tasks,
                                  label: l10n.kgrShowTasks,
                                  onChanged: (v) => setState(() {
                                    _tasks = v;
                                    _viewKey = null;
                                  }),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: TfSpacing.s3),
                          ListenableBuilder(
                            listenable: _controller,
                            builder: (context, _) {
                              final f = _controller.focusedId == null
                                  ? null
                                  : shown.node(_controller.focusedId!);
                              return Wrap(
                                spacing: TfSpacing.s3,
                                runSpacing: TfSpacing.s2,
                                children: [
                                  TfButton.primary(
                                    key: const ValueKey('kgr-open'),
                                    label: l10n.kgrOpen,
                                    disabledReason: l10n.kgrPickFirst,
                                    onPressed:
                                        f == null ? null : () => _open(f),
                                  ),
                                  TfButton.secondary(
                                    key: const ValueKey('kgr-neighbours'),
                                    label: l10n.kgrNeighbours,
                                    disabledReason: l10n.kgrPickFirst,
                                    onPressed: f == null
                                        ? null
                                        : () => setState(() {
                                              _center = f.id;
                                              _viewKey = null;
                                            }),
                                  ),
                                  if (view.local)
                                    TfButton.secondary(
                                      key: const ValueKey('kgr-all'),
                                      label: l10n.kgrShowAll,
                                      onPressed: () => setState(() {
                                        _center = null;
                                        _viewKey = null;
                                      }),
                                    ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: TfSpacing.s2),
                          if (view.local)
                            Text(
                              l10n.kgrLocalNote(shown.nodes.length, view.total),
                              key: const ValueKey('kgr-local-note'),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          Text(
                            l10n.kgrLegend,
                            style: Theme.of(context).textTheme.bodySmall,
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
                        key: const ValueKey('kgr-canvas'),
                        items: items,
                        controller: _controller,
                        labels: canvasLabelsOf(
                          l10n,
                          canvasLabel: l10n.kgrCanvasLabel,
                          emptyTitle: l10n.kgrNothingTitle,
                          emptyMessage: l10n.kgrNothingMessage,
                          errorTitle: l10n.kgrErrorTitle,
                        ),
                        summary: l10n.kgrSummary(
                            items.length, shown.edges.length, orphans),
                        autoFit: true,
                        showGrid: false,
                        showMinimap: items.length > 15,
                        snapper: TfCanvasSnapper.none,
                        paintBackdrop: paintEdges,
                        onItemActivated: (id) {
                          final n = shown.node(id);
                          if (n != null) _open(n);
                        },
                        onItemsMoved: (moved) => setState(() {
                          for (final e in moved.entries) {
                            final base = view.layout.spots[e.key];
                            if (base != null) {
                              _nudged[e.key] = Offset(
                                  e.value.left - base.x, e.value.top - base.y);
                            }
                          }
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ));
  }

  String _clusterName(AppLocalizations l10n, KnowledgeCluster k) => switch (k) {
        KnowledgeCluster.none => l10n.kgrClusterNone,
        KnowledgeCluster.tag => l10n.kgrClusterTag,
        KnowledgeCluster.folder => l10n.kgrClusterFolder,
      };
}

class _NodeFace extends StatelessWidget {
  const _NodeFace({required this.node, required this.color});

  final KnowledgeNode node;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final isTask = node.kind == KnowledgeNodeKind.task;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isTask ? c.accentSubtle : c.surface,
        borderRadius: BorderRadius.circular(isTask ? TfRadius.lg : TfRadius.md),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
        child: Row(
          children: [
            Icon(
              isTask ? Icons.check_circle_outline : Icons.description_outlined,
              size: TfIcons.inline,
              color: c.textSecondary,
            ),
            const SizedBox(width: TfSpacing.s2),
            Expanded(
              child: Text(
                node.title.isEmpty ? '·' : node.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
