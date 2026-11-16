/// The forms of the Goals screen: the goal form (O-09), the key result form
/// (O-10), the value sheet a phone uses to update a key result, and the task
/// linker.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/changed_value.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/life_providers.dart';
import '../../l10n/l10n.dart';
import '../habits/habit_labels.dart';
import '../projects/entity_style.dart';
import 'goal_actions.dart';
import 'goal_labels.dart';
import 'goals_model.dart';
import 'goals_providers.dart';

/// Longest goal or key result title.
const int goalTitleMaxLength = 120;

/// Longest goal description.
const int goalDescriptionMaxLength = 500;

/// Longest key result unit ("books", "km").
const int keyResultUnitMaxLength = 20;

/// Largest value a key result takes.
const double keyResultMax = 1e9;

/// A number typed by a person: a comma is accepted as the decimal mark.
/// Null when it is not a finite number from 0 to [keyResultMax].
double? parseKeyResultNumber(String text) {
  final v = double.tryParse(text.trim().replaceAll(',', '.'));
  if (v == null || !v.isFinite || v < 0 || v > keyResultMax) return null;
  return v;
}

/// A number written back into a field: 8, 2.5.
String numberFieldText(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toString();

// ── goal form ───────────────────────────────────────────────────────────

/// Opens the goal form to create a goal in [quarter], or to edit [goal].
Future<GoalRow?> openGoalForm(
  BuildContext context, {
  required String quarter,
  GoalRow? goal,
}) {
  final l10n = context.l10n;
  return showTfPanel<GoalRow>(
    context,
    title: goal == null ? l10n.goalsFormTitleNew : l10n.goalsFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.goalsFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => GoalForm(quarter: quarter, goal: goal),
  );
}

class GoalForm extends ConsumerStatefulWidget {
  const GoalForm({super.key, required this.quarter, this.goal});

  final String quarter;
  final GoalRow? goal;

  @override
  ConsumerState<GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends ConsumerState<GoalForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.goal?.title ?? '');
  late final TextEditingController _description =
      TextEditingController(text: widget.goal?.description ?? '');
  late String _quarter = widget.goal?.quarter ?? widget.quarter;
  late String? _colour = widget.goal?.colour;
  late String? _icon = widget.goal?.icon;
  String? _titleError;
  bool _saving = false;

  /// Null until the person toggles More options.
  bool? _more;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  bool get _dirty {
    final g = widget.goal;
    return _title.text != (g?.title ?? '') ||
        _description.text != (g?.description ?? '') ||
        _quarter != (g?.quarter ?? widget.quarter) ||
        _colour != g?.colour ||
        _icon != g?.icon;
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final title = _title.text.trim();
    final error = title.isEmpty
        ? l10n.goalsErrorTitleRequired
        : title.length > goalTitleMaxLength
            ? l10n.goalsErrorTooLong(goalTitleMaxLength)
            : null;
    setState(() => _titleError = error);
    if (error != null) return false;
    final repo = ref.read(goalRepositoryProvider);
    final navigator = Navigator.of(context);
    final existing = widget.goal;
    final description = _description.text.trim();
    setState(() => _saving = true);
    GoalRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.save',
      write: () async {
        saved = existing == null
            ? await repo.create(
                title: title,
                quarter: _quarter,
                description: description.isEmpty ? null : description,
                icon: _icon,
                colour: _colour,
              )
            : await repo.update(
                existing.id,
                title: changed(title, existing.title),
                description: changed(
                  description.isEmpty ? null : description,
                  existing.description,
                ),
                quarter: changed(_quarter, existing.quarter),
                icon: changed(_icon, existing.icon),
                colour: changed(_colour, existing.colour),
              );
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok) return false;
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.goal != null;
    final current = ref.watch(currentQuarterProvider);
    final quarters = quarterOptions(current, {_quarter, widget.quarter});
    final g = widget.goal;
    final more = _more ??
        (g != null &&
            ((g.description ?? '').isNotEmpty ||
                g.icon != null ||
                g.colour != null));
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                TfFormField(
                  label: l10n.goalsFieldTitle,
                  errorText: _titleError,
                  child: TfTextField(
                    controller: _title,
                    autofocus: true,
                    semanticLabel: l10n.goalsFieldTitle,
                    hasError: _titleError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _titleError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.goalsQuarterField,
                  child: TfSelect<String>(
                    options: [
                      for (final q in quarters)
                        TfSelectOption(value: q, label: quarterLabel(l10n, q)),
                    ],
                    value: _quarter,
                    semanticLabel: l10n.goalsQuarterField,
                    sheetTitle: l10n.goalsQuarterField,
                    emptyMessage: l10n.goalsQuarterField,
                    reserveErrorSpace: false,
                    onChanged: (q) => setState(() => _quarter = q),
                  ),
                ),
                // Fewer choices up front (P13-T01): the title and the quarter;
                // the rest one tap away, open when the goal uses them.
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: TfButton.tertiary(
                    key: const ValueKey('goal-more'),
                    label:
                        more ? l10n.goalsFormMoreHide : l10n.goalsFormMoreShow,
                    onPressed: () => setState(() => _more = !more),
                  ),
                ),
                if (more) ...[
                  TfFormField(
                    label: l10n.goalsFieldDescription,
                    markerText: l10n.goalsOptional,
                    child: TfTextArea(
                      controller: _description,
                      semanticLabel: l10n.goalsFieldDescription,
                      hintText: l10n.goalsDescriptionHint,
                      reserveErrorSpace: false,
                      inputFormatters: [
                        LengthLimitingTextInputFormatter(
                          goalDescriptionMaxLength,
                        ),
                      ],
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  TfFormField(
                    label: l10n.goalsFieldIcon,
                    markerText: l10n.goalsOptional,
                    child: TfIconField(
                      value: _icon,
                      semanticLabel: l10n.goalsFieldIcon,
                      pickerLabel: l10n.goalsFieldIcon,
                      closeLabel: l10n.commonClose,
                      hintText: l10n.projectsIconNone,
                      reserveErrorSpace: false,
                      nameOf: (k) => habitIconName(l10n, k),
                      onChanged: (k) => setState(() => _icon = k),
                    ),
                  ),
                  TfFormField(
                    label: l10n.goalsFieldColour,
                    markerText: l10n.goalsOptional,
                    child: TfColourField(
                      value: entityColour(_colour),
                      semanticLabel: l10n.goalsFieldColour,
                      pickerLabel: l10n.goalsFieldColour,
                      closeLabel: l10n.commonClose,
                      hintText: l10n.projectsColourNone,
                      reserveErrorSpace: false,
                      nameOf: (c) => colourName(l10n, c),
                      onChanged: (c) => setState(() => _colour = c.key),
                    ),
                  ),
                ],
              ],
            ),
          ),
          _FormFooter(
            primaryLabel: editing ? l10n.goalsFormSave : l10n.goalsFormCreate,
            busy: _saving,
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

class _FormFooter extends StatelessWidget {
  const _FormFooter({
    required this.primaryLabel,
    required this.busy,
    required this.onSave,
  });

  final String primaryLabel;
  final bool busy;
  final Future<bool> Function() onSave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: TfColorSet.of(context).borderDivider),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: Wrap(
          alignment: WrapAlignment.end,
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s3,
          children: [
            TfButton.secondary(
              label: l10n.goalsCancel,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            TfButton.primary(
              label: primaryLabel,
              onPressed: busy ? null : () => onSave(),
            ),
          ],
        ),
      ),
    );
  }
}

// ── key result form ─────────────────────────────────────────────────────

/// Opens the key result form to add one to [goalId], or to edit [keyResult].
Future<KeyResultRow?> openKeyResultForm(
  BuildContext context, {
  required String goalId,
  KeyResultRow? keyResult,
}) {
  final l10n = context.l10n;
  return showTfPanel<KeyResultRow>(
    context,
    title: keyResult == null
        ? l10n.goalsKrFormTitleNew
        : l10n.goalsKrFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.goalsKrFormResize,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => KeyResultForm(goalId: goalId, keyResult: keyResult),
  );
}

class KeyResultForm extends ConsumerStatefulWidget {
  const KeyResultForm({super.key, required this.goalId, this.keyResult});

  final String goalId;
  final KeyResultRow? keyResult;

  @override
  ConsumerState<KeyResultForm> createState() => _KeyResultFormState();
}

class _KeyResultFormState extends ConsumerState<KeyResultForm> {
  late final TextEditingController _title =
      TextEditingController(text: widget.keyResult?.title ?? '');
  late final TextEditingController _current = TextEditingController(
    text: numberFieldText(widget.keyResult?.currentValue ?? 0),
  );
  late final TextEditingController _target = TextEditingController(
    text: widget.keyResult == null
        ? ''
        : numberFieldText(widget.keyResult!.targetValue),
  );
  late final TextEditingController _unit =
      TextEditingController(text: widget.keyResult?.unit ?? '');
  String? _titleError;
  String? _currentError;
  String? _targetError;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _current.dispose();
    _target.dispose();
    _unit.dispose();
    super.dispose();
  }

  bool get _dirty {
    final k = widget.keyResult;
    return _title.text != (k?.title ?? '') ||
        _current.text != numberFieldText(k?.currentValue ?? 0) ||
        _target.text != (k == null ? '' : numberFieldText(k.targetValue)) ||
        _unit.text != (k?.unit ?? '');
  }

  Future<bool> _save() async {
    if (_saving) return false;
    final l10n = context.l10n;
    final title = _title.text.trim();
    final current = parseKeyResultNumber(_current.text);
    final target = parseKeyResultNumber(_target.text);
    final titleError = title.isEmpty
        ? l10n.goalsErrorTitleRequired
        : title.length > goalTitleMaxLength
            ? l10n.goalsErrorTooLong(goalTitleMaxLength)
            : null;
    final currentError = current == null ? l10n.goalsErrorNumber : null;
    final targetError =
        target == null || target <= 0 ? l10n.goalsErrorTarget : null;
    setState(() {
      _titleError = titleError;
      _currentError = currentError;
      _targetError = targetError;
    });
    if (titleError != null || currentError != null || targetError != null) {
      return false;
    }
    final repo = ref.read(goalRepositoryProvider);
    final navigator = Navigator.of(context);
    final existing = widget.keyResult;
    final unit = _unit.text.trim();
    setState(() => _saving = true);
    KeyResultRow? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'goals.saveKeyResult',
      write: () async {
        saved = existing == null
            ? await repo.addKeyResult(
                widget.goalId,
                title: title,
                target: target!,
                current: current!,
                unit: unit.isEmpty ? null : unit,
              )
            : await repo.updateKeyResult(
                existing.id,
                title: changed(title, existing.title),
                current: changed(current!, existing.currentValue),
                target: changed(target!, existing.targetValue),
                unit: changed(unit.isEmpty ? null : unit, existing.unit),
              );
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (!ok) return false;
    navigator.pop(saved);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final editing = widget.keyResult != null;
    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(TfSpacing.s5),
              children: [
                TfFormField(
                  label: l10n.goalsKrFieldTitle,
                  errorText: _titleError,
                  child: TfTextField(
                    controller: _title,
                    autofocus: true,
                    semanticLabel: l10n.goalsKrFieldTitle,
                    hintText: l10n.goalsKrTitleHint,
                    hasError: _titleError != null,
                    reserveErrorSpace: false,
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _titleError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.goalsKrFieldCurrent,
                  errorText: _currentError,
                  child: TfTextField(
                    controller: _current,
                    semanticLabel: l10n.goalsKrFieldCurrent,
                    hasError: _currentError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _currentError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.goalsKrFieldTarget,
                  errorText: _targetError,
                  child: TfTextField(
                    controller: _target,
                    semanticLabel: l10n.goalsKrFieldTarget,
                    hasError: _targetError != null,
                    reserveErrorSpace: false,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() => _targetError = null),
                  ),
                ),
                TfFormField(
                  label: l10n.goalsKrFieldUnit,
                  markerText: l10n.goalsOptional,
                  child: TfTextField(
                    controller: _unit,
                    semanticLabel: l10n.goalsKrFieldUnit,
                    hintText: l10n.goalsKrUnitHint,
                    reserveErrorSpace: false,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(
                        keyResultUnitMaxLength,
                      ),
                    ],
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _save(),
                  ),
                ),
              ],
            ),
          ),
          _FormFooter(
            primaryLabel: editing ? l10n.goalsFormSave : l10n.goalsKrAdd,
            busy: _saving,
            onSave: _save,
          ),
        ],
      ),
    );
  }
}

// ── value sheet (phones) ────────────────────────────────────────────────

/// Opens the sheet that sets [keyResult]'s current value: a stepper and a typed
/// field, the way a phone updates a key result.
Future<void> openKeyResultValueSheet(
  BuildContext context,
  KeyResultRow keyResult,
) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: keyResult.title,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.goalsKrFormResize,
    compact: TfPanelCompact.bottomSheet,
    builder: (ctx) => KeyResultValueSheet(keyResult: keyResult),
  );
}

class KeyResultValueSheet extends ConsumerStatefulWidget {
  const KeyResultValueSheet({super.key, required this.keyResult});

  final KeyResultRow keyResult;

  @override
  ConsumerState<KeyResultValueSheet> createState() =>
      _KeyResultValueSheetState();
}

class _KeyResultValueSheetState extends ConsumerState<KeyResultValueSheet> {
  late final GoalActions _actions = GoalActions(context, ref);
  late final TextEditingController _value = TextEditingController(
    text: numberFieldText(_actions.shown(widget.keyResult)),
  );
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  void _stepBy(int direction) {
    final v = parseKeyResultNumber(_value.text) ?? 0;
    final next = v + direction * keyResultStep(widget.keyResult.targetValue);
    setState(() {
      _value.text = numberFieldText(next < 0 ? 0 : next);
      _error = null;
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final v = parseKeyResultNumber(_value.text);
    if (v == null) {
      setState(() => _error = l10n.goalsErrorNumber);
      return;
    }
    final navigator = Navigator.of(context);
    final ok = await _actions.setValue(widget.keyResult, v);
    if (ok && mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final kr = widget.keyResult;
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(TfSpacing.s5),
      children: [
        Text(
          l10n.goalsKrTargetLine(
            kr.targetValue,
            kr.unit ?? '',
          ),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: TfSpacing.s4),
        Row(
          children: [
            TfIconButton(
              icon: Icons.remove,
              semanticLabel: l10n.goalsKrLess,
              onPressed: () => _stepBy(-1),
            ),
            Expanded(
              child: TfFormField(
                label: l10n.goalsKrFieldCurrent,
                errorText: _error,
                reserveErrorSpace: false,
                child: TfTextField(
                  controller: _value,
                  autofocus: true,
                  semanticLabel: l10n.goalsKrFieldCurrent,
                  hasError: _error != null,
                  reserveErrorSpace: false,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() => _error = null),
                  onSubmitted: (_) => _save(),
                ),
              ),
            ),
            TfIconButton(
              icon: TfIcons.add,
              semanticLabel: l10n.goalsKrMore,
              onPressed: () => _stepBy(1),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TfButton.primary(
            label: l10n.goalsKrUpdate,
            onPressed: _save,
          ),
        ),
      ],
    );
  }
}

// ── task, habit and project linker ──────────────────────────────────────

/// Opens the linker for [goalId]: pick a task, a habit or a project to serve
/// the goal.
Future<void> openLinkPicker(BuildContext context, String goalId) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.goalsLinkTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.goalsLinkResize,
    compact: TfPanelCompact.bottomSheet,
    builder: (ctx) => LinkPicker(goalId: goalId),
  );
}

class LinkPicker extends ConsumerStatefulWidget {
  const LinkPicker({super.key, required this.goalId});

  final String goalId;

  @override
  ConsumerState<LinkPicker> createState() => _LinkPickerState();
}

class _LinkPickerState extends ConsumerState<LinkPicker> {
  late final GoalActions _actions = GoalActions(context, ref);
  final TextEditingController _query = TextEditingController();
  String _type = 'task';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final results = ref.watch(
      linkCandidatesProvider(
        (goalId: widget.goalId, type: _type, query: _query.text),
      ),
    );
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(TfSpacing.s5),
      children: [
        TfSegmentedControl<String>(
          segments: [
            TfSegment(value: 'task', label: l10n.goalsLinkTask),
            TfSegment(value: 'habit', label: l10n.goalsLinkHabit),
            TfSegment(value: 'project', label: l10n.goalsLinkProject),
          ],
          value: _type,
          semanticLabel: l10n.goalsLinkType,
          onChanged: (v) => setState(() => _type = v),
        ),
        const SizedBox(height: TfSpacing.s4),
        TfSearchField(
          controller: _query,
          semanticLabel: l10n.goalsLinkSearch,
          hintText: l10n.goalsLinkSearch,
          clearLabel: l10n.goalsLinkSearchClear,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: TfSpacing.s3),
        results.when(
          skipLoadingOnReload: true,
          loading: () => TfSkeleton(
            semanticLabel: l10n.commonLoading,
            child: const TfSkeletonLines(lines: 3),
          ),
          error: (_, __) => TfErrorState.component(
            title: l10n.goalsLinkErrorTitle,
            message: l10n.goalsLinkError,
            retryLabel: l10n.goalsRetry,
            onRetry: () => ref.invalidate(linkCandidatesProvider),
          ),
          data: (rows) {
            if (rows.isEmpty) {
              return Text(
                key: const ValueKey('link-none'),
                _type == 'task' && _query.text.trim().isEmpty
                    ? l10n.goalsLinkTypeToSearch
                    : l10n.goalsLinkNone,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final r in rows.take(30))
                  Padding(
                    key: ValueKey('candidate-${r.type}-${r.id}'),
                    padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: TfSpacing.s3,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 260),
                          child: Text(
                            r.name,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                        TfButton.secondary(
                          label: l10n.goalsLinkAction(r.name),
                          onPressed: () =>
                              _actions.link(widget.goalId, r.type, r.id),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
