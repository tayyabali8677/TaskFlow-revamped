/// Checkbox, F-02 item 9. `docs/design/TOKENS.md` section 16: a 20px box,
/// `radius.sm`; unchecked, hover, checked, disabled, plus indeterminate and
/// an error state. The check animates with `motion.fast`, which is zero when
/// motion is reduced.
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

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
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = onChanged == null;
    final on = value != false;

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
            final border = disabled
                ? c.borderDivider
                : error
                    ? c.dangerText
                    : on
                        ? c.primary
                        : state.hovered
                            ? c.borderStrong
                            : c.borderInteractive;
            return TfSelectionRow(
              label: label,
              disabled: disabled,
              control: AnimatedContainer(
                duration: motion.fast,
                curve: motion.standard,
                width: boxSize,
                height: boxSize,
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
                child: AnimatedOpacity(
                  opacity: on ? 1 : 0,
                  duration: motion.fast,
                  curve: motion.standard,
                  child: Icon(
                    value == null ? Symbols.remove : Symbols.check,
                    size: 16,
                    weight: 600,
                    color: disabled ? c.textDisabled : c.onPrimary,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
