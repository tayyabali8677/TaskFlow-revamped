/// Shared interaction plumbing for every `tf_ui` control: hover, pressed,
/// focus and disabled tracking, Enter/Space activation, the pointer cursor
/// and the focus ring (`docs/design/TOKENS.md` section 11).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show KeyDownEvent, LogicalKeyboardKey;

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import 'density_scope.dart';

/// A snapshot of how the user is interacting with a control.
@immutable
final class TfInteractionState {
  const TfInteractionState({
    this.hovered = false,
    this.pressed = false,
    this.focused = false,
    this.disabled = false,
  });

  final bool hovered;
  final bool pressed;
  final bool focused;
  final bool disabled;
}

/// The 2px focus ring of section 11, drawn as a spread shadow so it never
/// changes layout. Null when not [focused]. It is never removed from a
/// focused control.
List<BoxShadow>? tfFocusRing(TfColorSet colors, {required bool focused}) =>
    focused
        ? [BoxShadow(color: colors.focusRing, spreadRadius: TfFocusRing.width)]
        : null;

typedef TfInteractiveBuilder = Widget Function(
  BuildContext context,
  TfInteractionState state,
);

/// Tracks interaction state for [builder] and turns Enter, Space and taps
/// into [onActivate]. A null [onActivate] means disabled.
final class TfInteractive extends StatefulWidget {
  const TfInteractive({
    required this.builder,
    required this.onActivate,
    this.onLongPress,
    this.focusNode,
    this.canRequestFocus = true,
    this.cursor,
    this.activateOnEnter = true,
    this.skipTraversal = false,
    this.expandHitArea = true,
    this.autofocus = false,
    super.key,
  });

  final TfInteractiveBuilder builder;
  final VoidCallback? onActivate;
  final VoidCallback? onLongPress;

  /// Supply to drive focus from outside (tests, parent widgets). Owned by the
  /// caller when given.
  final FocusNode? focusNode;

  /// Whether the control can take keyboard focus while enabled. A disabled
  /// control is never focusable.
  final bool canRequestFocus;

  /// Overrides the default click / forbidden cursor.
  final MouseCursor? cursor;

  /// Checkboxes and toggles activate on Space only when this is false.
  final bool activateOnEnter;

  /// Leaves this control out of Tab traversal while still allowing it to take
  /// focus programmatically (roving focus: one tab stop per group).
  final bool skipTraversal;

  /// On touch platforms, grow the tappable area to 48x48 (section 14) without
  /// changing how the child is drawn.
  final bool expandHitArea;

  /// Takes keyboard focus when first built (dialog default actions).
  final bool autofocus;

  @override
  State<TfInteractive> createState() => _TfInteractiveState();
}

final class _TfInteractiveState extends State<TfInteractive> {
  FocusNode? _ownedNode;
  bool _hovered = false;
  bool _pressed = false;

  FocusNode get _node => widget.focusNode ?? (_ownedNode ??= FocusNode());

  bool get _disabled => widget.onActivate == null;

  @override
  void initState() {
    super.initState();
    _node.addListener(_onFocusChange);
  }

  /// Set when a click (not the keyboard) gave this control focus. A click
  /// takes focus so a keyboard user who clicked and then presses Tab continues
  /// from the control, and an overlay it opens can return focus to it; that
  /// pointer focus does not draw the ring, which comes back on the first key.
  bool _pointerFocus = false;

  @override
  void didUpdateWidget(TfInteractive oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownedNode)?.removeListener(_onFocusChange);
      _node.addListener(_onFocusChange);
    }
  }

  void _onFocusChange() {
    if (!_node.hasFocus) _pointerFocus = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _node.removeListener(_onFocusChange);
    _ownedNode?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disabled = _disabled;
    final state = TfInteractionState(
      hovered: _hovered && !disabled,
      pressed: _pressed && !disabled,
      focused: _node.hasFocus && !disabled && !_pointerFocus,
      disabled: disabled,
    );
    Widget content = Focus(
      focusNode: _node,
      autofocus: widget.autofocus && !disabled,
      onKeyEvent: (node, event) {
        if (_pointerFocus && event is KeyDownEvent) {
          setState(() => _pointerFocus = false);
        }
        return KeyEventResult.ignored;
      },
      canRequestFocus: widget.canRequestFocus && !disabled,
      skipTraversal: widget.skipTraversal,
      child: widget.builder(context, state),
    );
    if (widget.expandHitArea && tfIsTouchPlatform(context)) {
      content = ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: TfTouchTarget.android,
          minHeight: TfTouchTarget.android,
        ),
        child: Align(widthFactor: 1, heightFactor: 1, child: content),
      );
    }
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: widget.cursor ??
          (disabled ? SystemMouseCursors.forbidden : SystemMouseCursors.click),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: disabled ? null : (_) => setState(() => _pressed = true),
        onTapCancel: disabled ? null : () => setState(() => _pressed = false),
        onTapUp: disabled ? null : (_) => setState(() => _pressed = false),
        onTap: disabled
            ? null
            : () {
                if (widget.canRequestFocus && !_node.hasFocus) {
                  _pointerFocus = true;
                  _node.requestFocus();
                }
                widget.onActivate?.call();
              },
        onLongPress: disabled ? null : widget.onLongPress,
        child: Shortcuts(
          shortcuts: <ShortcutActivator, Intent>{
            // The app-level defaults map Enter to activate; checkboxes and
            // toggles opt out explicitly.
            const SingleActivator(
              LogicalKeyboardKey.enter,
            ): widget.activateOnEnter
                ? const ActivateIntent()
                : const DoNothingIntent(),
            const SingleActivator(LogicalKeyboardKey.space):
                const ActivateIntent(),
          },
          child: Actions(
            actions: <Type, Action<Intent>>{
              ActivateIntent: CallbackAction<ActivateIntent>(
                onInvoke: (intent) {
                  widget.onActivate?.call();
                  return null;
                },
              ),
            },
            child: content,
          ),
        ),
      ),
    );
  }
}
