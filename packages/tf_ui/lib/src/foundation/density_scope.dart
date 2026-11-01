/// Density, from `docs/design/TOKENS.md` sections 13 and 14.
library;

import 'package:flutter/material.dart';

import '../tokens/metrics.dart';

/// Whether the ambient platform is a touch platform, where the 48px target
/// of section 14 applies and density never shrinks it.
bool tfIsTouchPlatform(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.android || platform == TargetPlatform.iOS;
}

/// Provides the ambient [TfDensity] to descendants. Defaults to
/// [TfDensity.comfortable] when absent.
final class TfDensityScope extends InheritedWidget {
  const TfDensityScope({
    required this.density,
    required super.child,
    super.key,
  });

  final TfDensity density;

  /// The nearest density, or comfortable.
  static TfDensity of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TfDensityScope>()?.density ??
      TfDensity.comfortable;

  /// The height of a standard control: 40 or 32 on desktop by density,
  /// always 48 on Android (sections 13 and 14).
  static double controlHeight(BuildContext context) =>
      tfIsTouchPlatform(context)
          ? TfDensity.androidRow
          : of(context).desktopRow;

  @override
  bool updateShouldNotify(TfDensityScope oldWidget) =>
      density != oldWidget.density;
}
