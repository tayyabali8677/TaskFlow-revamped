/// The evening ritual (S-05, four steps): wins, unfinished items, a
/// reflection, and Done.
///
/// Unfinished tasks can be moved to tomorrow from the second step, with a
/// guarded Undo. A step whose tasks cannot be loaded says so and offers manual
/// input, so the flow never blocks.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'daily_flow.dart';
import 'ritual_providers.dart';
import 'ritual_widgets.dart';
import 'step_scaffold.dart';

const String eveningKind = 'evening';

class EveningFlow extends StatelessWidget {
  const EveningFlow({super.key, required this.date});

  final LocalDate date;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DailyRitualFlow(
      kind: eveningKind,
      date: date,
      title: l10n.ritualEveningTitle,
      subtitle: l10n.ritualEveningSubtitle,
      explainerBody: l10n.ritualEveningExplainer,
      finishLabel: l10n.ritualEveningFinish,
      steps: [
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualEveningStep1,
            hint: l10n.ritualEveningStep1Hint,
          ),
          build: (context, s) => _WinsStep(step: s),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualEveningStep2,
            hint: l10n.ritualEveningStep2Hint,
          ),
          build: (context, s) => _UnfinishedStep(step: s),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualEveningStep3,
            hint: l10n.ritualEveningStep3Hint,
          ),
          build: (context, s) => s.textField(
            fieldKey: 'evening-reflection',
            stored: s.row?.reflection,
            label: l10n.ritualReflectionLabel,
            hint: l10n.ritualReflectionHint,
            save: (t) => s.actions.saveText(
              s.kind,
              s.date,
              reflection: Value(t),
            ),
          ),
        ),
        DailyStep(
          info: RitualStepInfo(
            title: l10n.ritualEveningStep4,
            hint: l10n.ritualEveningStep4Hint,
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
    tasksLabel: l10n.ritualEveningSummaryMoved,
    winsLabel: l10n.ritualEveningSummaryWins,
    intentionLabel: l10n.ritualEveningSummaryLeftOver,
    reflectionLabel: l10n.ritualEveningSummaryReflection,
  );
}

class _WinsStep extends ConsumerWidget {
  const _WinsStep({required this.step});

  final DailyStepContext step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepData<List<TaskRow>>(
          value: ref.watch(completedTodayProvider(step.date)),
          reportAs: 'ritual.evening.wins',
          fallback: const SizedBox.shrink(),
          builder: (context, done) {
            if (done.isEmpty) return RitualNote(l10n.ritualWinsEmpty);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RitualLabel(l10n.ritualWinsDone(done.length)),
                TaskTitles(tasks: done),
              ],
            );
          },
        ),
        const SizedBox(height: TfSpacing.s5),
        step.textField(
          fieldKey: 'evening-wins',
          stored: step.row?.wins,
          label: l10n.ritualWinsLabel,
          hint: l10n.ritualWinsHint,
          save: (t) =>
              step.actions.saveText(step.kind, step.date, wins: Value(t)),
        ),
      ],
    );
  }
}

class _UnfinishedStep extends ConsumerStatefulWidget {
  const _UnfinishedStep({required this.step});

  final DailyStepContext step;

  @override
  ConsumerState<_UnfinishedStep> createState() => _UnfinishedStepState();
}

class _UnfinishedStepState extends ConsumerState<_UnfinishedStep> {
  final Set<String> _chosen = {};
  bool _busy = false;

  DailyStepContext get _s => widget.step;

  Future<void> _move(List<TaskRow> open) async {
    final picked = [
      for (final t in open)
        if (_chosen.contains(t.id)) t,
    ];
    if (picked.isEmpty || _busy) return;
    setState(() => _busy = true);
    final ok = await _s.actions.moveToTomorrow(
      _s.kind,
      _s.date,
      picked,
      _s.date.addDays(1),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (ok) _chosen.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final moved = _s.row?.taskIds.length ?? 0;
    final manual = _s.textField(
      fieldKey: 'evening-left-over',
      stored: _s.row?.intention,
      label: l10n.ritualLeftOverLabel,
      hint: l10n.ritualLeftOverHint,
      save: (t) => _s.actions.saveText(_s.kind, _s.date, intention: Value(t)),
    );
    return StepData<List<TaskRow>>(
      value: ref.watch(unfinishedTodayProvider(_s.date)),
      reportAs: 'ritual.evening.unfinished',
      fallback: manual,
      builder: (context, open) {
        final ids = {for (final t in open) t.id};
        final chosen = _chosen.intersection(ids);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (moved > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: TfSpacing.s3),
                child: RitualNote(l10n.ritualMovedCount(moved)),
              ),
            if (open.isEmpty)
              RitualNote(
                l10n.ritualUnfinishedEmpty,
                key: const ValueKey('unfinished-empty'),
              )
            else ...[
              TfCheckbox(
                value: chosen.length == ids.length,
                label: l10n.ritualSelectAll,
                onChanged: (v) => setState(() {
                  _chosen
                    ..clear()
                    ..addAll(v == true ? ids : const <String>{});
                }),
              ),
              for (final t in open)
                TfCheckbox(
                  key: ValueKey('unfinished-${t.id}'),
                  value: chosen.contains(t.id),
                  label: t.title,
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _chosen.add(t.id);
                    } else {
                      _chosen.remove(t.id);
                    }
                  }),
                ),
              const SizedBox(height: TfSpacing.s4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.secondary(
                  label: l10n.ritualMoveAction(chosen.length),
                  disabledReason:
                      chosen.isEmpty || _busy ? l10n.ritualMoveDisabled : null,
                  onPressed: chosen.isEmpty || _busy
                      ? null
                      : () => unawaited(_move(open)),
                ),
              ),
            ],
            const SizedBox(height: TfSpacing.s5),
            manual,
          ],
        );
      },
    );
  }
}
