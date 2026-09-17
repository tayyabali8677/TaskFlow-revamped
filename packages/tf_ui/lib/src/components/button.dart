/// Buttons: primary, secondary, tertiary, destructive and icon-only.
/// `docs/design/TOKENS.md` section 16. Every variant is `size.l` (40px)
/// tall, `radius.md`, and carries all five documented states: default,
/// hover, focus, pressed, disabled.
///
/// This file is the pattern every later `tf_ui` component copies: a
/// [StatefulWidget] tracking hover/pressed itself (so no external state
/// management is needed for purely visual state), reading colours from
/// [TfColorSet.of], and exposing a [FocusNode] so a widget test can drive
/// keyboard focus directly — see `test/components/button_test.dart`.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

enum _TfButtonVariant { primary, secondary, tertiary, destructive }

/// A button in one of four visual variants. Use [TfIconButton] for an
/// icon-only square button.
final class TfButton extends StatefulWidget {
  const TfButton.primary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : _variant = _TfButtonVariant.primary;

  const TfButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : _variant = _TfButtonVariant.secondary;

  const TfButton.tertiary({
    required this.label,
    required this.onPressed,
    super.key,
  }) : _variant = _TfButtonVariant.tertiary;

  const TfButton.destructive({
    required this.label,
    required this.onPressed,
    super.key,
  }) : _variant = _TfButtonVariant.destructive;

  final _TfButtonVariant _variant;
  final String label;

  /// Null means disabled.
  final VoidCallback? onPressed;

  @override
  State<TfButton> createState() => TfButtonState();
}

/// Exposed (not private) so tests can reach [focusNode] directly, the same
/// way `test/components/button_test.dart` does.
final class TfButtonState extends State<TfButton> {
  final FocusNode focusNode = FocusNode(debugLabel: 'TfButton');
  bool _hovered = false;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() => setState(() {});

  @override
  void dispose() {
    focusNode.removeListener(_onFocusChange);
    focusNode.dispose();
    super.dispose();
  }

  bool get _disabled => widget.onPressed == null;

  ({Color fill, Color? border, Color label}) _colorsFor(TfColorSet c) {
    switch (widget._variant) {
      case _TfButtonVariant.primary:
        final fill = _pressed
            ? c.primary.withValues(alpha: 0.85)
            : _hovered
                ? c.primary.withValues(alpha: 0.92)
                : c.primary;
        return (fill: fill, border: null, label: c.onPrimary);
      case _TfButtonVariant.secondary:
        final fill = _pressed
            ? c.surfaceSubtle
            : _hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : c.surface;
        return (fill: fill, border: c.borderInteractive, label: c.textPrimary);
      case _TfButtonVariant.tertiary:
        final fill = _pressed
            ? c.surfaceSubtle
            : _hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : Colors.transparent;
        return (fill: fill, border: null, label: c.textPrimary);
      case _TfButtonVariant.destructive:
        final fill = _pressed
            ? c.dangerText.withValues(alpha: 0.85)
            : _hovered
                ? c.dangerText.withValues(alpha: 0.92)
                : c.dangerText;
        return (fill: fill, border: null, label: Colors.white);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final palette = _colorsFor(tokens);
    final opacity = _disabled ? 0.4 : 1.0;

    return Semantics(
      button: true,
      enabled: !_disabled,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: _disabled ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          onTapDown: _disabled ? null : (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          onTap: widget.onPressed,
          child: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (intent) {
                    if (!_disabled) widget.onPressed?.call();
                    return null;
                  },
                ),
              },
              child: Focus(
                focusNode: focusNode,
                child: AnimatedOpacity(
                  opacity: opacity,
                  duration: motion.fast,
                  curve: motion.standard,
                  child: AnimatedContainer(
                    duration: motion.fast,
                    curve: motion.standard,
                    height: TfSize.l,
                    padding:
                        const EdgeInsets.symmetric(horizontal: TfSpacing.s5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.fill,
                      borderRadius: BorderRadius.circular(TfRadius.md),
                      border: palette.border != null
                          ? Border.all(color: palette.border!)
                          : null,
                      boxShadow: focusNode.hasFocus
                          ? [
                              BoxShadow(
                                color: tokens.focusRing,
                                spreadRadius: TfFocusRing.width,
                              ),
                            ]
                          : null,
                    ),
                    child: Text(
                      widget.label,
                      style: Theme.of(context)
                          .textTheme
                          .labelMedium
                          ?.copyWith(color: palette.label),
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

/// A square, icon-only button at `size.l` (40px).
final class TfIconButton extends StatefulWidget {
  const TfIconButton({required this.icon, required this.onPressed, super.key});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  State<TfIconButton> createState() => _TfIconButtonState();
}

final class _TfIconButtonState extends State<TfIconButton> {
  final FocusNode _focusNode = FocusNode(debugLabel: 'TfIconButton');
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() => setState(() {});

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = widget.onPressed == null;

    return Semantics(
      button: true,
      enabled: !disabled,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        cursor: disabled ? MouseCursor.defer : SystemMouseCursors.click,
        child: GestureDetector(
          onTap: widget.onPressed,
          child: Shortcuts(
            shortcuts: const <ShortcutActivator, Intent>{
              SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
              SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
            },
            child: Actions(
              actions: <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (intent) {
                    if (!disabled) widget.onPressed?.call();
                    return null;
                  },
                ),
              },
              child: Focus(
                focusNode: _focusNode,
                child: AnimatedContainer(
                  duration: motion.fast,
                  curve: motion.standard,
                  width: TfTouchTarget.android,
                  height: TfTouchTarget.android,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _hovered && !disabled ? tokens.surfaceSubtle : null,
                    borderRadius: BorderRadius.circular(TfRadius.md),
                    boxShadow: _focusNode.hasFocus
                        ? [
                            BoxShadow(
                              color: tokens.focusRing,
                              spreadRadius: TfFocusRing.width,
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    widget.icon,
                    size: 24,
                    color: disabled ? tokens.textDisabled : tokens.textPrimary,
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
