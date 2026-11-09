/// Chip / tag, F-02 item 15. `docs/design/TOKENS.md` section 16: 28px tall,
/// 12px horizontal padding, full-round. Static, selectable, removable, a dashed
/// "Add" variant and a coloured variant (the colour carries meaning, such as a
/// project or tag colour). A label that does not fit is truncated with an
/// ellipsis and the full value moves to a tooltip.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/text_measure.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'tooltip.dart';

enum _TfChipKind { static, selectable, removable, add }

final class TfChip extends StatelessWidget {
  /// A read-only label, optionally with a meaningful [color].
  const TfChip({
    required this.label,
    this.color,
    this.maxWidth = _defaultMaxWidth,
    super.key,
  })  : _kind = _TfChipKind.static,
        disabledReason = null,
        selected = false,
        onSelectedChanged = null,
        onRemove = null,
        removeLabel = null,
        onAdd = null,
        focusNode = null;

  /// A filter-style chip that toggles. A null [onSelectedChanged] disables it.
  const TfChip.selectable({
    required this.label,
    required this.selected,
    required this.onSelectedChanged,
    this.color,
    this.maxWidth = _defaultMaxWidth,
    this.focusNode,
    this.disabledReason,
    super.key,
  })  : _kind = _TfChipKind.selectable,
        onRemove = null,
        removeLabel = null,
        onAdd = null;

  /// A chip with a remove (x) control. Delete or Backspace removes it while
  /// focused. [removeLabel] is the accessible name of the x, for example
  /// "Remove Design".
  const TfChip.removable({
    required this.label,
    required this.onRemove,
    required this.removeLabel,
    this.color,
    this.maxWidth = _defaultMaxWidth,
    this.focusNode,
    this.disabledReason,
    super.key,
  })  : _kind = _TfChipKind.removable,
        selected = false,
        onSelectedChanged = null,
        onAdd = null;

  /// The dashed "Add tag" chip. A null [onAdd] disables it.
  const TfChip.add({
    required this.label,
    required this.onAdd,
    this.maxWidth = _defaultMaxWidth,
    this.focusNode,
    this.disabledReason,
    super.key,
  })  : _kind = _TfChipKind.add,
        color = null,
        selected = false,
        onSelectedChanged = null,
        onRemove = null,
        removeLabel = null;

  static const double _defaultMaxWidth = 200;
  static const double height = TfSize.s;

  final _TfChipKind _kind;
  final String label;
  final Color? color;
  final bool selected;
  final ValueChanged<bool>? onSelectedChanged;
  final VoidCallback? onRemove;
  final String? removeLabel;
  final VoidCallback? onAdd;
  final double maxWidth;
  final FocusNode? focusNode;

  /// Why the chip is disabled: tooltip on desktop, semantics hint.
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.labelLarge!;

    // Space the label may use inside the padding, the dot and the x.
    var chrome = TfSpacing.s4 * 2;
    if (color != null) chrome += 8 + TfSpacing.s3;
    if (_kind == _TfChipKind.removable) chrome += TfIcons.inline + TfSpacing.s3;
    if (_kind == _TfChipKind.add) chrome += TfIcons.inline + TfSpacing.s3;
    final room = (maxWidth - chrome).clamp(0.0, double.infinity);
    final truncated = tfMeasureTextWidth(context, label, style) > room;

    final touch = tfIsTouchPlatform(context);

    Widget content(TfInteractionState state) {
      final enabled = !state.disabled;
      final textColor = enabled ? c.textPrimary : c.textDisabled;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (color != null) ...[
            DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: const SizedBox.square(dimension: 8),
            ),
            const SizedBox(width: TfSpacing.s3),
          ],
          if (_kind == _TfChipKind.add) ...[
            Icon(Symbols.add, size: TfIcons.inline, color: textColor),
            const SizedBox(width: TfSpacing.s3),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: style.copyWith(color: textColor),
            ),
          ),
          if (_kind == _TfChipKind.removable) ...[
            const SizedBox(width: TfSpacing.s3),
            if (touch)
              // The icon and its 48x48 hit area are drawn by the overlay.
              const SizedBox(width: TfIcons.inline)
            else
              _RemoveButton(label: removeLabel!, onRemove: onRemove),
          ],
        ],
      );
    }

    Widget frame(TfInteractionState state, {required bool interactive}) {
      final motion = TfMotion.of(context);
      final Color fill;
      if (state.disabled && interactive) {
        fill = c.surfaceSubtle;
      } else if (selected) {
        fill = c.primary.withValues(alpha: 0.12);
      } else if (color != null) {
        fill = color!.withValues(alpha: state.hovered ? 0.24 : 0.16);
      } else if (state.pressed) {
        fill = c.borderDivider;
      } else if (state.hovered) {
        fill = c.surfaceSubtle.withValues(alpha: 0.6);
      } else {
        fill = _kind == _TfChipKind.add ? Colors.transparent : c.surfaceSubtle;
      }
      final borderColor = selected ? c.primary : c.borderInteractive;
      final radius = BorderRadius.circular(height / 2);
      final box = AnimatedContainer(
        duration: motion.fast,
        curve: motion.standard,
        // `height` at normal text; taller when large text needs it.
        constraints: BoxConstraints(minHeight: height, maxWidth: maxWidth),
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s4,
          vertical: TfSpacing.s1,
        ),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: radius,
          border: _kind == _TfChipKind.add
              ? null
              : Border.all(color: selected ? borderColor : c.borderDivider),
          boxShadow: tfFocusRing(c, focused: state.focused),
        ),
        foregroundDecoration: _kind == _TfChipKind.add
            ? _DashedBorder(color: c.borderInteractive, radius: height / 2)
            : null,
        child: content(state),
      );
      return box;
    }

    Widget chip;
    switch (_kind) {
      case _TfChipKind.static:
        chip = frame(const TfInteractionState(), interactive: false);
      case _TfChipKind.selectable:
        chip = Semantics(
          selected: selected,
          button: true,
          enabled: onSelectedChanged != null,
          child: TfInteractive(
            focusNode: focusNode,
            onActivate: onSelectedChanged == null
                ? null
                : () => onSelectedChanged!(!selected),
            builder: (context, state) => frame(state, interactive: true),
          ),
        );
      case _TfChipKind.add:
        chip = Semantics(
          button: true,
          enabled: onAdd != null,
          child: TfInteractive(
            focusNode: focusNode,
            onActivate: onAdd,
            builder: (context, state) => frame(state, interactive: true),
          ),
        );
      case _TfChipKind.removable:
        final removable = _RemovableFocus(
          focusNode: focusNode,
          onRemove: onRemove,
          builder: (state) => frame(state, interactive: true),
        );
        chip = touch
            ? ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: TfTouchTarget.android,
                ),
                child: Stack(
                  alignment: AlignmentDirectional.centerStart,
                  children: [
                    Padding(
                      padding:
                          const EdgeInsetsDirectional.only(end: TfSpacing.s2),
                      child: removable,
                    ),
                    PositionedDirectional(
                      end: 0,
                      top: 0,
                      bottom: 0,
                      width: TfTouchTarget.android,
                      child: _RemoveButton(
                        label: removeLabel!,
                        onRemove: onRemove,
                        expand: true,
                      ),
                    ),
                  ],
                ),
              )
            : removable;
    }
    if (truncated) chip = TfTooltip(message: label, child: chip);
    return tfDisabledReason(
      disabled: _kind != _TfChipKind.static &&
          (onSelectedChanged == null && onRemove == null && onAdd == null),
      reason: disabledReason,
      child: chip,
    );
  }
}

/// Tracks hover and focus for the removable chip, which is focusable but not
/// activated by tapping its body.
final class _RemovableFocus extends StatefulWidget {
  const _RemovableFocus({
    required this.builder,
    required this.onRemove,
    required this.focusNode,
  });

  final Widget Function(TfInteractionState state) builder;
  final VoidCallback? onRemove;
  final FocusNode? focusNode;

  @override
  State<_RemovableFocus> createState() => _RemovableFocusState();
}

final class _RemovableFocusState extends State<_RemovableFocus> {
  FocusNode? _owned;
  bool _hovered = false;

  FocusNode get _node => widget.focusNode ?? (_owned ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_changed);
  }

  @override
  void dispose() {
    _node.removeListener(_changed);
    _owned?.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onRemove == null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Focus(
        focusNode: _node,
        canRequestFocus: !disabled,
        onKeyEvent: (node, event) {
          if (event is! KeyDownEvent || disabled) return KeyEventResult.ignored;
          if (event.logicalKey == LogicalKeyboardKey.delete ||
              event.logicalKey == LogicalKeyboardKey.backspace) {
            widget.onRemove!();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: widget.builder(
          TfInteractionState(
            hovered: _hovered && !disabled,
            focused: _node.hasFocus && !disabled,
            disabled: disabled,
          ),
        ),
      ),
    );
  }
}

final class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    required this.label,
    required this.onRemove,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onRemove;

  /// Fill the 48x48 area it is given (touch platforms).
  final bool expand;

  Widget icon(TfColorSet c) => Icon(
        Symbols.close,
        size: TfIcons.inline,
        color: onRemove == null ? c.textDisabled : c.textMuted,
      );

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      button: true,
      label: label,
      enabled: onRemove != null,
      excludeSemantics: true,
      onTap: onRemove,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRemove,
        child: MouseRegion(
          cursor: onRemove == null
              ? SystemMouseCursors.basic
              : SystemMouseCursors.click,
          child: expand ? Center(child: icon(c)) : icon(c),
        ),
      ),
    );
  }
}

/// A rounded dashed outline for the "Add" chip.
final class _DashedBorder extends Decoration {
  const _DashedBorder({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      _DashedPainter(color, radius);
}

final class _DashedPainter extends BoxPainter {
  _DashedPainter(this.color, this.radius);

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null) return;
    final rect = (offset & size).deflate(0.5);
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 4), paint);
        distance += 7;
      }
    }
  }
}
