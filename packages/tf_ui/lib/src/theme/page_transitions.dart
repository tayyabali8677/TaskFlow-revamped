/// Page transitions from `docs/design/TOKENS.md` section 17.3: `slow` with the
/// `emphasized` curve in, a faster `exit` curve out.
///
/// A pushed page fades in and slides a short way from the end side (the right
/// in LTR, the left in RTL); the page below shifts a little the other way. A
/// back navigation plays the same animation in reverse, so it follows the
/// same direction. Only opacity and transform change (section 17.6).
/// Reduced motion is a short crossfade with no movement.
library;

import 'package:flutter/material.dart';

import '../tokens/motion.dart';

/// Distance a pushed page slides, in logical pixels.
const double tfPageSlide = 24;

/// Distance the page below moves while another is pushed over it.
const double tfPageSlideBelow = 12;

/// Distance a side drawer slides.
const double tfDrawerSlide = 16;

/// The page transition for every platform of the app theme.
final class TfPageTransitionsBuilder extends PageTransitionsBuilder {
  const TfPageTransitionsBuilder();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 280);

  /// Leaving is quicker than arriving (section 17.2: exit accelerates away).
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      TfPageTransition.push(context, animation, secondaryAnimation, child);
}

/// The transition bodies, usable from a `CustomTransitionPage` too.
abstract final class TfPageTransition {
  /// Forward and back for a full page.
  static Widget push(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final motion = TfMotion.of(context);
    if (!motion.allowsMovement) return _crossfade(animation, child);
    final sign = _endSign(context);
    final incoming = CurvedAnimation(
      parent: animation,
      curve: motion.emphasized,
      reverseCurve: motion.exit,
    );
    final fade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0, 0.75),
      reverseCurve: const Interval(0.25, 1),
    );
    final below = CurvedAnimation(
      parent: secondaryAnimation,
      curve: motion.emphasized,
      reverseCurve: motion.exit,
    );
    return AnimatedBuilder(
      animation: below,
      child: AnimatedBuilder(
        animation: Listenable.merge([incoming, fade]),
        child: child,
        builder: (context, child) => FadeTransition(
          opacity: fade,
          child: Transform.translate(
            offset: Offset(sign * (1 - incoming.value) * tfPageSlide, 0),
            child: child,
          ),
        ),
      ),
      builder: (context, child) => Transform.translate(
        offset: Offset(-sign * below.value * tfPageSlideBelow, 0),
        child: child,
      ),
    );
  }

  /// A drawer that opens beside the page below: it fades and slides a few
  /// pixels from the end side, and the page below stays where it is.
  static Widget drawer(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    final motion = TfMotion.of(context);
    if (!motion.allowsMovement) return _crossfade(animation, child);
    final sign = _endSign(context);
    final curved = CurvedAnimation(
      parent: animation,
      curve: motion.emphasized,
      reverseCurve: motion.exit,
    );
    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(sign * (1 - curved.value) * tfDrawerSlide, 0),
          child: child,
        ),
      ),
    );
  }

  /// Reduced motion: a 100ms crossfade inside the route's own duration, no
  /// movement.
  static Widget _crossfade(Animation<double> animation, Widget child) {
    const reducedShare = 100 / 280;
    return FadeTransition(
      opacity: CurvedAnimation(
        parent: animation,
        curve: const Interval(0, reducedShare),
      ),
      child: child,
    );
  }

  static double _endSign(BuildContext context) =>
      Directionality.of(context) == TextDirection.rtl ? -1 : 1;
}
