/// The readable, centred content column shared by page-level screens.
library;

import 'package:flutter/material.dart';

/// Widest a page's content column grows; reading across 1900px is harder, not
/// better.
const double pageColumnMaxWidth = 760;

/// Widest a dashboard page grows (Today): two panes need more room than one
/// reading column, and Material 3 caps a 1200dp window at about this.
const double dashboardColumnMaxWidth = 1120;

/// Centres [child] horizontally at no more than [maxWidth], full height, so a
/// wide window leaves equal space on both sides.
class PageColumn extends StatelessWidget {
  const PageColumn({
    super.key,
    required this.child,
    this.maxWidth = pageColumnMaxWidth,
  });

  final Widget child;

  /// Defaults to the reading column; a dashboard passes
  /// [dashboardColumnMaxWidth].
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
