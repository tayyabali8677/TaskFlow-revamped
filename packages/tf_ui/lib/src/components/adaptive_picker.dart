/// Adaptive picker, O-70 to O-78: the same content as an anchored popover on
/// desktop and as a bottom sheet on Android (`docs/specs/03` section 7.4).
///
/// Every picker in this package (date, time, entity, colour, icon) is a plain
/// content widget plus one call to [showTfAdaptivePicker], so they all dismiss
/// the same way: Escape and a click outside on desktop, the scrim, the handle
/// and the system back gesture on Android, with focus returned to the trigger.
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'overlay_scope.dart';
import 'sheet.dart';

/// Closes the picker. A non-null value is what [showTfAdaptivePicker] resolves
/// with; null means dismissed without choosing.
typedef TfPickerClose<T> = void Function([T? result]);

typedef TfPickerBuilder<T> = Widget Function(
  BuildContext context,
  TfPickerClose<T> close,
);

/// Opens [builder]'s content next to [anchor] (default: [context]'s own box) on
/// desktop and as a sheet on touch platforms.
///
/// [semanticLabel] names the popover for assistive technology; [closeLabel]
/// names the sheet's scrim; [title] is the sheet's heading (the popover has
/// none, the trigger above it already says what is being picked).
Future<T?> showTfAdaptivePicker<T>(
  BuildContext context, {
  required String semanticLabel,
  required String closeLabel,
  required TfPickerBuilder<T> builder,
  BuildContext? anchor,
  String? title,
  double popoverWidth = 320,
}) {
  if (tfIsTouchPlatform(context)) {
    return showTfSheet<T>(
      context,
      dismissLabel: closeLabel,
      title: title,
      builder: (ctx) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: semanticLabel,
        child: builder(ctx, ([result]) => Navigator.of(ctx).pop(result)),
      ),
    );
  }
  final box = (anchor ?? context).findRenderObject();
  final rect = box is RenderBox && box.attached
      ? box.localToGlobal(Offset.zero) & box.size
      : Rect.zero;
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final density = TfDensityScope.of(context);
  final motion = TfMotion.of(context);
  final colors = TfColorSet.of(context);
  return tfPushOverlay<T>(
    context,
    () => RawDialogRoute<T>(
      barrierDismissible: true,
      barrierLabel: closeLabel,
      barrierColor: Colors.transparent,
      transitionDuration: motion.base,
      pageBuilder: (ctx, _, __) => themes.wrap(
        TfDensityScope(
          density: density,
          child: TfDismissOnEscape(
            child: CustomSingleChildLayout(
              delegate: _PopoverLayout(
                anchor: rect,
                padding: MediaQuery.paddingOf(ctx),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: popoverWidth,
                  maxWidth: popoverWidth,
                ),
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  scopesRoute: true,
                  namesRoute: true,
                  label: semanticLabel,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(TfRadius.md),
                      border: Border.all(color: colors.borderDivider),
                      boxShadow: TfElevation.medium,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: builder(
                        ctx,
                        ([result]) => Navigator.of(ctx).pop(result),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      transitionBuilder: (ctx, animation, _, child) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: motion.standard),
        child: child,
      ),
    ),
  );
}

final class _PopoverLayout extends SingleChildLayoutDelegate {
  const _PopoverLayout({required this.anchor, required this.padding});

  final Rect anchor;
  final EdgeInsets padding;

  static const double _edge = TfSpacing.s3;
  static const double _gap = TfSpacing.s2;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(
        maxWidth: constraints.maxWidth - 2 * _edge,
        maxHeight: constraints.maxHeight - padding.vertical - 2 * _edge,
      );

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    var x = anchor.left;
    if (x + childSize.width > size.width - _edge) {
      x = anchor.right - childSize.width;
    }
    x = x.clamp(_edge, size.width - _edge - childSize.width);
    final top = padding.top + _edge;
    final limit = size.height - padding.bottom - _edge;
    var y = anchor.bottom + _gap;
    if (y + childSize.height > limit) {
      final above = anchor.top - _gap - childSize.height;
      y = above >= top ? above : limit - childSize.height;
    }
    final maxY = limit - childSize.height;
    y = y.clamp(top, maxY < top ? top : maxY);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_PopoverLayout oldDelegate) =>
      anchor != oldDelegate.anchor || padding != oldDelegate.padding;
}
