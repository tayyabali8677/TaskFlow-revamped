/// The guided tour on screen (S-93, C-53, P15-T08): anchors the shells place
/// on their chrome, a spotlight that lets every tap through, one step bubble,
/// and the first-run offer card.
///
/// * **Never traps.** The scrim ignores the pointer, the bubble is an
///   ordinary part of the page (Tab leaves it like any other group), and
///   Escape ends the tour wherever focus is in the shell.
/// * **Targets that are not there.** A step whose target is not mounted, has
///   no size or lies outside the window shows its bubble in the middle and
///   says the part is not on screen. A step about a hidden module is left out
///   before the tour starts (`tourStepsFor`).
/// * **Reduced motion.** The bubble swaps with a fade of `TfMotion.base`,
///   which is zero when the platform asks for less motion; nothing slides.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import 'tour_controller.dart';
import 'tour_steps.dart';

/// Where each [TourTarget] is mounted now. One per container.
final class TourAnchors extends ChangeNotifier {
  final Map<TourTarget, BuildContext> _contexts = {};

  void _register(TourTarget target, BuildContext context) {
    _contexts[target] = context;
    notifyListeners();
  }

  void _unregister(TourTarget target, BuildContext context) {
    if (_contexts[target] == context) {
      _contexts.remove(target);
      notifyListeners();
    }
  }

  /// The box of [target] in the coordinates of [ancestor], or null when it is
  /// not mounted or not laid out.
  Rect? rectOf(TourTarget target, RenderBox ancestor) {
    final context = _contexts[target];
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    try {
      return box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
    } on Object {
      return null;
    }
  }
}

final tourAnchorsProvider = Provider<TourAnchors>((ref) {
  final anchors = TourAnchors();
  ref.onDispose(anchors.dispose);
  return anchors;
});

/// Marks [child] as the place a tour step about [target] points at.
class TourAnchor extends ConsumerStatefulWidget {
  const TourAnchor({super.key, required this.target, required this.child});

  final TourTarget target;
  final Widget child;

  @override
  ConsumerState<TourAnchor> createState() => _TourAnchorState();
}

class _TourAnchorState extends ConsumerState<TourAnchor> {
  late final TourAnchors _anchors = ref.read(tourAnchorsProvider);

  @override
  void initState() {
    super.initState();
    _anchors._register(widget.target, context);
  }

  @override
  void didUpdateWidget(TourAnchor old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target) {
      _anchors._unregister(old.target, context);
      _anchors._register(widget.target, context);
    }
  }

  @override
  void dispose() {
    _anchors._unregister(widget.target, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Puts the tour over [child] (the shell) while it runs, and the first-run
/// offer card while it is owed.
class TourLayer extends ConsumerStatefulWidget {
  const TourLayer({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<TourLayer> createState() => _TourLayerState();
}

class _TourLayerState extends ConsumerState<TourLayer> {
  /// What had focus when the tour started, to give it back at the end.
  FocusNode? _before;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !ref.read(tourControllerProvider).running) {
      return KeyEventResult.ignored;
    }
    ref.read(tourControllerProvider.notifier).finish();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<TourState>(tourControllerProvider, (previous, next) {
      if (!(previous?.running ?? false) && next.running) {
        _before = FocusManager.instance.primaryFocus;
      } else if ((previous?.running ?? false) && !next.running) {
        final before = _before;
        _before = null;
        if (before != null &&
            before.context != null &&
            before.canRequestFocus) {
          before.requestFocus();
        }
      }
    });
    final tour = ref.watch(tourControllerProvider);
    final offer =
        !tour.running && (ref.watch(tourOfferProvider).asData?.value ?? false);
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _onKey,
      child: Stack(
        children: [
          widget.child,
          if (tour.running) Positioned.fill(child: _TourOverlay(state: tour)),
          if (offer) const _OfferCard(),
        ],
      ),
    );
  }
}

/// "New here? Take a short tour." Not modal: the app works around it.
class _OfferCard extends ConsumerWidget {
  const _OfferCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final controller = ref.read(tourControllerProvider.notifier);
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TfSpacing.s4,
            64,
            TfSpacing.s4,
            0,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Semantics(
              key: const ValueKey('tour-offer'),
              container: true,
              label: l10n.tourOfferLabel,
              explicitChildNodes: true,
              child: Material(
                color: c.surfaceRaised,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TfRadius.md),
                  side: BorderSide(color: c.borderDivider),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(TfSpacing.s4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child:
                            Text(l10n.tourOfferTitle, style: text.titleMedium),
                      ),
                      const SizedBox(height: TfSpacing.s2),
                      Text(
                        l10n.tourOfferBody,
                        style:
                            text.bodyMedium?.copyWith(color: c.textSecondary),
                      ),
                      const SizedBox(height: TfSpacing.s3),
                      Wrap(
                        spacing: TfSpacing.s3,
                        runSpacing: TfSpacing.s2,
                        children: [
                          IntrinsicWidth(
                            child: TfButton.primary(
                              key: const ValueKey('tour-offer-start'),
                              label: l10n.tourOfferStart,
                              onPressed: controller.start,
                            ),
                          ),
                          IntrinsicWidth(
                            child: TfButton.tertiary(
                              key: const ValueKey('tour-offer-later'),
                              label: l10n.tourOfferLater,
                              onPressed: controller.decline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TourOverlay extends ConsumerStatefulWidget {
  const _TourOverlay({required this.state});

  final TourState state;

  @override
  ConsumerState<_TourOverlay> createState() => _TourOverlayState();
}

class _TourOverlayState extends ConsumerState<_TourOverlay>
    with WidgetsBindingObserver {
  final GlobalKey _box = GlobalKey(debugLabel: 'tour overlay');
  final GlobalKey<TfButtonState> _primary = GlobalKey(debugLabel: 'tour next');
  late final TourAnchors _anchors = ref.read(tourAnchorsProvider);
  Rect? _target;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _anchors.addListener(_measureLater);
    _measureLater();
    _focusLater();
  }

  @override
  void didUpdateWidget(_TourOverlay old) {
    super.didUpdateWidget(old);
    if (old.state.index != widget.state.index ||
        old.state.steps != widget.state.steps) {
      _measureLater();
      _focusLater();
    }
  }

  @override
  void didChangeMetrics() => _measureLater();

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _anchors.removeListener(_measureLater);
    super.dispose();
  }

  void _focusLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _primary.currentState?.focusNode.requestFocus();
    });
  }

  void _measureLater() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final rect = _measure();
      if (rect != _target) setState(() => _target = rect);
    });
  }

  /// The target's box, or null when it is not on screen.
  Rect? _measure() {
    final target = widget.state.step?.target;
    final box = _box.currentContext?.findRenderObject();
    if (target == null || box is! RenderBox || !box.hasSize) return null;
    final rect = _anchors.rectOf(target, box);
    if (rect == null || rect.isEmpty) return null;
    final screen = Offset.zero & box.size;
    // Mostly outside the window counts as not on screen.
    final visible = rect.intersect(screen);
    if (visible.isEmpty ||
        visible.width * visible.height < 0.5 * rect.width * rect.height) {
      return null;
    }
    return rect;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final s = widget.state;
    final step = s.step!;
    final platform = ref.watch(platformKindProvider);
    // Re-measure after this frame too: the shell may have moved under us.
    _measureLater();
    final target = step.target == null ? null : _target;
    final missing = step.target != null && target == null;
    final controller = ref.read(tourControllerProvider.notifier);
    final spot = target?.inflate(TfSpacing.s1);

    return Stack(
      key: _box,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(
                key: const ValueKey('tour-spotlight'),
                painter: _SpotlightPainter(
                  hole: spot,
                  scrim: c.scrim.withValues(alpha: 0.35),
                  ring: c.focusRing,
                ),
              ),
            ),
          ),
        ),
        CustomSingleChildLayout(
          delegate: _BubbleLayout(
            target: spot,
            padding: MediaQuery.paddingOf(context),
          ),
          // A fade in per step; zero long under reduced motion. One bubble
          // at a time (no cross-fade), so focus has one place to go.
          child: TweenAnimationBuilder<double>(
            key: ValueKey('tour-fade-${step.id}'),
            tween: Tween(begin: motion.reduced ? 1 : 0, end: 1),
            duration: motion.base,
            builder: (context, t, child) => Opacity(opacity: t, child: child),
            child: _Bubble(
              key: ValueKey('tour-bubble-${step.id}'),
              index: s.index,
              total: s.steps.length,
              title: step.title(l10n),
              body: step.body(l10n, platform),
              missing: missing,
              first: s.first,
              last: s.last,
              primaryFocus: _primary,
              onBack: controller.back,
              onNext: controller.next,
              onSkip: controller.finish,
            ),
          ),
        ),
      ],
    );
  }
}

/// Places the bubble under the target when there is room, else above it,
/// else in the middle; never wider than 380 or outside the window.
final class _BubbleLayout extends SingleChildLayoutDelegate {
  const _BubbleLayout({required this.target, required this.padding});

  final Rect? target;
  final EdgeInsets padding;

  static const double _gap = 12;
  static const double _margin = 16;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    final width = (constraints.maxWidth - 2 * _margin).clamp(0.0, 380.0);
    final height =
        constraints.maxHeight - padding.top - padding.bottom - 2 * _margin;
    return BoxConstraints(
      maxWidth: width,
      maxHeight: height < 0 ? 0 : height,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    final t = target;
    final minTop = padding.top + _margin;
    final maxTop = size.height - padding.bottom - _margin - child.height;
    double clampTop(double v) =>
        v.clamp(minTop, maxTop < minTop ? minTop : maxTop);
    final maxLeft = size.width - _margin - child.width;
    double clampLeft(double v) =>
        v.clamp(_margin, maxLeft < _margin ? _margin : maxLeft);
    if (t == null) {
      return Offset(
        clampLeft((size.width - child.width) / 2),
        clampTop((size.height - child.height) / 2),
      );
    }
    final below = t.bottom + _gap;
    final above = t.top - _gap - child.height;
    final double top;
    if (below + child.height <= size.height - padding.bottom - _margin) {
      top = below;
    } else if (above >= minTop) {
      top = above;
    } else {
      // A tall target (the sidebar): beside it, on whichever side has room.
      final right = t.right + _gap;
      final left = t.left - _gap - child.width;
      final x = right + child.width <= size.width - _margin
          ? right
          : (left >= _margin ? left : (size.width - child.width) / 2);
      return Offset(clampLeft(x), clampTop(t.top));
    }
    return Offset(clampLeft(t.center.dx - child.width / 2), clampTop(top));
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.target != target || old.padding != padding;
}

class _SpotlightPainter extends CustomPainter {
  const _SpotlightPainter({
    required this.hole,
    required this.scrim,
    required this.ring,
  });

  final Rect? hole;
  final Color scrim;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Path()..addRect(Offset.zero & size);
    final h = hole;
    if (h == null) {
      canvas.drawPath(all, Paint()..color = scrim);
      return;
    }
    final r = RRect.fromRectAndRadius(h, const Radius.circular(TfRadius.md));
    final cut = Path()..addRRect(r);
    canvas.drawPath(
      Path.combine(PathOperation.difference, all, cut),
      Paint()..color = scrim,
    );
    canvas.drawRRect(
      r,
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.scrim != scrim || old.ring != ring;
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.index,
    required this.total,
    required this.title,
    required this.body,
    required this.missing,
    required this.first,
    required this.last,
    required this.primaryFocus,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
  });

  final int index;
  final int total;
  final String title;
  final String body;
  final bool missing;
  final bool first;
  final bool last;
  final GlobalKey<TfButtonState> primaryFocus;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final secondary = text.bodyMedium?.copyWith(color: c.textSecondary);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.tourBubbleLabel,
      child: FocusTraversalGroup(
        child: Material(
          color: c.surfaceRaised,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TfRadius.md),
            side: BorderSide(color: c.borderStrong),
          ),
          // The words scroll when they do not fit (2x text on a phone); the
          // actions stay in view below them.
          child: Padding(
            padding: const EdgeInsets.all(TfSpacing.s4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.tourStepCount(index + 1, total),
                          key: const ValueKey('tour-count'),
                          style: secondary,
                        ),
                        const SizedBox(height: TfSpacing.s1),
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(title, style: text.titleMedium),
                        ),
                        const SizedBox(height: TfSpacing.s2),
                        Text(body, style: text.bodyMedium),
                        if (missing) ...[
                          const SizedBox(height: TfSpacing.s2),
                          Text(
                            l10n.tourNotOnScreen,
                            key: const ValueKey('tour-missing'),
                            style: secondary,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: TfSpacing.s3),
                Wrap(
                  spacing: TfSpacing.s2,
                  runSpacing: TfSpacing.s2,
                  children: [
                    IntrinsicWidth(
                      child: TfButton.primary(
                        key: primaryFocus,
                        label: last ? l10n.tourDone : l10n.tourNext,
                        onPressed: onNext,
                      ),
                    ),
                    if (!first)
                      IntrinsicWidth(
                        child: TfButton.secondary(
                          key: const ValueKey('tour-back'),
                          label: l10n.tourBack,
                          onPressed: onBack,
                        ),
                      ),
                    if (!last)
                      IntrinsicWidth(
                        child: TfButton.tertiary(
                          key: const ValueKey('tour-skip'),
                          label: l10n.tourSkip,
                          onPressed: onSkip,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
