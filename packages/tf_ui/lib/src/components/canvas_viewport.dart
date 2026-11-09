/// Canvas viewport (P7-T04): a pannable, zoomable surface that holds
/// positioned items and lets a person select, move and resize them.
///
/// Used by the whiteboard, mind map, gantt, dependency graph and knowledge
/// graph. It knows nothing about what an item means: **data in, callbacks
/// out**. The caller gives it [TfCanvasItem]s (an id, a rectangle in scene
/// units and a widget) and applies what it reports:
///
/// * [TfCanvasViewport.onItemsMoved] with the new scene rectangles after a
///   drag or a keyboard nudge,
/// * [TfCanvasViewport.onItemResized] with one item's new rectangle,
/// * [TfCanvasViewport.onItemActivated] (Enter, double tap, the "Open" action),
/// * [TfCanvasViewport.onDeleteRequested] (Delete, the "Delete" action).
///
/// If the caller's write fails it simply does not change the items and the
/// item is back where it was.
///
/// **Without a pointer.** Every action has a keyboard or a screen-reader
/// route. With the canvas focused:
///
/// | Keys | Does |
/// |---|---|
/// | arrows | move focus to the nearest item that way (and select it) |
/// | shift + arrows | add that item to the selection |
/// | space | toggle the focused item in the selection |
/// | enter | activate the focused item |
/// | delete, backspace | request deletion of the selection |
/// | alt + arrows | nudge the selection by one grid step (shift: four steps) |
/// | alt + shift + arrows | grow or shrink the focused item (bottom and right edge) |
/// | ctrl + arrows | pan the view |
/// | plus, minus, 0 | zoom in, zoom out, fit everything |
/// | ctrl + A, escape | select all, clear the selection |
///
/// Each item also offers screen-reader actions (move four ways, grow,
/// shrink, open, delete), and the corner controls zoom, fit and step through
/// the items in reading order, which also brings an item that is off screen
/// into view. Off-screen items are not built, so a screen reader reaches them
/// through those two step buttons and the summary the caller supplies.
///
/// **Gestures.** Drag on empty canvas pans, drag on an item moves it (and the
/// rest of the selection), drag a handle of a single selected item resizes
/// it, shift-drag on empty canvas draws a selection rectangle, pinch and
/// ctrl-wheel zoom, the wheel pans. Moves and resizes snap to other items'
/// edges and to the grid of [snapper].
///
/// Only items that intersect the viewport are built, so a canvas of thousands
/// of items costs what is on screen.
library;

import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart'
    show
        HardwareKeyboard,
        KeyDownEvent,
        KeyEvent,
        KeyRepeatEvent,
        LogicalKeyboardKey;

import '../foundation/canvas_geometry.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'button.dart';
import 'empty_state.dart';
import 'error_state.dart';
import 'skeleton.dart';

export '../foundation/canvas_geometry.dart';

/// Paints a layer of the scene. [visible] is the part of the scene on screen
/// (scene units); [scale] is the view's zoom.
typedef TfScenePainter = void Function(
  Canvas canvas,
  Rect visible,
  double scale,
);

/// One thing on the canvas.
@immutable
final class TfCanvasItem implements TfCanvasPlaced {
  const TfCanvasItem({
    required this.id,
    required this.rect,
    required this.child,
    required this.semanticLabel,
    this.movable = true,
    this.resizable = true,
    this.minSize = const Size(24, 24),
  });

  @override
  final String id;

  /// Position and size in scene units.
  @override
  final Rect rect;

  /// The face of the item. It is drawn at scene size and scaled with the
  /// view; it does not receive pointer events (the canvas owns every gesture).
  final Widget child;

  /// What a screen reader says for the item.
  final String semanticLabel;
  final bool movable;
  final bool resizable;
  final Size minSize;
}

enum TfCanvasStatus { ready, loading, error }

/// The strings of a canvas, all supplied by the caller so the package holds
/// none.
@immutable
final class TfCanvasLabels {
  const TfCanvasLabels({
    required this.canvasLabel,
    required this.zoomIn,
    required this.zoomOut,
    required this.zoomFit,
    required this.previousItem,
    required this.nextItem,
    required this.zoomPercent,
    required this.minimap,
    required this.moveLeft,
    required this.moveRight,
    required this.moveUp,
    required this.moveDown,
    required this.grow,
    required this.shrink,
    required this.openItem,
    required this.deleteItem,
    required this.loading,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.errorTitle,
    this.errorMessage,
    this.retry,
  });

  /// Spoken name of the canvas, for example "Whiteboard".
  final String canvasLabel;
  final String zoomIn;
  final String zoomOut;
  final String zoomFit;
  final String previousItem;
  final String nextItem;

  /// "125%" for 125; built by the caller so it can localise the number.
  final String Function(int percent) zoomPercent;
  final String minimap;
  final String moveLeft;
  final String moveRight;
  final String moveUp;
  final String moveDown;
  final String grow;
  final String shrink;
  final String openItem;
  final String deleteItem;
  final String loading;
  final String emptyTitle;
  final String emptyMessage;
  final String errorTitle;
  final String? errorMessage;
  final String? retry;
}

/// Pan, zoom, selection and keyboard focus of a canvas. Owned by the caller
/// so a toolbar can read and drive it.
final class TfCanvasController extends ChangeNotifier {
  TfCanvasController({
    TfCanvasTransform transform = TfCanvasTransform.identity,
    Iterable<String> selection = const [],
    this.minScale = tfCanvasMinScale,
    this.maxScale = tfCanvasMaxScale,
  })  : _transform = transform,
        _selection = {...selection};

  final double minScale;
  final double maxScale;

  TfCanvasTransform _transform;
  Set<String> _selection;
  String? _focusedId;
  Size _viewport = Size.zero;

  TfCanvasTransform get transform => _transform;
  set transform(TfCanvasTransform value) {
    final clamped = TfCanvasTransform(
      scale: value.scale.clamp(minScale, maxScale).toDouble(),
      offset: value.offset,
    );
    if (clamped == _transform) return;
    _transform = clamped;
    notifyListeners();
  }

  /// The ids selected now, in no particular order.
  Set<String> get selection => Set.unmodifiable(_selection);

  /// The item keyboard focus is on; null before any arrow key.
  String? get focusedId => _focusedId;

  /// The viewport size at the last layout. Set by the widget.
  Size get viewportSize => _viewport;
  void attachViewport(Size size) => _viewport = size;

  bool isSelected(String id) => _selection.contains(id);

  void select(Iterable<String> ids, {String? focus}) {
    final next = {...ids};
    final changed =
        !_sameSet(next, _selection) || (focus != null && focus != _focusedId);
    _selection = next;
    if (focus != null) _focusedId = focus;
    if (changed) notifyListeners();
  }

  void toggle(String id) {
    final next = {..._selection};
    if (!next.remove(id)) next.add(id);
    _selection = next;
    _focusedId = id;
    notifyListeners();
  }

  void clearSelection() {
    if (_selection.isEmpty) return;
    _selection = {};
    notifyListeners();
  }

  void focusItem(String? id) {
    if (id == _focusedId) return;
    _focusedId = id;
    notifyListeners();
  }

  /// Drops ids that no longer exist, so a deleted item is not left selected.
  void retainOnly(Set<String> existing) {
    final next = _selection.intersection(existing);
    final focus = existing.contains(_focusedId) ? _focusedId : null;
    if (_sameSet(next, _selection) && focus == _focusedId) return;
    _selection = next;
    _focusedId = focus;
    notifyListeners();
  }

  void panBy(Offset viewportDelta) =>
      transform = _transform.panned(viewportDelta);

  /// Zooms by [factor] around [focal] (a viewport point; the centre when
  /// null).
  void zoomBy(double factor, {Offset? focal}) {
    final f = focal ?? Offset(_viewport.width / 2, _viewport.height / 2);
    transform = _transform.zoomedAt(f, factor, min: minScale, max: maxScale);
  }

  /// Shows all of [content]; the identity view when null.
  void fitTo(Rect? content, {double padding = 32}) {
    transform = content == null
        ? TfCanvasTransform.identity
        : TfCanvasTransform.fit(
            content,
            _viewport,
            padding: padding,
            min: minScale,
          );
  }

  /// Centres the view on the scene point [scene].
  void centerOn(Offset scene) {
    transform = TfCanvasTransform(
      scale: _transform.scale,
      offset: Offset(_viewport.width / 2, _viewport.height / 2) -
          scene * _transform.scale,
    );
  }

  /// Pans the least needed to bring [scene] fully into view with [margin]
  /// pixels around it. A rectangle larger than the view is aligned to its
  /// top-left corner.
  void ensureVisible(Rect scene, {double margin = 16}) {
    if (_viewport.isEmpty) return;
    final r = _transform.rectToViewport(scene);
    var dx = 0.0;
    var dy = 0.0;
    if (r.width + 2 * margin > _viewport.width || r.left < margin) {
      dx = margin - r.left;
    } else if (r.right > _viewport.width - margin) {
      dx = _viewport.width - margin - r.right;
    }
    if (r.height + 2 * margin > _viewport.height || r.top < margin) {
      dy = margin - r.top;
    } else if (r.bottom > _viewport.height - margin) {
      dy = _viewport.height - margin - r.bottom;
    }
    if (dx != 0 || dy != 0) panBy(Offset(dx, dy));
  }

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);
}

/// The canvas. See the library comment.
final class TfCanvasViewport extends StatefulWidget {
  const TfCanvasViewport({
    required this.items,
    required this.controller,
    required this.labels,
    required this.summary,
    this.status = TfCanvasStatus.ready,
    this.onItemsMoved,
    this.onItemResized,
    this.onItemActivated,
    this.onDeleteRequested,
    this.onRetry,
    this.snapper = const TfCanvasSnapper(),
    this.nudgeStep,
    this.showMinimap = false,
    this.showControls = true,
    this.showGrid = true,
    this.autoFit = false,
    this.emptyChild,
    this.cullMargin = 64,
    this.paintBackdrop,
    this.paintForeground,
    super.key,
  });

  final List<TfCanvasItem> items;
  final TfCanvasController controller;
  final TfCanvasLabels labels;

  /// A sentence for screen readers, such as "12 nodes, 14 links".
  final String summary;
  final TfCanvasStatus status;

  /// Called with the new scene rectangle of every item that moved.
  final void Function(Map<String, Rect> moved)? onItemsMoved;
  final void Function(String id, Rect rect)? onItemResized;
  final void Function(String id)? onItemActivated;
  final void Function(Set<String> ids)? onDeleteRequested;
  final VoidCallback? onRetry;
  final TfCanvasSnapper snapper;

  /// Scene units of one keyboard nudge; the snapper's grid, or 8.
  final double? nudgeStep;
  final bool showMinimap;
  final bool showControls;
  final bool showGrid;

  /// Fits the content once, at the first layout that has items.
  final bool autoFit;

  /// Replaces the default empty message.
  final Widget? emptyChild;

  /// Pixels around the viewport inside which items are still built.
  final double cullMargin;

  /// Draws behind the items, in scene units (arrows, connectors, strokes).
  /// Called on every paint with the canvas set up so that scene coordinates
  /// can be used directly, the part of the scene that is on screen, and the
  /// current scale (so a line can keep its on-screen width). Not part of the
  /// accessibility tree: the caller describes the drawing in [summary].
  final TfScenePainter? paintBackdrop;

  /// Like [paintBackdrop] but drawn over the items (highlights, a link being
  /// made).
  final TfScenePainter? paintForeground;

  @override
  State<TfCanvasViewport> createState() => _TfCanvasViewportState();
}

enum _Mode { none, pan, move, resize, marquee }

final class _TfCanvasViewportState extends State<TfCanvasViewport> {
  final FocusNode _focus = FocusNode(debugLabel: 'TfCanvasViewport');
  bool _hasFocus = false;
  bool _didAutoFit = false;

  _Mode _mode = _Mode.none;
  TfCanvasTransform _gestureStart = TfCanvasTransform.identity;
  Offset _gestureStartFocal = Offset.zero;
  Map<String, Rect> _startRects = {};
  String? _pressedId;
  TfCanvasHandle? _handle;
  Map<String, Rect> _preview = {};
  List<TfSnapGuide> _guides = const [];
  Rect? _marquee;
  Offset _marqueeStartScene = Offset.zero;

  Offset? _downPosition;
  int _pointerCount = 0;

  String? _lastTapId;
  final Stopwatch _sinceTap = Stopwatch();

  TfCanvasController get _c => widget.controller;
  double get _step => widget.nudgeStep ?? widget.snapper.grid ?? 8;

  @override
  void initState() {
    super.initState();
    _c.addListener(_changed);
  }

  @override
  void didUpdateWidget(TfCanvasViewport old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      old.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
    // A deleted item is no longer selected or focused. Deferred: the
    // controller notifies its listeners, which would rebuild during build.
    if (widget.status == TfCanvasStatus.ready) {
      final ids = {for (final i in widget.items) i.id};
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _c.retainOnly(ids);
      });
    }
  }

  @override
  void dispose() {
    _c.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Rect _rectOf(TfCanvasItem item) => _preview[item.id] ?? item.rect;

  TfCanvasItem? _item(String? id) {
    if (id == null) return null;
    for (final i in widget.items) {
      if (i.id == id) return i;
    }
    return null;
  }

  // ── gestures ───────────────────────────────────────────────────────────

  bool get _shift => HardwareKeyboard.instance.isShiftPressed;
  bool get _alt => HardwareKeyboard.instance.isAltPressed;
  bool get _ctrl =>
      HardwareKeyboard.instance.isControlPressed ||
      HardwareKeyboard.instance.isMetaPressed;

  /// Handles are 16 logical pixels wide to hit, whatever the zoom.
  double get _handleHitRadius => 14 / _c.transform.scale;

  void _onScaleStart(ScaleStartDetails d) {
    _focus.requestFocus();
    // A scale gesture is accepted only after the pointer has moved past the
    // slop; the position where it went down is what the person aimed at, so
    // the hit test and the drag baseline use that for a single pointer.
    final focal = d.pointerCount == 1
        ? (_downPosition ?? d.localFocalPoint)
        : d.localFocalPoint;
    _gestureStart = _c.transform;
    _gestureStartFocal = focal;
    _preview = {};
    _guides = const [];
    _marquee = null;
    _mode = _Mode.pan;
    if (d.pointerCount > 1) return; // a pinch pans and zooms the view

    final scene = _c.transform.toScene(focal);
    final items = widget.items;

    // A handle of the single selected item.
    final sel = _c.selection;
    if (sel.length == 1) {
      final item = _item(sel.first);
      if (item != null && item.resizable) {
        final h = hitHandle(_rectOf(item), scene, _handleHitRadius);
        if (h != null) {
          _mode = _Mode.resize;
          _handle = h;
          _pressedId = item.id;
          _startRects = {item.id: item.rect};
          return;
        }
      }
    }

    final hit = hitTestItems(items, scene);
    if (hit != null && hit.movable) {
      if (!_c.isSelected(hit.id)) {
        _c.select(_shift ? {..._c.selection, hit.id} : {hit.id}, focus: hit.id);
      } else {
        _c.focusItem(hit.id);
      }
      _mode = _Mode.move;
      _pressedId = hit.id;
      _startRects = {
        for (final i in items)
          if (_c.isSelected(i.id) && i.movable) i.id: i.rect,
      };
      return;
    }
    if (hit == null && _shift) {
      _mode = _Mode.marquee;
      _marqueeStartScene = scene;
      _marquee = Rect.fromPoints(scene, scene);
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    switch (_mode) {
      case _Mode.none:
        return;
      case _Mode.pan:
        // One formula for pan, pinch and trackpad zoom: keep the scene point
        // that was under the starting focal point under the current one.
        final anchor = _gestureStart.toScene(_gestureStartFocal);
        final target = _gestureStart.scale * d.scale;
        final scale = target.clamp(_c.minScale, _c.maxScale).toDouble();
        _c.transform = TfCanvasTransform(
          scale: scale,
          offset: d.localFocalPoint - anchor * scale,
        );
      case _Mode.move:
        final delta =
            (d.localFocalPoint - _gestureStartFocal) / _gestureStart.scale;
        final primaryStart = _startRects[_pressedId];
        if (primaryStart == null) return;
        final others = [
          for (final i in widget.items)
            if (!_startRects.containsKey(i.id)) i.rect,
        ];
        final snapped = widget.snapper.snapMove(
          primaryStart.shift(delta),
          others,
          scale: _gestureStart.scale,
        );
        final applied = snapped.rect.topLeft - primaryStart.topLeft;
        setState(() {
          _preview = {
            for (final e in _startRects.entries) e.key: e.value.shift(applied),
          };
          _guides = snapped.guides;
        });
      case _Mode.resize:
        final id = _pressedId;
        final item = _item(id);
        final start = _startRects[id];
        if (item == null || start == null) return;
        final delta =
            (d.localFocalPoint - _gestureStartFocal) / _gestureStart.scale;
        final raw = resizeRect(start, _handle!, delta, minSize: item.minSize);
        final snapped = widget.snapper.snapResize(
          raw,
          _handle!,
          [
            for (final i in widget.items)
              if (i.id != id) i.rect,
          ],
          scale: _gestureStart.scale,
          minSize: item.minSize,
        );
        setState(() => _preview = {id!: snapped});
      case _Mode.marquee:
        final scene = _c.transform.toScene(d.localFocalPoint);
        final rect = Rect.fromPoints(_marqueeStartScene, scene);
        setState(() {
          _marquee = rect;
          _c.select(itemsInRect(widget.items, rect));
        });
    }
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final preview = _preview;
    final mode = _mode;
    final pressed = _pressedId;
    setState(() {
      _mode = _Mode.none;
      _preview = {};
      _guides = const [];
      _marquee = null;
      _handle = null;
    });
    if (preview.isEmpty) return;
    if (mode == _Mode.move) {
      final moved = <String, Rect>{
        for (final e in preview.entries)
          if (e.value != _startRects[e.key]) e.key: e.value,
      };
      if (moved.isNotEmpty) widget.onItemsMoved?.call(moved);
    } else if (mode == _Mode.resize && pressed != null) {
      final r = preview[pressed];
      if (r != null && r != _startRects[pressed]) {
        widget.onItemResized?.call(pressed, r);
      }
    }
  }

  void _onTapUp(TapUpDetails d) {
    _focus.requestFocus();
    final scene = _c.transform.toScene(d.localPosition);
    final hit = hitTestItems(widget.items, scene);
    if (hit == null) {
      if (!_shift) _c.clearSelection();
      _lastTapId = null;
      return;
    }
    if (_shift || _ctrl) {
      _c.toggle(hit.id);
    } else {
      _c.select({hit.id}, focus: hit.id);
    }
    final again = _lastTapId == hit.id &&
        _sinceTap.isRunning &&
        _sinceTap.elapsedMilliseconds < 400;
    if (again) {
      _lastTapId = null;
      widget.onItemActivated?.call(hit.id);
    } else {
      _lastTapId = hit.id;
      _sinceTap
        ..reset()
        ..start();
    }
  }

  void _onPointerSignal(PointerSignalEvent e) {
    if (e is! PointerScrollEvent) return;
    GestureBinding.instance.pointerSignalResolver.register(e, (event) {
      final scroll = event as PointerScrollEvent;
      if (_ctrl) {
        // Wheel down zooms out. exp keeps repeated notches multiplicative.
        _c.zoomBy(math.exp(-scroll.scrollDelta.dy / 300),
            focal: scroll.localPosition);
      } else {
        _c.panBy(-scroll.scrollDelta);
      }
    });
  }

  // ── keyboard ───────────────────────────────────────────────────────────

  static final _arrows = {
    LogicalKeyboardKey.arrowLeft: TfCanvasDirection.left,
    LogicalKeyboardKey.arrowRight: TfCanvasDirection.right,
    LogicalKeyboardKey.arrowUp: TfCanvasDirection.up,
    LogicalKeyboardKey.arrowDown: TfCanvasDirection.down,
  };

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    if (widget.status != TfCanvasStatus.ready) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final dir = _arrows[key];

    if (dir != null) {
      if (_ctrl) {
        _c.panBy(-dir.vector * 48);
        return KeyEventResult.handled;
      }
      if (_alt) {
        final amount = _step * (_shift ? 4 : 1);
        if (_shift) {
          _resizeFocused(dir.vector * amount);
        } else {
          _nudgeSelection(dir.vector * amount);
        }
        return KeyEventResult.handled;
      }
      _moveFocus(dir, extend: _shift);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      final id = _targetId();
      if (id == null) return KeyEventResult.ignored;
      widget.onItemActivated?.call(id);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.space) {
      final id = _c.focusedId;
      if (id == null) return KeyEventResult.ignored;
      _c.toggle(id);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.delete ||
        key == LogicalKeyboardKey.backspace) {
      final ids = _c.selection.isNotEmpty
          ? _c.selection
          : {if (_c.focusedId != null) _c.focusedId!};
      if (ids.isEmpty) return KeyEventResult.ignored;
      widget.onDeleteRequested?.call(ids);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.escape) {
      if (_c.selection.isEmpty) return KeyEventResult.ignored;
      _c.clearSelection();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyA && _ctrl) {
      _c.select([for (final i in widget.items) i.id], focus: _c.focusedId);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      _c.zoomBy(1.25);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      _c.zoomBy(0.8);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.digit0 || key == LogicalKeyboardKey.numpad0) {
      _fit();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  /// The item Enter acts on: the focused one, else the only selected one.
  String? _targetId() =>
      _c.focusedId ?? (_c.selection.length == 1 ? _c.selection.first : null);

  void _moveFocus(TfCanvasDirection dir, {required bool extend}) {
    final items = widget.items;
    if (items.isEmpty) return;
    final current = _item(_c.focusedId);
    final TfCanvasItem? next;
    if (current == null) {
      next = firstInReadingOrder(items);
    } else {
      next = neighbourInDirection(items, current, dir);
    }
    if (next == null) return;
    _c.select(
      extend
          ? {..._c.selection, if (current != null) current.id, next.id}
          : {next.id},
      focus: next.id,
    );
    _c.ensureVisible(next.rect);
  }

  void _stepFocus(int by) {
    final items = _readingOrder();
    if (items.isEmpty) return;
    final index = items.indexWhere((i) => i.id == _c.focusedId);
    final next = index < 0
        ? (by > 0 ? items.first : items.last)
        : items[(index + by) % items.length];
    _c.select({next.id}, focus: next.id);
    _c.ensureVisible(next.rect);
    _focus.requestFocus();
  }

  List<TfCanvasItem> _readingOrder() => [...widget.items]..sort((a, b) {
      final byTop = a.rect.top.compareTo(b.rect.top);
      return byTop != 0 ? byTop : a.rect.left.compareTo(b.rect.left);
    });

  void _nudgeSelection(Offset delta) {
    final ids = _c.selection.isNotEmpty
        ? _c.selection
        : {if (_c.focusedId != null) _c.focusedId!};
    final moved = <String, Rect>{
      for (final i in widget.items)
        if (ids.contains(i.id) && i.movable) i.id: i.rect.shift(delta),
    };
    if (moved.isNotEmpty) widget.onItemsMoved?.call(moved);
  }

  void _resizeFocused(Offset delta) {
    final item = _item(_c.focusedId);
    if (item == null || !item.resizable) return;
    widget.onItemResized?.call(
      item.id,
      resizeRect(item.rect, TfCanvasHandle.bottomRight, delta,
          minSize: item.minSize),
    );
  }

  void _fit() => _c.fitTo(boundsOf(widget.items.map((i) => i.rect)));

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = widget.labels;
    switch (widget.status) {
      case TfCanvasStatus.loading:
        return Semantics(
          container: true,
          label: l.canvasLabel,
          child: TfSkeleton(
            semanticLabel: l.loading,
            child: const Padding(
              padding: EdgeInsets.all(TfSpacing.s5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TfSkeletonBlock(width: 160, height: 96),
                  SizedBox(height: TfSpacing.s4),
                  TfSkeletonBlock(width: 220, height: 64),
                ],
              ),
            ),
          ),
        );
      case TfCanvasStatus.error:
        return Semantics(
          container: true,
          label: l.canvasLabel,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              child: TfErrorState.component(
                title: l.errorTitle,
                message: l.errorMessage,
                retryLabel: widget.onRetry == null ? null : l.retry,
                onRetry: widget.onRetry,
              ),
            ),
          ),
        );
      case TfCanvasStatus.ready:
        break;
    }

    final c = TfColorSet.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        _c.attachViewport(size);
        if (widget.autoFit && !_didAutoFit && widget.items.isNotEmpty) {
          _didAutoFit = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _fit();
          });
        }
        final t = _c.transform;
        final visible =
            t.visibleScene(size).inflate(widget.cullMargin / t.scale);
        final built = [
          for (final item in widget.items)
            if (_rectOf(item).overlaps(visible) ||
                _c.focusedId == item.id ||
                _preview.containsKey(item.id))
              item,
        ];

        final matrix = Matrix4.identity()
          ..translateByDouble(t.offset.dx, t.offset.dy, 0, 1)
          ..scaleByDouble(t.scale, t.scale, 1, 1);

        final stage = ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (widget.showGrid)
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _GridPainter(
                          transform: t,
                          spacing: widget.snapper.grid ?? 32,
                          color: c.borderDivider,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned.fill(
                child: Transform(
                  transform: matrix,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (widget.paintBackdrop != null)
                        _sceneLayer(visible, t.scale, widget.paintBackdrop!),
                      for (final item in built) _buildItem(item),
                      if (widget.paintForeground != null)
                        _sceneLayer(visible, t.scale, widget.paintForeground!),
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ChromePainter(
                        transform: t,
                        selected: [
                          for (final i in widget.items)
                            if (_c.isSelected(i.id)) _rectOf(i),
                        ],
                        handlesFor: _c.selection.length == 1 &&
                                (_item(_c.selection.first)?.resizable ?? false)
                            ? _rectOf(_item(_c.selection.first)!)
                            : null,
                        focused: _hasFocus && _item(_c.focusedId) != null
                            ? _rectOf(_item(_c.focusedId)!)
                            : null,
                        guides: _guides,
                        marquee: _marquee,
                        accent: c.primary,
                        ring: c.focusRing,
                        surface: c.surface,
                        visibleScene: visible,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        final percent = (t.scale * 100).round();
        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: l.canvasLabel,
          value: widget.summary,
          child: Focus(
            focusNode: _focus,
            onKeyEvent: _onKey,
            onFocusChange: (v) => setState(() => _hasFocus = v),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  onPointerDown: (e) {
                    _pointerCount++;
                    if (_pointerCount == 1) _downPosition = e.localPosition;
                  },
                  onPointerUp: (_) =>
                      _pointerCount = math.max(0, _pointerCount - 1),
                  onPointerCancel: (_) =>
                      _pointerCount = math.max(0, _pointerCount - 1),
                  onPointerSignal: _onPointerSignal,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: _onScaleStart,
                    onScaleUpdate: _onScaleUpdate,
                    onScaleEnd: _onScaleEnd,
                    onTapUp: _onTapUp,
                    child: stage,
                  ),
                ),
                if (widget.items.isEmpty)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(TfSpacing.s5),
                          child: widget.emptyChild ??
                              TfEmptyState.unavailable(
                                title: l.emptyTitle,
                                message: l.emptyMessage,
                              ),
                        ),
                      ),
                    ),
                  ),
                if (widget.showMinimap && widget.items.isNotEmpty)
                  PositionedDirectional(
                    start: TfSpacing.s3,
                    bottom: TfSpacing.s3,
                    child: _Minimap(
                      label: l.minimap,
                      items: widget.items,
                      transform: t,
                      viewport: size,
                      onCenter: _c.centerOn,
                    ),
                  ),
                if (widget.showControls)
                  PositionedDirectional(
                    end: TfSpacing.s3,
                    top: TfSpacing.s3,
                    child: _Controls(
                      labels: l,
                      percent: percent,
                      onZoomIn: () => _c.zoomBy(1.25),
                      onZoomOut: () => _c.zoomBy(0.8),
                      onFit: _fit,
                      onPrevious:
                          widget.items.isEmpty ? null : () => _stepFocus(-1),
                      onNext: widget.items.isEmpty ? null : () => _stepFocus(1),
                      canZoomIn: t.scale < _c.maxScale - 1e-9,
                      canZoomOut: t.scale > _c.minScale + 1e-9,
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _sceneLayer(Rect visible, double scale, TfScenePainter paint) {
    return Positioned.fromRect(
      rect: visible,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: CustomPaint(
            painter: _SceneLayerPainter(visible, scale, paint),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(TfCanvasItem item) {
    final l = widget.labels;
    final r = _rectOf(item);
    final selected = _c.isSelected(item.id);
    final focused = _hasFocus && _c.focusedId == item.id;
    final step = _step;

    void move(Offset by) {
      if (!item.movable) return;
      widget.onItemsMoved?.call({item.id: item.rect.shift(by)});
    }

    void resize(Offset by) {
      if (!item.resizable) return;
      widget.onItemResized?.call(
        item.id,
        resizeRect(item.rect, TfCanvasHandle.bottomRight, by,
            minSize: item.minSize),
      );
    }

    return Positioned(
      key: ValueKey('tf-canvas-item-${item.id}'),
      left: r.left,
      top: r.top,
      width: r.width,
      height: r.height,
      child: Semantics(
        container: true,
        label: item.semanticLabel,
        selected: selected,
        focused: focused,
        onTap: () => _c.select({item.id}, focus: item.id),
        customSemanticsActions: {
          if (item.movable) ...{
            CustomSemanticsAction(label: l.moveLeft): () =>
                move(Offset(-step, 0)),
            CustomSemanticsAction(label: l.moveRight): () =>
                move(Offset(step, 0)),
            CustomSemanticsAction(label: l.moveUp): () =>
                move(Offset(0, -step)),
            CustomSemanticsAction(label: l.moveDown): () =>
                move(Offset(0, step)),
          },
          if (item.resizable) ...{
            CustomSemanticsAction(label: l.grow): () =>
                resize(Offset(step, step)),
            CustomSemanticsAction(label: l.shrink): () =>
                resize(Offset(-step, -step)),
          },
          if (widget.onItemActivated != null)
            CustomSemanticsAction(label: l.openItem): () =>
                widget.onItemActivated!(item.id),
          if (widget.onDeleteRequested != null)
            CustomSemanticsAction(label: l.deleteItem): () =>
                widget.onDeleteRequested!({item.id}),
        },
        child: ExcludeSemantics(child: IgnorePointer(child: item.child)),
      ),
    );
  }
}

// ── painters ──────────────────────────────────────────────────────────────

/// Runs a caller's [TfScenePainter] with the canvas moved so that the scene
/// origin is the origin. Always repaints: the callback closes over the caller's
/// data and the view rebuilds whenever either changes.
final class _SceneLayerPainter extends CustomPainter {
  _SceneLayerPainter(this.visible, this.scale, this.draw);

  final Rect visible;
  final double scale;
  final TfScenePainter draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(-visible.left, -visible.top)
      ..clipRect(visible);
    draw(canvas, visible, scale);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

final class _GridPainter extends CustomPainter {
  _GridPainter({
    required this.transform,
    required this.spacing,
    required this.color,
  });

  final TfCanvasTransform transform;
  final double spacing;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    var px = spacing * transform.scale;
    var mult = 1.0;
    // Too dense to read: draw every 2nd, 4th ... dot instead.
    while (px < 14) {
      px *= 2;
      mult *= 2;
    }
    final step = spacing * mult;
    final v = transform.visibleScene(size);
    final paint = Paint()..color = color;
    final x0 = (v.left / step).floor();
    final x1 = (v.right / step).ceil();
    final y0 = (v.top / step).floor();
    final y1 = (v.bottom / step).ceil();
    if ((x1 - x0) * (y1 - y0) > 20000) return;
    for (var ix = x0; ix <= x1; ix++) {
      for (var iy = y0; iy <= y1; iy++) {
        canvas.drawCircle(
          transform.toViewport(Offset(ix * step, iy * step)),
          1,
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) =>
      old.transform != transform ||
      old.spacing != spacing ||
      old.color != color;
}

final class _ChromePainter extends CustomPainter {
  _ChromePainter({
    required this.transform,
    required this.selected,
    required this.handlesFor,
    required this.focused,
    required this.guides,
    required this.marquee,
    required this.accent,
    required this.ring,
    required this.surface,
    required this.visibleScene,
  });

  final TfCanvasTransform transform;
  final List<Rect> selected;
  final Rect? handlesFor;
  final Rect? focused;
  final List<TfSnapGuide> guides;
  final Rect? marquee;
  final Color accent;
  final Color ring;
  final Color surface;
  final Rect visibleScene;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = accent;
    for (final r in selected) {
      canvas.drawRect(transform.rectToViewport(r), line);
    }
    final f = focused;
    if (f != null) {
      canvas.drawRect(
        transform.rectToViewport(f).inflate(TfFocusRing.offset),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = TfFocusRing.width
          ..color = ring,
      );
    }
    final h = handlesFor;
    if (h != null) {
      final fill = Paint()..color = surface;
      final r = transform.rectToViewport(h);
      for (final handle in TfCanvasHandle.values) {
        final c = handle.anchorOn(r);
        final box = Rect.fromCenter(center: c, width: 10, height: 10);
        canvas.drawRect(box, fill);
        canvas.drawRect(box, line);
      }
    }
    final guide = Paint()
      ..strokeWidth = 1
      ..color = accent.withValues(alpha: 0.8);
    for (final g in guides) {
      if (g.isVertical) {
        final x = transform.toViewport(Offset(g.position, 0)).dx;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), guide);
      } else {
        final y = transform.toViewport(Offset(0, g.position)).dy;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), guide);
      }
    }
    final m = marquee;
    if (m != null) {
      final r = transform.rectToViewport(m);
      canvas.drawRect(r, Paint()..color = accent.withValues(alpha: 0.12));
      canvas.drawRect(r, line..strokeWidth = 1);
    }
  }

  @override
  bool shouldRepaint(_ChromePainter old) => true;
}

// ── minimap and controls ──────────────────────────────────────────────────

final class _Minimap extends StatelessWidget {
  const _Minimap({
    required this.label,
    required this.items,
    required this.transform,
    required this.viewport,
    required this.onCenter,
  });

  final String label;
  final List<TfCanvasItem> items;
  final TfCanvasTransform transform;
  final Size viewport;
  final void Function(Offset scene) onCenter;

  static const double width = 128;
  static const double height = 88;

  Rect get _world {
    final content = boundsOf(items.map((i) => i.rect))!;
    return content
        .expandToInclude(transform.visibleScene(viewport))
        .inflate(24);
  }

  Offset _toScene(Offset local) {
    final w = _world;
    final s = math.min(width / w.width, height / w.height);
    final pad = Offset((width - w.width * s) / 2, (height - h(w, s)) / 2);
    return w.topLeft + (local - pad) / s;
  }

  double h(Rect w, double s) => w.height * s;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => onCenter(_toScene(d.localPosition)),
          onPanUpdate: (d) => onCenter(_toScene(d.localPosition)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: c.borderStrong),
              borderRadius: BorderRadius.circular(TfRadius.md),
              boxShadow: TfElevation.low,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TfRadius.md),
              child: CustomPaint(
                size: const Size(width, height),
                painter: _MinimapPainter(
                  world: _world,
                  items: [for (final i in items) i.rect],
                  visible: transform.visibleScene(viewport),
                  itemColor: c.textMuted,
                  viewColor: c.primary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _MinimapPainter extends CustomPainter {
  _MinimapPainter({
    required this.world,
    required this.items,
    required this.visible,
    required this.itemColor,
    required this.viewColor,
  });

  final Rect world;
  final List<Rect> items;
  final Rect visible;
  final Color itemColor;
  final Color viewColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width / world.width, size.height / world.height);
    final pad = Offset(
      (size.width - world.width * s) / 2,
      (size.height - world.height * s) / 2,
    );
    Rect map(Rect r) => Rect.fromPoints(
          (r.topLeft - world.topLeft) * s + pad,
          (r.bottomRight - world.topLeft) * s + pad,
        );
    final fill = Paint()..color = itemColor.withValues(alpha: 0.6);
    for (final r in items) {
      final m = map(r);
      canvas.drawRect(
        m.width < 1.5 || m.height < 1.5
            ? Rect.fromCenter(
                center: m.center,
                width: math.max(m.width, 1.5),
                height: math.max(m.height, 1.5),
              )
            : m,
        fill,
      );
    }
    canvas.drawRect(
      map(visible),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = viewColor,
    );
  }

  @override
  bool shouldRepaint(_MinimapPainter old) =>
      old.world != world ||
      old.visible != visible ||
      old.items.length != items.length ||
      !_sameRects(old.items, items);

  static bool _sameRects(List<Rect> a, List<Rect> b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

final class _Controls extends StatelessWidget {
  const _Controls({
    required this.labels,
    required this.percent,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onFit,
    required this.onPrevious,
    required this.onNext,
    required this.canZoomIn,
    required this.canZoomOut,
  });

  final TfCanvasLabels labels;
  final int percent;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onFit;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final bool canZoomIn;
  final bool canZoomOut;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
        boxShadow: TfElevation.low,
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TfIconButton(
              icon: TfIcons.add,
              semanticLabel: labels.zoomIn,
              tooltip: labels.zoomIn,
              onPressed: canZoomIn ? onZoomIn : null,
            ),
            Semantics(
              liveRegion: false,
              child: Text(
                labels.zoomPercent(percent),
                key: const ValueKey('tf-canvas-zoom'),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
            TfIconButton(
              icon: TfIcons.zoomOut,
              semanticLabel: labels.zoomOut,
              tooltip: labels.zoomOut,
              onPressed: canZoomOut ? onZoomOut : null,
            ),
            TfIconButton(
              icon: TfIcons.zoomFit,
              semanticLabel: labels.zoomFit,
              tooltip: labels.zoomFit,
              onPressed: onFit,
            ),
            TfIconButton(
              icon: TfIcons.previous,
              semanticLabel: labels.previousItem,
              tooltip: labels.previousItem,
              onPressed: onPrevious,
            ),
            TfIconButton(
              icon: TfIcons.next,
              semanticLabel: labels.nextItem,
              tooltip: labels.nextItem,
              onPressed: onNext,
            ),
          ],
        ),
      ),
    );
  }
}
