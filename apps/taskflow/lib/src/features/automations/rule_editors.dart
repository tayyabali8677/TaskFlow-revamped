/// The three editors of the rule builder (S-80): trigger, conditions, actions.
///
/// Each editor works on plain tf_domain values and reports the new value
/// through a callback; the builder owns the draft. Nothing here touches a
/// repository. An option that cannot work (moving to a section in a version
/// with no sections, a task action under a time of day) is listed but
/// disabled with the reason, never hidden and never accepted.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../tasks/form/form_labels.dart'
    show
        datePickerLabels,
        dateText,
        fromTfDate,
        tfToday,
        timePickerLabels,
        toTfDate,
        uses24Hour;
import '../tasks/form/form_providers.dart' show formProjectsProvider;
import '../tasks/task_pickers.dart' show priorityName, statusName;
import 'automation_labels.dart';

/// The condition fields the builder offers. Section and assignee conditions
/// can exist on a rule made elsewhere; the builder shows and keeps them but
/// does not offer to make new ones (this version has no sections, and the
/// assignee is an id the builder has no picker for).
const List<ConditionField> offeredConditionFields = [
  ConditionField.priority,
  ConditionField.status,
  ConditionField.project,
  ConditionField.category,
  ConditionField.tags,
  ConditionField.dueDate,
];

/// A trigger of [kind] with sensible defaults.
AutomationTrigger defaultTrigger(TriggerKind kind) => switch (kind) {
      TriggerKind.statusChanged => const StatusChangedTrigger(
          to: TaskStatus.completed,
        ),
      TriggerKind.dueDateReached => const DueDateReachedTrigger(),
      TriggerKind.daysBeforeDue => const DaysBeforeDueTrigger(days: 1),
      TriggerKind.timeOfDay => const TimeOfDayTrigger(minuteOfDay: 9 * 60),
      TriggerKind.taskCompleted => const TaskCompletedTrigger(),
      TriggerKind.taskCreated => const TaskCreatedTrigger(),
    };

AutomationAction defaultAction(ActionKind kind) => switch (kind) {
      ActionKind.changePriority => const ChangePriorityAction(Priority.high),
      ActionKind.changeStatus =>
        const ChangeStatusAction(TaskStatus.inProgress),
      ActionKind.addTag => const AddTagAction(''),
      ActionKind.sendNotification => const SendNotificationAction(''),
      ActionKind.createTask => const CreateTaskAction(title: ''),
      ActionKind.moveToSection => const MoveToSectionAction(''),
      ActionKind.archiveTask => const ArchiveTaskAction(),
    };

AutomationCondition defaultCondition(ConditionField field) {
  final op = allowedOps[field]!.first;
  final value = switch (field) {
    ConditionField.priority => Priority.high.dbValue,
    ConditionField.status => TaskStatus.inProgress.dbValue,
    ConditionField.dueDate => 'today',
    _ => '',
  };
  return AutomationCondition(field: field, op: op, value: value);
}

// ── shared bits ─────────────────────────────────────────────────────────────

class _Labelled extends StatelessWidget {
  const _Labelled({required this.label, required this.child, this.help});

  final String label;
  final String? help;
  final Widget child;

  @override
  Widget build(BuildContext context) => TfFormField(
        label: label,
        helpText: help,
        reserveErrorSpace: false,
        child: child,
      );
}

/// A text box whose controller follows the value it is given, so a parent
/// that rewrites the draft does not leave stale text behind.
class _TextBox extends StatefulWidget {
  const _TextBox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.hint,
    this.number = false,
    this.maxLength,
    this.error,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String label;
  final String? hint;
  final bool number;
  final int? maxLength;
  final String? error;

  @override
  State<_TextBox> createState() => _TextBoxState();
}

class _TextBoxState extends State<_TextBox> {
  late final TextEditingController _c =
      TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(_TextBox old) {
    super.didUpdateWidget(old);
    if (widget.value != _c.text && widget.value != old.value) {
      _c.text = widget.value;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TfTextField(
        controller: _c,
        semanticLabel: widget.label,
        hintText: widget.hint,
        hasError: widget.error != null,
        errorText: widget.error,
        reserveErrorSpace: false,
        keyboardType: widget.number ? TextInputType.number : null,
        inputFormatters: [
          if (widget.number) FilteringTextInputFormatter.digitsOnly,
          if (widget.maxLength != null)
            LengthLimitingTextInputFormatter(widget.maxLength),
        ],
        onChanged: widget.onChanged,
      );
}

List<TfSelectOption<TaskStatus?>> _statusOptions(
  AppLocalizations l10n, {
  required bool withAny,
}) =>
    [
      if (withAny)
        TfSelectOption<TaskStatus?>(value: null, label: l10n.autoAnyStatus),
      for (final s in TaskStatus.values)
        TfSelectOption<TaskStatus?>(value: s, label: statusName(l10n, s)),
    ];

// ── trigger ─────────────────────────────────────────────────────────────────

class TriggerEditor extends StatelessWidget {
  const TriggerEditor({
    super.key,
    required this.trigger,
    required this.onChanged,
  });

  final AutomationTrigger trigger;
  final ValueChanged<AutomationTrigger> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final t = trigger;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Labelled(
          label: l10n.autoTriggerEvent,
          child: TfSelect<TriggerKind>(
            key: const ValueKey('trigger-kind'),
            semanticLabel: l10n.autoTriggerEvent,
            emptyMessage: l10n.autoNoOptions,
            options: [
              for (final k in TriggerKind.values)
                TfSelectOption(value: k, label: triggerKindLabel(l10n, k)),
            ],
            value: t.kind,
            reserveErrorSpace: false,
            onChanged: (k) {
              if (k != t.kind) onChanged(defaultTrigger(k));
            },
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        switch (t) {
          StatusChangedTrigger() => _statusParams(context, t),
          DaysBeforeDueTrigger() => _daysParams(context, t),
          TimeOfDayTrigger() => _timeParams(context, t),
          DueDateReachedTrigger() => _Note(l10n.autoTrigDueNote),
          TaskCompletedTrigger() => _Note(l10n.autoTrigCompletedNote),
          TaskCreatedTrigger() => _Note(l10n.autoTrigCreatedNote),
        },
      ],
    );
  }

  Widget _statusParams(BuildContext context, StatusChangedTrigger t) {
    final l10n = context.l10n;
    return Wrap(
      spacing: TfSpacing.s4,
      runSpacing: TfSpacing.s4,
      children: [
        SizedBox(
          width: 220,
          child: _Labelled(
            label: l10n.autoTrigFrom,
            child: TfSelect<TaskStatus?>(
              key: const ValueKey('trigger-from'),
              semanticLabel: l10n.autoTrigFrom,
              emptyMessage: l10n.autoNoOptions,
              options: _statusOptions(l10n, withAny: true),
              value: t.from,
              reserveErrorSpace: false,
              onChanged: (s) =>
                  onChanged(StatusChangedTrigger(from: s, to: t.to)),
            ),
          ),
        ),
        SizedBox(
          width: 220,
          child: _Labelled(
            label: l10n.autoTrigTo,
            child: TfSelect<TaskStatus?>(
              key: const ValueKey('trigger-to'),
              semanticLabel: l10n.autoTrigTo,
              emptyMessage: l10n.autoNoOptions,
              options: _statusOptions(l10n, withAny: true),
              value: t.to,
              reserveErrorSpace: false,
              onChanged: (s) =>
                  onChanged(StatusChangedTrigger(from: t.from, to: s)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _daysParams(BuildContext context, DaysBeforeDueTrigger t) {
    final l10n = context.l10n;
    final bad = t.days < 1 || t.days > 365;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 220),
      child: _Labelled(
        label: l10n.autoTrigDays,
        child: _TextBox(
          key: const ValueKey('trigger-days'),
          value: '${t.days == 0 ? '' : t.days}',
          label: l10n.autoTrigDays,
          number: true,
          maxLength: 3,
          error: bad ? l10n.autoIssueDays : null,
          onChanged: (v) => onChanged(
            DaysBeforeDueTrigger(days: int.tryParse(v) ?? 0),
          ),
        ),
      ),
    );
  }

  Widget _timeParams(BuildContext context, TimeOfDayTrigger t) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220),
          child: _Labelled(
            label: l10n.autoTrigAt,
            child: TfTimeField(
              key: const ValueKey('trigger-time'),
              value: t.minuteOfDay,
              hintText: l10n.taskFormTimeHint,
              semanticLabel: l10n.autoTrigAt,
              labels: timePickerLabels(context),
              is24Hour: uses24Hour(context),
              reserveErrorSpace: false,
              onChanged: (m) {
                if (m != null) {
                  onChanged(
                    TimeOfDayTrigger(minuteOfDay: m, weekdays: t.weekdays),
                  );
                }
              },
            ),
          ),
        ),
        const SizedBox(height: TfSpacing.s4),
        Text(l10n.autoTrigOnDays,
            style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            for (var d = 1; d <= 7; d++)
              TfChip.selectable(
                key: ValueKey('trigger-day-$d'),
                label: weekdayName(l10n, d),
                selected: t.weekdays.contains(d),
                onSelectedChanged: (on) {
                  final next = {...t.weekdays};
                  on ? next.add(d) : next.remove(d);
                  onChanged(
                    TimeOfDayTrigger(
                      minuteOfDay: t.minuteOfDay,
                      weekdays: next,
                    ),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        _Note(l10n.autoTrigDaysHint),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: TfColorSet.of(context).textSecondary,
            ),
      );
}

// ── conditions ──────────────────────────────────────────────────────────────

class ConditionsEditor extends ConsumerWidget {
  const ConditionsEditor({
    super.key,
    required this.conditions,
    required this.enabled,
    required this.onChanged,
  });

  final List<AutomationCondition> conditions;

  /// False for a time-of-day trigger, which has no task to check.
  final bool enabled;
  final ValueChanged<List<AutomationCondition>> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (!enabled) return _Note(l10n.autoCondTimeNote);
    final projects = ref.watch(formProjectsProvider).asData?.value ?? const [];
    void replace(int i, AutomationCondition c) {
      final next = [...conditions];
      next[i] = c;
      onChanged(next);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (conditions.isEmpty) _Note(l10n.autoCondNone),
        for (var i = 0; i < conditions.length; i++) ...[
          if (i > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
              child: Text(
                l10n.autoCondAnd,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          _ConditionRow(
            key: ValueKey('condition-$i'),
            index: i,
            condition: conditions[i],
            projects: projects,
            onChanged: (c) => replace(i, c),
            onRemove: () => onChanged([...conditions]..removeAt(i)),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.secondary(
              key: const ValueKey('condition-add'),
              label: l10n.autoCondAdd,
              disabledReason: conditions.length >= maxRuleConditions
                  ? l10n.autoIssueTooManyConditions(maxRuleConditions)
                  : null,
              onPressed: conditions.length >= maxRuleConditions
                  ? null
                  : () => onChanged([
                        ...conditions,
                        defaultCondition(offeredConditionFields.first),
                      ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _ConditionRow extends StatelessWidget {
  const _ConditionRow({
    super.key,
    required this.index,
    required this.condition,
    required this.projects,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final AutomationCondition condition;
  final List<ProjectRow> projects;
  final ValueChanged<AutomationCondition> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = condition;
    final c0 = TfColorSet.of(context);
    final offered = offeredConditionFields.contains(c.field);
    final fields = [
      ...offeredConditionFields,
      if (!offered) c.field,
    ];
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        border: Border.all(color: c0.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              SizedBox(
                width: 200,
                child: _Labelled(
                  label: l10n.autoCondField,
                  child: TfSelect<ConditionField>(
                    key: ValueKey('condition-$index-field'),
                    semanticLabel: l10n.autoCondField,
                    emptyMessage: l10n.autoNoOptions,
                    options: [
                      for (final f in fields)
                        TfSelectOption(
                          value: f,
                          label: conditionFieldLabel(l10n, f),
                          enabled: offeredConditionFields.contains(f) ||
                              f == c.field,
                        ),
                    ],
                    value: c.field,
                    reserveErrorSpace: false,
                    onChanged: (f) {
                      if (f != c.field) onChanged(defaultCondition(f));
                    },
                  ),
                ),
              ),
              SizedBox(
                width: 200,
                child: _Labelled(
                  label: l10n.autoCondOperator,
                  child: TfSelect<ConditionOp>(
                    key: ValueKey('condition-$index-op'),
                    semanticLabel: l10n.autoCondOperator,
                    emptyMessage: l10n.autoNoOptions,
                    options: [
                      for (final op in ConditionOp.values)
                        if (allowedOps[c.field]!.contains(op))
                          TfSelectOption(
                            value: op,
                            label: conditionOpLabel(l10n, op),
                          ),
                    ],
                    value: allowedOps[c.field]!.contains(c.op) ? c.op : null,
                    reserveErrorSpace: false,
                    onChanged: (op) => onChanged(
                      AutomationCondition(
                        field: c.field,
                        op: op,
                        value: op.needsValue ? c.value : '',
                      ),
                    ),
                  ),
                ),
              ),
              if (c.op.needsValue)
                SizedBox(
                  width: 240,
                  child: _Labelled(
                    label: l10n.autoCondValue,
                    child: _valueEditor(context),
                  ),
                ),
              TfIconButton(
                key: ValueKey('condition-$index-remove'),
                icon: TfIcons.delete,
                semanticLabel: l10n.autoCondRemove,
                onPressed: onRemove,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _valueEditor(BuildContext context) {
    final l10n = context.l10n;
    final c = condition;
    void set(String v) => onChanged(
          AutomationCondition(field: c.field, op: c.op, value: v),
        );
    switch (c.field) {
      case ConditionField.priority:
        return TfSelect<String>(
          key: ValueKey('condition-$index-value'),
          semanticLabel: l10n.autoCondValue,
          emptyMessage: l10n.autoNoOptions,
          options: [
            for (final p in Priority.values)
              TfSelectOption(value: p.dbValue, label: priorityName(l10n, p)),
          ],
          value: c.value,
          reserveErrorSpace: false,
          onChanged: set,
        );
      case ConditionField.status:
        return TfSelect<String>(
          key: ValueKey('condition-$index-value'),
          semanticLabel: l10n.autoCondValue,
          emptyMessage: l10n.autoNoOptions,
          options: [
            for (final s in TaskStatus.values)
              TfSelectOption(value: s.dbValue, label: statusName(l10n, s)),
          ],
          value: c.value,
          reserveErrorSpace: false,
          onChanged: set,
        );
      case ConditionField.project:
        return TfSelect<String>(
          key: ValueKey('condition-$index-value'),
          semanticLabel: l10n.autoCondValue,
          hintText: l10n.autoChooseProject,
          emptyMessage: l10n.autoNoProjects,
          options: [
            for (final p in projects)
              TfSelectOption(value: p.id, label: p.name),
          ],
          value: projects.any((p) => p.id == c.value) ? c.value : null,
          reserveErrorSpace: false,
          onChanged: set,
        );
      case ConditionField.dueDate:
        return _DueValue(
          key: ValueKey('condition-$index-value'),
          value: c.value,
          onChanged: set,
        );
      case ConditionField.tags:
      case ConditionField.category:
      case ConditionField.assignee:
      case ConditionField.section:
        return _TextBox(
          key: ValueKey('condition-$index-value'),
          value: c.value,
          label: l10n.autoCondValue,
          maxLength: 80,
          error: c.value.trim().isEmpty ? l10n.autoIssueValueMissing : null,
          onChanged: set,
        );
    }
  }
}

/// A due date value: today, a number of days ahead or behind, or a date.
class _DueValue extends StatelessWidget {
  const _DueValue({super.key, required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static String _kindOf(String v) {
    final lower = v.trim().toLowerCase();
    if (lower == 'today') return 'today';
    if (lower.startsWith('+')) return 'ahead';
    if (lower.startsWith('-')) return 'behind';
    return 'date';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final kind = _kindOf(value);
    final today = LocalDate.today();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfSelect<String>(
          key: const ValueKey('due-kind'),
          semanticLabel: l10n.autoCondValue,
          emptyMessage: l10n.autoNoOptions,
          options: [
            TfSelectOption(value: 'today', label: l10n.autoValToday),
            TfSelectOption(value: 'ahead', label: l10n.autoValAheadOption),
            TfSelectOption(value: 'behind', label: l10n.autoValBehindOption),
            TfSelectOption(value: 'date', label: l10n.autoValDateOption),
          ],
          value: kind,
          reserveErrorSpace: false,
          onChanged: (k) => onChanged(switch (k) {
            'today' => 'today',
            'ahead' => '+1',
            'behind' => '-1',
            _ => today.toString(),
          }),
        ),
        if (kind == 'ahead' || kind == 'behind') ...[
          const SizedBox(height: TfSpacing.s3),
          _TextBox(
            key: const ValueKey('due-days'),
            value: value.trim().substring(1),
            label: l10n.autoValDays,
            number: true,
            maxLength: 4,
            error: int.tryParse(value.trim().substring(1)) == null
                ? l10n.autoIssueValueInvalid
                : null,
            onChanged: (v) => onChanged('${kind == 'ahead' ? '+' : '-'}$v'),
          ),
        ],
        if (kind == 'date') ...[
          const SizedBox(height: TfSpacing.s3),
          TfDateField(
            key: const ValueKey('due-date'),
            value: toTfDate(LocalDate.tryParse(value)),
            displayText: LocalDate.tryParse(value) == null
                ? null
                : dateText(context, LocalDate.parse(value)),
            hintText: l10n.taskFormDateHint,
            semanticLabel: l10n.autoValDateOption,
            labels: datePickerLabels(context),
            today: tfToday(today),
            reserveErrorSpace: false,
            onChanged: (d) {
              if (d != null) onChanged(fromTfDate(d)!.toString());
            },
          ),
        ],
      ],
    );
  }
}

// ── actions ─────────────────────────────────────────────────────────────────

class ActionsEditor extends StatelessWidget {
  const ActionsEditor({
    super.key,
    required this.actions,
    required this.timeBased,
    required this.onChanged,
  });

  final List<AutomationAction> actions;

  /// A time-of-day trigger has no task, so task actions are not possible.
  final bool timeBased;
  final ValueChanged<List<AutomationAction>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: TfSpacing.s3),
          _ActionRow(
            key: ValueKey('action-$i'),
            index: i,
            action: actions[i],
            timeBased: timeBased,
            onChanged: (a) {
              final next = [...actions];
              next[i] = a;
              onChanged(next);
            },
            onRemove: () => onChanged([...actions]..removeAt(i)),
          ),
        ],
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.secondary(
              key: const ValueKey('action-add'),
              label: l10n.autoActAdd,
              disabledReason: actions.length >= maxRuleActions
                  ? l10n.autoIssueTooManyActions(maxRuleActions)
                  : null,
              onPressed: actions.length >= maxRuleActions
                  ? null
                  : () => onChanged([
                        ...actions,
                        defaultAction(
                          timeBased
                              ? ActionKind.sendNotification
                              : ActionKind.changePriority,
                        ),
                      ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    super.key,
    required this.index,
    required this.action,
    required this.timeBased,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final AutomationAction action;
  final bool timeBased;
  final ValueChanged<AutomationAction> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final a = action;
    final c = TfColorSet.of(context);
    return Container(
      padding: const EdgeInsets.all(TfSpacing.s4),
      decoration: BoxDecoration(
        border: Border.all(color: c.borderDivider),
        borderRadius: BorderRadius.circular(TfRadius.md),
      ),
      child: Wrap(
        spacing: TfSpacing.s4,
        runSpacing: TfSpacing.s3,
        crossAxisAlignment: WrapCrossAlignment.end,
        children: [
          SizedBox(
            width: 240,
            child: _Labelled(
              label: l10n.autoActKind,
              child: TfSelect<ActionKind>(
                key: ValueKey('action-$index-kind'),
                semanticLabel: l10n.autoActKind,
                emptyMessage: l10n.autoNoOptions,
                options: [
                  for (final k in ActionKind.values)
                    TfSelectOption(
                      value: k,
                      label: actionKindLabel(l10n, k),
                      enabled: _available(k) || k == a.kind,
                      disabledReason: k == ActionKind.moveToSection
                          ? l10n.autoActNoSections
                          : timeBased && k.targetsTask
                              ? l10n.autoActNeedsTask
                              : null,
                    ),
                ],
                value: a.kind,
                reserveErrorSpace: false,
                onChanged: (k) {
                  if (k != a.kind) onChanged(defaultAction(k));
                },
              ),
            ),
          ),
          ..._params(context),
          TfIconButton(
            key: ValueKey('action-$index-remove'),
            icon: TfIcons.delete,
            semanticLabel: l10n.autoActRemove,
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  bool _available(ActionKind k) {
    if (k == ActionKind.moveToSection) return false;
    if (timeBased && k.targetsTask) return false;
    return true;
  }

  List<Widget> _params(BuildContext context) {
    final l10n = context.l10n;
    final a = action;
    switch (a) {
      case ChangePriorityAction():
        return [
          SizedBox(
            width: 200,
            child: _Labelled(
              label: l10n.autoParamPriority,
              child: TfSelect<Priority>(
                key: ValueKey('action-$index-priority'),
                semanticLabel: l10n.autoParamPriority,
                emptyMessage: l10n.autoNoOptions,
                options: [
                  for (final p in Priority.values)
                    TfSelectOption(value: p, label: priorityName(l10n, p)),
                ],
                value: a.priority,
                reserveErrorSpace: false,
                onChanged: (p) => onChanged(ChangePriorityAction(p)),
              ),
            ),
          ),
        ];
      case ChangeStatusAction():
        return [
          SizedBox(
            width: 200,
            child: _Labelled(
              label: l10n.autoParamStatus,
              child: TfSelect<TaskStatus?>(
                key: ValueKey('action-$index-status'),
                semanticLabel: l10n.autoParamStatus,
                emptyMessage: l10n.autoNoOptions,
                options: _statusOptions(l10n, withAny: false),
                value: a.status,
                reserveErrorSpace: false,
                onChanged: (s) {
                  if (s != null) onChanged(ChangeStatusAction(s));
                },
              ),
            ),
          ),
        ];
      case AddTagAction():
        return [
          SizedBox(
            width: 240,
            child: _Labelled(
              label: l10n.autoParamTag,
              child: _TextBox(
                key: ValueKey('action-$index-tag'),
                value: a.tag,
                label: l10n.autoParamTag,
                maxLength: 40,
                error: a.tag.trim().isEmpty ? l10n.autoIssueActionParam : null,
                onChanged: (v) => onChanged(AddTagAction(v)),
              ),
            ),
          ),
        ];
      case SendNotificationAction():
        return [
          SizedBox(
            width: 300,
            child: _Labelled(
              label: l10n.autoParamMessage,
              child: _TextBox(
                key: ValueKey('action-$index-message'),
                value: a.message,
                label: l10n.autoParamMessage,
                hint: l10n.autoParamMessageHint,
                maxLength: 200,
                onChanged: (v) => onChanged(SendNotificationAction(v)),
              ),
            ),
          ),
        ];
      case CreateTaskAction():
        return [
          SizedBox(
            width: 300,
            child: _Labelled(
              label: l10n.autoParamTitle,
              child: _TextBox(
                key: ValueKey('action-$index-title'),
                value: a.title,
                label: l10n.autoParamTitle,
                maxLength: 120,
                error:
                    a.title.trim().isEmpty ? l10n.autoIssueActionParam : null,
                onChanged: (v) => onChanged(
                  CreateTaskAction(
                    title: v,
                    priority: a.priority,
                    dueInDays: a.dueInDays,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 160,
            child: _Labelled(
              label: l10n.autoParamDueIn,
              help: l10n.autoParamDueInHint,
              child: _TextBox(
                key: ValueKey('action-$index-due'),
                value: a.dueInDays == null ? '' : '${a.dueInDays}',
                label: l10n.autoParamDueIn,
                number: true,
                maxLength: 4,
                onChanged: (v) => onChanged(
                  CreateTaskAction(
                    title: a.title,
                    priority: a.priority,
                    dueInDays: int.tryParse(v),
                  ),
                ),
              ),
            ),
          ),
        ];
      case MoveToSectionAction():
        return [
          Text(
            l10n.autoActNoSections,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: TfColorSet.of(context).dangerText,
                ),
          ),
        ];
      case ArchiveTaskAction():
        return const [];
    }
  }
}
