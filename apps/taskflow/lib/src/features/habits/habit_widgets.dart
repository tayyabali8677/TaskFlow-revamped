/// Small drawing widgets shared by the habits, challenge and routine screens:
/// the progress ring, the round check, and the day cell of a week strip.
///
/// State is never carried by colour alone: a done day has a check mark, a
/// skipped day a skip mark, a missed day a cross, so the strip reads the same
/// in greyscale and for colour-blind users (docs/design/TOKENS.md).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

/// A ring that fills clockwise from the top to [value] (0..1).
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 56,
    this.stroke = 6,
    this.color,
    this.child,
    this.semanticLabel,
  });

  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Widget? child;

  /// Spoken description; the ring is hidden from assistive technology when
  /// null (the number next to it says the same).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final ring = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(
          value: value.clamp(0, 1).toDouble(),
          stroke: stroke,
          track: c.borderDivider,
          fill: color ?? c.successFill,
        ),
        child: child == null ? null : Center(child: child),
      ),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: ring);
    return Semantics(label: semanticLabel, container: true, child: ring);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.stroke,
    required this.track,
    required this.fill,
  });

  final double value;
  final double stroke;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final inner = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(inner, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        inner,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.stroke != stroke ||
      old.track != track ||
      old.fill != fill;
}

/// The round tick that completes a habit or routine item for the day.
///
/// One control, one accessible name ([label]), a visible focus ring, Space and
/// Enter to toggle. [pending] dims it while the write runs.
class RoundCheck extends StatelessWidget {
  const RoundCheck({
    super.key,
    required this.checked,
    required this.onChanged,
    required this.label,
    this.pending = false,
    this.size = 28,
    this.color,
  });

  final bool checked;

  /// Null disables the check.
  final VoidCallback? onChanged;
  final String label;
  final bool pending;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final fill = color ?? c.successFill;
    return Semantics(
      container: true,
      excludeSemantics: true,
      checked: checked,
      enabled: onChanged != null,
      label: label,
      onTap: onChanged,
      child: TfInteractive(
        onActivate: onChanged,
        builder: (context, state) {
          return Opacity(
            opacity: pending ? 0.6 : 1,
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: checked ? fill : Colors.transparent,
                border: Border.all(
                  color: checked ? fill : c.borderStrong,
                  width: 2,
                ),
                boxShadow: tfFocusRing(c, focused: state.focused),
              ),
              child: checked
                  ? Icon(TfIcons.check, size: size * 0.64, color: c.onPrimary)
                  : null,
            ),
          );
        },
      ),
    );
  }
}

/// One day of a strip.
@immutable
class StripCell {
  const StripCell({
    required this.date,
    required this.state,
    required this.label,
    this.pending = false,
  });

  final LocalDate date;
  final HabitDayState state;

  /// The spoken name, for example "Mon 2 Nov, done".
  final String label;

  /// A write for this day is running.
  final bool pending;
}

/// A row of day cells, oldest first, today last. Tapping a cell calls
/// [onTap]. Only today's cell is a keyboard tab stop; the rest are reachable
/// by pointer, touch and assistive technology, and the row menu offers the
/// same action by keyboard (log or skip a day).
class DayStrip extends StatelessWidget {
  const DayStrip({
    super.key,
    required this.cells,
    required this.today,
    required this.onTap,
    this.cellSize = 24,
    this.spacing = 4,
    this.stretch = false,
  });

  final List<StripCell> cells;
  final LocalDate today;
  final ValueChanged<LocalDate>? onTap;
  final double cellSize;
  final double spacing;

  /// Share the width evenly (a phone row) instead of packing to the left.
  final bool stretch;

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final cell in cells)
        _DayDot(
          cell: cell,
          size: cellSize,
          fill: stretch,
          isToday: cell.date == today,
          onTap: onTap == null ? null : () => onTap!(cell.date),
        ),
    ];
    if (stretch) {
      return Row(children: [for (final c in children) Expanded(child: c)]);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: spacing),
          children[i],
        ],
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.cell,
    required this.size,
    required this.isToday,
    required this.onTap,
    required this.fill,
  });

  /// The cell takes its slot's full width and a 48 px height as its tap
  /// target (a phone row shares its width between the days).
  final bool fill;
  final StripCell cell;
  final double size;
  final bool isToday;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      enabled: onTap != null,
      label: cell.label,
      onTap: onTap,
      child: TfInteractive(
        onActivate: onTap,
        skipTraversal: !isToday,
        expandHitArea: !fill,
        builder: (context, state) {
          final (Color? fillColour, Color border, Widget? mark) =
              switch (cell.state) {
            HabitDayState.done => (
                c.successFill,
                c.successFill,
                Icon(TfIcons.check, size: size * 0.64, color: c.onPrimary),
              ),
            HabitDayState.skipped => (
                null,
                c.borderStrong,
                Icon(TfIcons.skip, size: size * 0.58, color: c.textSecondary),
              ),
            // A missed day is a quiet fact, not an alarm: a soft grey disc
            // with a muted cross. The red strip a habit started a few days
            // ago used to show (six days at once) was louder than the one
            // thing that needs action, today's circle. "At risk" and the
            // legend still use the danger colour.
            HabitDayState.missed => (
                c.surfaceSubtle,
                Colors.transparent,
                Icon(TfIcons.close, size: size * 0.52, color: c.textMuted),
              ),
            HabitDayState.notScheduled => (
                null,
                Colors.transparent,
                Container(
                  width: 4,
                  height: 4,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: c.textDisabled,
                  ),
                ),
              ),
            HabitDayState.future => (null, c.borderInteractive, null),
          };
          final dot = Opacity(
            opacity: cell.pending ? 0.6 : 1,
            child: Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: fillColour,
                border: Border.all(
                  color: isToday && cell.state == HabitDayState.future
                      ? c.primary
                      : border,
                  width: isToday ? 2 : 1.5,
                ),
                boxShadow: tfFocusRing(c, focused: state.focused),
              ),
              child: mark,
            ),
          );
          if (!fill) return dot;
          return SizedBox(height: 48, child: Center(child: dot));
        },
      ),
    );
  }
}
