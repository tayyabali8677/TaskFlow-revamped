/// Timer display, C-73.
///
/// Variants: large (focus screen) and compact (floating widget). The
/// notification variant is drawn by the platform, not here. States: idle,
/// running work, running break, paused, completed, over-run and
/// state-recovered-after-restart.
///
/// Presentation only. The caller runs the timer (the domain state machine
/// derives the remaining time from an absolute end instant), formats the
/// digits and passes them in, with every label. Nothing here ticks: the digits
/// are plain text that the caller replaces once a second, without animation
/// (`docs/design/TOKENS.md` section 17, "Timer digits"), and the progress ring
/// is a value the caller supplies.
///
/// A state is never colour alone: each shows its own phase label and glyph.
/// Screen readers get one `semanticLabel` that the caller updates on state
/// changes, not every second; [announce] marks it a live region for the moment
/// a phase ends.
library;

import 'package:flutter/material.dart';

import '../theme/text_styles.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import 'button.dart';

enum TfTimerState {
  idle,
  runningWork,
  runningBreak,
  paused,
  completed,
  overRun,
  recovered,
}

enum TfTimerVariant { large, compact }

@immutable
final class TfTimerLabels {
  const TfTimerLabels({
    required this.start,
    required this.pause,
    required this.resume,
    required this.skip,
    required this.stop,
  });

  final String start;
  final String pause;
  final String resume;
  final String skip;
  final String stop;
}

final class TfTimerDisplay extends StatelessWidget {
  const TfTimerDisplay({
    required this.state,
    required this.digitsText,
    required this.phaseLabel,
    required this.semanticLabel,
    required this.labels,
    this.variant = TfTimerVariant.large,
    this.progress,
    this.taskTitle,
    this.note,
    this.onStart,
    this.onPause,
    this.onResume,
    this.onSkip,
    this.onStop,
    this.announce = false,
    super.key,
  }) : assert(progress == null || (progress >= 0 && progress <= 1));

  final TfTimerState state;

  /// "24:59", already formatted (with a leading "+" when over-run).
  final String digitsText;

  /// "Focus", "Short break", "Paused", "Time is up", ...
  final String phaseLabel;
  final String semanticLabel;
  final TfTimerLabels labels;
  final TfTimerVariant variant;

  /// Fraction of the phase done, 0 to 1; null hides the ring or bar.
  final double? progress;

  /// The task being worked on.
  final String? taskTitle;

  /// A line under the digits, for the recovered state ("Restored after the
  /// app was closed; 2 phases passed").
  final String? note;
  final VoidCallback? onStart;
  final VoidCallback? onPause;
  final VoidCallback? onResume;
  final VoidCallback? onSkip;
  final VoidCallback? onStop;
  final bool announce;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final tone = _tone(c);
    final large = variant == TfTimerVariant.large;
    final base = Theme.of(context).textTheme;
    // The numerals role (P12-T08): the palette's scoreboard face where it has
    // one (Etch), else its body face, always with tabular figures.
    final digitStyle = TfTextStyles.numerals(
      context,
      size: large ? 56 : 20,
      color: state == TfTimerState.idle ? c.textSecondary : c.textPrimary,
    ).copyWith(height: 1.1);

    final phase = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(_glyph, size: TfIcons.dense, color: tone),
        const SizedBox(width: TfSpacing.s2),
        Flexible(
          child: Text(
            phaseLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: base.labelLarge!.copyWith(color: tone),
          ),
        ),
      ],
    );

    final digits = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(digitsText, style: digitStyle, maxLines: 1, softWrap: false),
    );

    final actions = _actions(context);

    Widget info(List<Widget> children, {CrossAxisAlignment? align}) =>
        Semantics(
          container: true,
          liveRegion: announce,
          label: semanticLabel,
          excludeSemantics: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: align ?? CrossAxisAlignment.center,
            children: children,
          ),
        );

    if (large) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          info([
            phase,
            const SizedBox(height: TfSpacing.s4),
            _Ring(progress: progress, colors: c, tone: tone, child: digits),
            if (taskTitle != null) ...[
              const SizedBox(height: TfSpacing.s4),
              Text(
                taskTitle!,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: base.bodyLarge!.copyWith(height: 1.3),
              ),
            ],
            if (note != null) ...[
              const SizedBox(height: TfSpacing.s3),
              Text(note!, textAlign: TextAlign.center, style: base.bodySmall),
            ],
          ]),
          if (actions.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s5),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: actions,
            ),
          ],
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        info(
          [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      phase,
                      if (taskTitle != null)
                        Text(
                          taskTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: base.bodySmall,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                digits,
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: TfSpacing.s2),
              _Bar(progress: progress!, colors: c, tone: tone),
            ],
            if (note != null)
              Padding(
                padding: const EdgeInsets.only(top: TfSpacing.s2),
                child: Text(note!, style: base.bodySmall),
              ),
          ],
          align: CrossAxisAlignment.stretch,
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s3),
            child: Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: actions,
            ),
          ),
      ],
    );
  }

  IconData get _glyph => switch (state) {
        TfTimerState.idle => TfIcons.estimate,
        TfTimerState.runningWork => TfIcons.timerStart,
        TfTimerState.runningBreak => TfIcons.energy,
        TfTimerState.paused => TfIcons.timerPause,
        TfTimerState.completed => TfIcons.check,
        TfTimerState.overRun => TfIcons.overdue,
        TfTimerState.recovered => TfIcons.restore,
      };

  Color _tone(TfColorSet c) => switch (state) {
        TfTimerState.idle => c.textSecondary,
        TfTimerState.runningWork => c.primary,
        TfTimerState.runningBreak => c.successText,
        TfTimerState.paused => c.warningText,
        TfTimerState.completed => c.successText,
        TfTimerState.overRun => c.dangerText,
        TfTimerState.recovered => c.infoText,
      };

  List<Widget> _actions(BuildContext context) {
    final running = state == TfTimerState.runningWork ||
        state == TfTimerState.runningBreak ||
        state == TfTimerState.overRun;
    final large = variant == TfTimerVariant.large;
    Widget button(String label, VoidCallback? onPressed,
            {bool primary = false}) =>
        primary
            ? TfButton.primary(label: label, onPressed: onPressed)
            : TfButton.secondary(label: label, onPressed: onPressed);
    return [
      if ((state == TfTimerState.idle || state == TfTimerState.completed) &&
          onStart != null)
        button(labels.start, onStart, primary: true),
      if (running && onPause != null)
        button(labels.pause, onPause, primary: true),
      if ((state == TfTimerState.paused || state == TfTimerState.recovered) &&
          onResume != null)
        button(labels.resume, onResume, primary: true),
      if (large &&
          state != TfTimerState.idle &&
          state != TfTimerState.completed &&
          onSkip != null)
        button(labels.skip, onSkip),
      if (state != TfTimerState.idle &&
          state != TfTimerState.completed &&
          onStop != null)
        button(labels.stop, onStop),
    ];
  }
}

final class _Ring extends StatelessWidget {
  const _Ring({
    required this.progress,
    required this.colors,
    required this.tone,
    required this.child,
  });

  final double? progress;
  final TfColorSet colors;
  final Color tone;
  final Widget child;

  static const double size = 220;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: _RingPainter(
          progress: progress,
          track: colors.borderDivider,
          color: tone,
        ),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s6 + TfSpacing.s3),
          child: Center(child: child),
        ),
      ),
    );
  }
}

final class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.progress,
    required this.track,
    required this.color,
  });

  final double? progress;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, 0, 6.283185307179586, false, paint..color = track);
    if (progress != null && progress! > 0) {
      canvas.drawArc(
        arc,
        -1.5707963267948966,
        6.283185307179586 * progress!,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.track != track || old.color != color;
}

final class _Bar extends StatelessWidget {
  const _Bar({
    required this.progress,
    required this.colors,
    required this.tone,
  });

  final double progress;
  final TfColorSet colors;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: SizedBox(
        height: 4,
        child: Stack(
          children: [
            ColoredBox(
              color: colors.borderDivider,
              child: const SizedBox.expand(),
            ),
            FractionallySizedBox(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: progress,
              child: ColoredBox(color: tone, child: const SizedBox.expand()),
            ),
          ],
        ),
      ),
    );
  }
}
