/// Spacing, radius, size, elevation, focus ring, density and touch target,
/// from `docs/design/TOKENS.md` sections 8 to 15.
library;

import 'package:flutter/widgets.dart';

/// §8. The 8px scale with 2px and 4px half-steps.
abstract final class TfSpacing {
  static const double s0 = 0;
  static const double s1 = 2;
  static const double s2 = 4;
  static const double s3 = 8;
  static const double s4 = 12;
  static const double s5 = 16;
  static const double s6 = 24;
  static const double s7 = 32;
  static const double s8 = 48;
}

/// §9.
abstract final class TfRadius {
  static const double none = 0;
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
}

/// §15.
abstract final class TfSize {
  static const double xs = 24;
  static const double s = 28;
  static const double m = 32;
  static const double l = 40;
  static const double xl = 48;
  static const double xxl = 56;
}

/// §10. Shadows are `rgba(15,23,42,a)`; alpha 0.06, 0.10 and 0.16 round to
/// 0x0F, 0x1A and 0x29.
abstract final class TfElevation {
  static const List<BoxShadow> none = [];
  static const List<BoxShadow> low = [
    BoxShadow(color: Color(0x0F0F172A), offset: Offset(0, 1), blurRadius: 2),
  ];
  static const List<BoxShadow> medium = [
    BoxShadow(color: Color(0x1A0F172A), offset: Offset(0, 4), blurRadius: 12),
  ];
  static const List<BoxShadow> high = [
    BoxShadow(color: Color(0x290F172A), offset: Offset(0, 12), blurRadius: 24),
  ];
}

/// §11.
abstract final class TfFocusRing {
  static const double width = 2;
  static const double offset = 2;
}

/// §14.
abstract final class TfTouchTarget {
  static const double android = 48;
  static const double desktop = 32;
}

/// §13. Two densities only.
enum TfDensity {
  comfortable(desktopRow: 40),
  compact(desktopRow: 32);

  const TfDensity({required this.desktopRow});

  final double desktopRow;

  /// Density never shrinks an Android touch target.
  static const double androidRow = 48;
}
