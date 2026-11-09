/// The floating focus widget (S-47): a small timer bar that shows on every
/// screen while a session exists, with pause or resume, stop, and a tap that
/// opens the Focus hub.
///
/// It is part of the shell, not an overlay route: each shell places it in the
/// column it already lays out, so it can never cover a primary action or the
/// bottom navigation, whatever the window size.
///
///  * Android: directly above the bottom navigation, inside the Scaffold's
///    bottom bar. The add button floats above the whole bottom bar, so the bar,
///    the navigation and the add button cannot overlap (the old app needed a
///    fix commit for exactly this collision).
///  * Desktop: along the bottom edge of the content area, under the page.
///
/// Hidden when no session exists, and on the hub itself (which already shows
/// the large timer and the same controls). While a long absence waits for the
/// person's decision it shows a "review" line instead of a time, never a
/// wrong one; a restored session says so under its phase.
///
/// Deviation from the plan: desktop is a full-width bar, not a draggable,
/// collapsible panel with a remembered position. An in-flow bar cannot cover
/// anything, which was the panel's requirement.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../features/focus/focus_actions.dart';
import '../features/focus/focus_controller.dart';
import '../features/focus/focus_labels.dart';
import '../features/focus/focus_model.dart';
import '../l10n/l10n.dart';
import '../router/app_routes.dart';

/// Whether [path] is the Focus hub itself (not its history).
bool isFocusHubPath(String path) => path == focusPath || path == '$focusPath/';

class FocusMiniBar extends ConsumerStatefulWidget {
  const FocusMiniBar({super.key, this.hidden = false});

  /// True where the bar would repeat the screen (the Focus hub).
  final bool hidden;

  @override
  ConsumerState<FocusMiniBar> createState() => _FocusMiniBarState();
}

class _FocusMiniBarState extends ConsumerState<FocusMiniBar>
    with WidgetsBindingObserver {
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
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Timers may have been held back while the app was in the background:
    // look at the stored timer again, as at launch.
    if (state == AppLifecycleState.resumed &&
        ref.read(focusControllerProvider).value != null) {
      ref.read(focusControllerProvider.notifier).resync().ignore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(focusControllerProvider).value;
    if (state == null || widget.hidden) return const SizedBox.shrink();
    if (!state.needsReview && !state.isActive) return const SizedBox.shrink();
    return _Bar(state: state);
  }
}

class _Bar extends ConsumerWidget {
  const _Bar({required this.state});

  final FocusState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    final timer = state.timer;
    final review = state.needsReview;
    final actions = FocusActions(context, ref);

    final tone = review ? c.infoText : _tone(c, timerStateOf(timer));
    final title = review ? l10n.fminiReview : focusPhaseLabel(l10n, timer);
    final subtitle = review
        ? null
        : state.recovery != null
            ? l10n.fminiRestored
            : timer.taskTitle;

    final info = Semantics(
      container: true,
      button: true,
      label: review
          ? '${l10n.fminiOpen}, $title'
          : '${l10n.fminiOpen}, ${focusSemantics(l10n, timer)}',
      excludeSemantics: true,
      child: InkWell(
        key: const ValueKey('focus-mini-open'),
        onTap: () => const FocusRoute().go(context),
        borderRadius: BorderRadius.circular(TfRadius.md),
        focusColor: c.surfaceSubtle,
        hoverColor: c.surfaceSubtle.withValues(alpha: 0.6),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s2,
            vertical: TfSpacing.s2,
          ),
          child: Row(
            children: [
              Icon(_glyph(review, timerStateOf(timer)),
                  size: TfIcons.dense, color: tone),
              const SizedBox(width: TfSpacing.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(color: tone),
                    ),
                    if (subtitle != null && subtitle.trim().isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: c.textSecondary),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final digits = review ? null : const _MiniDigits();

    final controls = review
        ? const <Widget>[]
        : [
            if (timer.status == FocusStatus.running)
              TfIconButton(
                key: const ValueKey('focus-mini-pause'),
                icon: TfIcons.timerPause,
                semanticLabel: l10n.fminiPause,
                tooltip: l10n.fminiPause,
                onPressed: actions.pause,
              ),
            if (timer.status == FocusStatus.paused)
              TfIconButton(
                key: const ValueKey('focus-mini-resume'),
                icon: TfIcons.timerStart,
                semanticLabel: l10n.fminiResume,
                tooltip: l10n.fminiResume,
                onPressed: actions.resume,
              ),
            if (timer.status == FocusStatus.overrun)
              TfIconButton(
                key: const ValueKey('focus-mini-next'),
                icon: TfIcons.skip,
                semanticLabel: l10n.fminiNext,
                tooltip: l10n.fminiNext,
                onPressed: actions.skip,
              ),
            TfIconButton(
              key: const ValueKey('focus-mini-stop'),
              icon: TfIcons.timerStop,
              semanticLabel: l10n.fminiStop,
              tooltip: l10n.fminiStop,
              onPressed: actions.stop,
            ),
          ];

    // At large text the one row would squeeze the name to nothing: put the
    // digits and the controls on a second row instead.
    final stacked = MediaQuery.textScalerOf(context).scale(14) >= 14 * 1.5;

    return Semantics(
      container: true,
      label: l10n.fminiRegion,
      child: DecoratedBox(
        key: const ValueKey('focus-mini'),
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(top: BorderSide(color: c.borderDivider)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s1,
          ),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    info,
                    Row(
                      children: [
                        if (digits != null)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: TfSpacing.s2),
                            child: digits,
                          ),
                        const Spacer(),
                        ...controls,
                      ],
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: info),
                    if (digits != null) ...[
                      const SizedBox(width: TfSpacing.s3),
                      digits,
                    ],
                    const SizedBox(width: TfSpacing.s2),
                    ...controls,
                  ],
                ),
        ),
      ),
    );
  }

  static Color _tone(TfColorSet c, TfTimerState state) => switch (state) {
        TfTimerState.runningWork => c.primary,
        TfTimerState.runningBreak => c.successText,
        TfTimerState.paused => c.warningText,
        TfTimerState.overRun => c.dangerText,
        _ => c.textSecondary,
      };

  static IconData _glyph(bool review, TfTimerState state) {
    if (review) return TfIcons.restore;
    return switch (state) {
      TfTimerState.runningWork => TfIcons.timerStart,
      TfTimerState.runningBreak => TfIcons.energy,
      TfTimerState.paused => TfIcons.timerPause,
      TfTimerState.overRun => TfIcons.overdue,
      _ => TfIcons.estimate,
    };
  }
}

/// The digits, rebuilt once a second on their own so the rest of the bar does
/// not repaint.
class _MiniDigits extends ConsumerWidget {
  const _MiniDigits();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(
      focusControllerProvider.select((s) => s.value?.timer),
    );
    if (timer == null) return const SizedBox.shrink();
    final now = ref.watch(focusNowProvider);
    final c = TfColorSet.of(context);
    final base = Theme.of(context).textTheme;
    return Text(
      digitsOf(timer, now),
      key: const ValueKey('focus-mini-digits'),
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: base.labelSmall?.fontFamily,
        fontSize: 20,
        height: 1.1,
        fontWeight: FontWeight.w500,
        color: c.textPrimary,
        fontFeatures: const [FontFeature.tabularFigures()],
        fontVariations: const [FontVariation.weight(500)],
      ),
    );
  }
}
