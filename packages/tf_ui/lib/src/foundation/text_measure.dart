/// Measures single-line text so segmented controls and tabs can decide
/// between filling their width and scrolling, and so the tab indicator knows
/// where each tab sits.
library;

import 'package:flutter/widgets.dart';

/// The width [text] takes on one line in [style], at the ambient text scale,
/// rounded up to a whole pixel.
double tfMeasureTextWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width.ceilToDouble();
  painter.dispose();
  return width;
}
