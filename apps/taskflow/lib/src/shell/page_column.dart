/// The readable, centred content column shared by page-level screens.
library;

import 'package:flutter/material.dart';

/// Widest a page's content column grows; reading across 1900px is harder, not
/// better.
const double pageColumnMaxWidth = 760;

/// Centres [child] horizontally at no more than [pageColumnMaxWidth], full
/// height, so a wide window leaves equal space on both sides.
class PageColumn extends StatelessWidget {
  const PageColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: pageColumnMaxWidth),
        child: child,
      ),
    );
  }
}
