/// The morning ritual (S-05, four steps): yesterday's outcome, today's Top 3,
/// an intention, and Begin.
///
/// Each step reads its own data. A step whose data cannot be loaded says so
/// and offers manual input, so the flow never blocks. Typed text is saved as
/// it is typed; the Top 3 is a snapshot of task ids.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../review/task_set_picker.dart';
import 'daily_flow.dart';
import 'ritual_actions.dart';
import 'ritual_providers.dart';
import 'ritual_widgets.dart';
import 'step_scaffold.dart';

const String morningKind = 'morning';

class MorningFlow extends StatelessWidget {
  const MorningFlow({super.key, required this.date});

  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DailyRitualFlow(
      kind: morningKind,
      date: date,
      title: l10n.ritualMorningTitle,
      subtitle: l10n.ritualMorningSubtitle,
      explainerBody: l10n.ritualMorningExplainer,
      finishLabel: l10n.ritualMorningFinish,
      steps: [
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualMorningStep1,
            hint: l10n.ritualMorningStep1Hint,
          ),
          build: (context, s) => _YesterdayStep(step: s),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualMorningStep2,
            hint: l10n.ritualMorningStep2Hint,
          ),
          build: (context, s) => _TopThreeStep(step: s),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualMorningStep3,
            hint: l10n.ritualMorningStep3Hint,
          ),
          build: (context, s) => s.textField(
            fieldKey: 'morning-intention',
            stored: s.row?.intention,
            label: l10n.ritualIntentionLabel,
            hint: l10n.ritualIntentionHint,
            save: (t) => s.actions.saveText(
              s.kind,
              s.date,
              intention: Value(t),
            ),
          ),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualMorningStep4,
            hint: l10n.ritualMorningStep4Hint,
          ),
          skippable: false,
          build: (context, s) => _summaryOf(context, s.row),
        ),
      ],
      summary: _summaryOf,
    );
  }
}

Widget _summaryOf(BuildContext context, RitualLogRow? row) {
  final l10n = context.l10n;
  if (row == null) return RitualNote(l10n.ritualNothingYet);
  return dailySummary(
    context,
    row,
    tasksLabel: l10n.ritualMorningSummaryTasks,
    winsLabel: l10n.ritualMorningSummaryTyped,
    intentionLabel: l10n.ritualMorningSummaryIntention,
    reflectionLabel: l10n.ritualMorningSummaryYesterday,
  );
}

class _YesterdayStep extends ConsumerWidget {
  const _YesterdayStep({required this.step});

  final DailyStepContext step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepData<YesterdayOutcome>(
          value: ref.watch(yesterdayOutcomeProvider(step.date)),
          reportAs: 'ritual.morning.yesterday',
          fallback: const SizedBox.shrink(),
          builder: (context, y) {
            if (y.isEmpty) {
              return RitualNote(l10n.ritualYesterdayEmpty);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (y.completed.isNotEmpty) ...[
                  RitualLabel(l10n.ritualYesterdayDone(y.completed.length)),
                  TaskTitles(tasks: y.completed),
                  const SizedBox(height: TfSpacing.s4),
                ],
                if (y.unfinished.isNotEmpty) ...[
                  RitualLabel(l10n.ritualYesterdayOpen(y.unfinished.length)),
                  TaskTitles(tasks: y.unfinished),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: TfSpacing.s5),
        step.textField(
          fieldKey: 'morning-yesterday',
          stored: step.row?.reflection,
          label: l10n.ritualYesterdayNoteLabel,
          hint: l10n.ritualYesterdayNoteHint,
          save: (t) => step.actions.saveText(
            step.kind,
            step.date,
            reflection: Value(t),
          ),
        ),
      ],
    );
  }
}

class _TopThreeStep extends ConsumerWidget {
  const _TopThreeStep({required this.step});

  final DailyStepContext step;

  Future<void> _pick(
    BuildContext context,
    List<TaskRow> candidates,
    List<String> chosen,
  ) async {
    final ids = await pickTaskSet(
      context,
      tasks: candidates,
      selected: chosen.toSet(),
      max: topTaskLimit,
    );
    if (ids == null) return;
    await step.actions.saveTasks(step.kind, step.date, ids);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final chosen = step.row?.taskIds ?? const <String>[];
    // Read here, not inside the builder below: a ref may only be watched by
    // the widget that owns it while it builds.
    final selected =
        chosen.isEmpty ? null : ref.watch(tasksByIdsProvider(chosen.join(',')));
    final manual = step.textField(
      fieldKey: 'morning-typed',
      stored: step.row?.wins,
      label: l10n.ritualTypedTopLabel,
      hint: l10n.ritualTypedTopHint,
      save: (t) => step.actions.saveText(step.kind, step.date, wins: Value(t)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepData<List<TaskRow>>(
          value: ref.watch(topCandidatesProvider(step.date)),
          reportAs: 'ritual.morning.top',
          fallback: manual,
          builder: (context, candidates) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (chosen.isEmpty)
                  RitualNote(l10n.ritualTopEmpty,
                      key: const ValueKey('top-empty'))
                else if (selected != null && selected.hasValue)
                  Column(
                    key: const ValueKey('top-chosen'),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, t) in selected.requireValue.indexed)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: TfSpacing.s1),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 24,
                                child: Text(
                                  '${i + 1}',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  t.title,
                                  style: Theme.of(context).textTheme.bodyLarge,
                                ),
                              ),
                              TfIconButton(
                                icon: TfIcons.close,
                                semanticLabel: l10n.ritualTopRemove(t.title),
                                onPressed: () => unawaited(
                                  step.actions.saveTasks(
                                    step.kind,
                                    step.date,
                                    [
                                      for (final id in chosen)
                                        if (id != t.id) id,
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  )
                else
                  TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 1),
                const SizedBox(height: TfSpacing.s3),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TfButton.secondary(
                    label: l10n.ritualTopPick,
                    disabledReason:
                        candidates.isEmpty ? l10n.ritualTopNoCandidates : null,
                    onPressed: candidates.isEmpty
                        ? null
                        : () => unawaited(_pick(context, candidates, chosen)),
                  ),
                ),
                if (candidates.isEmpty) ...[
                  const SizedBox(height: TfSpacing.s4),
                  RitualNote(l10n.ritualTopNoCandidates),
                  const SizedBox(height: TfSpacing.s3),
                  manual,
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}
