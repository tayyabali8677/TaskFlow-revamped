/// Toggle, F-02 item 11. `docs/design/TOKENS.md` section 16: a 24px full-round
/// track; off, hover, on, disabled, plus `pending` while an asynchronous write
/// is in flight (CI-INV C-03).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/selection_row.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';

/// A labelled on/off switch.
///
/// [onChanged] may return a [Future]. While it is pending the toggle shows the
/// requested value dimmed and ignores further taps; if the future throws, the
/// toggle visibly reverts and [onError] is called. A null [onChanged]
/// disables it.
final class TfToggle extends StatefulWidget {
  const TfToggle({
    required this.value,
    required this.onChanged,
    required this.label,
    this.onError,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final bool value;
  final FutureOr<void> Function(bool value)? onChanged;

  /// Always required: a toggle without a label is not accessible.
  final String label;
  final void Function(Object error, StackTrace stackTrace)? onError;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfToggle> createState() => TfToggleState();
}

/// Public so tests can read [isPending].
final class TfToggleState extends State<TfToggle> {
  bool? _requested;

  /// Whether an asynchronous change is in flight.
  bool get isPending => _requested != null;

  Future<void> _toggle() async {
    if (isPending || widget.onChanged == null) return;
    final next = !widget.value;
    try {
      final result = widget.onChanged!(next);
      if (result is Future<void>) {
        setState(() => _requested = next);
        await result;
      }
    } catch (error, stack) {
      widget.onError?.call(error, stack);
    } finally {
      if (mounted && _requested != null) setState(() => _requested = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = widget.onChanged == null;
    final on = _requested ?? widget.value;
    const trackHeight = 24.0;
    const trackWidth = 40.0;
    const thumb = 16.0; // 4px grid: 4px inset in a 24px track

    return tfDisabledReason(
      disabled: disabled,
      reason: widget.disabledReason,
      child: Semantics(
        toggled: on,
        enabled: !disabled,
        child: TfInteractive(
          focusNode: widget.focusNode,
          activateOnEnter: false,
          onActivate: disabled ? null : _toggle,
          builder: (context, state) {
            final trackColor = disabled
                ? (on ? c.textDisabled : c.borderDivider)
                : on
                    ? c.primary
                    : state.hovered
                        ? c.borderStrong
                        : c.borderInteractive;
            return Opacity(
              // Pending is a transient state, not a disabled one.
              opacity: isPending ? 0.6 : 1,
              child: TfSelectionRow(
                label: widget.label,
                disabled: disabled,
                control: AnimatedContainer(
                  duration: motion.fast,
                  curve: motion.standard,
                  width: trackWidth,
                  height: trackHeight,
                  padding: const EdgeInsets.all((trackHeight - thumb) / 2),
                  alignment: on
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  decoration: BoxDecoration(
                    color: trackColor,
                    borderRadius: BorderRadius.circular(trackHeight / 2),
                    boxShadow: tfFocusRing(c, focused: state.focused),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? c.onPrimary : c.surface,
                    ),
                    child: const SizedBox.square(dimension: thumb),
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
