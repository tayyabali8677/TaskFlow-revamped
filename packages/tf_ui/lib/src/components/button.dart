/// Buttons: primary, secondary, tertiary, destructive and icon-only.
/// `docs/design/TOKENS.md` section 16. Every variant is `size.l` (40px)
/// tall, `radius.md`, and carries all five documented states: default,
/// hover, focus, pressed, disabled.
///
/// This file is the pattern every later `tf_ui` component copies: a
/// [StatefulWidget] built on [TfInteractive] (hover, pressed, focus,
/// Enter/Space), reading colours from [TfColorSet.of], and exposing a
/// [FocusNode] so a widget test can drive keyboard focus directly. See
/// `test/components/button_test.dart`.
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/motion_widgets.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'tooltip.dart';

enum _TfButtonVariant { primary, secondary, tertiary, destructive }

/// A button in one of four visual variants. Use [TfIconButton] for an
/// icon-only square button.
final class TfButton extends StatefulWidget {
  const TfButton.primary({
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.autofocus = false,
    super.key,
  })  : _variant = _TfButtonVariant.primary,
        icon = null,
        underline = false,
        semanticLabel = null;

  const TfButton.secondary({
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.autofocus = false,
    this.icon,
    this.semanticLabel,
    super.key,
  })  : _variant = _TfButtonVariant.secondary,
        underline = false;

  const TfButton.tertiary({
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.autofocus = false,
    this.underline = true,
    super.key,
  })  : _variant = _TfButtonVariant.tertiary,
        icon = null,
        semanticLabel = null;

  const TfButton.destructive({
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.autofocus = false,
    super.key,
  })  : _variant = _TfButtonVariant.destructive,
        icon = null,
        underline = false,
        semanticLabel = null;

  final _TfButtonVariant _variant;
  final String label;

  /// Null means disabled.
  final VoidCallback? onPressed;

  /// Why the button is disabled; shown as a tooltip on desktop and exposed as
  /// the semantics hint.
  final String? disabledReason;

  /// Takes keyboard focus when first built (the default action of a dialog).
  final bool autofocus;

  /// A leading icon (secondary only), drawn in the label colour.
  final IconData? icon;

  /// Tertiary only: underlines the label. A tertiary button has no fill or
  /// border, so the underline (in the label's own colour, which keeps the
  /// contrast of the body text on every surface and in every theme) is what
  /// says "this is tappable". A dialog turns it off for its dismissive action,
  /// where the button row already reads as buttons.
  final bool underline;

  /// What a screen reader says instead of [label], for a button whose short
  /// visible label leans on its icon ("Drink water" with a plus says "Add
  /// Drink water").
  final String? semanticLabel;

  @override
  State<TfButton> createState() => TfButtonState();
}

/// Exposed (not private) so tests can reach [focusNode] directly, the same
/// way `test/components/button_test.dart` does.
final class TfButtonState extends State<TfButton> {
  final FocusNode focusNode = FocusNode(debugLabel: 'TfButton');

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }

  bool get _disabled => widget.onPressed == null;

  ({Color fill, Color? border, Color label}) _colorsFor(
    TfColorSet c,
    TfInteractionState s,
  ) {
    final pressed = s.pressed;
    final hovered = s.hovered;
    if (s.disabled) {
      // Token colours only; the control is not also dimmed with opacity.
      return (
        fill: widget._variant == _TfButtonVariant.tertiary
            ? Colors.transparent
            : c.surfaceSubtle,
        border: widget._variant == _TfButtonVariant.secondary
            ? c.borderDivider
            : null,
        label: c.textDisabled,
      );
    }
    switch (widget._variant) {
      case _TfButtonVariant.primary:
        // Opaque steps (TOKENS 3): the label keeps 4.5:1 in every state.
        final fill = pressed
            ? c.primaryPressed
            : hovered
                ? c.primaryHover
                : c.primary;
        return (fill: fill, border: null, label: c.onPrimary);
      case _TfButtonVariant.secondary:
        final fill = pressed
            ? c.surfaceSubtle
            : hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : c.surface;
        return (fill: fill, border: c.borderInteractive, label: c.textPrimary);
      case _TfButtonVariant.tertiary:
        final fill = pressed
            ? c.surfaceSubtle
            : hovered
                ? c.surfaceSubtle.withValues(alpha: 0.6)
                : Colors.transparent;
        return (fill: fill, border: null, label: c.textPrimary);
      case _TfButtonVariant.destructive:
        // Opaque, so the label contrast is exact: hover and pressed step
        // toward the text colour, which always increases it.
        final fill = pressed
            ? Color.lerp(c.dangerText, c.textPrimary, 0.16)!
            : hovered
                ? Color.lerp(c.dangerText, c.textPrimary, 0.08)!
                : c.dangerText;
        return (fill: fill, border: null, label: c.onDanger);
    }
  }

  Widget _content(BuildContext context, Color colour) {
    final underlined = widget.underline &&
        widget._variant == _TfButtonVariant.tertiary &&
        !_disabled;
    final text = Text(
      widget.label,
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: colour,
            decoration: underlined ? TextDecoration.underline : null,
            decorationColor: underlined ? colour : null,
            decorationThickness: underlined ? 1 : null,
          ),
    );
    final icon = widget.icon;
    if (widget.semanticLabel != null) {
      // The button node carries the spoken label; the visible words are not
      // read a second time.
      final spoken = ExcludeSemantics(child: text);
      if (icon == null) return spoken;
      return _row(icon, colour, spoken);
    }
    if (icon == null) return text;
    return _row(icon, colour, text);
  }

  Widget _row(IconData icon, Color colour, Widget text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: TfIcons.inline, color: colour),
        const SizedBox(width: TfSpacing.s2),
        Flexible(child: text),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);

    return tfDisabledReason(
      disabled: _disabled,
      reason: widget.disabledReason,
      child: Semantics(
        button: true,
        enabled: !_disabled,
        label: widget.semanticLabel,
        child: TfInteractive(
          focusNode: focusNode,
          autofocus: widget.autofocus,
          onActivate: widget.onPressed,
          cursor: _disabled ? MouseCursor.defer : SystemMouseCursors.click,
          builder: (context, state) {
            final palette = _colorsFor(tokens, state);
            // IntrinsicHeight: a Container with an alignment fills any height
            // it is offered; this keeps it at its own (min 40) height.
            return IntrinsicHeight(
                child: TfPressScale(
              pressed: state.pressed,
              child: AnimatedContainer(
                duration: motion.fast,
                curve: motion.standard,
                // 40 at normal text; grows with the label when it wraps at
                // large text, so a second line never paints outside the pill.
                constraints: const BoxConstraints(minHeight: TfSize.l),
                padding: const EdgeInsets.symmetric(
                  horizontal: TfSpacing.s5,
                  vertical: TfSpacing.s3,
                ),
                decoration: BoxDecoration(
                  color: palette.fill,
                  borderRadius: BorderRadius.circular(TfRadius.md),
                  border: palette.border != null
                      ? Border.all(color: palette.border!)
                      : null,
                  boxShadow: tfFocusRing(tokens, focused: state.focused),
                ),
                // widthFactor 1: the pill is as wide as its label when it is
                // offered loose space (a Wrap, an Align), and fills the width
                // only when the parent makes it (an Expanded, a stretched
                // Column). It used to fill any width offered, which turned a
                // row of buttons in a Wrap into full-width bars.
                child: Center(
                  widthFactor: 1,
                  child: _content(context, palette.label),
                ),
              ),
            ));
          },
        ),
      ),
    );
  }
}

/// A square, icon-only button: 40px on desktop, 48px on Android (sections 13
/// and 14).
///
/// [semanticLabel] is required because an icon alone is not accessible
/// (CI-INV C-01); [tooltip] adds the visible desktop label.
final class TfIconButton extends StatelessWidget {
  const TfIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.tooltip,
    this.disabledReason,
    super.key,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final String? tooltip;
  final String? disabledReason;

  @override
  Widget build(BuildContext context) {
    final tokens = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = onPressed == null;
    final side = TfDensityScope.controlHeight(context);

    Widget button = Semantics(
      button: true,
      enabled: !disabled,
      label: semanticLabel,
      child: TfInteractive(
        onActivate: onPressed,
        cursor: disabled ? MouseCursor.defer : SystemMouseCursors.click,
        builder: (context, state) => TfPressScale(
            pressed: state.pressed,
            child: AnimatedContainer(
              duration: motion.fast,
              curve: motion.standard,
              width: side,
              height: side,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: state.pressed
                    ? tokens.surfaceSubtle
                    : state.hovered
                        ? tokens.surfaceSubtle.withValues(alpha: 0.6)
                        : null,
                borderRadius: BorderRadius.circular(TfRadius.md),
                boxShadow: tfFocusRing(tokens, focused: state.focused),
              ),
              child: Icon(
                icon,
                size: TfIcons.standard,
                color: disabled ? tokens.textDisabled : tokens.textPrimary,
              ),
            )),
      ),
    );
    if (tooltip != null && !disabled) {
      button = TfTooltip(message: tooltip!, child: button);
    }
    return tfDisabledReason(
      disabled: disabled,
      reason: disabledReason,
      child: button,
    );
  }
}
