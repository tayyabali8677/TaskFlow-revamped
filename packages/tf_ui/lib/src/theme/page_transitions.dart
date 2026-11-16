/// Page transitions from `docs/design/TOKENS.md` section 17.3: `slow` with the
/// `emphasized` curve in, a faster `exit` curve out.
///
/// A pushed page fades in and slides a short way from the end side (the right
/// in LTR, the left in RTL); the page below shifts a little the other way. A
/// back navigation plays the same animation in reverse, so it follows the
/// same direction. Only opacity and transform change (section 17.6).
/// Reduced motion is a short crossfade with no movement.
///
/// On Android the same transition is driven by the system back gesture
/// ([TfAndroidPageTransitionsBuilder], P16-L3): the page follows the finger,
/// shrinks a little and can be cancelled by swiping back to the edge.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PredictiveBackEvent;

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

/// [TfPageTransitionsBuilder] plus Android's predictive back (API 34+, with
/// `android:enableOnBackInvokedCallback` set in the manifest).
///
/// Pushing and a back button press play the ordinary transition. A back
/// gesture hands the route's controller to the finger: the animation value is
/// the gesture progress, so the page slides, fades and (only here) shrinks to
/// 92 percent as it is dragged (under reduced motion it only fades), a cancel brings it back, a commit finishes the
/// pop. The route decides whether a pop is allowed (`PopScope`, a dismiss
/// guard), so a page that blocks back is never dragged away.
final class TfAndroidPageTransitionsBuilder extends TfPageTransitionsBuilder {
  const TfAndroidPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      TfPageTransition.withBackGesture(
        route,
        animation,
        TfPageTransition.push(context, animation, secondaryAnimation, child),
      );
}

/// Forwards the platform's predictive back events to [route] while it is the
/// current route and a pop gesture is allowed.
class TfBackGestureBridge extends StatefulWidget {
  const TfBackGestureBridge({
    super.key,
    required this.route,
    required this.child,
  });

  final PageRoute<dynamic> route;
  final Widget child;

  @override
  State<TfBackGestureBridge> createState() => _TfBackGestureBridgeState();
}

class _TfBackGestureBridgeState extends State<TfBackGestureBridge>
    with WidgetsBindingObserver {
  /// True between a start this bridge accepted and its commit or cancel.
  bool _active = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) {
    final route = widget.route;
    if (backEvent.isButtonEvent ||
        !route.isCurrent ||
        !route.popGestureEnabled) {
      return false;
    }
    _active = true;
    route.handleStartBackGesture(progress: 1 - backEvent.progress);
    return true;
  }

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (!_active) return;
    widget.route
        .handleUpdateBackGestureProgress(progress: 1 - backEvent.progress);
  }

  @override
  void handleCancelBackGesture() {
    if (!_active) return;
    _active = false;
    widget.route.handleCancelBackGesture();
  }

  @override
  void handleCommitBackGesture() {
    if (!_active) return;
    _active = false;
    widget.route.handleCommitBackGesture();
  }

  @override
  Widget build(BuildContext context) => widget.child;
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

  /// [pushed] with the visual of a system back gesture while one is in
  /// progress on [route] (and the bridge that forwards the gesture to it).
  ///
  /// Moving: the page shrinks to 92 percent as it is dragged. Reduced motion
  /// (section 17.5, opacity only): no scale, no movement, the page fades to
  /// half as it is dragged and comes back on cancel. Outside a gesture the
  /// child is returned untouched.
  static Widget withBackGesture(
    PageRoute<dynamic> route,
    Animation<double> animation,
    Widget pushed,
  ) =>
      TfBackGestureBridge(
        route: route,
        child: AnimatedBuilder(
          animation: animation,
          child: pushed,
          builder: (context, pushed) {
            if (!route.popGestureInProgress) return pushed!;
            final v = animation.value.clamp(0.0, 1.0);
            if (!TfMotion.of(context).allowsMovement) {
              return Opacity(opacity: 0.5 + 0.5 * v, child: pushed);
            }
            return Transform.scale(scale: 0.92 + 0.08 * v, child: pushed);
          },
        ),
      );

  /// [drawer] that follows a system back gesture too (the task detail
  /// drawer, a `CustomTransitionPage`). A route that blocks back is not
  /// dragged (the bridge asks the route).
  static Widget drawerWithBackGesture(
    BuildContext context,
    Animation<double> animation,
    Widget child,
  ) {
    final drawn = drawer(context, animation, child);
    final route = ModalRoute.of(context);
    if (route is! PageRoute<dynamic>) return drawn;
    return withBackGesture(route, animation, drawn);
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
