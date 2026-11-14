/// Loading state, C-51, `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md` 4.2.
///
/// Skeletons that match the layout they stand in for (so nothing jumps when
/// content arrives), and a progress bar for work that has a count. There is
/// deliberately no full-screen spinner here, and no widget that renders a
/// value as `0` while it is still loading: [TfLoadingValue] shows a skeleton
/// until it has text.
///
/// Shimmer is a 1200ms linear loop (TOKENS 17.3) done as a quiet opacity
/// pulse, not a gradient sweep, and is a static block when the user asked for
/// reduced motion (17.5). A looping animation never "settles", so widget tests
/// pump fixed durations or pass `animate: false`.
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';

final class _PulseScope extends InheritedWidget {
  const _PulseScope({required this.pulse, required super.child});

  /// 0..1; null means draw static blocks.
  final Animation<double>? pulse;

  static Animation<double>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PulseScope>()?.pulse;

  @override
  bool updateShouldNotify(_PulseScope oldWidget) => pulse != oldWidget.pulse;
}

/// Marks a region as loading. Descendant [TfSkeletonBlock]s pulse together;
/// the region reads as one announcement, [semanticLabel], instead of a heap of
/// unlabelled boxes.
final class TfSkeleton extends StatefulWidget {
  const TfSkeleton({
    required this.semanticLabel,
    required this.child,
    this.animate = true,
    super.key,
  });

  /// Spoken instead of the placeholder shapes, for example "Loading tasks".
  final String semanticLabel;
  final Widget child;
  final bool animate;

  @override
  State<TfSkeleton> createState() => _TfSkeletonState();
}

final class _TfSkeletonState extends State<TfSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  bool _running = false;

  void _sync(bool shouldRun) {
    if (shouldRun == _running) return;
    _running = shouldRun;
    if (shouldRun) {
      _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = TfMotion.of(context).reduced;
    final run = widget.animate && !reduced;
    _sync(run);
    return Semantics(
      label: widget.semanticLabel,
      container: true,
      child: ExcludeSemantics(
        child: _PulseScope(
          pulse: run ? _controller : null,
          child: widget.child,
        ),
      ),
    );
  }
}

/// One placeholder shape.
final class TfSkeletonBlock extends StatelessWidget {
  const TfSkeletonBlock({
    this.width,
    this.height = TfSpacing.s5,
    this.radius = TfRadius.sm,
    this.circle = false,
    super.key,
  });

  /// Null fills the available width.
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final pulse = _PulseScope.of(context);
    final block = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
      child: SizedBox(width: width, height: height),
    );
    if (pulse == null) return block;
    return AnimatedBuilder(
      animation: pulse,
      builder: (context, child) {
        // Triangle wave 1.0 -> 0.5 -> 1.0, linear in time.
        final t = pulse.value;
        final wave = t < 0.5 ? t * 2 : (1 - t) * 2;
        return Opacity(opacity: 1 - 0.5 * wave, child: child);
      },
      child: block,
    );
  }
}

/// A paragraph of placeholder lines; the last one is shorter.
final class TfSkeletonLines extends StatelessWidget {
  const TfSkeletonLines({
    this.lines = 3,
    this.lineHeight = 12,
    this.lastLineFraction = 0.6,
    super.key,
  });

  final int lines;
  final double lineHeight;
  final double lastLineFraction;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < lines; i++) ...[
            if (i > 0) const SizedBox(height: TfSpacing.s3),
            i == lines - 1 && lines > 1
                ? FractionallySizedBox(
                    widthFactor: lastLineFraction,
                    child: TfSkeletonBlock(height: lineHeight),
                  )
                : TfSkeletonBlock(height: lineHeight),
          ],
        ],
      );
}

/// A list skeleton shaped like the task rows that replace it: a leading
/// checkbox-sized square, a title line and, with [twoLines], a shorter detail
/// line. Row height follows density (40/32 desktop, 48 Android) so the list
/// does not jump when real rows arrive.
final class TfSkeletonList extends StatelessWidget {
  const TfSkeletonList({
    required this.semanticLabel,
    this.rows = 6,
    this.twoLines = false,
    this.animate = true,
    super.key,
  });

  final String semanticLabel;
  final int rows;
  final bool twoLines;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final base = TfDensityScope.controlHeight(context);
    final rowHeight = twoLines ? base + TfSpacing.s6 : base;
    return TfSkeleton(
      semanticLabel: semanticLabel,
      animate: animate,
      // A skeleton in a short area (a big text scale, a split view) is cut off
      // at the bottom, never an overflow; it does not scroll.
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < rows; i++)
              SizedBox(
                height: rowHeight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s4),
                  child: Row(
                    children: [
                      const TfSkeletonBlock(width: 20, height: 20),
                      const SizedBox(width: TfSpacing.s4),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FractionallySizedBox(
                              widthFactor: i.isEven ? 0.62 : 0.48,
                              child: const TfSkeletonBlock(height: 12),
                            ),
                            if (twoLines) ...[
                              const SizedBox(height: TfSpacing.s3),
                              const FractionallySizedBox(
                                widthFactor: 0.3,
                                child: TfSkeletonBlock(height: 10),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A figure that is not known yet. Renders [text] once it exists and a
/// skeleton block of [placeholderWidth] until then, never `0`, so a count or
/// an amount still loading cannot be mistaken for a real zero.
final class TfLoadingValue extends StatelessWidget {
  const TfLoadingValue({
    required this.text,
    required this.loadingLabel,
    this.placeholderWidth = 40,
    this.style,
    super.key,
  });

  /// The formatted value, or null while loading.
  final String? text;

  /// Announced while loading.
  final String loadingLabel;
  final double placeholderWidth;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final value = text;
    if (value != null) return Text(value, style: style);
    return TfSkeleton(
      semanticLabel: loadingLabel,
      child: TfSkeletonBlock(width: placeholderWidth, height: 14),
    );
  }
}

/// A progress bar: determinate when [value] is 0..1, indeterminate when null.
/// 8px tall, `radius.sm`, quiet: copper fill on a subtle track. The label is
/// for assistive technology; show the count and percentage as text beside it.
final class TfProgressBar extends StatefulWidget {
  const TfProgressBar({required this.semanticLabel, this.value, super.key});

  final double? value;
  final String semanticLabel;

  @override
  State<TfProgressBar> createState() => _TfProgressBarState();
}

final class _TfProgressBarState extends State<TfProgressBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );
  bool _running = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final reduced = TfMotion.of(context).reduced;
    final value = widget.value?.clamp(0.0, 1.0);
    final run = value == null && !reduced;
    if (run != _running) {
      _running = run;
      if (run) {
        _controller.repeat();
      } else {
        _controller.stop();
      }
    }
    final percent = value == null ? null : '${(value * 100).round()}%';
    return Semantics(
      label: widget.semanticLabel,
      value: percent,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TfRadius.sm),
          child: SizedBox(
            height: TfSpacing.s3,
            child: DecoratedBox(
              decoration: BoxDecoration(color: c.surfaceSubtle),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final w = constraints.maxWidth;
                  if (value != null) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AnimatedContainer(
                        duration: TfMotion.of(context).base,
                        curve: TfMotion.of(context).standard,
                        width: w * value,
                        color: c.copperFill,
                      ),
                    );
                  }
                  final segment = w * 0.3;
                  if (!run) {
                    // Reduced motion: a static segment says "working" without
                    // moving.
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(width: segment, color: c.copperFill),
                    );
                  }
                  return AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) => Stack(
                      children: [
                        PositionedDirectional(
                          start: (w + segment) * _controller.value - segment,
                          width: segment,
                          top: 0,
                          bottom: 0,
                          child: ColoredBox(color: c.copperFill),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
