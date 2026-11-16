/// The weekly ritual (S-05, five steps), which is the weekly review (S-31) as
/// a guided flow: summary, backlog review, reflect, next priorities, done.
///
/// Decision D-9: they are ONE thing persisted once. This flow reads and
/// writes the same `weekly_reviews` row as the review screen, through the same
/// sections, so a review begun here continues there and the other way round.
/// Every section is isolated: one that cannot load shows its own calm error
/// and the flow goes on, and the reflection can always be typed.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../core/feedback/write_failed.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../review/review_actions.dart';
import '../calendar/calendar_providers.dart' show weekStartProvider;
import '../review/review_providers.dart';
import '../review/review_sections.dart';
import 'ritual_providers.dart';
import 'ritual_summary.dart';
import 'ritual_widgets.dart';
import 'step_scaffold.dart';

const String weeklyKind = 'weekly';

class WeeklyFlow extends ConsumerStatefulWidget {
  const WeeklyFlow({super.key});

  @override
  ConsumerState<WeeklyFlow> createState() => _WeeklyFlowState();
}

class _WeeklyFlowState extends ConsumerState<WeeklyFlow> {
  late final ReviewActions _actions = ReviewActions(context, ref);
  int? _step;
  bool _editing = false;
  bool _explainerDismissed = false;
  bool _busy = false;
  int _epoch = 0;

  static const int _steps = 5;

  void _report(Object e, StackTrace s) =>
      ref.read(errorReporterProvider).report(e, s, where: 'ritual.weekly.text');

  Future<void> _go(LocalDate monday, int to) async {
    final from = _step ?? 0;
    if (to < 0 || to >= _steps || to == from) return;
    setState(() => _step = to);
    await runWrite(
      context,
      ref,
      where: 'ritual.weekly.step',
      revert: () {
        if (mounted) setState(() => _step = from);
      },
      write: () => _actions.saveStep(monday, to),
    );
  }

  Future<void> _finish(LocalDate monday) async {
    setState(() => _busy = true);
    final ok = await _actions.complete(monday);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _editing = false;
    });
  }

  Future<void> _startFlow() async {
    setState(() => _explainerDismissed = true);
    try {
      await markExplained(ref, weeklyKind);
    } catch (e, s) {
      _report(e, s);
    }
  }

  Future<void> _discard(LocalDate monday) async {
    if (await _actions.discard(monday) && mounted) {
      setState(() {
        _step = 0;
        _editing = false;
        _epoch++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final week = WeekRange.containing(
      today,
      weekStart: ref.watch(weekStartProvider),
    );
    final monday = week.key;
    final row = ref.watch(reviewRowProvider(monday));
    final explained = ref.watch(ritualExplainedProvider(weeklyKind));

    if (!row.hasValue) {
      if (row.hasError) {
        return TfErrorState.component(
          title: l10n.ritualLoadErrorTitle,
          message: l10n.ritualLoadErrorBody,
          retryLabel: l10n.ritualRetry,
          onRetry: () => ref.invalidate(reviewRowProvider(monday)),
        );
      }
      return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3);
    }
    final r = row.requireValue;

    if (r != null && r.isComplete && !_editing) {
      return _WeeklyDone(
        row: r,
        onEdit: () => setState(() {
          _editing = true;
          _step = 0;
        }),
      );
    }

    if (r == null && !_explainerDismissed) {
      if (explained.isLoading && !explained.hasValue) {
        return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3);
      }
      if (explained.value == false) {
        return TfEmptyState.firstUse(
          title: l10n.ritualWeeklyTitle,
          message: l10n.ritualWeeklyExplainer,
          actionLabel: l10n.ritualExplainerStart,
          onAction: () => unawaited(_startFlow()),
        );
      }
    }

    final step = _step ??= (r?.step ?? 0).clamp(0, _steps - 1);
    final infos = [
      RitualStepInfo(
        title: l10n.ritualWeeklyStep1,
        hint: l10n.ritualWeeklyStep1Hint,
      ),
      RitualStepInfo(
        title: l10n.ritualWeeklyStep2,
        hint: l10n.ritualWeeklyStep2Hint,
      ),
      RitualStepInfo(
        title: l10n.ritualWeeklyStep3,
        hint: l10n.ritualWeeklyStep3Hint,
      ),
      RitualStepInfo(
        title: l10n.ritualWeeklyStep4,
        hint: l10n.ritualWeeklyStep4Hint,
      ),
      RitualStepInfo(
        title: l10n.ritualWeeklyStep5,
        hint: l10n.ritualWeeklyStep5Hint,
      ),
    ];
    const gap = SizedBox(height: TfSpacing.s5);
    final Widget body = switch (step) {
      0 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WeekGlanceSection(week: week),
            gap,
            HabitsFocusSection(week: week),
            gap,
            WellnessSection(week: week),
          ],
        ),
      1 => GapsSection(week: week, today: today, actions: _actions),
      2 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WinsSection(week: week),
            gap,
            ReflectionSection(
              week: week,
              stored: r?.reflection,
              actions: _actions,
              epoch: _epoch,
              onError: _report,
            ),
          ],
        ),
      3 => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PrioritiesSection(
              week: week,
              stored: r?.nextPriorities ?? const [],
              actions: _actions,
            ),
            gap,
            GoalsSection(week: week),
          ],
        ),
      _ => _WeeklySummary(row: r),
    };
    return RitualStepScaffold(
      title: l10n.ritualWeeklyTitle,
      subtitle: l10n.ritualWeeklySubtitle,
      steps: infos,
      current: step,
      busy: _busy,
      onBack: step == 0 ? null : () => unawaited(_go(monday, step - 1)),
      onNext: step == _steps - 1
          ? () => unawaited(_finish(monday))
          : () => unawaited(_go(monday, step + 1)),
      nextLabel:
          step == _steps - 1 ? l10n.ritualWeeklyFinish : l10n.ritualContinue,
      onSkip:
          step == _steps - 1 ? null : () => unawaited(_go(monday, step + 1)),
      onClose: () => goBackOr(context, const RitualRoute()),
      onDiscard: r == null ? null : () => unawaited(_discard(monday)),
      child: KeyedSubtree(key: ValueKey('weekly-step-$step'), child: body),
    );
  }
}

/// What the review holds so far.
class _WeeklySummary extends StatelessWidget {
  const _WeeklySummary({required this.row});

  final WeeklyReviewRow? row;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final r = row;
    if (r == null) return RitualNote(l10n.ritualNothingYet);
    final carried = r.carriedOver.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryText(label: l10n.reviewReflectionTitle, text: r.reflection),
        SummaryText(
          label: l10n.reviewPrioritiesTitle,
          text: r.nextPriorities.join('\n'),
        ),
        if (carried > 0)
          SummaryText(
            label: l10n.ritualWeeklyCarried,
            text: l10n.ritualWeeklyCarriedCount(carried),
          ),
      ],
    );
  }
}

class _WeeklyDone extends StatelessWidget {
  const _WeeklyDone({required this.row, required this.onEdit});

  final WeeklyReviewRow row;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return DecoratedBox(
      key: const ValueKey('ritual-done'),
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
            Semantics(
              header: true,
              child: Text(
                l10n.ritualWeeklyTitle,
                style: theme.textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s1),
            Text(
              l10n.ritualWeeklyDoneBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            _WeeklySummary(row: row),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.secondary(label: l10n.ritualEdit, onPressed: onEdit),
                TfButton.tertiary(
                  label: l10n.ritualOpenReview,
                  onPressed: () => const WeeklyReviewRoute().go(context),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
