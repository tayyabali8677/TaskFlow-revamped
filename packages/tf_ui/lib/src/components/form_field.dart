/// Form field wrapper, CI-INV C-11 and C-24: label, required/optional
/// marker, help text and an error slot that reserves its height so an error
/// appearing never shifts the layout.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import 'validation_message.dart';

/// The error line under an input. Reserves one line of space by default so
/// showing or hiding [errorText] does not move anything below it.
final class TfErrorSlot extends StatelessWidget {
  const TfErrorSlot({
    required this.errorText,
    this.reserveSpace = true,
    super.key,
  });

  final String? errorText;
  final bool reserveSpace;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    // Caption is 14px at line-height 1.4; the 4px gap sits above it.
    final reserved = TfSpacing.s2 + (scaler.scale(14) * 1.4).ceilToDouble();
    final error = errorText;
    if (error == null) {
      return reserveSpace
          ? SizedBox(height: reserved)
          : const SizedBox.shrink();
    }
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: reserveSpace ? reserved : 0),
      child: Padding(
        padding: const EdgeInsets.only(top: TfSpacing.s2),
        child: TfValidationMessage(
          kind: TfValidationKind.error,
          message: error,
        ),
      ),
    );
  }
}

/// Wraps any input with a label, a marker, help text and an error slot.
///
/// Text inputs can show their own `errorText`; inside a [TfFormField] pass
/// the message here instead and set the input's `hasError` (with
/// `reserveErrorSpace: false`) so there is one message and one reserved slot.
final class TfFormField extends StatelessWidget {
  const TfFormField({
    required this.label,
    required this.child,
    this.markerText,
    this.helpText,
    this.errorText,
    this.reserveErrorSpace = true,
    super.key,
  });

  final String label;

  /// Required or optional marker text, for example "Optional". Muted, after
  /// the label. Supplied by the caller.
  final String? markerText;
  final String? helpText;

  /// Shown below [child] when non-null. Use for inputs without their own.
  final String? errorText;
  final bool reserveErrorSpace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            text: label,
            style: text.labelLarge,
            children: [
              if (markerText != null)
                TextSpan(
                  text: ' $markerText',
                  style: text.bodySmall?.copyWith(color: colors.textMuted),
                ),
            ],
          ),
        ),
        if (helpText != null) ...[
          const SizedBox(height: TfSpacing.s1),
          Text(helpText!, style: text.bodySmall),
        ],
        const SizedBox(height: TfSpacing.s2),
        child,
        if (errorText != null || reserveErrorSpace)
          TfErrorSlot(errorText: errorText, reserveSpace: reserveErrorSpace),
      ],
    );
  }
}
