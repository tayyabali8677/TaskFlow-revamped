/// Motion, from `docs/design/TOKENS.md` section 17.
library;

import 'package:flutter/widgets.dart';

/// Durations and curves, already adjusted for the reduced-motion preference.
///
/// Feature code asks `TfMotion.of(context)` and gets the reduced behaviour
/// without knowing it exists (§17.5).
@immutable
final class TfMotion {
  const TfMotion({required this.reduced});

  /// Reads the platform's reduced-motion preference.
  factory TfMotion.of(BuildContext context) =>
      TfMotion(reduced: MediaQuery.maybeDisableAnimationsOf(context) ?? false);

  /// Whether the user asked for reduced motion.
  final bool reduced;

  /// Direct manipulation: drag follow, scroll, timer digits.
  static const Duration instant = Duration.zero;

  /// Hover, pressed, focus ring, checkbox, toggle, chip selection.
  Duration get fast =>
      reduced ? Duration.zero : const Duration(milliseconds: 120);

  /// The default: expand, collapse, fade, tab indicator.
  Duration get base =>
      reduced ? Duration.zero : const Duration(milliseconds: 200);

  /// Sheets, drawers, dialogs, page transitions. Reduced becomes a 100ms
  /// crossfade rather than nothing, so the change stays perceptible.
  Duration get slow => reduced
      ? const Duration(milliseconds: 100)
      : const Duration(milliseconds: 280);

  /// Celebration only.
  Duration get deliberate =>
      reduced ? Duration.zero : const Duration(milliseconds: 400);

  /// Whether translate and scale are allowed. Reduced motion is opacity only.
  bool get allowsMovement => !reduced;

  Curve get standard => Curves.easeOutCubic;
  Curve get enter => Curves.easeOutCubic;
  Curve get exit => Curves.easeInCubic;
  Curve get emphasized => Curves.easeInOutCubic;

  /// A slight overshoot for celebration, and none when motion is reduced.
  Curve get celebrate => reduced ? Curves.linear : Curves.easeOutBack;
}
