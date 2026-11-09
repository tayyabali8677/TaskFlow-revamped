/// The bordered box shared by the text field, search field and text area
/// (`docs/design/TOKENS.md` section 16): `radius.md`, 1px interactive border,
/// 2px `focusRing` border on focus, 1px danger border on error. The border is
/// painted over the content, so changing it never changes layout.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

final class TfInputShell extends StatefulWidget {
  const TfInputShell({
    required this.focusNode,
    required this.child,
    this.height,
    this.minHeight,
    this.enabled = true,
    this.readOnly = false,
    this.hasError = false,
    this.onTap,
    this.cursor,
    super.key,
  });

  final FocusNode focusNode;
  final Widget child;

  /// Fixed height, for single-line inputs.
  final double? height;

  /// Minimum height, for growing inputs.
  final double? minHeight;
  final bool enabled;
  final bool readOnly;
  final bool hasError;

  /// Defaults to focusing the input.
  final VoidCallback? onTap;
  final MouseCursor? cursor;

  @override
  State<TfInputShell> createState() => _TfInputShellState();
}

final class _TfInputShellState extends State<TfInputShell> {
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_changed);
  }

  @override
  void didUpdateWidget(TfInputShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_changed);
      widget.focusNode.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final focused = widget.focusNode.hasFocus && widget.enabled;
    final Color borderColor;
    final double borderWidth;
    if (focused) {
      borderColor = c.focusRing;
      borderWidth = TfFocusRing.width;
    } else if (widget.hasError) {
      borderColor = c.dangerText;
      borderWidth = 1;
    } else if (!widget.enabled) {
      borderColor = c.borderDivider;
      borderWidth = 1;
    } else if (_hovered) {
      borderColor = c.borderStrong;
      borderWidth = 1;
    } else {
      borderColor = c.borderInteractive;
      borderWidth = 1;
    }
    final fill =
        !widget.enabled || widget.readOnly ? c.surfaceSubtle : c.surface;
    final radius = BorderRadius.circular(TfRadius.md);

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.cursor ??
          (widget.enabled
              ? SystemMouseCursors.text
              : SystemMouseCursors.forbidden),
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: widget.enabled
            ? (widget.onTap ?? widget.focusNode.requestFocus)
            : null,
        child: AnimatedContainer(
          duration: motion.fast,
          curve: motion.standard,
          height: widget.height,
          constraints: widget.minHeight == null
              ? null
              : BoxConstraints(minHeight: widget.minHeight!),
          alignment:
              widget.height == null ? null : AlignmentDirectional.centerStart,
          decoration: BoxDecoration(color: fill, borderRadius: radius),
          foregroundDecoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
