/// Small motion building blocks shared by every screen, from
/// `docs/design/TOKENS.md` section 17: press feedback, list enter and exit,
/// number tweens and the sibling-tab transition.
///
/// Each one reads [TfMotion.of], so under the reduced-motion preference it
/// drops movement and scale (opacity only, or nothing) without the call site
/// knowing. Only transform and opacity are animated (section 17.6).
library;

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:flutter/widgets.dart';
import 'package:flutter/material.dart' show Theme;

import '../tokens/motion.dart';

/// Scale of a pressed control (the audit asks for 0.97).
const double tfPressedScale = 0.97;

/// Scale of a pressed full-width row.
const double tfPressedScaleRow = 0.985;

/// How far a list row rises while it enters, in logical pixels.
const double tfEnterRise = 8;

/// Stagger between rows that enter together, and how many rows are staggered
/// (later ones enter with the last row's delay).
const Duration tfEnterStagger = Duration(milliseconds: 30);
const int tfEnterStaggerRows = 8;

/// Lists longer than this animate no inserts or removals: the cost of a
/// ghost or an extra controller per row is not worth it, and big changes are
/// bulk operations rather than a single user action.
const int tfAnimatedListLimit = 100;

/// Shrinks [child] to [tfPressedScale] while [pressed], so a button, card or
/// row answers a touch at once. Not a gesture detector: the caller already has
/// one and passes its pressed state in. No movement when motion is reduced.
final class TfPressScale extends StatelessWidget {
  const TfPressScale({
    required this.pressed,
    required this.child,
    this.scale = tfPressedScale,
    super.key,
  });

  final bool pressed;
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    if (!motion.allowsMovement) return child;
    return AnimatedScale(
      scale: pressed ? scale : 1,
      duration: motion.fast,
      curve: motion.standard,
      child: child,
    );
  }
}

/// A tap target that scales to [tfPressedScale] while held: for cards and
/// rows whose tap handler lives outside `TfInteractive`. Pass the same
/// [onTap] the card had.
final class TfPressable extends StatefulWidget {
  const TfPressable({
    required this.onTap,
    required this.child,
    this.onLongPress,
    this.behavior = HitTestBehavior.opaque,
    super.key,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final HitTestBehavior behavior;
  final Widget child;

  @override
  State<TfPressable> createState() => _TfPressableState();
}

final class _TfPressableState extends State<TfPressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return GestureDetector(
      behavior: widget.behavior,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: TfPressScale(pressed: _pressed, child: widget.child),
    );
  }
}

/// Press feedback for a card that already has its own tap handler (an
/// `InkWell`, a `TfInteractive`): it watches raw pointer events, so it never
/// competes with that handler in the gesture arena, and scales [child] to
/// [tfPressedScale] while a pointer is down on it.
final class TfPressTracker extends StatefulWidget {
  const TfPressTracker(
      {required this.child, this.scale = tfPressedScale, super.key});

  final double scale;
  final Widget child;

  @override
  State<TfPressTracker> createState() => _TfPressTrackerState();
}

final class _TfPressTrackerState extends State<TfPressTracker> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: TfPressScale(
          pressed: _pressed,
          scale: widget.scale,
          child: widget.child,
        ),
      );
}

/// Fades [child] in with a short rise when it is first built with [animate]
/// true; [index] staggers rows that enter together. Nothing runs again on a
/// rebuild, and nothing runs when [animate] is false (the first paint of a
/// screen, a row scrolled into view, a background data update: section 17.4).
/// Reduced motion shows the child at once.
final class TfAppear extends StatefulWidget {
  const TfAppear({
    required this.animate,
    required this.child,
    this.index = 0,
    super.key,
  });

  final bool animate;
  final int index;
  final Widget child;

  @override
  State<TfAppear> createState() => _TfAppearState();
}

final class _TfAppearState extends State<TfAppear>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;
  late final Animation<double> _curve;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !widget.animate) return;
    _started = true;
    final motion = TfMotion.of(context);
    if (motion.reduced) return;
    final delay = tfEnterStagger *
        (widget.index < tfEnterStaggerRows ? widget.index : tfEnterStaggerRows);
    final total = motion.base + delay;
    final controller = AnimationController(vsync: this, duration: total);
    _controller = controller;
    final start = total.inMicroseconds == 0
        ? 0.0
        : delay.inMicroseconds / total.inMicroseconds;
    _curve = CurvedAnimation(
      parent: controller,
      curve: Interval(start, 1, curve: motion.enter),
    );
    controller.forward();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return widget.child;
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        alwaysIncludeSemantics: true,
        opacity: _curve.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _curve.value) * tfEnterRise),
          child: child,
        ),
      ),
    );
  }
}

/// Collapses [child] to nothing (height and opacity, `fast`, `exit` curve) and
/// then calls [onDone]. Used for the ghost of a row that left a list. Under
/// reduced motion it only fades, over no time, and calls [onDone] at once.
final class TfCollapseOut extends StatefulWidget {
  const TfCollapseOut({required this.onDone, required this.child, super.key});

  final VoidCallback onDone;
  final Widget child;

  @override
  State<TfCollapseOut> createState() => _TfCollapseOutState();
}

final class _TfCollapseOutState extends State<TfCollapseOut>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, value: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final motion = TfMotion.of(context);
    // Leaving is quicker than arriving: `fast` against the `base` of an enter.
    _controller.duration = motion.fast;
    if (motion.reduced) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone();
      });
      return;
    }
    _controller.reverse().whenCompleteOrCancel(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    final curved = _controller.drive(CurveTween(curve: motion.exit));
    return SizeTransition(
      sizeFactor: curved,
      alignment: Alignment.topCenter,
      child: FadeTransition(opacity: curved, child: widget.child),
    );
  }
}

/// The text style for a figure that changes: Inter's tabular figures keep the
/// digits from jittering while a number tweens.
TextStyle tfTabular(TextStyle? style) => (style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

/// Tweens a key figure (a count, a progress fraction) to its new [value] over
/// `base` with the `standard` curve. The first build shows [value] with no
/// animation, and reduced motion jumps to it.
///
/// Never use it for money, timers or anything that must read as settled
/// (section 17.4).
final class TfNumberTween extends StatelessWidget {
  const TfNumberTween({
    required this.value,
    required this.builder,
    this.duration,
    super.key,
  });

  final double value;

  /// Builds the figure from the current tween value. Use [tfTabular] for the
  /// text style so digits keep their width.
  final Widget Function(BuildContext context, double value) builder;

  /// Overrides `base`, for celebration figures (`deliberate`).
  final Duration Function(TfMotion motion)? duration;

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: value, end: value),
      duration: duration?.call(motion) ?? motion.base,
      curve: motion.standard,
      builder: (context, v, _) => builder(context, v),
    );
  }
}

/// A figure that counts to [value]: [format] turns the tweened integer into
/// the text, so the caller keeps its own localisation.
final class TfAnimatedCount extends StatelessWidget {
  const TfAnimatedCount({
    required this.value,
    required this.format,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    super.key,
  });

  final int value;
  final String Function(int value) format;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) => TfNumberTween(
        value: value.toDouble(),
        builder: (context, v) => Text(
          format(v.round()),
          style: tfTabular(style ?? DefaultTextStyle.of(context).style),
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        ),
      );
}

/// Fades and nudges the tab content of a bottom bar when the selected branch
/// changes (a shared-axis feel for sibling destinations), keeping [child]
/// itself alive so every branch keeps its state. [index] is the branch index;
/// a higher index than before enters from the end side. Reduced motion is a
/// plain swap. Desktop sidebar navigation does not use this (it stays instant,
/// section 17.3).
final class TfSiblingTransition extends StatefulWidget {
  const TfSiblingTransition({
    required this.index,
    required this.child,
    super.key,
  });

  final int index;
  final Widget child;

  @override
  State<TfSiblingTransition> createState() => _TfSiblingTransitionState();
}

final class _TfSiblingTransitionState extends State<TfSiblingTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, value: 1);
  }

  @override
  void didUpdateWidget(TfSiblingTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    final motion = TfMotion.of(context);
    if (motion.reduced) {
      _controller.value = 1;
      return;
    }
    _direction = widget.index > oldWidget.index ? 1 : -1;
    _controller.duration = motion.base;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = TfMotion.of(context);
    final curved = _controller.drive(CurveTween(curve: motion.enter));
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final sign = (rtl ? -1 : 1) * _direction;
    return AnimatedBuilder(
      animation: curved,
      child: widget.child,
      builder: (context, child) {
        // The same wrapper at rest, so the child keeps its state.
        return Opacity(
          alwaysIncludeSemantics: true,
          opacity: curved.value,
          child: Transform.translate(
            offset: Offset(sign * (1 - curved.value) * 16, 0),
            child: child,
          ),
        );
      },
    );
  }
}

/// A subtle tick on Android when a task is completed. Other platforms stay
/// silent, and a missing haptic engine is never an error.
void tfLightHaptic(BuildContext context) {
  if (Theme.of(context).platform != TargetPlatform.android) return;
  HapticFeedback.lightImpact().catchError((Object _) {});
}
