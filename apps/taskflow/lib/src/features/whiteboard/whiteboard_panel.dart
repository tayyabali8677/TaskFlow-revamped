/// The whiteboard editor (S-55) on the canvas: sticky notes, text, shapes,
/// frames, freehand strokes, connectors and cards linked to tasks.
///
/// **Without a pointer.** Everything but freehand drawing has a keyboard or
/// screen-reader route: the toolbar adds an element at the middle of the view,
/// arrows move between elements, Alt plus arrows nudge, Enter edits or opens,
/// Delete removes, "Connect to…" and "Link a task" are lists, and undo, redo
/// and duplicate have keys. A stroke is drawn with a pen, mouse or finger by
/// nature; it is the one tool with no keyboard form.
///
/// **Saving.** Every change is written at once, element by element, with the
/// hlc the person saw. A stroke in progress is written when the screen is left
/// or the app goes to the background, so it is never lost. A failed write keeps
/// the edit for "Retry"; a write over a newer value is refused and says so.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../core/export/boundary_png.dart';
import '../../core/shortcuts/shortcut_registry.dart';
import '../../di/canvas_providers.dart';
import '../../di/providers.dart' show taskRepositoryProvider, todayProvider;
import '../../l10n/format_scope.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../canvas/canvas_labels.dart';
import '../tasks/task_display.dart' show statusTone;
import '../tasks/tasks_providers.dart' show taskByIdProvider;
import 'whiteboard_actions.dart';
import 'whiteboard_model.dart';

class WhiteboardPanel extends ConsumerStatefulWidget {
  const WhiteboardPanel({required this.boardId, super.key});

  final String boardId;

  @override
  ConsumerState<WhiteboardPanel> createState() => _WhiteboardPanelState();
}

class _WhiteboardPanelState extends ConsumerState<WhiteboardPanel>
    with WidgetsBindingObserver {
  final TfCanvasController _controller = TfCanvasController();
  final GlobalKey _boundary = GlobalKey(debugLabel: 'whiteboard-boundary');
  late final WhiteboardEngine _engine;
  late final WhiteboardRepository _repo;
  Map<String, WbItem> _byId = {};
  List<WbItem> _items = const [];
  List<WhiteboardElementRow>? _rowsSeen;

  bool _pen = false;
  final List<double> _stroke = [];
  WbTone _penTone = WbTone.neutral;
  int _pointers = 0;

  /// The undo label of a stroke, kept so a stroke flushed on dispose (no
  /// context left) still has its words.
  String _strokeLabel = '';

  @override
  void initState() {
    super.initState();
    _repo = ref.read(whiteboardRepositoryProvider);
    _engine = WhiteboardEngine(_repo, widget.boardId)..addListener(_changed);
    _controller.addListener(_changed);
    WidgetsBinding.instance.addObserver(this);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _flushStroke();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _engine.removeListener(_changed);
    // A stroke still being drawn is written, not dropped.
    _flushStroke();
    _controller.removeListener(_changed);
    _controller.dispose();
    _engine.dispose();
    super.dispose();
  }

  // ── strokes ────────────────────────────────────────────────────────────

  /// Writes the stroke in progress, if it has a line. Safe to call from
  /// dispose: it uses only the engine and the repository.
  void _flushStroke() {
    if (_stroke.length < 4) {
      _stroke.clear();
      return;
    }
    final points = List<double>.of(_stroke);
    _stroke.clear();
    final scale = _controller.transform.scale;
    final simple = simplifyToLimit(points, epsilon: 0.8 / scale);
    final rect = strokeRect(simple);
    unawaited(
      _engine.add(
        kind: 'stroke',
        rect: rect,
        relativePoints: relativeStroke(simple, rect),
        tone: _penTone,
        label: _strokeLabel,
      ),
    );
  }

  void _penDown(PointerDownEvent e) {
    _pointers++;
    if (_pointers > 1) {
      _stroke.clear(); // a second finger is a pan or pinch, not a stroke
      setState(() {});
      return;
    }
    final p = _controller.transform.toScene(e.localPosition);
    _stroke
      ..clear()
      ..addAll([p.dx, p.dy]);
    setState(() {});
  }

  void _penMove(PointerMoveEvent e) {
    if (_pointers != 1 || _stroke.isEmpty) return;
    final p = _controller.transform.toScene(e.localPosition);
    _stroke
      ..add(p.dx)
      ..add(p.dy);
    setState(() {});
  }

  void _penUp(PointerEvent e) {
    _pointers = math.max(0, _pointers - 1);
    if (_pointers == 0) {
      _flushStroke();
      if (mounted) setState(() {});
    }
  }

  // ── helpers ────────────────────────────────────────────────────────────

  Offset get _middle {
    final v = _controller.viewportSize;
    return _controller.transform.toScene(Offset(v.width / 2, v.height / 2));
  }

  void _report(bool ok) {
    if (ok || !mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final reporter = ref.read(errorReporterProvider);
    if (_engine.lastFailure == WbWriteFailure.error &&
        _engine.lastError != null) {
      reporter.report(_engine.lastError!, StackTrace.current,
          where: 'whiteboard');
    }
    scope?.showToast(
      TfToastData(
        message: _engine.lastFailure == WbWriteFailure.changedElsewhere
            ? l10n.wbChangedElsewhere
            : l10n.wbSaveFailedToast,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ),
    );
  }

  Future<void> _addAtMiddle(String kind, {WbTone tone = WbTone.neutral}) async {
    final l10n = context.l10n;
    final rect = wbDefaultRect(kind, _middle);
    final item = await _engine.add(
      kind: kind,
      rect: rect,
      tone: tone,
      toBack: kind == 'frame',
      label: _kindName(l10n, kind),
    );
    _report(item != null);
    if (item != null) {
      _controller.select({item.id}, focus: item.id);
      if (item.hasText && kind != 'frame') unawaited(_editText(item));
    }
  }

  String _kindName(AppLocalizations l10n, String kind) => switch (kind) {
        'sticky' => l10n.wbKindSticky,
        'text' => l10n.wbKindText,
        'rectangle' => l10n.wbKindRectangle,
        'rounded' => l10n.wbKindRounded,
        'ellipse' => l10n.wbKindEllipse,
        'diamond' => l10n.wbKindDiamond,
        'frame' => l10n.wbKindFrame,
        'stroke' => l10n.wbKindStroke,
        'connector' => l10n.wbKindConnector,
        'linked_card' => l10n.wbKindCard,
        _ => kind,
      };

  String _nameOf(AppLocalizations l10n, WbItem i) {
    final kind = _kindName(l10n, i.kind);
    return i.text.trim().isEmpty ? kind : '$kind, ${i.text.trim()}';
  }

  /// What a screen reader says for [i]: its kind, its words and where it is
  /// on the board (top left corner and size, in scene units).
  String _describe(AppLocalizations l10n, TfLocaleFormat fmt, WbItem i) {
    String n(double v) => fmt.digits(v.round().toString());
    return l10n.wbElementPlace(
      _nameOf(l10n, i),
      n(i.rect.left),
      n(i.rect.top),
      n(i.rect.width),
      n(i.rect.height),
    );
  }

  /// The list of every element and connector, for a person who cannot see or
  /// reach the canvas. Choosing a row selects that element, brings it into
  /// view and leaves it focused on the canvas; Edit changes its words.
  Future<void> _showElements() async {
    final l10n = context.l10n;
    final fmt = TfFormatScope.of(context);
    final rows = [
      for (final i in _items)
        _ElementRow(
          item: i,
          text: i.isConnector
              ? l10n.wbConnectorLine(
                  _byId[i.fromId] == null
                      ? l10n.wbKindConnector
                      : _nameOf(l10n, _byId[i.fromId]!),
                  _byId[i.toId] == null
                      ? l10n.wbKindConnector
                      : _nameOf(l10n, _byId[i.toId]!),
                )
              : _describe(l10n, fmt, i),
          editLabel:
              i.hasText ? l10n.wbEditTitle(_kindName(l10n, i.kind)) : null,
        ),
    ];
    final picked = await showTfSheet<_ElementPick>(
      context,
      title: l10n.wbElementsListTitle,
      dismissLabel: l10n.commonClose,
      builder: (ctx) =>
          _ElementList(rows: rows, emptyText: l10n.wbElementsListEmpty),
    );
    if (picked == null || !mounted) return;
    // A connector has no box: choosing it selects the element it starts at.
    final target = picked.item.isConnector
        ? _byId[picked.item.fromId]
        : _byId[picked.item.id];
    if (target == null) return;
    _controller.select({target.id}, focus: target.id);
    _controller.centerOn(target.rect.center);
    if (picked.edit && target.hasText) unawaited(_editText(target));
  }

  Future<void> _editText(WbItem item) async {
    final l10n = context.l10n;
    final field = TextEditingController(text: item.text);
    final result = await showTfDialog<String>(
      context,
      builder: (ctx) => TfDialog(
        title: l10n.wbEditTitle(_kindName(l10n, item.kind)),
        actions: [
          TfButton.tertiary(
            label: l10n.wbCancel,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          TfButton.primary(
            key: const ValueKey('wb-text-save'),
            label: l10n.wbSave,
            onPressed: () => Navigator.of(ctx).pop(field.text),
          ),
        ],
        body: TfTextField(
          key: const ValueKey('wb-text-field'),
          controller: field,
          autofocus: true,
          hintText: l10n.wbTextHint,
          semanticLabel: l10n.wbTextHint,
          reserveErrorSpace: false,
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
      ),
    );
    if (result == null || !mounted) return;
    final latest = _byId[item.id] ?? item;
    _report(await _engine.setText(latest, result, label: l10n.wbEditUndo));
  }

  Future<void> _connect(WbItem from) async {
    final l10n = context.l10n;
    final others = [
      for (final i in _items)
        if (!i.isConnector && i.id != from.id) i,
    ];
    final target = await showTfSheet<WbItem>(
      context,
      title: l10n.wbConnectTitle(_nameOf(l10n, from)),
      dismissLabel: l10n.commonClose,
      builder: (ctx) => _ItemPicker(
        items: others,
        nameOf: (i) => _nameOf(l10n, i),
        emptyText: l10n.wbConnectNone,
      ),
    );
    if (target == null || !mounted) return;
    final exists = _items.any((i) =>
        i.isConnector &&
        ((i.fromId == from.id && i.toId == target.id) ||
            (i.fromId == target.id && i.toId == from.id)));
    if (exists) return;
    _report(
      await _engine.add(
            kind: 'connector',
            rect: Rect.zero,
            fromId: from.id,
            toId: target.id,
            label: l10n.wbKindConnector,
          ) !=
          null,
    );
  }

  Future<void> _linkTask() async {
    final l10n = context.l10n;
    final tasks = await ref
        .read(taskRepositoryProvider)
        .watchSmartView(SmartView.all, today: ref.read(todayProvider))
        .first;
    if (!mounted) return;
    final task = await showTfSheet<TaskRow>(
      context,
      title: l10n.wbLinkTitle,
      dismissLabel: l10n.commonClose,
      builder: (ctx) => _TaskPicker(tasks: tasks),
    );
    if (task == null || !mounted) return;
    final item = await _engine.add(
      kind: 'linked_card',
      rect: wbDefaultRect('linked_card', _middle),
      refKind: 'task',
      refId: task.id,
      label: l10n.wbKindCard,
    );
    _report(item != null);
    if (item != null) _controller.select({item.id}, focus: item.id);
  }

  Future<void> _duplicate() async {
    final ids = _controller.selection;
    if (ids.isEmpty) return;
    final l10n = context.l10n;
    final copies = <String>{};
    for (final id in ids) {
      final i = _byId[id];
      if (i == null || i.isConnector) continue;
      final item = await _engine.add(
        kind: i.kind,
        rect: i.rect.shift(const Offset(24, 24)),
        text: i.text,
        tone: i.tone,
        relativePoints: i.points,
        refKind: i.refKind,
        refId: i.refId,
        label: l10n.wbDuplicateUndo,
      );
      if (item == null) {
        _report(false);
        break;
      }
      copies.add(item.id);
    }
    if (copies.isNotEmpty) _controller.select(copies, focus: copies.first);
  }

  Future<void> _history(bool undo) async {
    final h = _engine.history;
    final outcome = await (undo ? h.undo() : h.redo());
    if (!mounted) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final message = switch (outcome) {
      HistoryOutcome.refused => l10n.wbHistoryRefused,
      HistoryOutcome.failed => l10n.wbSaveFailedToast,
      _ => null,
    };
    if (message != null) {
      scope?.showToast(
        TfToastData(
          message: message,
          dismissLabel: l10n.commonDismiss,
          kind: TfToastKind.error,
        ),
      );
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    _strokeLabel = l10n.wbKindStroke;
    final c = TfColorSet.of(context);
    final rows = ref.watch(whiteboardElementsProvider(widget.boardId));
    // Parsing every row (style and stroke JSON) is O(n): do it when the rows
    // change, not on every pointer move of a stroke or pan.
    final list = rows.value;
    if (!identical(list, _rowsSeen) || _rowsSeen == null) {
      _rowsSeen = list;
      _items = wbItemsOf(list ?? const []);
      _byId = {for (final i in _items) i.id: i};
    }
    final canvasItems = [
      for (final i in _items)
        if (!i.isConnector)
          TfCanvasItem(
            id: i.id,
            rect: i.rect,
            movable: true,
            resizable: !i.isStroke,
            minSize: i.isStroke ? const Size(8, 8) : const Size(48, 28),
            semanticLabel: _describe(l10n, TfFormatScope.of(context), i),
            child: _Face(item: i),
          ),
    ];
    final selectedId = _controller.focusedId;
    final selected = selectedId == null ? null : _byId[selectedId];
    final connectors = [
      for (final i in _items)
        if (i.isConnector) i,
    ];

    void paintBackdrop(Canvas canvas, Rect visible, double scale) {
      final paint = Paint()
        ..color = c.textSecondary
        ..strokeWidth = 2 / scale.clamp(0.5, 2.0)
        ..style = PaintingStyle.stroke;
      for (final k in connectors) {
        final ends = connectorEnds(k, _byId);
        if (ends == null) continue;
        canvas.drawLine(ends.a, ends.b, paint);
        final d = ends.b - ends.a;
        if (d.distance < 1) continue;
        final u = d / d.distance;
        final n = Offset(-u.dy, u.dx);
        final tip = ends.b;
        canvas.drawPath(
          Path()
            ..moveTo(tip.dx, tip.dy)
            ..lineTo(
                tip.dx - u.dx * 12 + n.dx * 6, tip.dy - u.dy * 12 + n.dy * 6)
            ..lineTo(
                tip.dx - u.dx * 12 - n.dx * 6, tip.dy - u.dy * 12 - n.dy * 6)
            ..close(),
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
      }
    }

    final toolbar = Wrap(
      spacing: TfSpacing.s2,
      runSpacing: TfSpacing.s2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        TfButton.secondary(
          key: const ValueKey('wb-note'),
          label: l10n.wbAddNote,
          onPressed: () =>
              unawaited(_addAtMiddle('sticky', tone: WbTone.warning)),
        ),
        TfButton.secondary(
          key: const ValueKey('wb-text'),
          label: l10n.wbAddText,
          onPressed: () => unawaited(_addAtMiddle('text')),
        ),
        TfButton.secondary(
          key: const ValueKey('wb-elements'),
          label: l10n.wbElementsList,
          onPressed: () => unawaited(_showElements()),
        ),
        Builder(
          builder: (ctx) => TfButton.secondary(
            key: const ValueKey('wb-shape'),
            label: l10n.wbAddShape,
            onPressed: () => showTfMenu(
              ctx,
              semanticLabel: l10n.wbAddShape,
              entries: [
                for (final k in [...wbShapeKinds, 'frame'])
                  TfMenuItem(
                    label: _kindName(l10n, k),
                    onSelected: () => unawaited(_addAtMiddle(k)),
                  ),
              ],
            ),
          ),
        ),
        TfButton.secondary(
          key: const ValueKey('wb-link-task'),
          label: l10n.wbLinkTask,
          onPressed: () => unawaited(_linkTask()),
        ),
        TfButton.secondary(
          key: const ValueKey('wb-connect'),
          label: l10n.wbConnect,
          disabledReason: l10n.wbPickFirst,
          onPressed: selected != null && !selected.isStroke
              ? () => unawaited(_connect(selected))
              : null,
        ),
        TfButton.secondary(
          key: const ValueKey('wb-pen'),
          label: _pen ? l10n.wbPenOff : l10n.wbPenOn,
          onPressed: () => setState(() {
            _flushStroke();
            // The pen surface mounts and unmounts here: a pointer-up for a
            // finger still down will never reach it.
            _pointers = 0;
            _pen = !_pen;
          }),
        ),
        Builder(
          builder: (ctx) => TfButton.secondary(
            key: const ValueKey('wb-tone'),
            label: l10n.wbColour,
            disabledReason: l10n.wbPickFirst,
            onPressed: (_pen || selected != null)
                ? () => showTfMenu(
                      ctx,
                      semanticLabel: l10n.wbColour,
                      entries: [
                        for (final t in WbTone.values)
                          TfMenuItem(
                            label: _toneName(l10n, t),
                            checked: _pen ? t == _penTone : t == selected?.tone,
                            onSelected: () async {
                              if (_pen || selected == null) {
                                setState(() => _penTone = t);
                              } else {
                                _report(await _engine.setTone(selected, t));
                              }
                            },
                          ),
                      ],
                    )
                : null,
          ),
        ),
        TfIconButton(
          key: const ValueKey('wb-front'),
          icon: Icons.flip_to_front,
          semanticLabel: l10n.wbFront,
          tooltip: l10n.wbFront,
          onPressed: selected == null
              ? null
              : () async => _report(await _engine.bringToFront(selected.id)),
        ),
        TfIconButton(
          key: const ValueKey('wb-back'),
          icon: Icons.flip_to_back,
          semanticLabel: l10n.wbBack,
          tooltip: l10n.wbBack,
          onPressed: selected == null
              ? null
              : () async => _report(await _engine.sendToBack(selected.id)),
        ),
        TfIconButton(
          key: const ValueKey('wb-duplicate'),
          icon: Icons.content_copy,
          semanticLabel: l10n.wbDuplicate,
          tooltip: l10n.wbDuplicate,
          onPressed: _controller.selection.isEmpty
              ? null
              : () => unawaited(_duplicate()),
        ),
        TfIconButton(
          key: const ValueKey('wb-delete'),
          icon: Icons.delete_outline,
          semanticLabel: l10n.wbDelete,
          tooltip: l10n.wbDelete,
          onPressed: _controller.selection.isEmpty
              ? null
              : () async => _report(
                    await _engine.delete(
                      {..._controller.selection},
                      label: l10n.wbDelete,
                    ),
                  ),
        ),
        TfIconButton(
          key: const ValueKey('wb-undo'),
          icon: Icons.undo,
          semanticLabel: l10n.wbUndo,
          tooltip: l10n.wbUndo,
          onPressed:
              _engine.history.canUndo ? () => unawaited(_history(true)) : null,
        ),
        TfIconButton(
          key: const ValueKey('wb-redo'),
          icon: Icons.redo,
          semanticLabel: l10n.wbRedo,
          tooltip: l10n.wbRedo,
          onPressed:
              _engine.history.canRedo ? () => unawaited(_history(false)) : null,
        ),
        TfIconButton(
          key: const ValueKey('wb-save-image'),
          icon: Icons.image_outlined,
          semanticLabel: l10n.wbSaveImage,
          tooltip: l10n.wbSaveImage,
          onPressed: () => unawaited(
            saveBoundaryAsPng(
              context,
              ref,
              boundaryKey: _boundary,
              dialogTitle: l10n.wbSaveImageTitle,
              fileName: l10n.wbImageName,
              doneMessage: l10n.wbImageSaved,
              failedMessage: l10n.wbImageFailed,
              where: 'whiteboard.png',
            ),
          ),
        ),
      ],
    );

    final status = switch (_engine.state) {
      SaveState.idle => null,
      SaveState.saving => l10n.wbSaving,
      SaveState.saved => l10n.wbSaved,
      SaveState.failed => l10n.wbNotSaved,
    };

    return CallbackShortcuts(
      bindings: {
        for (final a in AppShortcutRegistry.whiteboardUndo.activators)
          a: () => unawaited(_history(true)),
        for (final a in AppShortcutRegistry.whiteboardRedo.activators)
          a: () => unawaited(_history(false)),
        for (final a in AppShortcutRegistry.whiteboardDuplicate.activators)
          a: () => unawaited(_duplicate()),
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: box.hasBoundedHeight ? box.maxHeight * 0.4 : 300,
              ),
              child: SingleChildScrollView(child: toolbar),
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          if (status != null)
            Semantics(
              liveRegion: true,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      status,
                      key: const ValueKey('wb-status'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  if (_engine.canRetry)
                    TfButton.tertiary(
                      key: const ValueKey('wb-retry'),
                      label: l10n.wbRetry,
                      onPressed: () async => _report(await _engine.retry()),
                    ),
                ],
              ),
            ),
          const SizedBox(height: TfSpacing.s2),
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
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        TfCanvasViewport(
                          key: const ValueKey('wb-canvas'),
                          items: canvasItems,
                          controller: _controller,
                          labels: canvasLabelsOf(
                            l10n,
                            canvasLabel: l10n.wbCanvasLabel,
                            emptyTitle: l10n.wbEmptyTitle,
                            emptyMessage: l10n.wbEmptyMessage,
                            errorTitle: l10n.wbErrorTitle,
                          ),
                          summary: wbSummary(
                            _items,
                            words: l10n.wbSummary,
                          ),
                          status: rows.hasError && !rows.hasValue
                              ? TfCanvasStatus.error
                              : (rows.hasValue
                                  ? TfCanvasStatus.ready
                                  : TfCanvasStatus.loading),
                          onRetry: () => ref.invalidate(
                              whiteboardElementsProvider(widget.boardId)),
                          showMinimap: canvasItems.length > 15,
                          snapper: const TfCanvasSnapper(grid: 8),
                          paintBackdrop: paintBackdrop,
                          onItemsMoved: (moved) async {
                            _report(
                              await _engine.move(
                                moved,
                                _byId,
                                label: l10n.wbMoveUndo,
                              ),
                            );
                          },
                          onItemResized: (id, rect) async {
                            final seen = _byId[id];
                            if (seen == null) return;
                            _report(
                              await _engine.resize(
                                seen,
                                rect,
                                label: l10n.wbResizeUndo,
                              ),
                            );
                          },
                          onItemActivated: (id) {
                            final i = _byId[id];
                            if (i == null) return;
                            if (i.kind == 'linked_card' && i.refId != null) {
                              TaskDetailRoute(i.refId!).push(context);
                            } else if (i.hasText) {
                              unawaited(_editText(i));
                            }
                          },
                          onDeleteRequested: (ids) async {
                            _report(
                              await _engine.delete(ids, label: l10n.wbDelete),
                            );
                          },
                        ),
                        if (_pen)
                          Positioned.fill(
                            child: Listener(
                              key: const ValueKey('wb-pen-surface'),
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: _penDown,
                              onPointerMove: _penMove,
                              onPointerUp: _penUp,
                              onPointerCancel: _penUp,
                              child: CustomPaint(
                                painter: _LiveStrokePainter(
                                  points: List.of(_stroke),
                                  transform: _controller.transform,
                                  color: _toneStroke(c, _penTone),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _toneName(AppLocalizations l10n, WbTone t) => switch (t) {
        WbTone.neutral => l10n.wbToneNeutral,
        WbTone.success => l10n.wbToneGreen,
        WbTone.warning => l10n.wbToneYellow,
        WbTone.info => l10n.wbToneBlue,
        WbTone.danger => l10n.wbToneRed,
      };
}

Color _toneStroke(TfColorSet c, WbTone t) => switch (t) {
      WbTone.neutral => c.textPrimary,
      WbTone.success => c.successFill,
      WbTone.warning => c.warningFill,
      WbTone.info => c.infoFill,
      WbTone.danger => c.dangerFill,
    };

Color _toneSoft(TfColorSet c, WbTone t) => switch (t) {
      WbTone.neutral => c.surfaceSubtle,
      WbTone.success => c.successSoft,
      WbTone.warning => c.warningSoft,
      WbTone.info => c.infoSoft,
      WbTone.danger => c.dangerSoft,
    };

final class _LiveStrokePainter extends CustomPainter {
  _LiveStrokePainter({
    required this.points,
    required this.transform,
    required this.color,
  });

  final List<double> points;
  final TfCanvasTransform transform;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 4) return;
    final path = Path();
    for (var i = 0; i + 1 < points.length; i += 2) {
      final p = transform.toViewport(Offset(points[i], points[i + 1]));
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LiveStrokePainter old) => true;
}

/// The face of an element, at scene size.
class _Face extends ConsumerWidget {
  const _Face({required this.item});

  final WbItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final stroke = _toneStroke(c, item.tone);
    final text = Text(
      item.text,
      style: theme.textTheme.bodyMedium?.copyWith(color: c.textPrimary),
      overflow: TextOverflow.fade,
    );
    switch (item.kind) {
      case 'sticky':
        return DecoratedBox(
          decoration: BoxDecoration(
            color: _toneSoft(c, item.tone),
            borderRadius: BorderRadius.circular(TfRadius.sm),
            border: Border.all(color: stroke.withValues(alpha: 0.6)),
          ),
          child:
              Padding(padding: const EdgeInsets.all(TfSpacing.s3), child: text),
        );
      case 'text':
        return Padding(
          padding: const EdgeInsets.all(TfSpacing.s2),
          child: text,
        );
      case 'frame':
        return DecoratedBox(
          decoration: BoxDecoration(
            border: Border.all(color: c.borderStrong, width: 1.5),
            borderRadius: BorderRadius.circular(TfRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(TfSpacing.s3),
            child: Align(alignment: AlignmentDirectional.topStart, child: text),
          ),
        );
      case 'stroke':
        return CustomPaint(
          painter: _StrokePainter(item.points ?? const [], stroke),
        );
      case 'linked_card':
        return _CardFace(item: item);
      default:
        return CustomPaint(
          painter: _ShapePainter(item.kind, _toneSoft(c, item.tone), stroke),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(TfSpacing.s3),
              child: text,
            ),
          ),
        );
    }
  }
}

final class _StrokePainter extends CustomPainter {
  _StrokePainter(this.points, this.color);

  final List<double> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 4) return;
    final path = Path()..moveTo(points[0], points[1]);
    for (var i = 2; i + 1 < points.length; i += 2) {
      path.lineTo(points[i], points[i + 1]);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_StrokePainter old) =>
      old.points != points || old.color != color;
}

final class _ShapePainter extends CustomPainter {
  _ShapePainter(this.kind, this.fill, this.line);

  final String kind;
  final Color fill;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    final path = switch (kind) {
      'ellipse' => (Path()..addOval(r)),
      'diamond' => (Path()
        ..moveTo(r.center.dx, r.top)
        ..lineTo(r.right, r.center.dy)
        ..lineTo(r.center.dx, r.bottom)
        ..lineTo(r.left, r.center.dy)
        ..close()),
      'rounded' => (Path()
        ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(20)))),
      _ => (Path()..addRect(r)),
    };
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.kind != kind || old.fill != fill || old.line != line;
}

/// A card that shows a task as it is now: its title and status.
class _CardFace extends ConsumerWidget {
  const _CardFace({required this.item});

  final WbItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final id = item.refId;
    final task = id == null ? null : ref.watch(taskByIdProvider(id));
    final row = task?.value;
    final tone = row == null ? null : statusTone(row.status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.md),
        border: Border.all(
          color: tone?.colorFor(c.brightness) ?? c.borderStrong,
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s3),
        child: Row(
          children: [
            if (tone != null) ...[
              Icon(
                TfIcons.status[tone],
                size: TfIcons.dense,
                color: tone.colorFor(c.brightness),
              ),
              const SizedBox(width: TfSpacing.s3),
            ],
            Expanded(
              child: Text(
                row?.title ?? (task?.isLoading ?? true ? '' : l10n.wbTaskGone),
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

/// One row of the element list.
class _ElementRow {
  const _ElementRow({
    required this.item,
    required this.text,
    required this.editLabel,
  });

  final WbItem item;
  final String text;

  /// The name of the Edit button, null when the element has no words.
  final String? editLabel;
}

/// What the element list returns: the chosen element and whether to edit it.
class _ElementPick {
  const _ElementPick(this.item, {this.edit = false});

  final WbItem item;
  final bool edit;
}

class _ElementList extends StatelessWidget {
  const _ElementList({required this.rows, required this.emptyText});

  final List<_ElementRow> rows;
  final String emptyText;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: rows.isEmpty
            ? Text(emptyText)
            : ListView.builder(
                shrinkWrap: true,
                itemCount: rows.length,
                itemBuilder: (context, i) {
                  final row = rows[i];
                  return Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          key: ValueKey('wb-pick-${row.item.id}'),
                          title: Text(row.text),
                          onTap: () =>
                              Navigator.of(context).pop(_ElementPick(row.item)),
                        ),
                      ),
                      if (row.editLabel != null)
                        TfIconButton(
                          key: ValueKey('wb-edit-${row.item.id}'),
                          icon: Icons.edit_outlined,
                          semanticLabel: row.editLabel!,
                          tooltip: row.editLabel,
                          onPressed: () => Navigator.of(context)
                              .pop(_ElementPick(row.item, edit: true)),
                        ),
                    ],
                  );
                },
              ),
      );
}

class _ItemPicker extends StatelessWidget {
  const _ItemPicker({
    required this.items,
    required this.nameOf,
    required this.emptyText,
  });

  final List<WbItem> items;
  final String Function(WbItem) nameOf;
  final String emptyText;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: items.isEmpty
                  ? Text(emptyText)
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, i) => ListTile(
                        key: ValueKey('wb-pick-${items[i].id}'),
                        title: Text(nameOf(items[i])),
                        onTap: () => Navigator.of(context).pop(items[i]),
                      ),
                    ),
            ),
          ],
        ),
      );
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
            clearLabel: l10n.wbClearSearch,
            hintText: l10n.wbSearchTasks,
            semanticLabel: l10n.wbSearchTasks,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: TfSpacing.s3),
          Flexible(
            child: shown.isEmpty
                ? Text(l10n.wbNoTask)
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: shown.length,
                    itemBuilder: (context, i) => ListTile(
                      key: ValueKey('wb-task-${shown[i].id}'),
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
