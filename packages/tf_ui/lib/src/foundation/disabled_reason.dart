/// Surfaces why a control is disabled (CI-INV C-01 notes): a tooltip on
/// desktop and a `Semantics.hint` everywhere.
library;

import 'package:flutter/material.dart';

import '../components/tooltip.dart';

/// Wraps [child] so a disabled control explains itself. A no-op when the
/// control is enabled or no [reason] was given.
Widget tfDisabledReason({
  required bool disabled,
  required String? reason,
  required Widget child,
}) {
  if (!disabled || reason == null) return child;
  return Semantics(
    hint: reason,
    child: TfTooltip(message: reason, child: child),
  );
}
