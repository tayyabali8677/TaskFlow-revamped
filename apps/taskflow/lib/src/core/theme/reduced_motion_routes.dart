import 'package:flutter/material.dart';

/// Route transitions with no movement when the system asks for reduced motion
/// (spec 03 section 8, P9-T07). The platform page transitions slide or zoom;
/// under `MediaQuery.disableAnimations` every platform gets a plain swap.
class ReducedMotionRoutes extends StatelessWidget {
  const ReducedMotionRoutes({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!MediaQuery.disableAnimationsOf(context)) return child;
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        pageTransitionsTheme: PageTransitionsTheme(
          builders: {
            for (final p in TargetPlatform.values)
              p: const NoMotionTransitions(),
          },
        ),
      ),
      child: child,
    );
  }
}

/// A page transition that shows the page at once.
class NoMotionTransitions extends PageTransitionsBuilder {
  const NoMotionTransitions();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      child;
}
