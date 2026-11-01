/// Tooltip, F-02 item 19. `docs/design/TOKENS.md` section 16: a dark
/// `#0F2747` surface in both themes, white text, `radius.sm`, 8px horizontal
/// padding. Desktop shows it on hover; Android on long-press. Motion is
/// "fast in, instant out" (section 17.3).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, LogicalKeyboardKey;

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// Wraps [child] with a tooltip showing [message] (and an optional
/// [shortcutHint], CI-INV C-10). Both strings come from the caller.
final class TfTooltip extends StatefulWidget {
  const TfTooltip({
    required this.message,
    required this.child,
    this.shortcutHint,
    super.key,
  });

  final String message;
  final String? shortcutHint;
  final Widget child;

  @override
  State<TfTooltip> createState() => _TfTooltipState();
}

final class _TfTooltipState extends State<TfTooltip> {
  final OverlayPortalController _controller = OverlayPortalController();
  final LayerLink _link = LayerLink();
  Timer? _autoHide;

  /// How long a long-press tooltip stays up on a touch platform.
  static const Duration _touchVisible = Duration(seconds: 3);

  void _show() {
    if (_controller.isShowing) return;
    _controller.show();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  void _hide() {
    _autoHide?.cancel();
    _autoHide = null;
    HardwareKeyboard.instance.removeHandler(_onKey);
    if (_controller.isShowing) _controller.hide();
  }

  /// Escape dismisses a visible tooltip (WCAG 1.4.13); the key still reaches
  /// whatever has focus.
  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      _hide();
    }
    return false;
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _autoHide?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final touch = tfIsTouchPlatform(context);
    Widget target = CompositedTransformTarget(link: _link, child: widget.child);
    if (touch) {
      target = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onLongPress: () {
          _show();
          _autoHide?.cancel();
          _autoHide = Timer(_touchVisible, _hide);
        },
        child: target,
      );
    } else {
      target = MouseRegion(
        onEnter: (_) => _show(),
        onExit: (_) => _hide(),
        child: target,
      );
    }
    return Semantics(
      tooltip: widget.message,
      child: OverlayPortal(
        controller: _controller,
        overlayChildBuilder: _buildOverlay,
        child: target,
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final motion = TfMotion.of(context);
    final textStyle = Theme.of(context).textTheme.labelLarge?.copyWith(
          color: Colors.white,
          fontSize: 12,
          height: 1.3,
        );
    final hint = widget.shortcutHint;
    return Positioned(
      left: 0,
      top: 0,
      child: CompositedTransformFollower(
        link: _link,
        targetAnchor: Alignment.topCenter,
        followerAnchor: Alignment.bottomCenter,
        offset: const Offset(0, -TfSpacing.s2),
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: motion.fast,
              curve: motion.standard,
              builder: (context, t, child) => Opacity(opacity: t, child: child),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: TfColorSet.tooltip,
                  // A hairline keeps it visible over the navy sidebar.
                  border: Border.all(color: const Color(0x33FFFFFF)),
                  borderRadius: BorderRadius.circular(TfRadius.sm),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TfSpacing.s3,
                    vertical: TfSpacing.s2,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 280),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text(widget.message, style: textStyle)),
                        if (hint != null) ...[
                          const SizedBox(width: TfSpacing.s3),
                          Text(
                            hint,
                            style: textStyle?.copyWith(
                              color: Colors.white.withValues(alpha: 0.7),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
