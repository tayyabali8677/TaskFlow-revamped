/// The recurrence rule form (S-19, overlay O-16): frequency, interval for
/// custom, first date, end condition, active toggle, and a live preview of the
/// next dates with a plain sentence.
///
/// Three ways in, one form:
///  * a task that has no rule yet: the rule is created and the task becomes the
///    template host (its occurrences replace it in the lists);
///  * a task that has one: the rule is edited;
///  * no task (the rule list's "New"): a template task is created with the
///    rule, in one transaction.
///
/// Opens in the adaptive panel: two columns (fields, preview) when wide, fields
/// stacked above a collapsible preview pinned over the save bar when narrow.
/// Leaving with unsaved edits asks first (03 section 7.2).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/action_row.dart';
import '../tasks/form/form_labels.dart'
    show dateText, fromTfDate, tfToday, toTfDate;
import '../tasks/task_pickers.dart';
import 'recurrence_actions.dart';
import 'recurrence_preview.dart';
import 'rule_draft.dart';
import 'rule_text.dart';

/// Width from which the form puts the preview beside the fields.
const double _twoColumnWidth = 680;

/// Opens the rule form for [taskId], or for a brand-new series when null.
/// Resolves with true after a save or a delete, null otherwise.
///
/// [prefill] starts the form from a phrase typed in quick capture ("every
/// weekday"); it is only used when the task has no rule yet.
Future<bool?> openRecurrenceForm(
  BuildContext context, {
  String? taskId,
  RuleDraft? prefill,
}) {
  final l10n = context.l10n;
  return showTfPanel<bool>(
    context,
    title: taskId == null ? l10n.rruleFormTitleNew : l10n.rruleFormTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.rruleFormResize,
    initialWidth: 780,
    minWidth: 360,
    maxWidth: 1000,
    compact: TfPanelCompact.fullRoute,
    builder: (ctx) => RecurrenceForm(taskId: taskId, prefill: prefill),
  );
}

class RecurrenceForm extends ConsumerStatefulWidget {
  const RecurrenceForm({super.key, this.taskId, this.prefill});

  final String? taskId;

  /// A starting point for a task without a rule (null: the usual defaults).
  final RuleDraft? prefill;

  @override
  ConsumerState<RecurrenceForm> createState() => _RecurrenceFormState();
}

enum _Banner { alreadyExists, gone, taskGone }

class _RecurrenceFormState extends ConsumerState<RecurrenceForm> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _interval = TextEditingController();
  final TextEditingController _count = TextEditingController();

  bool _loaded = false;
  Object? _loadError;
  String? _ruleId;
  String _taskTitle = '';
  late RuleDraft _initial;
  late RuleDraft _draft;
  bool _initialPaused = false;
  bool _paused = false;
  Priority _priority = Priority.medium;
  _Banner? _banner;
  bool _showProblems = false;
  bool _saving = false;
  bool _previewOpen = false;

  bool get _hasRule => _ruleId != null;

  /// An existing task that is about to start repeating: it will leave every
  /// list and come back as occurrences, so say so before saving.
  bool get _willHostTask => !_newSeries && !_hasRule;
  bool get _newSeries => widget.taskId == null;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _title.dispose();
    _interval.dispose();
    _count.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final today = ref.read(todayProvider);
    try {
      var draft = RuleDraft(frequency: Frequency.weekly, startDate: today);
      final taskId = widget.taskId;
      if (taskId != null) {
        final task = await ref.read(taskRepositoryProvider).find(taskId);
        if (task == null) {
          if (!mounted) return;
          setState(() {
            _banner = _Banner.taskGone;
            _loaded = true;
            _initial = _draft = draft;
          });
          return;
        }
        _taskTitle = task.title;
        final entry =
            await ref.read(recurrenceRuleRepositoryProvider).forTask(taskId);
        if (entry != null) {
          _ruleId = entry.id;
          _initialPaused = _paused = entry.isPaused;
          draft = RuleDraft.of(entry.rule);
        } else {
          draft = widget.prefill ??
              draft.copyWith(startDate: task.dueDate ?? today);
        }
      } else if (widget.prefill != null) {
        draft = widget.prefill!;
      }
      if (!mounted) return;
      setState(() {
        _initial = _draft = draft;
        _title.text = draft.title;
        _interval.text = draft.interval;
        _count.text = draft.count;
        _loaded = true;
      });
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  void _edit(RuleDraft Function(RuleDraft d) change) => setState(() {
        _draft = change(_draft);
        _banner = _banner == _Banner.alreadyExists ? null : _banner;
      });

  bool get _dirty =>
      _loaded &&
      (_draft != _initial ||
          _paused != _initialPaused ||
          (_newSeries && _priority != Priority.medium));

  RuleCheck get _check => checkDraft(_draft, needsTitle: _newSeries);

  Future<bool> _save() async {
    if (_saving || !_loaded || _banner == _Banner.taskGone) return false;
    final check = _check;
    if (!check.isValid) {
      setState(() => _showProblems = true);
      return false;
    }
    final rule = check.rule!;
    final rules = ref.read(recurrenceRuleRepositoryProvider);
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _banner = null;
    });
    var banner = _Banner.alreadyExists;
    var failedWith = false;
    final ok = await runWrite(
      context,
      ref,
      where: 'recurrence.save',
      write: () async {
        try {
          if (_hasRule) {
            await rules.update(_ruleId!, rule, paused: _paused);
          } else if (_newSeries) {
            await rules.createWithTemplate(
              title: _draft.title,
              rule: rule,
              priority: _priority,
            );
          } else {
            await rules.create(
              taskId: widget.taskId!,
              rule: rule,
              hostTask: true,
            );
          }
        } on RuleAlreadyExists {
          banner = _Banner.alreadyExists;
          failedWith = true;
        } on RecurrenceRuleGone {
          banner = _Banner.gone;
          failedWith = true;
        }
      },
    );
    if (!mounted) return false;
    setState(() => _saving = false);
    if (failedWith) {
      setState(() => _banner = banner);
      return false;
    }
    if (!ok) return false;
    navigator.pop(true);
    return true;
  }

  Future<void> _stop() async {
    final ruleId = _ruleId;
    if (ruleId == null || _saving) return;
    final navigator = Navigator.of(context);
    final stopped = await stopRepeatingFlow(
      context,
      ref,
      ruleId: ruleId,
      title: _taskTitle,
    );
    if (stopped && mounted) {
      setState(() => _initial = _draft);
      _initialPaused = _paused;
      navigator.pop(true);
    }
  }

  Future<void> _delete() async {
    final taskId = widget.taskId;
    if (taskId == null || _saving) return;
    final navigator = Navigator.of(context);
    final deleted = await deleteSeriesFlow(
      context,
      ref,
      taskId: taskId,
      title: _taskTitle,
    );
    if (deleted && mounted) {
      // Nothing left to guard: close without the unsaved prompt.
      setState(() => _initial = _draft);
      _initialPaused = _paused;
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (_loadError != null) {
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfValidationMessage(
          kind: TfValidationKind.error,
          message: l10n.rruleLoadFailed,
        ),
      );
    }
    if (!_loaded) {
      return Padding(
        padding: const EdgeInsets.all(TfSpacing.s5),
        child: TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4),
      );
    }
    final today = ref.watch(todayProvider);
    final check = _check;
    final wide = MediaQuery.sizeOf(context).width >= _twoColumnWidth + 80;

    return UnsavedGuard(
      dirty: _dirty && !_saving,
      onSave: _save,
      child: LayoutBuilder(
        builder: (context, box) {
          final twoColumns = wide && box.maxWidth >= _twoColumnWidth;
          final fields = _fields(context, check, today);
          final preview = RecurrencePreview(
            // The preview needs only the rule's own fields, not the title.
            rule: checkDraft(_draft).rule,
            today: today,
            count: twoColumns ? previewCountWide : previewCountCompact,
          );
          return Column(
            children: [
              Expanded(
                child: twoColumns
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 11,
                            child: ListView(
                              padding: const EdgeInsets.all(TfSpacing.s5),
                              children: fields,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: TfColorSet.of(context).borderDivider,
                          ),
                          Expanded(
                            flex: 9,
                            child: ListView(
                              padding: const EdgeInsets.all(TfSpacing.s5),
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    l10n.rrulePreviewTitle,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                const SizedBox(height: TfSpacing.s4),
                                preview,
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView(
                        padding: const EdgeInsets.all(TfSpacing.s5),
                        children: fields,
                      ),
              ),
              if (!twoColumns) _compactPreview(context, preview),
              _footer(context),
            ],
          );
        },
      ),
    );
  }

  /// The collapsible preview pinned above the save bar on narrow layouts.
  Widget _compactPreview(BuildContext context, Widget preview) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final screenHeight = MediaQuery.sizeOf(context).height;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surfaceSubtle,
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _previewOpen,
            label: l10n.rrulePreviewToggle,
            excludeSemantics: true,
            child: TfInteractive(
              onActivate: () => setState(() => _previewOpen = !_previewOpen),
              builder: (context, state) => Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TfSpacing.s5,
                  vertical: TfSpacing.s3,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        key: const ValueKey('rule-preview-toggle'),
                        l10n.rrulePreviewTitle,
                        style: text.labelLarge,
                      ),
                    ),
                    RotatedBox(
                      quarterTurns: _previewOpen ? 2 : 0,
                      child: Icon(
                        TfIcons.expandMore,
                        size: TfIcons.dense,
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_previewOpen)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screenHeight * 0.35),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  TfSpacing.s5,
                  0,
                  TfSpacing.s5,
                  TfSpacing.s4,
                ),
                child: preview,
              ),
            ),
        ],
      ),
    );
  }

  String? _problemText(AppLocalizations l10n, RuleCheck check, RuleField f) {
    if (!_showProblems) return null;
    return switch (check.problems[f]) {
      null => null,
      RuleProblem.titleRequired => l10n.rruleErrTitle,
      RuleProblem.intervalInvalid => l10n.rruleErrInterval,
      RuleProblem.intervalTooLarge => l10n.rruleErrIntervalLarge(
          ruleMaxInterval,
        ),
      RuleProblem.endDateMissing => l10n.rruleErrEndDateMissing,
      RuleProblem.endBeforeStart => l10n.rruleErrEndBeforeStart,
      RuleProblem.countInvalid => l10n.rruleErrCount,
      RuleProblem.countTooLarge => l10n.rruleErrCountLarge(ruleMaxCount),
    };
  }

  List<Widget> _fields(BuildContext context, RuleCheck check, LocalDate today) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final labels = datePickerLabels(context);
    String? err(RuleField f) => _problemText(l10n, check, f);
    final bannerText = switch (_banner) {
      null => null,
      _Banner.alreadyExists => l10n.rruleBannerExists,
      _Banner.gone => l10n.rruleBannerGone,
      _Banner.taskGone => l10n.rruleBannerTaskGone,
    };
    final blocked = _banner == _Banner.taskGone;

    return [
      if (bannerText != null) ...[
        TfBanner(
          key: const ValueKey('rule-banner'),
          kind: TfBannerKind.error,
          message: bannerText,
        ),
        const SizedBox(height: TfSpacing.s4),
      ],
      if (_willHostTask && _banner != _Banner.taskGone) ...[
        TfBanner(
          key: const ValueKey('rule-host-notice'),
          kind: TfBannerKind.info,
          message: l10n.rstopNotice,
        ),
        const SizedBox(height: TfSpacing.s4),
      ],
      if (_newSeries)
        TfFormField(
          label: l10n.rruleFieldTitle,
          errorText: err(RuleField.title),
          reserveErrorSpace: false,
          child: TfTextField(
            key: const ValueKey('rule-title'),
            controller: _title,
            autofocus: true,
            semanticLabel: l10n.rruleFieldTitle,
            hintText: l10n.rruleTitleHint,
            hasError: err(RuleField.title) != null,
            reserveErrorSpace: false,
            textInputAction: TextInputAction.next,
            onChanged: (v) => _edit((d) => d.copyWith(title: v)),
          ),
        )
      else
        Padding(
          padding: const EdgeInsets.only(bottom: TfSpacing.s2),
          child: Text(
            key: const ValueKey('rule-task-title'),
            _taskTitle,
            style: text.titleMedium,
          ),
        ),
      const SizedBox(height: TfSpacing.s4),
      TfFormField(
        label: l10n.rruleFieldFrequency,
        reserveErrorSpace: false,
        child: TfSelect<Frequency>(
          key: const ValueKey('rule-frequency'),
          options: [
            for (final f in Frequency.values)
              TfSelectOption(value: f, label: frequencyName(l10n, f)),
          ],
          value: _draft.frequency,
          semanticLabel: l10n.rruleFieldFrequency,
          sheetTitle: l10n.rruleFieldFrequency,
          emptyMessage: l10n.rruleFieldFrequency,
          reserveErrorSpace: false,
          onChanged:
              blocked ? null : (f) => _edit((d) => d.copyWith(frequency: f)),
        ),
      ),
      if (_draft.frequency == Frequency.custom) ...[
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.rruleFieldInterval,
          errorText: err(RuleField.interval),
          helpText: l10n.rruleIntervalHelp,
          reserveErrorSpace: false,
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: TfTextField(
                  key: const ValueKey('rule-interval'),
                  controller: _interval,
                  semanticLabel: l10n.rruleFieldInterval,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hasError: err(RuleField.interval) != null,
                  reserveErrorSpace: false,
                  onChanged: (v) => _edit((d) => d.copyWith(interval: v)),
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              Text(l10n.rruleIntervalUnit, style: text.bodyMedium),
            ],
          ),
        ),
      ],
      const SizedBox(height: TfSpacing.s4),
      TfFormField(
        label: l10n.rruleFieldStart,
        errorText: err(RuleField.startDate),
        reserveErrorSpace: false,
        child: TfDateField(
          key: const ValueKey('rule-start'),
          value: toTfDate(_draft.startDate),
          displayText: dateText(context, _draft.startDate),
          hintText: l10n.rruleDateHint,
          semanticLabel: l10n.rruleFieldStart,
          labels: labels,
          today: tfToday(today),
          reserveErrorSpace: false,
          onChanged: blocked
              ? null
              : (d) {
                  final next = fromTfDate(d);
                  if (next != null) _edit((x) => x.copyWith(startDate: next));
                },
        ),
      ),
      const SizedBox(height: TfSpacing.s4),
      TfFormField(
        label: l10n.rruleFieldEnd,
        reserveErrorSpace: false,
        child: TfSegmentedControl<RuleEndKind>(
          key: const ValueKey('rule-end-kind'),
          semanticLabel: l10n.rruleFieldEnd,
          value: _draft.endKind,
          segments: [
            TfSegment(value: RuleEndKind.never, label: l10n.rruleEndNever),
            TfSegment(value: RuleEndKind.onDate, label: l10n.rruleEndOnDate),
            TfSegment(value: RuleEndKind.afterCount, label: l10n.rruleEndAfter),
          ],
          onChanged:
              blocked ? null : (k) => _edit((d) => d.copyWith(endKind: k)),
        ),
      ),
      if (_draft.endKind == RuleEndKind.onDate) ...[
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.rruleFieldEndDate,
          errorText: err(RuleField.endDate),
          reserveErrorSpace: false,
          child: TfDateField(
            key: const ValueKey('rule-end-date'),
            value: toTfDate(_draft.endDate),
            displayText: _draft.endDate == null
                ? null
                : dateText(context, _draft.endDate!),
            hintText: l10n.rruleDateHint,
            semanticLabel: l10n.rruleFieldEndDate,
            labels: labels,
            today: tfToday(today),
            hasError: err(RuleField.endDate) != null,
            reserveErrorSpace: false,
            onChanged: (d) => _edit((x) => x.copyWith(endDate: fromTfDate(d))),
          ),
        ),
      ],
      if (_draft.endKind == RuleEndKind.afterCount) ...[
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.rruleFieldCount,
          errorText: err(RuleField.count),
          reserveErrorSpace: false,
          child: Row(
            children: [
              SizedBox(
                width: 120,
                child: TfTextField(
                  key: const ValueKey('rule-count'),
                  controller: _count,
                  semanticLabel: l10n.rruleFieldCount,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  hasError: err(RuleField.count) != null,
                  reserveErrorSpace: false,
                  onChanged: (v) => _edit((d) => d.copyWith(count: v)),
                ),
              ),
              const SizedBox(width: TfSpacing.s3),
              Text(l10n.rruleCountUnit, style: text.bodyMedium),
            ],
          ),
        ),
      ],
      if (_newSeries) ...[
        const SizedBox(height: TfSpacing.s4),
        TfFormField(
          label: l10n.rruleFieldPriority,
          reserveErrorSpace: false,
          child: TfSelect<Priority>(
            key: const ValueKey('rule-priority'),
            options: [
              for (final p in Priority.values)
                TfSelectOption(value: p, label: priorityName(l10n, p)),
            ],
            value: _priority,
            semanticLabel: l10n.rruleFieldPriority,
            sheetTitle: l10n.rruleFieldPriority,
            emptyMessage: l10n.rruleFieldPriority,
            reserveErrorSpace: false,
            onChanged: (p) => setState(() => _priority = p),
          ),
        ),
      ],
      if (_hasRule) ...[
        const SizedBox(height: TfSpacing.s5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfToggle(
              key: const ValueKey('rule-active'),
              value: !_paused,
              label: l10n.rruleActiveLabel,
              onChanged: (active) => setState(() => _paused = !active),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s2),
          child: Text(
            _paused ? l10n.rruleActiveOff : l10n.rruleActiveOn,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: TfSpacing.s6),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.secondary(
              key: const ValueKey('rule-stop'),
              label: l10n.rstopMenu,
              onPressed: _saving ? null : _stop,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: TfSpacing.s2),
          child: Text(
            l10n.rstopHelp,
            style: text.bodySmall?.copyWith(color: c.textSecondary),
          ),
        ),
        const SizedBox(height: TfSpacing.s5),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IntrinsicWidth(
            child: TfButton.tertiary(
              key: const ValueKey('rule-delete'),
              label: l10n.rruleDeleteButton,
              onPressed: _saving ? null : _delete,
            ),
          ),
        ),
      ],
    ];
  }

  Widget _footer(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final blocked = _banner == _Banner.taskGone;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: ActionRow(
          children: [
            TfButton.secondary(
              key: const ValueKey('rule-cancel'),
              label: l10n.rruleCancel,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            TfButton.primary(
              key: const ValueKey('rule-save'),
              label: _hasRule ? l10n.rruleSave : l10n.rruleCreate,
              disabledReason: blocked ? l10n.rruleBannerTaskGone : null,
              onPressed: _saving || blocked ? null : () => unawaited(_save()),
            ),
          ],
        ),
      ),
    );
  }
}
