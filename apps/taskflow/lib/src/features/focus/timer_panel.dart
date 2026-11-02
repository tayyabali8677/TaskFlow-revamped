/// The large timer of the Focus hub: the `TfTimerDisplay` fed by the
/// controller, its digits refreshed once a second.
///
/// Only this widget watches [focusNowProvider], so the second-by-second
/// rebuild stays inside the timer and nothing else on the screen repaints.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'focus_actions.dart';
import 'focus_controller.dart';
import 'focus_labels.dart';
import 'focus_model.dart';

class FocusTimerPanel extends ConsumerWidget {
  const FocusTimerPanel({
    super.key,
    required this.timer,
    required this.taskId,
    required this.taskTitle,
  });

  /// The timer to show.
  final FocusTimer timer;

  /// The task a new session would be for (idle only; a running session shows
  /// its own task).
  final String? taskId;
  final String? taskTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // Subscribing is what makes the ticker run; idle and paused never change.
    final now = ref.watch(focusNowProvider);
    final actions = FocusActions(context, ref);
    final status = timer.status;
    final cycle = focusCycleLine(l10n, timer);

    return Column(
      key: const ValueKey('focus-timer'),
      mainAxisSize: MainAxisSize.min,
      children: [
        TfTimerDisplay(
          state: timerStateOf(timer),
          digitsText: digitsOf(timer, now),
          phaseLabel: focusPhaseLabel(l10n, timer),
          semanticLabel: focusSemantics(l10n, timer),
          labels: focusTimerLabels(l10n, timer),
          progress: timer.isIdle ? null : _progress(timer, now),
          taskTitle: timer.isActive ? timer.taskTitle : taskTitle,
          announce: status == FocusStatus.overrun,
          onStart: () => actions.start(taskId: taskId, taskTitle: taskTitle),
          onPause: status == FocusStatus.running ? actions.pause : null,
          onResume: status == FocusStatus.paused ? actions.resume : null,
          onSkip: timer.isActive ? actions.skip : null,
          onStop: timer.isActive ? actions.stop : null,
        ),
        if (cycle != null) ...[
          const SizedBox(height: TfSpacing.s4),
          Text(
            cycle,
            key: const ValueKey('focus-cycle'),
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: TfColorSet.of(context).textSecondary),
          ),
        ],
      ],
    );
  }

  static double _progress(FocusTimer timer, int now) {
    if (timer.status == FocusStatus.overrun) return 1;
    final p = timer.progress(now);
    return p < 0 ? 0 : (p > 1 ? 1 : p);
  }
}
