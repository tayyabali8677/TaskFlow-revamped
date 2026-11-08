/// The frame of a ritual step (S-05): a pinned progress indicator, the step's
/// title and hint, the step's own content, and Back, Skip and Continue.
///
/// Desktop shows the steps as a numbered rail beside the content and moves
/// between steps with Alt+Left and Alt+Right (plain arrows belong to the text
/// fields); touch platforms show only the progress bar and swipe between
/// steps. Every route is also a button, so the keyboard and the screen reader
/// never need the gesture. The scaffold persists nothing: the flow owns the
/// cursor.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/shortcuts/shortcut_registry.dart';
import '../../core/errors/error_reporter.dart';
import '../../l10n/l10n.dart';

/// Width from which the step rail sits beside the content.
const double _railBreakpoint = 720;

/// Horizontal speed (logical px/s) of a swipe that changes step.
const double _swipeVelocity = 400;

/// One step as the rail and the progress indicator know it.
class RitualStepInfo {
  const RitualStepInfo({required this.title, required this.hint});

  final String title;
  final String hint;
}

class RitualStepScaffold extends StatelessWidget {
  const RitualStepScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.steps,
    required this.current,
    required this.child,
    required this.onBack,
    required this.onNext,
    required this.nextLabel,
    this.onSkip,
    this.onClose,
    this.onDiscard,
    this.busy = false,
  });

  final String title;
  final String subtitle;
  final List<RitualStepInfo> steps;

  /// Zero-based index of the step shown.
  final int current;
  final Widget child;

  /// Null on the first step.
  final VoidCallback? onBack;
  final VoidCallback? onNext;

  /// "Continue", or the last step's own verb ("Begin my day").
  final String nextLabel;

  /// Null when the step cannot be skipped.
  final VoidCallback? onSkip;

  /// "Save and close": leaves with everything kept.
  final VoidCallback? onClose;

  /// "Discard draft", with a confirmation owned by the caller.
  final VoidCallback? onDiscard;

  /// A write is running: the buttons wait.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final touch = tfIsTouchPlatform(context);
    final step = steps[current];
    final fraction = (current + 1) / steps.length;

    Widget body = LayoutBuilder(
      builder: (context, box) {
        final rail = !touch && box.maxWidth >= _railBreakpoint;
        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                step.title,
                key: const ValueKey('ritual-step-title'),
                style: theme.textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            Text(
              step.hint,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            child,
            const SizedBox(height: TfSpacing.s6),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (onBack != null)
                  TfButton.secondary(
                    label: l10n.ritualBack,
                    onPressed: busy ? null : onBack,
                  ),
                TfButton.primary(
                  label: nextLabel,
                  onPressed: busy ? null : onNext,
                ),
                if (onSkip != null)
                  TfButton.tertiary(
                    label: l10n.ritualSkip,
                    onPressed: busy ? null : onSkip,
                  ),
              ],
            ),
          ],
        );
        if (!rail) return content;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 220,
              child: _Rail(steps: steps, current: current),
            ),
            const SizedBox(width: TfSpacing.s6),
            Expanded(child: content),
          ],
        );
      },
    );

    // Swipe between steps on touch platforms.
    if (touch) {
      body = GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (busy) return;
          if (v <= -_swipeVelocity) {
            onNext?.call();
          } else if (v >= _swipeVelocity) {
            onBack?.call();
          }
        },
        child: body,
      );
    } else {
      body = CallbackShortcuts(
        bindings: {
          for (final a in AppShortcutRegistry.ritualStep.activators)
            a: () {
              if (busy) return;
              // Alt+Right goes on, Alt+Left goes back.
              if (a.trigger == LogicalKeyboardKey.arrowRight) {
                onNext?.call();
              } else {
                onBack?.call();
              }
            },
        },
        // The focus node makes the shortcuts work before anything is
        // focused; it is not a Tab stop.
        child: Focus(autofocus: true, skipTraversal: true, child: body),
      );
    }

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
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: TfSpacing.s4,
              runSpacing: TfSpacing.s2,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: TfSpacing.s2,
                  children: [
                    if (onClose != null)
                      TfButton.tertiary(
                        label: l10n.ritualClose,
                        onPressed: onClose,
                      ),
                    if (onDiscard != null)
                      TfButton.tertiary(
                        label: l10n.ritualDiscard,
                        onPressed: busy ? null : onDiscard,
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: TfSpacing.s4),
            _Progress(
              label: l10n.ritualStepOf(current + 1, steps.length),
              fraction: fraction,
            ),
            const SizedBox(height: TfSpacing.s5),
            body,
          ],
        ),
      ),
    );
  }
}

/// "Step 2 of 4" and a bar that fills as the steps go by.
class _Progress extends StatelessWidget {
  const _Progress({required this.label, required this.fraction});

  final String label;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      label: label,
      value: '${(fraction * 100).round()}%',
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              label,
              key: const ValueKey('ritual-progress-label'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s2),
            ClipRRect(
              borderRadius: BorderRadius.circular(TfRadius.sm),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    Positioned.fill(child: ColoredBox(color: c.borderDivider)),
                    FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: fraction.clamp(0, 1).toDouble(),
                      child: ColoredBox(
                        key: const ValueKey('ritual-progress-bar'),
                        color: c.copperFill,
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

class _Rail extends StatelessWidget {
  const _Rail({required this.steps, required this.current});

  final List<RitualStepInfo> steps;
  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: Row(
              key: ValueKey('ritual-rail-$i'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i == current ? c.copperFill : null,
                      border: Border.all(
                        color: i <= current ? c.copperFill : c.borderStrong,
                      ),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: i == current ? c.onCopper : c.textSecondary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Expanded(
                  child: Semantics(
                    container: true,
                    selected: i == current,
                    label: l10n.ritualRailStep(i + 1, steps[i].title),
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: i == current ? c.copperText : null,
                            ),
                          ),
                          Text(
                            steps[i].hint,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A step's data: a skeleton while it loads, [builder] when it arrives, and
/// on failure a calm note plus [fallback] (manual input), so a step whose data
/// cannot be read never blocks the flow (SI S-05 Error).
class StepData<T> extends ConsumerStatefulWidget {
  const StepData({
    super.key,
    required this.value,
    required this.builder,
    required this.fallback,
    required this.reportAs,
  });

  final AsyncValue<T> value;
  final Widget Function(BuildContext context, T data) builder;

  /// What to show instead when the data could not be loaded.
  final Widget fallback;
  final String reportAs;

  @override
  ConsumerState<StepData<T>> createState() => _StepDataState<T>();
}

class _StepDataState<T> extends ConsumerState<StepData<T>> {
  Object? _reported;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final v = widget.value;
    if (v.hasValue) {
      try {
        return widget.builder(context, v.requireValue);
      } catch (e, s) {
        _report(e, s);
        return _degraded(l10n);
      }
    }
    if (v.hasError) {
      _report(v.error!, v.stackTrace);
      return _degraded(l10n);
    }
    return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 2);
  }

  Widget _degraded(AppLocalizations l10n) => Column(
        key: const ValueKey('ritual-step-degraded'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.ritualStepDegraded,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: TfColorSet.of(context).textSecondary,
                ),
          ),
          const SizedBox(height: TfSpacing.s3),
          widget.fallback,
        ],
      );

  void _report(Object error, StackTrace? stack) {
    if (identical(_reported, error)) return;
    _reported = error;
    final reporter = ref.read(errorReporterProvider);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      reporter.report(error, stack, where: widget.reportAs);
    });
  }
}
