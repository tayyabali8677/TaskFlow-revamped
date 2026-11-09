/// The overlays of Sprints (S-30): the sprint form, the complete-sprint
/// dialog with its carryover choice, and the task picker.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/errors/error_reporter.dart';
import '../../di/p7_providers.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart';
import 'sprints_providers.dart';

// ─── Sprint form ──────────────────────────────────────────────────────────

const int sprintNameMax = 80;

Future<void> showSprintForm(BuildContext context, {SprintRow? sprint}) =>
    showTfDialog<void>(
      context,
      barrierLabel: context.l10n.sprintCancel,
      builder: (_) => TfDismissOnEscape(child: _SprintForm(sprint: sprint)),
    );

class _SprintForm extends ConsumerStatefulWidget {
  const _SprintForm({this.sprint});

  final SprintRow? sprint;

  @override
  ConsumerState<_SprintForm> createState() => _SprintFormState();
}

class _SprintFormState extends ConsumerState<_SprintForm> {
  late final _name = TextEditingController(text: widget.sprint?.name ?? '');
  late final _goal = TextEditingController(text: widget.sprint?.goal ?? '');
  late LocalDate? _start = widget.sprint?.startDate;
  late LocalDate? _end = widget.sprint?.endDate;
  String? _nameError;
  String? _dateError;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.sprint == null) {
      final today = ref.read(todayProvider);
      _start = today;
      _end = today.addDays(13);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _goal.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    String? nameError;
    String? dateError;
    if (name.isEmpty) {
      nameError = l10n.sprintErrorNameRequired;
    } else if (name.length > sprintNameMax) {
      nameError = l10n.sprintErrorNameTooLong(sprintNameMax);
    }
    if (_start == null || _end == null) {
      dateError = l10n.sprintErrorDatesRequired;
    } else if (_end!.isBefore(_start!)) {
      dateError = l10n.sprintErrorEndBeforeStart;
    }
    if (nameError != null || dateError != null) {
      setState(() {
        _nameError = nameError;
        _dateError = dateError;
      });
      return;
    }
    final repo = ref.read(sprintRepositoryProvider);
    final reporter = ref.read(errorReporterProvider);
    final goal = _goal.text.trim();
    setState(() {
      _busy = true;
      _failed = false;
      _nameError = null;
      _dateError = null;
    });
    try {
      final existing = widget.sprint;
      if (existing == null) {
        await repo.create(
          name: name,
          goal: goal.isEmpty ? null : goal,
          startDate: _start!,
          endDate: _end!,
        );
      } else {
        await repo.update(
          existing.id,
          name: Value(name),
          goal: Value(goal.isEmpty ? null : goal),
          startDate: Value(_start!),
          endDate: Value(_end!),
        );
      }
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error, stack) {
      reporter.report(error, stack, where: 'sprint.save');
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  Widget _date(String label, LocalDate? value, ValueChanged<LocalDate?> set) {
    final l10n = context.l10n;
    return TfFormField(
      label: label,
      reserveErrorSpace: false,
      child: TfDateField(
        value: toTfDate(value),
        displayText: value == null ? null : dateText(context, value),
        hintText: l10n.taskFormDateHint,
        semanticLabel: label,
        labels: datePickerLabels(context),
        today: tfToday(ref.read(todayProvider)),
        hasError: _dateError != null,
        reserveErrorSpace: false,
        onChanged: (d) => setState(() => set(fromTfDate(d))),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: widget.sprint == null ? l10n.sprintNewTitle : l10n.sprintEditTitle,
      busy: _busy,
      busyLabel: l10n.sprintSaving,
      errorText: _failed ? l10n.sprintSaveFailed : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfFormField(
            label: l10n.sprintNameLabel,
            errorText: _nameError,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _name,
              autofocus: true,
              hasError: _nameError != null,
              reserveErrorSpace: false,
              semanticLabel: l10n.sprintNameLabel,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          TfFormField(
            label: l10n.sprintGoalLabel,
            markerText: l10n.sprintOptional,
            reserveErrorSpace: false,
            child: TfTextField(
              controller: _goal,
              reserveErrorSpace: false,
              semanticLabel: l10n.sprintGoalLabel,
              onSubmitted: (_) => _save(),
            ),
          ),
          const SizedBox(height: TfSpacing.s4),
          _date(l10n.sprintStartLabel, _start, (d) => _start = d),
          const SizedBox(height: TfSpacing.s4),
          _date(l10n.sprintEndLabel, _end, (d) => _end = d),
          if (_dateError != null) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              _dateError!,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: TfColorSet.of(context).dangerText),
            ),
          ],
        ],
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.sprintCancel,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('sprint-save'),
          label: l10n.sprintSave,
          onPressed: _busy ? null : _save,
        ),
      ],
    );
  }
}

// ─── Complete a sprint ────────────────────────────────────────────────────

/// What the person chose in the complete dialog.
final class CompleteChoice {
  const CompleteChoice(this.carryover, this.targetSprintId);

  final Carryover carryover;
  final String? targetSprintId;
}

/// Asks what happens to [incomplete] unfinished tasks (or just confirms when
/// there are none). Null when cancelled. [planned] are the sprints tasks can
/// move to.
Future<CompleteChoice?> showCompleteSprintDialog(
  BuildContext context, {
  required SprintView sprint,
  required int incomplete,
  required List<SprintView> planned,
}) =>
    showTfDialog<CompleteChoice>(
      context,
      barrierLabel: context.l10n.sprintCancel,
      builder: (_) => TfDismissOnEscape(
        child: _CompleteDialog(
          sprint: sprint,
          incomplete: incomplete,
          planned: planned,
        ),
      ),
    );

class _CompleteDialog extends StatefulWidget {
  const _CompleteDialog({
    required this.sprint,
    required this.incomplete,
    required this.planned,
  });

  final SprintView sprint;
  final int incomplete;
  final List<SprintView> planned;

  @override
  State<_CompleteDialog> createState() => _CompleteDialogState();
}

class _CompleteDialogState extends State<_CompleteDialog> {
  late final String? _defaultNext = SprintRules.nextSprintId(
    widget.sprint.id,
    [for (final p in widget.planned) (p.id, p.row.startDate)],
  );
  late Carryover _choice =
      _defaultNext == null ? Carryover.backlog : Carryover.nextSprint;
  late String? _target = _defaultNext;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final n = widget.incomplete;
    final canNext = widget.planned.isNotEmpty;
    return TfDialog(
      title: l10n.sprintCompleteTitle(widget.sprint.row.name),
      message: n == 0
          ? l10n.sprintCompleteAllDone
          : l10n.sprintCompleteUnfinished(n),
      body: n == 0
          ? null
          : TfRadioGroup<Carryover>(
              groupValue: _choice,
              semanticLabel: l10n.sprintCarryLabel,
              spacing: TfSpacing.s2,
              onChanged: (v) => setState(() => _choice = v),
              children: [
                TfRadio<Carryover>(
                  value: Carryover.nextSprint,
                  label: l10n.sprintCarryNext,
                  enabled: canNext,
                  disabledReason: canNext ? null : l10n.sprintCarryNoNext,
                ),
                if (_choice == Carryover.nextSprint && canNext)
                  Padding(
                    padding:
                        const EdgeInsetsDirectional.only(start: TfSpacing.s6),
                    child: SizedBox(
                      width: 260,
                      child: TfSelect<String>(
                        key: const ValueKey('carry-target'),
                        semanticLabel: l10n.sprintCarryTarget,
                        sheetTitle: l10n.sprintCarryTarget,
                        emptyMessage: l10n.sprintNoneToPick,
                        value: _target,
                        options: [
                          for (final p in widget.planned)
                            TfSelectOption(value: p.id, label: p.row.name),
                        ],
                        onChanged: (v) => setState(() => _target = v),
                      ),
                    ),
                  ),
                TfRadio<Carryover>(
                  value: Carryover.backlog,
                  label: l10n.sprintCarryBacklog,
                ),
                TfRadio<Carryover>(
                  value: Carryover.leave,
                  label: l10n.sprintCarryLeave,
                ),
              ],
            ),
      actions: [
        TfButton.tertiary(
          label: l10n.sprintCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('sprint-complete-confirm'),
          label: l10n.sprintCompleteConfirm,
          onPressed: () => Navigator.of(context).pop(
            CompleteChoice(
              n == 0 ? Carryover.leave : _choice,
              _choice == Carryover.nextSprint ? _target : null,
            ),
          ),
        ),
      ],
    );
  }
}

// ─── Task picker ──────────────────────────────────────────────────────────

/// Lets the person tick backlog tasks; resolves with the chosen ids.
Future<Set<String>?> showSprintTaskPicker(BuildContext context) =>
    showTfDialog<Set<String>>(
      context,
      barrierLabel: context.l10n.sprintCancel,
      builder: (_) => const TfDismissOnEscape(child: _TaskPicker()),
    );

class _TaskPicker extends ConsumerStatefulWidget {
  const _TaskPicker();

  @override
  ConsumerState<_TaskPicker> createState() => _TaskPickerState();
}

class _TaskPickerState extends ConsumerState<_TaskPicker> {
  final Set<String> _chosen = {};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backlog = ref.watch(sprintBacklogProvider);
    return TfDialog(
      title: l10n.sprintPickTitle,
      message: l10n.sprintPickBody,
      body: SizedBox(
        height: 320,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TfSearchField(
              hintText: l10n.sprintPickSearch,
              semanticLabel: l10n.sprintPickSearch,
              clearLabel: l10n.sprintPickClear,
              onChanged: (v) => setState(() => _query = v),
              onCleared: () => setState(() => _query = ''),
            ),
            const SizedBox(height: TfSpacing.s2),
            Expanded(
              child: ErrorBoundary<List<TaskRow>>(
                value: backlog,
                level: ErrorBoundaryLevel.component,
                reportAs: 'SprintTaskPicker',
                onRetry: () => ref.invalidate(sprintBacklogProvider),
                loading: (_) => TfSkeletonList(
                  semanticLabel: l10n.commonLoading,
                  rows: 3,
                ),
                data: (context, rows) {
                  final q = _query.trim().toLowerCase();
                  final shown = [
                    for (final r in rows)
                      if (q.isEmpty || r.title.toLowerCase().contains(q)) r,
                  ];
                  if (rows.isEmpty) {
                    return Center(child: Text(l10n.sprintPickEmpty));
                  }
                  if (shown.isEmpty) {
                    return Center(child: Text(l10n.sprintPickNoMatch));
                  }
                  return ListView(
                    children: [
                      for (final r in shown)
                        TfCheckbox(
                          key: ValueKey('pick-${r.id}'),
                          value: _chosen.contains(r.id),
                          label: r.storyPoints == null
                              ? r.title
                              : l10n.sprintPickRow(r.title, r.storyPoints!),
                          onChanged: (v) => setState(
                            () => v == true
                                ? _chosen.add(r.id)
                                : _chosen.remove(r.id),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TfButton.tertiary(
          label: l10n.sprintCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          key: const ValueKey('sprint-pick-add'),
          label: l10n.sprintPickAdd(_chosen.length),
          onPressed: _chosen.isEmpty
              ? null
              : () => Navigator.of(context).pop({..._chosen}),
        ),
      ],
    );
  }
}
