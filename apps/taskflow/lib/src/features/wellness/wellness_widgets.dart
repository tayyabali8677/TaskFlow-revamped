/// Small widgets shared by the wellness screens: the card, the level
/// selector, the two charts and the per-card loading and error states.
///
/// `tf_ui` has no chart component (C-30 is not in the package), so the line
/// and bar charts are drawn here with a painter each. They are small on
/// purpose: a few days of one series, never a general charting library.
///
/// A chart is a picture. The screens that show one also show the same numbers
/// as text (an average, a count, a list of entries), and the chart carries one
/// spoken summary instead of its marks.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

/// A titled card on the page surface. Titles are Inter at label size, not the
/// page serif (docs/design/README.md).
class WellnessCard extends StatelessWidget {
  const WellnessCard({
    super.key,
    required this.title,
    required this.child,
    this.action,
    this.subtitle,
  });

  final String title;
  final String? subtitle;

  /// A quiet link or button beside the title, for example "Mood history".
  final Widget? action;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s3,
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
                if (action != null) action!,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: TfSpacing.s1),
              Text(
                subtitle!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: TfSpacing.s4),
            child,
          ],
        ),
      ),
    );
  }
}

/// The body of a card that reads [value]: a skeleton while it loads, its own
/// error with a retry when it fails (so one card failing never blanks the
/// others, SI S-40), and [data] otherwise.
class CardBody<T> extends StatelessWidget {
  const CardBody({
    super.key,
    required this.value,
    required this.name,
    required this.onRetry,
    required this.data,
  });

  final AsyncValue<T> value;

  /// What the card is called in its error ("Mood").
  final String name;
  final VoidCallback onRetry;
  final Widget Function(T data) data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return value.when(
      skipLoadingOnReload: true,
      loading: () => TfSkeleton(
        semanticLabel: l10n.commonLoading,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfSkeletonBlock(height: 56),
            SizedBox(height: TfSpacing.s3),
            TfSkeletonLines(lines: 3),
          ],
        ),
      ),
      error: (e, _) => TfErrorState.component(
        title: l10n.wellCardErrorTitle(name),
        message: l10n.wellCardError,
        retryLabel: l10n.wellRetry,
        onRetry: onRetry,
      ),
      data: data,
    );
  }
}

/// One choice of a [LevelSelector].
class LevelOption {
  const LevelOption({required this.value, required this.label, this.icon});

  final int value;
  final String label;
  final IconData? icon;
}

/// A single row of mutually exclusive levels (mood 1 to 5, sleep quality).
///
/// Every option shows its name or number as text, so the level is never carried
/// by a glyph or a colour alone. Tapping the selected option again clears it
/// when [onClear] is given. Tiles wrap onto more rows rather than overflow at
/// 360 px wide or large text, and stay at least 48 px tall.
class LevelSelector extends StatelessWidget {
  const LevelSelector({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    required this.semanticLabel,
    this.onClear,
    this.large = false,
  });

  final List<LevelOption> options;
  final int? selected;
  final ValueChanged<int>? onChanged;
  final VoidCallback? onClear;
  final String semanticLabel;

  /// Larger tiles for touch (Android).
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final minWidth = large ? 72.0 : 64.0;
    final minHeight = large ? 72.0 : 56.0;
    return Semantics(
      container: true,
      label: semanticLabel,
      child: Wrap(
        spacing: TfSpacing.s3,
        runSpacing: TfSpacing.s3,
        children: [
          for (final o in options)
            Semantics(
              container: true,
              excludeSemantics: true,
              inMutuallyExclusiveGroup: true,
              selected: o.value == selected,
              button: true,
              enabled: onChanged != null,
              label: o.label,
              onTap: onChanged == null ? null : () => _pick(o),
              child: TfInteractive(
                onActivate: onChanged == null ? null : () => _pick(o),
                builder: (context, state) {
                  final on = o.value == selected;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      color: on ? c.copperSubtle : c.surface,
                      border: Border.all(
                        color: on ? c.primary : c.borderInteractive,
                        width: on ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(TfRadius.md),
                      boxShadow: tfFocusRing(c, focused: state.focused),
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: minWidth,
                        minHeight: minHeight,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: TfSpacing.s3,
                          vertical: TfSpacing.s3,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (o.icon != null)
                              Icon(
                                o.icon,
                                size: TfIcons.feature,
                                color: on ? c.copperText : c.textSecondary,
                              ),
                            Text(
                              o.label,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: on ? c.copperText : c.textPrimary,
                                fontWeight: on ? FontWeight.w600 : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  void _pick(LevelOption o) {
    if (o.value == selected && onClear != null) {
      onClear!();
    } else {
      onChanged?.call(o.value);
    }
  }
}

/// A line chart of one value a day. [values] has one entry per day, oldest
/// first; null is a day with nothing logged and leaves a gap (never a zero).
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({
    super.key,
    required this.values,
    required this.min,
    required this.max,
    required this.semanticLabel,
    required this.minLabel,
    required this.maxLabel,
    required this.startLabel,
    required this.endLabel,
    this.color,
    this.height = 96,
  });

  final List<double?> values;
  final double min;
  final double max;
  final String semanticLabel;

  /// The axis labels at the bottom and top of the scale ("1", "5").
  final String minLabel;
  final String maxLabel;

  /// The dates under the first and last points.
  final String startLabel;
  final String endLabel;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final axis = theme.textTheme.labelSmall?.copyWith(color: c.textSecondary);
    // The plot is at least two axis labels tall, whatever the text scale.
    final labelsHeight =
        2 * MediaQuery.textScalerOf(context).scale(axis?.fontSize ?? 12) * 2.2;
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height < labelsHeight ? labelsHeight : height,
            child: Row(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(maxLabel, style: axis),
                    Text(minLabel, style: axis),
                  ],
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: CustomPaint(
                    painter: _LinePainter(
                      values: values,
                      min: min,
                      max: max,
                      line: color ?? c.copperFill,
                      grid: c.borderDivider,
                    ),
                    size: Size.infinite,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    startLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: axis,
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Flexible(
                  child: Text(
                    endLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: axis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.values,
    required this.min,
    required this.max,
    required this.line,
    required this.grid,
  });

  final List<double?> values;
  final double min;
  final double max;
  final Color line;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 6.0;
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    canvas.drawLine(const Offset(0, pad), Offset(size.width, pad), gridPaint);
    canvas.drawLine(
      Offset(0, size.height - pad),
      Offset(size.width, size.height - pad),
      gridPaint,
    );
    if (values.isEmpty || max <= min) return;
    final n = values.length;
    double x(int i) => n == 1 ? size.width / 2 : size.width * i / (n - 1);
    double y(double v) {
      final f = ((v - min) / (max - min)).clamp(0, 1).toDouble();
      return size.height - pad - f * (size.height - 2 * pad);
    }

    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final dot = Paint()..color = line;
    // Join only neighbouring logged days: a gap is a gap.
    Path? run;
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v == null) {
        if (run != null) canvas.drawPath(run, stroke);
        run = null;
        continue;
      }
      final p = Offset(x(i), y(v));
      if (run == null) {
        run = Path()..moveTo(p.dx, p.dy);
      } else {
        run.lineTo(p.dx, p.dy);
      }
      canvas.drawCircle(p, 3, dot);
    }
    if (run != null) canvas.drawPath(run, stroke);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values ||
      old.min != min ||
      old.max != max ||
      old.line != line ||
      old.grid != grid;
}

/// A bar chart of one value a day, oldest first. A day with nothing logged has
/// no bar; a logged zero has a short tick. [goal] draws a dashed line.
class DayBarsChart extends StatelessWidget {
  const DayBarsChart({
    super.key,
    required this.values,
    required this.max,
    required this.semanticLabel,
    required this.startLabel,
    required this.endLabel,
    this.goal,
    this.color,
    this.height = 96,
  });

  final List<double?> values;

  /// The value at the top of the chart.
  final double max;
  final double? goal;
  final String semanticLabel;
  final String startLabel;
  final String endLabel;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final axis = theme.textTheme.labelSmall?.copyWith(color: c.textSecondary);
    return Semantics(
      container: true,
      image: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: CustomPaint(
              painter: _BarsPainter(
                values: values,
                max: max,
                goal: goal,
                bar: color ?? c.infoFill,
                grid: c.borderDivider,
                goalLine: c.textSecondary,
              ),
              size: Size.infinite,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  startLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: axis,
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              Flexible(
                child: Text(
                  endLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: axis,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarsPainter extends CustomPainter {
  _BarsPainter({
    required this.values,
    required this.max,
    required this.goal,
    required this.bar,
    required this.grid,
    required this.goalLine,
  });

  final List<double?> values;
  final double max;
  final double? goal;
  final Color bar;
  final Color grid;
  final Color goalLine;

  @override
  void paint(Canvas canvas, Size size) {
    final base = size.height - 1;
    canvas.drawLine(
      Offset(0, base),
      Offset(size.width, base),
      Paint()
        ..color = grid
        ..strokeWidth = 1,
    );
    if (values.isEmpty || max <= 0) return;
    final n = values.length;
    final slot = size.width / n;
    final w = math.max(2.0, math.min(slot * 0.6, 28.0));
    final paint = Paint()..color = bar;
    for (var i = 0; i < n; i++) {
      final v = values[i];
      if (v == null) continue;
      final h = math.max(2.0, (v / max).clamp(0, 1).toDouble() * (base - 2));
      final left = slot * i + (slot - w) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, base - h, w, h),
          topLeft: const Radius.circular(2),
          topRight: const Radius.circular(2),
        ),
        paint,
      );
    }
    final g = goal;
    if (g != null && g > 0 && g <= max) {
      final y = base - (g / max) * (base - 2);
      final dash = Paint()
        ..color = goalLine
        ..strokeWidth = 1;
      for (var x = 0.0; x < size.width; x += 8) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + 4, size.width), y),
          dash,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.values != values ||
      old.max != max ||
      old.goal != goal ||
      old.bar != bar ||
      old.grid != grid ||
      old.goalLine != goalLine;
}

/// A figure with what it is, such as "4.2 of 5" over "Average". Quiet text;
/// no icon in a tinted circle (docs/design/README.md).
class StatText extends StatelessWidget {
  const StatText({super.key, required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: theme.textTheme.titleMedium),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
