import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import 'detail/detail_providers.dart';
import 'detail/task_detail_panel.dart';

/// Whether a window of this width shows the detail as a drawer over the list
/// (03 section 6.1: expanded and large) rather than as a full route.
bool taskDetailIsDrawer(double windowWidth) => windowWidth >= tfPanelBreakpoint;

/// `/tasks/:id` (S-08, deep-linkable: a notification tap lands here).
///
/// At 1024 and wider the route's page is transparent and this screen draws a
/// resizable drawer on the right, so the Tasks list stays visible and usable
/// beside it. Below 1024 the page is opaque and the detail fills the content
/// area, with a back button (and Android back).
///
/// Handles the three ways the id can be wrong, which stay calm states with a
/// way back to the list: malformed (not a UUID), unknown, or deleted.
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      const TasksRoute().go(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final drawer = taskDetailIsDrawer(MediaQuery.sizeOf(context).width);
    final id = validRouteId(taskId);
    final Widget content = id == null
        ? UnavailableRouteState(
            actionLabel: l10n.routeUnavailableGoToTasks,
            onAction: () => _close(context),
          )
        : TaskDetailPanel(
            key: ValueKey('detail-panel:$id'),
            taskId: id,
            embedded: drawer,
            onClose: () => _close(context),
          );

    if (!drawer) return ColoredBox(color: c.background, child: content);

    return LayoutBuilder(
      builder: (context, box) {
        final maxWidth =
            (box.maxWidth * 0.7).clamp(detailMinWidth, detailMaxWidth);
        final width =
            ref.watch(detailWidthProvider).clamp(detailMinWidth, maxWidth);
        return Align(
          alignment: AlignmentDirectional.centerEnd,
          child: SizedBox(
            key: const ValueKey('detail-drawer'),
            width: width.toDouble(),
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: BorderDirectional(
                          start: BorderSide(color: c.borderDivider)),
                      boxShadow: TfElevation.medium,
                    ),
                    child: content,
                  ),
                ),
                PositionedDirectional(
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: 10,
                  child: _ResizeHandle(
                    width: width.toDouble(),
                    maxWidth: maxWidth.toDouble(),
                    onChanged: ref.read(detailWidthProvider.notifier).set,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The drawer's left edge: drag it, or focus it and use the arrow keys (16 px,
/// 48 px with Shift, Home and End for the limits).
class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({
    required this.width,
    required this.maxWidth,
    required this.onChanged,
  });

  final double width;
  final double maxWidth;
  final ValueChanged<double> onChanged;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  bool _active = false;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final step = HardwareKeyboard.instance.isShiftPressed ? 48.0 : 16.0;
    final k = event.logicalKey;
    if (!AppShortcutRegistry.detailResize.usesKey(k)) {
      return KeyEventResult.ignored;
    }
    // The handle is on the leading edge: widening is away from it.
    final rtl = Directionality.of(node.context!) == TextDirection.rtl;
    if (k ==
        (rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft)) {
      widget.onChanged(widget.width + step);
    } else if (k ==
        (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight)) {
      widget.onChanged(widget.width - step);
    } else if (k == LogicalKeyboardKey.home) {
      widget.onChanged(detailMinWidth);
    } else if (k == LogicalKeyboardKey.end) {
      widget.onChanged(widget.maxWidth);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      label: context.l10n.taskdetailResize,
      slider: true,
      value: '${widget.width.round()}',
      child: Focus(
        onKeyEvent: _onKey,
        onFocusChange: (f) => setState(() => _active = f),
        child: MouseRegion(
          cursor: SystemMouseCursors.resizeColumn,
          onEnter: (_) => setState(() => _active = true),
          onExit: (_) => setState(() => _active = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            supportedDevices: const {
              PointerDeviceKind.mouse,
              PointerDeviceKind.touch,
              PointerDeviceKind.stylus,
            },
            onHorizontalDragUpdate: (d) => widget.onChanged(
              Directionality.of(context) == TextDirection.rtl
                  ? widget.width + d.delta.dx
                  : widget.width - d.delta.dx,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 3,
                color: _active ? c.borderStrong : Colors.transparent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
