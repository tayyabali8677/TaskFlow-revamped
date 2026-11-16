/// Adaptive panel, C-45, O-43: a side drawer on wide windows, a full route (or
/// a bottom sheet) on narrow ones. `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md`
/// 6.2 puts the switch at 1024: expanded and large windows get the drawer,
/// compact and medium get a full route.
///
/// The choice is made while building, from the window's current width, so
/// resizing a desktop window across 1024 re-lays out the open panel without
/// reopening it.
///
/// The drawer is resizable. Drag its left edge, or focus the edge and use the
/// arrow keys (16px, 48px with Shift, Home and End for the limits). The width
/// is reported through [showTfPanel]'s `onWidthChanged` so the app can
/// remember it; this package stores nothing.
///
/// A panel does not block the page behind it, but a click outside dismisses it,
/// as do Escape, Android back and the close button. Wrap [builder]'s content in
/// a `TfUnsavedGuard` to stop any of those from discarding edits.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'overlay_scope.dart';
import 'sheet.dart';

/// Width from which a panel is a side drawer (03 section 6.1, "expanded").
const double tfPanelBreakpoint = 1024;

/// What a panel becomes below [tfPanelBreakpoint].
enum TfPanelCompact { fullRoute, bottomSheet }

/// Opens [builder]'s content as a panel titled [title].
///
/// [closeLabel] names the close button; [resizeLabel] names the drawer's
/// resize handle. [initialWidth] is clamped to [minWidth]..[maxWidth] and to
/// 60% of the window.
Future<T?> showTfPanel<T>(
  BuildContext context, {
  required String title,
  required String closeLabel,
  required String resizeLabel,
  required WidgetBuilder builder,
  double initialWidth = 480,
  double minWidth = 360,
  double maxWidth = 720,
  ValueChanged<double>? onWidthChanged,
  TfPanelCompact compact = TfPanelCompact.fullRoute,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final density = TfDensityScope.of(context);
  final motion = TfMotion.of(context);
  return tfPushOverlay<T>(
    context,
    () => RawDialogRoute<T>(
      barrierDismissible: true,
      barrierLabel: closeLabel,
      barrierColor: Colors.transparent,
      transitionDuration: motion.slow,
      pageBuilder: (ctx, _, __) => themes.wrap(
        TfDensityScope(
          density: density,
          child: TfDismissOnEscape(
            child: _PanelPage(
              title: title,
              closeLabel: closeLabel,
              resizeLabel: resizeLabel,
              builder: builder,
              initialWidth: initialWidth,
              minWidth: minWidth,
              maxWidth: maxWidth,
              onWidthChanged: onWidthChanged,
              compact: compact,
              scrim: TfColorSet.of(context).scrim,
            ),
          ),
        ),
      ),
      transitionBuilder: (ctx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: motion.emphasized,
          reverseCurve: motion.exit,
        );
        final wide = MediaQuery.sizeOf(ctx).width >= tfPanelBreakpoint;
        final sheet = !wide && compact == TfPanelCompact.bottomSheet;
        if (!motion.allowsMovement) {
          return FadeTransition(opacity: curved, child: child);
        }
        if (sheet) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        }
        return FadeTransition(
          opacity: curved,
          child: AnimatedBuilder(
            animation: curved,
            builder: (context, child) => Transform.translate(
              offset: Offset((1 - curved.value) * (wide ? 48 : 24), 0),
              child: child,
            ),
            child: child,
          ),
        );
      },
    ),
  );
}

final class _PanelPage extends StatefulWidget {
  const _PanelPage({
    required this.title,
    required this.closeLabel,
    required this.resizeLabel,
    required this.builder,
    required this.initialWidth,
    required this.minWidth,
    required this.maxWidth,
    required this.onWidthChanged,
    required this.compact,
    required this.scrim,
  });

  final String title;
  final String closeLabel;
  final String resizeLabel;
  final WidgetBuilder builder;
  final double initialWidth;
  final double minWidth;
  final double maxWidth;
  final ValueChanged<double>? onWidthChanged;
  final TfPanelCompact compact;
  final Color scrim;

  @override
  State<_PanelPage> createState() => _PanelPageState();
}

final class _PanelPageState extends State<_PanelPage> {
  late double _width = widget.initialWidth;

  double _clamp(double w, double available) {
    final upper =
        widget.maxWidth < available * 0.6 ? widget.maxWidth : available * 0.6;
    final lower = widget.minWidth < upper ? widget.minWidth : upper;
    return w.clamp(lower, upper);
  }

  void _setWidth(double w, double available, {bool report = false}) {
    setState(() => _width = _clamp(w, available));
    if (report) widget.onWidthChanged?.call(_width);
  }

  Widget _header(BuildContext context, {required IconData closeIcon}) {
    final c = TfColorSet.of(context);
    final closeButton = TfIconButton(
      icon: closeIcon,
      semanticLabel: widget.closeLabel,
      tooltip: widget.closeLabel,
      onPressed: () => Navigator.of(context).maybePop(),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s4,
          vertical: TfSpacing.s2,
        ),
        child: Row(
          children: [
            // A back arrow (the full-screen form on a phone) leads, where
            // back is expected; the drawer's close button trails.
            if (closeIcon == Symbols.arrow_back) closeButton,
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  widget.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ),
            if (closeIcon != Symbols.arrow_back) closeButton,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= tfPanelBreakpoint;
    final Widget panel;
    if (wide) {
      final width = _clamp(_width, size.width);
      panel = Align(
        alignment: AlignmentDirectional.centerEnd,
        child: SizedBox(
          width: width,
          height: double.infinity,
          child: Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  scopesRoute: true,
                  namesRoute: true,
                  explicitChildNodes: true,
                  label: widget.title,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: BorderDirectional(
                          start: BorderSide(color: c.borderDivider)),
                      boxShadow: TfElevation.medium,
                    ),
                    child: Material(
                      color: c.surface,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(context, closeIcon: Symbols.close),
                          Expanded(child: Builder(builder: widget.builder)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              PositionedDirectional(
                start: 0,
                top: 0,
                bottom: 0,
                child: _ResizeHandle(
                  label: widget.resizeLabel,
                  width: width,
                  min: _clamp(0, size.width),
                  max: _clamp(double.infinity, size.width),
                  onChanged: (w) => _setWidth(w, size.width),
                  onCommitted: () => widget.onWidthChanged?.call(_width),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (widget.compact == TfPanelCompact.bottomSheet) {
      panel = TfSheetSurface(
        title: widget.title,
        child: Builder(builder: widget.builder),
      );
    } else {
      panel = Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: widget.title,
        child: Material(
          color: c.surface,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(context, closeIcon: Symbols.arrow_back),
                Expanded(child: Builder(builder: widget.builder)),
              ],
            ),
          ),
        ),
      );
    }
    // On a narrow window the sheet form gets a scrim like any sheet.
    if (!wide && widget.compact == TfPanelCompact.bottomSheet) {
      return Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: ColoredBox(color: widget.scrim)),
          ),
          panel,
        ],
      );
    }
    return panel;
  }
}

/// The drawer's left edge: an 8px strip that is wider than it looks (hit area
/// 12px), shows a resize cursor, drags, and takes the arrow keys.
final class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.label,
    required this.width,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onCommitted,
  });

  final String label;
  final double width;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;
  final VoidCallback onCommitted;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

final class _ResizeHandleState extends State<_ResizeHandle> {
  final FocusNode _focus = FocusNode(debugLabel: 'TfPanelResize');
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_rebuild);
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_rebuild);
    _focus.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final step = HardwareKeyboard.instance.isShiftPressed ? 48.0 : 16.0;
    double? next;
    // The handle is on the drawer's leading edge, so widening is away from it:
    // leftwards in a left-to-right layout, rightwards in a right-to-left one.
    final rtl = Directionality.of(node.context!) == TextDirection.rtl;
    final widen =
        rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft;
    final narrow =
        rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight;
    if (key == widen) {
      next = widget.width + step;
    } else if (key == narrow) {
      next = widget.width - step;
    } else if (key == LogicalKeyboardKey.home) {
      next = widget.min;
    } else if (key == LogicalKeyboardKey.end) {
      next = widget.max;
    }
    if (next == null) return KeyEventResult.ignored;
    widget.onChanged(next);
    widget.onCommitted();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final active = _hovered || _focus.hasFocus;
    return Semantics(
      label: widget.label,
      value: '${widget.width.round()}',
      increasedValue: '${(widget.width + 16).round()}',
      decreasedValue: '${(widget.width - 16).round()}',
      onIncrease: () {
        widget.onChanged(widget.width + 16);
        widget.onCommitted();
      },
      onDecrease: () {
        widget.onChanged(widget.width - 16);
        widget.onCommitted();
      },
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onHorizontalDragUpdate: (d) => widget.onChanged(
              Directionality.of(context) == TextDirection.rtl
                  ? widget.width + d.delta.dx
                  : widget.width - d.delta.dx,
            ),
            onHorizontalDragEnd: (_) => widget.onCommitted(),
            child: SizedBox(
              width: 12,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: AnimatedContainer(
                  duration: TfMotion.of(context).fast,
                  width: _focus.hasFocus ? TfFocusRing.width : 2,
                  color: _focus.hasFocus
                      ? c.focusRing
                      : active
                          ? c.borderStrong
                          : Colors.transparent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
