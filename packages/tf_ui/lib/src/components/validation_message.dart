/// Validation message, F-02 item 21. Inline feedback for form fields: a
/// filled status icon plus text in the family's text colour (section 4, so
/// contrast holds), 14px (section 16). Announced as a live region so assistive
/// technology reads it when it appears (OVR section 8).
library;

import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';

enum TfValidationKind { success, error, warning, info }

/// An icon and a message. [message] is supplied by the caller.
final class TfValidationMessage extends StatelessWidget {
  const TfValidationMessage({
    required this.kind,
    required this.message,
    super.key,
  });

  final TfValidationKind kind;
  final String message;

  static IconData iconFor(TfValidationKind kind) => switch (kind) {
        TfValidationKind.success => Symbols.check_circle,
        TfValidationKind.error => Symbols.error,
        TfValidationKind.warning => Symbols.warning,
        TfValidationKind.info => Symbols.info,
      };

  static Color colorFor(TfColorSet c, TfValidationKind kind) => switch (kind) {
        TfValidationKind.success => c.successText,
        TfValidationKind.error => c.dangerText,
        TfValidationKind.warning => c.warningText,
        TfValidationKind.info => c.infoText,
      };

  @override
  Widget build(BuildContext context) {
    final color = colorFor(TfColorSet.of(context), kind);
    return Semantics(
      liveRegion: true,
      container: true,
      label: message,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Icon(
              iconFor(kind),
              size: TfIcons.inline,
              fill: TfIcons.activeFill,
              color: color,
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          Expanded(
            child: Text(
              message,
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
