/// The focus timer card (P12-T01, P12-T08): the running session as a ring
/// with its digits in the palette's numerals face, Start, Pause or Resume,
/// and today's focus total. It drives the same controller as the Focus
/// screen, so a session started here is the session there.
///
/// Only the digits watch the second ticker, and only while a session runs.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show focusPath;
import '../../focus/focus_actions.dart';
import '../../focus/focus_controller.dart';
import '../../focus/focus_labels.dart';
import '../../focus/focus_model.dart';
import '../../focus/focus_stats_providers.dart';
import 'panel_frame.dart';

class FocusTimerPanel extends ConsumerWidget {
  const FocusTimerPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return TodayPanelFrame(
      key: const ValueKey('today-focus'),
      title: l10n.tdashFocusTitle,
      linkLabel:
          l10n.tdashOpenNamed(destinationLabel(context, TfDestination.focus)),
      linkPath: focusPath,
      child: ErrorBoundary<FocusState>(
        value: ref.watch(focusControllerProvider),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayFocus',
        onRetry: () => ref.invalidate(focusControllerProvider),
        loading: (_) => const PanelLoading(),
        data: (context, state) => _Body(timer: state.timer),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.timer});

  final FocusTimer timer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final actions = FocusActions(context, ref);
    final labels = focusTimerLabels(l10n, timer);
    final status = timer.status;
    final Widget button = switch (status) {
      FocusStatus.running => TfButton.secondary(
          key: const ValueKey('today-focus-pause'),
          label: labels.pause,
          onPressed: actions.pause,
        ),
      FocusStatus.paused => TfButton.primary(
          key: const ValueKey('today-focus-resume'),
          label: labels.resume,
          onPressed: actions.resume,
        ),
      _ => TfButton.primary(
          key: const ValueKey('today-focus-start'),
          label: labels.start,
          onPressed: () => actions.start(),
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          container: true,
          liveRegion: false,
          label: focusSemantics(l10n, timer),
          child: ExcludeSemantics(
            child: status == FocusStatus.running
                ? _TickingRing(timer: timer)
                : _Ring(timer: timer, now: timer.lastSeenMs),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        IntrinsicWidth(child: button),
        const SizedBox(height: TfSpacing.s3),
        const _TodayTotal(),
      ],
    );
  }
}

/// Watches the ticker: rebuilt once a second while running.
class _TickingRing extends ConsumerWidget {
  const _TickingRing({required this.timer});

  final FocusTimer timer;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _Ring(timer: timer, now: ref.watch(focusNowProvider));
}

class _Ring extends StatelessWidget {
  const _Ring({required this.timer, required this.now});

  final FocusTimer timer;
  final int now;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    final progress = timer.isIdle
        ? 0.0
        : (timer.status == FocusStatus.overrun
            ? 1.0
            : timer.progress(now).clamp(0.0, 1.0));
    const size = 128.0;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size.square(size),
            painter: SegmentedRingPainter(
              segments: 1,
              filled: progress,
              strokeWidth: 8,
              doneColor: c.copperFill,
              todoColor: c.borderDivider,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Timer digits read left to right in every language.
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      digitsOf(timer, now),
                      key: const ValueKey('today-focus-digits'),
                      style: TfTextStyles.numerals(
                        context,
                        size: 30,
                        color: timer.isIdle ? c.textSecondary : c.textPrimary,
                      ).copyWith(height: 1.1),
                    ),
                  ),
                  Text(
                    focusPhaseLabel(l10n, timer),
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: c.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayTotal extends ConsumerWidget {
  const _TodayTotal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seconds = ref.watch(focusTodayTotalsProvider).value?.workSeconds;
    if (seconds == null) return const SizedBox.shrink();
    final minutes = seconds ~/ 60;
    final l10n = context.l10n;
    return Text(
      '${TfFormatScope.of(context).formatInt(minutes)} '
      '${l10n.dashwFocusMinutes(minutes)}',
      textAlign: TextAlign.center,
      style: Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: TfColorSet.of(context).textSecondary),
    );
  }
}
