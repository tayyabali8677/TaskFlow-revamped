/// Checkbox, F-02 item 9. `docs/design/TOKENS.md` section 16: a 20px box,
/// `radius.sm`; unchecked, hover, checked, disabled, plus indeterminate and
/// an error state. The check animates with `motion.fast`, which is zero when
/// motion is reduced.
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/selection_row.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

/// A labelled checkbox. [value] is `true`, `false` or, for [tristate],
/// `null` (indeterminate). A null [onChanged] disables it; a disabled
/// checkbox cannot take focus.
final class TfCheckbox extends StatelessWidget {
  const TfCheckbox({
    required this.value,
    required this.onChanged,
    required this.label,
    this.tristate = false,
    this.error = false,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  /// Side length of the visible box, so layouts can align under the label.
  static const double boxSize = 20;

  final bool? value;
  final ValueChanged<bool?>? onChanged;

  /// Always required: a checkbox without a label is not accessible.
  final String label;
  final bool tristate;
  final bool error;
  final String? disabledReason;
  final FocusNode? focusNode;

  /// The next value a tap produces: false, true, then (tristate) null.
  bool? get _next => switch (value) {
        false => true,
        true => tristate ? null : false,
        null => false,
      };

  @override
  Widget build(BuildContext context) {
    final disabled = onChanged == null;

    return tfDisabledReason(
      disabled: disabled,
      reason: disabledReason,
      child: Semantics(
        checked: value == true,
        mixed: value == null,
        enabled: !disabled,
        child: TfInteractive(
          focusNode: focusNode,
          activateOnEnter: false,
          onActivate: disabled ? null : () => onChanged!(_next),
          builder: (context, state) {
            return TfSelectionRow(
              label: label,
              disabled: disabled,
              control: TfCheckboxBox(
                value: value,
                state: state,
                disabled: disabled,
                error: error,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The 20px box alone: no label, no interaction. [TfCheckbox] and
/// [TfCheckboxBare] draw it; a row that owns its own tap target (a task row)
/// uses [TfCheckboxBare].
final class TfCheckboxBox extends StatelessWidget {
  const TfCheckboxBox({
    required this.value,
    required this.state,
    this.disabled = false,
    this.error = false,
    super.key,
  });

  final bool? value;
  final TfInteractionState state;
  final bool disabled;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final on = value != false;
    final border = disabled
        ? c.borderDivider
        : error
            ? c.dangerText
            : on
                ? c.primary
                : state.hovered
                    ? c.borderStrong
                    : c.borderInteractive;
    return AnimatedContainer(
      duration: motion.fast,
      curve: motion.standard,
      width: TfCheckbox.boxSize,
      height: TfCheckbox.boxSize,
      decoration: BoxDecoration(
        color: disabled
            ? c.surfaceSubtle
            : on
                ? c.primary
                : state.hovered
                    ? c.surfaceSubtle
                    : c.surface,
        borderRadius: BorderRadius.circular(TfRadius.sm),
        border: Border.all(color: border),
        boxShadow: tfFocusRing(c, focused: state.focused),
      ),
      // The check is drawn in, not faded: a stroke that grows over `fast`.
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: on ? 1 : 0),
        duration: motion.fast,
        curve: motion.standard,
        builder: (context, progress, _) => CustomPaint(
          painter: _CheckPainter(
            progress: progress,
            dash: value == null,
            colour: disabled ? c.textDisabled : c.onPrimary,
          ),
        ),
      ),
    );
  }
}

/// Draws the tick (or the indeterminate dash) as a stroke trimmed to
/// [progress], so it appears to be written by hand.
final class _CheckPainter extends CustomPainter {
  const _CheckPainter({
    required this.progress,
    required this.dash,
    required this.colour,
  });

  final double progress;
  final bool dash;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final w = size.width;
    final h = size.height;
    final path = Path();
    if (dash) {
      path
        ..moveTo(w * 0.27, h * 0.5)
        ..lineTo(w * 0.73, h * 0.5);
    } else {
      path
        ..moveTo(w * 0.24, h * 0.52)
        ..lineTo(w * 0.43, h * 0.7)
        ..lineTo(w * 0.77, h * 0.3);
    }
    final paint = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final metric in path.computeMetrics()) {
      canvas.drawPath(
        metric.extractPath(0, metric.length * progress.clamp(0.0, 1.0)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.dash != dash || old.colour != colour;
}

/// A checkbox with no visible label, for rows whose own text names it. The
/// [semanticLabel] is required. The target is 32px on desktop and 48px on touch
/// (section 14).
final class TfCheckboxBare extends StatelessWidget {
  const TfCheckboxBare({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.disabledReason,
    this.focusNode,
    this.skipTraversal = false,
    super.key,
  });

  final bool value;

  /// Null disables it.
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;
  final String? disabledReason;
  final FocusNode? focusNode;

  /// Leaves the box out of Tab traversal (a list row is the one Tab stop and
  /// Space on the row toggles it).
  final bool skipTraversal;

  @override
  Widget build(BuildContext context) {
    final disabled = onChanged == null;
    final side = tfIsTouchPlatform(context)
        ? TfTouchTarget.android
        : TfTouchTarget.desktop;
    return tfDisabledReason(
      disabled: disabled,
      reason: disabledReason,
      child: Semantics(
        checked: value,
        enabled: !disabled,
        label: semanticLabel,
        child: TfInteractive(
          focusNode: focusNode,
          skipTraversal: skipTraversal,
          activateOnEnter: false,
          expandHitArea: false,
          onActivate: disabled ? null : () => onChanged!(!value),
          builder: (context, state) => SizedBox(
            width: side,
            height: side,
            child: Center(
              child: ExcludeSemantics(
                child: TfCheckboxBox(
                  value: value,
                  state: state,
                  disabled: disabled,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
