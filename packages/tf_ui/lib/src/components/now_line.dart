/// The current-time line of the time grid (C-31).
///
/// A short copper rule is the product's mark for "now" (`docs/design/README.md`,
/// "Signature detail"), so this is the only place the grid uses copper. It is a
/// 2px line with a dot at its leading end. The position is decided by the
/// caller (it passes the minute in `TfTimeGridDay.nowMinute`); the line never
/// reads a clock.
library;

import 'package:flutter/material.dart';

import '../tokens/colors.dart';

final class TfNowLine extends StatelessWidget {
  const TfNowLine({required this.label, super.key});

  /// Spoken name, for example "Now, 14:05".
  final String label;

  static const double thickness = 2;
  static const double dot = 8;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: IgnorePointer(
          child: SizedBox(
            height: dot,
            child: Stack(
              alignment: AlignmentDirectional.centerStart,
              children: [
                Container(height: thickness, color: c.copperFill),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.copperFill,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: dot),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
