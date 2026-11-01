/// Radio button, F-02 item 10. `docs/design/TOKENS.md` section 16: a 20px
/// full-round control. Use [TfRadioGroup] to share one selection and to
/// disable the whole group at once.
library;

import 'package:flutter/material.dart';

import '../foundation/disabled_reason.dart';
import '../foundation/interactive.dart';
import '../foundation/selection_row.dart';
import '../tokens/colors.dart';
import '../tokens/motion.dart';

final class _RadioScope<T> extends InheritedWidget {
  const _RadioScope({
    required this.groupValue,
    required this.onChanged,
    required super.child,
  });

  final T? groupValue;
  final ValueChanged<T>? onChanged;

  @override
  bool updateShouldNotify(_RadioScope<T> oldWidget) =>
      groupValue != oldWidget.groupValue || onChanged != oldWidget.onChanged;
}

/// Shares one selection between the [TfRadio]s below it. A null [onChanged]
/// disables every radio in the group.
final class TfRadioGroup<T> extends StatelessWidget {
  const TfRadioGroup({
    required this.groupValue,
    required this.onChanged,
    required this.children,
    this.semanticLabel,
    this.spacing = 0,
    super.key,
  });

  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final List<Widget> children;

  /// Names the group for assistive technology.
  final String? semanticLabel;
  final double spacing;

  @override
  Widget build(BuildContext context) => _RadioScope<T>(
        groupValue: groupValue,
        onChanged: onChanged,
        child: Semantics(
          container: true,
          label: semanticLabel,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            spacing: spacing,
            children: children,
          ),
        ),
      );
}

/// A labelled radio. Inside a [TfRadioGroup] the group supplies the selection;
/// on its own pass [groupValue] and [onChanged].
final class TfRadio<T> extends StatelessWidget {
  const TfRadio({
    required this.value,
    required this.label,
    this.groupValue,
    this.onChanged,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final T value;

  /// Always required: a radio without a label is not accessible.
  final String label;
  final T? groupValue;
  final ValueChanged<T>? onChanged;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_RadioScope<T>>();
    final group = scope != null ? scope.groupValue : groupValue;
    final change = scope != null ? scope.onChanged : onChanged;
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final disabled = change == null;
    final selected = group == value;

    return tfDisabledReason(
      disabled: disabled,
      reason: disabledReason,
      child: Semantics(
        checked: selected,
        inMutuallyExclusiveGroup: true,
        enabled: !disabled,
        child: TfInteractive(
          focusNode: focusNode,
          activateOnEnter: false,
          onActivate: disabled ? null : () => change(value),
          builder: (context, state) => Opacity(
            opacity: disabled ? 0.4 : 1,
            child: TfSelectionRow(
              label: label,
              disabled: disabled,
              control: AnimatedContainer(
                duration: motion.fast,
                curve: motion.standard,
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      state.hovered && !selected ? c.surfaceSubtle : c.surface,
                  border: Border.all(
                    color: selected
                        ? c.primary
                        : state.hovered
                            ? c.borderStrong
                            : c.borderInteractive,
                    width: selected ? 2 : 1,
                  ),
                  boxShadow: tfFocusRing(c, focused: state.focused),
                ),
                child: AnimatedContainer(
                  duration: motion.fast,
                  curve: motion.standard,
                  width: selected ? 8 : 0,
                  height: selected ? 8 : 0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.primary,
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
