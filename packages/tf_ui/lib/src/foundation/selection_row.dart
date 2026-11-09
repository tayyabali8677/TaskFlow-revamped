/// Layout shared by checkbox, radio and toggle: the control, a gap, and a
/// label, in a row that is at least as tall as the touch target for the
/// platform (`docs/design/TOKENS.md` section 14).
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import 'density_scope.dart';
import 'text_direction.dart';

final class TfSelectionRow extends StatelessWidget {
  const TfSelectionRow({
    required this.control,
    required this.label,
    required this.disabled,
    super.key,
  });

  final Widget control;
  final String label;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final minHeight = tfIsTouchPlatform(context)
        ? TfTouchTarget.android
        : TfTouchTarget.desktop;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          control,
          const SizedBox(width: TfSpacing.s3),
          Flexible(
            child: TfBidiText(
              label,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: disabled ? c.textDisabled : c.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
