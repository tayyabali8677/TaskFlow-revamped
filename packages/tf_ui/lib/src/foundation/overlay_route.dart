/// A dialog route that leaves faster than it arrives (`docs/design/TOKENS.md`
/// 17.2: exit accelerates away; the audit asks for exit quicker than enter).
library;

import 'package:flutter/widgets.dart';

/// A [RawDialogRoute] whose reverse (closing) transition lasts
/// [reverseDuration] rather than the opening duration.
final class TfOverlayRoute<T> extends RawDialogRoute<T> {
  TfOverlayRoute({
    required super.pageBuilder,
    required super.transitionDuration,
    required this.reverseDuration,
    super.barrierDismissible,
    super.barrierColor,
    super.barrierLabel,
    super.transitionBuilder,
  });

  final Duration reverseDuration;

  @override
  Duration get reverseTransitionDuration => reverseDuration;
}
