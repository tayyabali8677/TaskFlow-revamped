/// The shared body of the morning and evening flows (S-05).
///
/// It owns what the two have in common: the draft that is stored as the
/// person goes (cursor and text), the one-time explainer, resuming on the
/// saved step, the finished summary, and the confirm-before-discard. What
/// differs, the steps themselves, is given by [MorningFlow] and
/// [EveningFlow].
///
/// Nothing is written until the person does something: opening a flow, even
/// reading it to the end, leaves no row. The first typed letter, picked task
/// or step change creates the draft; from then on every step change stores the
/// cursor, so a crash, back-navigation or switching flow resumes where they
/// stopped.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_reporter.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../review/draft_text_area.dart';
import 'ritual_actions.dart';
import 'ritual_providers.dart';
import 'ritual_summary.dart';
import 'step_scaffold.dart';

/// What a step builder is given.
class DailyStepContext {
  const DailyStepContext({
    required this.kind,
    required this.date,
    required this.row,
    required this.actions,
    required this.onError,
  });

  final String kind;
  final LocalDate date;

  /// The stored ritual, null until something was written.
  final RitualLogRow? row;
  final RitualActions actions;

  /// Reports a failed text save.
  final void Function(Object error, StackTrace stack) onError;

  /// A text field of the ritual that saves as it is typed. Key it by
  /// [fieldKey] so each field of each step is its own field.
  Widget textField({
    required String fieldKey,
    required String? stored,
    required String label,
    required String hint,
    required Future<void> Function(String text) save,
    int epoch = 0,
  }) =>
      DraftTextArea(
        key: ValueKey('ritual-field-$fieldKey'),
        stored: stored,
        epoch: epoch,
        label: label,
        hint: hint,
        onError: onError,
        save: save,
      );
}

class DailyStep {
  const DailyStep({
    required this.info,
    required this.build,
    this.skippable = true,
  });

  final RitualStepInfo info;
  final Widget Function(BuildContext context, DailyStepContext step) build;
  final bool skippable;
}

class DailyRitualFlow extends ConsumerStatefulWidget {
  const DailyRitualFlow({
    super.key,
    required this.kind,
    required this.date,
    required this.title,
    required this.subtitle,
    required this.explainerBody,
    required this.finishLabel,
    required this.steps,
    required this.summary,
  });

  /// `morning` or `evening`.
  final String kind;
  final LocalDate date;
  final String title;
  final String subtitle;

  /// The one-time "what is this for" text.
  final String explainerBody;

  /// The last step's button, "Begin my day".
  final String finishLabel;
  final List<DailyStep> steps;

  /// The finished view of what was written.
  final Widget Function(BuildContext context, RitualLogRow row) summary;

  @override
  ConsumerState<DailyRitualFlow> createState() => _DailyRitualFlowState();
}

class _DailyRitualFlowState extends ConsumerState<DailyRitualFlow> {
  late final RitualActions _actions = RitualActions(context, ref);
  int? _step;
  bool _editing = false;
  bool _explainerDismissed = false;
  bool _busy = false;

  ({String kind, LocalDate date}) get _key =>
      (kind: widget.kind, date: widget.date);

  void _report(Object e, StackTrace s) => ref
      .read(errorReporterProvider)
      .report(e, s, where: 'ritual.${widget.kind}.text');

  Future<void> _go(int to) async {
    final from = _step ?? 0;
    if (to < 0 || to >= widget.steps.length || to == from) return;
    setState(() => _step = to);
    // A failed cursor write puts the screen back, with the usual toast.
    await _actions.setStep(
      widget.kind,
      widget.date,
      to,
      revert: () {
        if (mounted) setState(() => _step = from);
      },
    );
  }

  Future<void> _finish() async {
    setState(() => _busy = true);
    final ok = await _actions.complete(widget.kind, widget.date);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _editing = false;
    });
  }

  Future<void> _startFlow() async {
    setState(() => _explainerDismissed = true);
    try {
      await markExplained(ref, widget.kind);
    } catch (e, s) {
      _report(e, s);
    }
  }

  Future<void> _discard() async {
    if (await _actions.discard(widget.kind, widget.date) && mounted) {
      setState(() {
        _step = 0;
        _editing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final row = ref.watch(ritualRowProvider(_key));
    // Watched from the start, so it is already known when a discard brings
    // the explainer's question back.
    final explained = ref.watch(ritualExplainedProvider(widget.kind));
    if (!row.hasValue) {
      if (row.hasError) {
        return TfErrorState.component(
          title: l10n.ritualLoadErrorTitle,
          message: l10n.ritualLoadErrorBody,
          retryLabel: l10n.ritualRetry,
          onRetry: () => ref.invalidate(ritualRowProvider(_key)),
        );
      }
      return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 3);
    }
    final r = row.requireValue;

    if (r != null && r.isComplete && !_editing) {
      return _Done(
        title: widget.title,
        summary: widget.summary(context, r),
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
      // A preference that cannot be read counts as seen: never block a flow
      // on an explainer.
      if (explained.value == false) {
        return _Explainer(
          title: widget.title,
          body: widget.explainerBody,
          onStart: () => unawaited(_startFlow()),
        );
      }
    }

    final last = widget.steps.length - 1;
    final step = _step ??= (r?.step ?? 0).clamp(0, last);
    final def = widget.steps[step];
    final stepContext = DailyStepContext(
      kind: widget.kind,
      date: widget.date,
      row: r,
      actions: _actions,
      onError: _report,
    );
    return RitualStepScaffold(
      title: widget.title,
      subtitle: widget.subtitle,
      steps: [for (final s in widget.steps) s.info],
      current: step,
      busy: _busy,
      onBack: step == 0 ? null : () => unawaited(_go(step - 1)),
      onNext: step == last
          ? () => unawaited(_finish())
          : () => unawaited(_go(step + 1)),
      nextLabel: step == last ? widget.finishLabel : l10n.ritualContinue,
      onSkip: step == last || !def.skippable
          ? null
          : () => unawaited(_go(step + 1)),
      onClose: () => goBackOr(context, const RitualRoute()),
      onDiscard: r == null ? null : () => unawaited(_discard()),
      child: KeyedSubtree(
        key: ValueKey('ritual-step-$step'),
        child: def.build(context, stepContext),
      ),
    );
  }
}

class _Explainer extends StatelessWidget {
  const _Explainer({
    required this.title,
    required this.body,
    required this.onStart,
  });

  final String title;
  final String body;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfEmptyState.firstUse(
      title: title,
      message: body,
      actionLabel: l10n.ritualExplainerStart,
      onAction: onStart,
    );
  }
}

class _Done extends StatelessWidget {
  const _Done({
    required this.title,
    required this.summary,
    required this.onEdit,
  });

  final String title;
  final Widget summary;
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
              child: Text(title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: TfSpacing.s1),
            Text(
              l10n.ritualDoneBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            summary,
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.secondary(
                label: l10n.ritualEdit,
                onPressed: onEdit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The finished view of a daily ritual: whatever was written, under the
/// labels of the flow that wrote it.
Widget dailySummary(
  BuildContext context,
  RitualLogRow row, {
  required String tasksLabel,
  required String winsLabel,
  required String intentionLabel,
  required String reflectionLabel,
}) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryTasks(label: tasksLabel, ids: row.taskIds),
        SummaryText(label: winsLabel, text: row.wins),
        SummaryText(label: intentionLabel, text: row.intention),
        SummaryText(label: reflectionLabel, text: row.reflection),
      ],
    );
