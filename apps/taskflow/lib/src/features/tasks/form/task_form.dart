/// The task create/edit form (S-09, O-06): a side drawer from 1024px, a full
/// route below. [showTaskForm] is the one way to open it.
///
/// Save runs through `runWrite`: while the write is in flight the form stays
/// open, and if it fails the form is usable again with every edit intact and
/// a toast says so. Nothing is lost on failure and nothing is half-saved
/// (the coordinator writes task, subtasks, tags and reminders in one
/// transaction). Leaving with unsaved edits (close, Escape, scrim, Android
/// back) asks first.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../core/errors/error_reporter.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../core/forms/open_editors.dart';
import '../../../core/forms/unsaved_guard.dart';
import '../../../core/undo/undo_service.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../../recurrence/recurrence_actions.dart';
import '../../settings/notifications/notification_settings.dart';
import 'action_row.dart';
import 'form_labels.dart';
import 'form_providers.dart';
import 'reminders_editor.dart';
import 'subtasks_editor.dart';
import 'task_form_controller.dart';
import 'task_form_values.dart';

/// Opens the task form. Edits [taskId] when given, else creates a task
/// starting from [initial]. Resolves with the saved task's id, or null when
/// the form closed without saving.
Future<String?> showTaskForm(
  BuildContext context, {
  String? taskId,
  TaskFormInitial initial = const TaskFormInitial(),
}) {
  final l10n = context.l10n;
  return showTfPanel<String>(
    context,
    title: taskId == null ? l10n.taskFormTitleNew : l10n.taskFormTitleEdit,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.taskFormTitleEdit,
    initialWidth: 640,
    maxWidth: 720,
    builder: (_) => TaskFormPanel(taskId: taskId, initial: initial),
  );
}

class TaskFormPanel extends ConsumerStatefulWidget {
  const TaskFormPanel({
    super.key,
    this.taskId,
    this.initial = const TaskFormInitial(),
  });

  final String? taskId;
  final TaskFormInitial initial;

  @override
  ConsumerState<TaskFormPanel> createState() => _TaskFormPanelState();
}

enum _Load { loading, ready, gone }

enum _ConflictChoice { keep, reload, overwrite }

class _TaskFormPanelState extends ConsumerState<TaskFormPanel> {
  _Load _load = _Load.loading;
  TaskFormController? _c;
  TaskBundle? _bundle;

  /// `TaskBundle.version` of what the form last read; `save` refuses to
  /// overwrite a task whose version moved on.
  String? _version;
  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _titleFocus = FocusNode();
  bool? _more;
  bool _busy = false;

  bool get _editing => widget.taskId != null;

  late final OpenEditors _editors = ref.read(openEditorsProvider);

  @override
  void initState() {
    super.initState();
    _editors.opened();
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus) _c?.touchTitle();
    });
    if (_editing) {
      unawaited(_loadTask());
    } else {
      _attach(TaskFormValues.forNew(_withRemembered(widget.initial)));
    }
  }

  /// Smart defaults (P13-T01): the last project and priority fill in only
  /// what the opener left empty. Never for values carried from capture.
  TaskFormInitial _withRemembered(TaskFormInitial i) {
    if (i.carried) return i;
    final memory = ref.read(taskFormMemoryProvider);
    final projects = ref.read(formProjectsProvider).asData?.value;
    final remembered = memory.projectId;
    final project = i.projectId ??
        // Not loaded yet: the save itself refuses a project that is gone.
        (remembered != null &&
                (projects == null ||
                    projects.any((p) => p.id == remembered && !p.archived))
            ? remembered
            : null);
    return TaskFormInitial(
      title: i.title,
      projectId: project,
      priority: i.priority ?? memory.priority,
      status: i.status,
      dueDate: i.dueDate,
      dueTimeMinute: i.dueTimeMinute,
      startDate: i.startDate,
      isSomeday: i.isSomeday,
      tagIds: i.tagIds,
      pendingTags: i.pendingTags,
      carried: i.carried,
    );
  }

  Future<void> _loadTask() async {
    try {
      final bundle =
          await ref.read(taskSaveCoordinatorProvider).load(widget.taskId!);
      if (!mounted) return;
      if (bundle == null) {
        setState(() => _load = _Load.gone);
        return;
      }
      setState(() => _attach(TaskFormValues.fromBundle(bundle), bundle));
    } catch (error, stack) {
      ref
          .read(errorReporterProvider)
          .report(error, stack, where: 'taskForm.load');
      if (mounted) setState(() => _load = _Load.gone);
    }
  }

  /// Starts (or restarts, after a reload) editing [values]; [bundle] is the
  /// stored task they came from, when editing.
  void _attach(TaskFormValues values, [TaskBundle? bundle]) {
    _c?.removeListener(_changed);
    final old = _c;
    _c = TaskFormController(
      values,
      pendingTags: bundle == null ? widget.initial.pendingTags : const {},
      carried: bundle == null && widget.initial.carried,
      defaultReminderOffset:
          ref.read(notificationSettingsProvider).defaultOffsetMinutes,
    )..addListener(_changed);
    // The old controller may still be notifying; dispose after this frame.
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _bundle = bundle;
    _version = bundle?.version;
    _title.text = values.title;
    _notes.text = values.notes;
    _load = _Load.ready;
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _editors.closed();
    _c?.dispose();
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  LocalDate get _today => ref.read(todayProvider);

  // ─── Actions ───────────────────────────────────────────────────────────

  Future<bool> _save({bool addAnother = false, bool close = true}) async {
    final c = _c!;
    if (!c.beginSave()) return false;
    final draft = c.draft();
    final coordinator = ref.read(taskSaveCoordinatorProvider);
    final tasks = ref.read(taskRepositoryProvider);
    final before = _bundle;
    final l10n = context.l10n;
    TaskBundle? saved;
    TaskConflict? conflict;
    String? unavailable;
    final ok = await runWrite(
      context,
      ref,
      where: 'taskForm.save',
      message: l10n.taskFormSaveFailed,
      revert: c.saveFailed,
      write: () async {
        try {
          saved = _editing
              ? await coordinator.update(
                  widget.taskId!,
                  draft,
                  expectedVersion: _version,
                )
              : await coordinator.create(draft);
        } on TaskConflict catch (found) {
          // Not a failure: the task moved on. Handled below, with a choice.
          conflict = found;
        } on ProjectUnavailable {
          unavailable = l10n.taskFormProjectGone;
        } on TagUnavailable {
          unavailable = l10n.taskFormTagGone;
        } on TaskGone {
          unavailable = l10n.taskFormTaskDeleted;
        }
      },
    );
    if (!ok || !mounted) return false;
    if (unavailable != null) {
      // Not a crash: something the draft points at is gone. The form stays
      // open and intact so the user can choose again.
      c.saveFailed();
      TfOverlayScope.maybeOf(context)?.showToast(TfToastData(
        message: unavailable!,
        dismissLabel: l10n.commonDismiss,
        kind: TfToastKind.error,
      ));
      return false;
    }
    if (conflict != null) {
      c.saveFailed();
      return _resolveConflict(conflict!, close: close);
    }
    final result = saved!;
    final id = result.task.id;
    final hlc = result.task.hlc;
    Future<bool> unchanged() async => (await tasks.find(id))?.hlc == hlc;
    if (before != null) {
      final old = before.toDraft();
      showUndoToast(
        context,
        ref,
        message: l10n.taskFormToastUpdated,
        debugLabel: 'task form edit',
        undo: UndoGuard.ifUnchanged(
          stillMatches: unchanged,
          undo: () async {
            await coordinator.update(id, old);
          },
        ),
      );
    } else {
      ref.read(taskFormMemoryProvider)
        ..projectId = result.task.projectId
        ..priority = c.values.priority;
      showUndoToast(
        context,
        ref,
        message: l10n.taskFormToastCreated,
        debugLabel: 'task form create',
        undo: UndoGuard.ifUnchanged(
          stillMatches: unchanged,
          undo: () async {
            await tasks.delete(id);
          },
        ),
      );
    }
    if (addAnother) {
      final next = TaskFormValues.forNew(
        TaskFormInitial(
          // The saved task's own id: a project created in this form has its
          // real id now, not the temporary one.
          projectId: result.task.projectId,
          priority: widget.initial.priority,
        ),
      );
      c.markSaved(next);
      _title.clear();
      _notes.clear();
      _titleFocus.requestFocus();
      return true;
    }
    if (close) Navigator.of(context).pop(id);
    return true;
  }

  /// The task changed after this form read it. Offers to keep editing, to
  /// reload (dropping the edits), or to save over the other change on purpose.
  Future<bool> _resolveConflict(TaskConflict conflict,
      {required bool close}) async {
    final l10n = context.l10n;
    final choice = await showTfDialog<_ConflictChoice>(
      context,
      barrierLabel: l10n.commonClose,
      builder: (ctx) => TfDismissOnEscape(
        child: TfDialog(
          title: l10n.taskFormConflictTitle,
          message: l10n.taskFormConflictBody,
          actions: [
            TfButton.tertiary(
              key: const ValueKey('conflict-keep'),
              label: l10n.commonUnsavedKeepEditing,
              autofocus: true,
              onPressed: () => Navigator.of(ctx).pop(_ConflictChoice.keep),
            ),
            TfButton.secondary(
              key: const ValueKey('conflict-reload'),
              label: l10n.taskFormConflictReload,
              onPressed: () => Navigator.of(ctx).pop(_ConflictChoice.reload),
            ),
            TfButton.primary(
              key: const ValueKey('conflict-overwrite'),
              label: l10n.taskFormConflictOverwrite,
              onPressed: () => Navigator.of(ctx).pop(_ConflictChoice.overwrite),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return false;
    switch (choice) {
      case _ConflictChoice.reload:
        setState(() => _attach(
              TaskFormValues.fromBundle(conflict.current),
              conflict.current,
            ));
        return false;
      case _ConflictChoice.overwrite:
        // Saving over what is there now, knowingly: the undo goes back to it.
        _bundle = conflict.current;
        _version = conflict.current.version;
        return _save(close: close);
      case _ConflictChoice.keep || null:
        return false;
    }
  }

  Future<void> _duplicate() async {
    final tasks = ref.read(taskRepositoryProvider);
    final l10n = context.l10n;
    TaskRow? copy;
    final ok = await runWrite(
      context,
      ref,
      where: 'taskForm.duplicate',
      message: l10n.taskFormDuplicateFailed,
      write: () async => copy = await tasks.duplicate(widget.taskId!),
    );
    if (!ok || !mounted) return;
    final id = copy!.id;
    final hlc = copy!.hlc;
    showUndoToast(
      context,
      ref,
      message: l10n.taskFormToastDuplicated,
      debugLabel: 'task form duplicate',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await tasks.find(id))?.hlc == hlc,
        undo: () async {
          await tasks.delete(id);
        },
      ),
    );
    Navigator.of(context).pop(id);
  }

  Future<void> _delete() async {
    if (_busy) return;
    _busy = true;
    try {
      final tasks = ref.read(taskRepositoryProvider);
      final l10n = context.l10n;
      final counts = await tasks.deleteCounts(widget.taskId!);
      if (!mounted) return;
      int n(String table) => counts.byTable[table] ?? 0;
      final known = {
        'tasks',
        'subtasks',
        'task_tags',
        'reminders',
        'recurrence_rules'
      };
      final other = counts.byTable.entries
          .where((e) => !known.contains(e.key))
          .fold<int>(0, (a, e) => a + e.value);
      final confirmed = await showTfDestructiveDialog(
        context,
        title: l10n.taskFormDeleteTitle,
        message: l10n.taskFormDeleteMessage(_c!.initial.title),
        confirmLabel: l10n.taskFormDeleteConfirm,
        cancelLabel: l10n.taskFormCancel,
        consequences: [
          TfConsequence(label: l10n.taskFormDeleteTask, count: '${n('tasks')}'),
          if (n('subtasks') > 0)
            TfConsequence(
                label: l10n.taskFormDeleteSubtasks, count: '${n('subtasks')}'),
          if (n('task_tags') > 0)
            TfConsequence(
                label: l10n.taskFormDeleteTags, count: '${n('task_tags')}'),
          if (n('reminders') > 0)
            TfConsequence(
                label: l10n.taskFormDeleteReminders,
                count: '${n('reminders')}'),
          if (n('recurrence_rules') > 0)
            TfConsequence(
                label: l10n.taskFormDeleteRules,
                count: '${n('recurrence_rules')}'),
          if (other > 0)
            TfConsequence(label: l10n.taskFormDeleteOther, count: '$other'),
        ],
      );
      if (!confirmed || !mounted) return;
      // Captured before the form closes: the toast outlives this widget.
      final toaster = UndoToaster(context, ref);
      final tombstones = ref.read(tombstoneServiceProvider);
      final id = widget.taskId!;
      SubtreeCounts? deleted;
      final ok = await runWrite(
        context,
        ref,
        where: 'taskForm.delete',
        message: l10n.taskFormDeleteFailed,
        write: () async {
          deleted = await tasks.delete(id);
        },
      );
      if (!ok || !mounted) return;
      // Revives the task and its subtree only if the root still carries the
      // stamp this delete wrote; anything else is the localised "changed".
      toaster.show(
        message: l10n.taskFormToastDeleted,
        debugLabel: 'task form delete',
        undo: guardedRestore(
          tombstones,
          'tasks',
          id,
          deleteHlc: deleted?.deleteHlc,
        ),
      );
      Navigator.of(context).pop();
    } finally {
      _busy = false;
    }
  }

  // ─── Inline creation for the pickers ───────────────────────────────────

  /// "Create project" in the picker. Nothing is written: the project is
  /// created inside the save, with the task, so cancelling leaves no orphan.
  Future<TfEntityOption<String>?> _createProject(String name) async {
    final c = _c!;
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final id = c.addPendingProject(clean);
    return TfEntityOption(value: id, label: clean);
  }

  Future<TfEntityOption<String>?> _createTag(String name) async {
    final c = _c!;
    final clean = name.trim();
    if (clean.isEmpty) return null;
    final id = c.addPendingTag(clean);
    return TfEntityOption(value: id, label: clean);
  }

  // ─── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final insets = MediaQuery.viewInsetsOf(context).bottom;
    final Widget body;
    switch (_load) {
      case _Load.loading:
        body = Padding(
          padding: const EdgeInsets.all(TfSpacing.s6),
          child: TfSkeleton(
            semanticLabel: l10n.commonLoading,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TfSkeletonBlock(height: 40),
                SizedBox(height: TfSpacing.s5),
                TfSkeletonLines(lines: 4),
              ],
            ),
          ),
        );
      case _Load.gone:
        body = Padding(
          padding: const EdgeInsets.all(TfSpacing.s6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.taskFormGoneTitle,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: TfSpacing.s3),
              Text(l10n.taskFormGoneBody),
              const SizedBox(height: TfSpacing.s5),
              TfButton.secondary(
                label: l10n.commonClose,
                autofocus: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        );
      case _Load.ready:
        body = _form(context);
    }
    return Padding(
      padding: EdgeInsets.only(bottom: insets),
      child: body,
    );
  }

  Widget _form(BuildContext context) {
    final l10n = context.l10n;
    final c = _c!;
    final v = c.values;
    final errors = c.errors;
    final c0 = TfColorSet.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final more = (_more ?? (wide || c.initial.hasAdvancedValues)) ||
        (c.showErrors && errors.hasAdvanced);
    final projects = ref.watch(formProjectsProvider);
    final tags = ref.watch(formTagsProvider);
    final today = _today;

    String? saveReason;
    if (!c.isValid) {
      saveReason = errors.title != null
          ? l10n.taskFormSaveDisabledTitle
          : l10n.taskFormSaveDisabledFix;
    } else if (_editing && !c.isDirty) {
      saveReason = l10n.taskFormSaveDisabledNoChange;
    }
    final canSave = saveReason == null && !c.saving;

    String? dueError;
    if (errors.dueDate == TaskFormIssue.dueBeforeStart && c.showErrors) {
      dueError = l10n.taskFormErrDueBeforeStart;
    }
    String? titleError;
    if (c.showTitleError) {
      titleError = switch (errors.title) {
        TaskFormIssue.titleBlank => l10n.taskFormErrTitleBlank,
        TaskFormIssue.titleTooLong =>
          l10n.taskFormErrTitleTooLong(taskTitleMaxLength),
        _ => null,
      };
    }
    final estimateError =
        errors.estimate == null ? null : l10n.taskFormErrEstimateTooLong;

    final projectOptions = [
      for (final p in projects.value ?? const <ProjectRow>[])
        if (p.status != ProjectStatus.archived.dbValue || p.id == v.projectId)
          TfEntityOption<String>(value: p.id, label: p.name),
      for (final e in c.pendingProjects.entries)
        TfEntityOption<String>(value: e.key, label: e.value),
    ];
    final tagOptions = [
      for (final t in tags.value ?? const <TagRow>[])
        TfEntityOption<String>(value: t.id, label: t.name),
      for (final e in c.pendingTags.entries)
        TfEntityOption<String>(value: e.key, label: e.value),
    ];

    Widget pair(Widget a, Widget b) => LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 420
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: a),
                    const SizedBox(width: TfSpacing.s4),
                    Expanded(child: b),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [a, const SizedBox(height: TfSpacing.s4), b],
                ),
        );

    const gap = SizedBox(height: TfSpacing.s5);

    final dueField = TfFormField(
      label: l10n.taskFormFieldDueDate,
      errorText: dueError,
      reserveErrorSpace: false,
      child: TfDateField(
        key: const ValueKey('task-due'),
        value: toTfDate(v.dueDate),
        displayText: v.dueDate == null ? null : dateText(context, v.dueDate!),
        hintText: l10n.taskFormDateHint,
        semanticLabel: l10n.taskFormFieldDueDate,
        labels: datePickerLabels(context),
        today: tfToday(today),
        hasError: dueError != null,
        reserveErrorSpace: false,
        onChanged: (d) => c.setDueDate(fromTfDate(d)),
      ),
    );
    final timeField = TfFormField(
      label: l10n.taskFormFieldDueTime,
      reserveErrorSpace: false,
      child: TfTimeField(
        value: v.dueTimeMinute,
        hintText: l10n.taskFormTimeHint,
        semanticLabel: l10n.taskFormFieldDueTime,
        labels: timePickerLabels(context),
        is24Hour: uses24Hour(context),
        reserveErrorSpace: false,
        disabledReason:
            v.dueDate == null ? l10n.taskFormDueTimeNeedsDate : null,
        onChanged: v.dueDate == null ? null : c.setDueTime,
      ),
    );

    final basic = <Widget>[
      TfFormField(
        label: l10n.taskFormFieldTitle,
        markerText: l10n.taskFormRequired,
        errorText: titleError,
        reserveErrorSpace: false,
        child: TfTextField(
          key: const ValueKey('task-title'),
          controller: _title,
          focusNode: _titleFocus,
          autofocus: !_editing,
          hintText: l10n.taskFormTitleHint,
          semanticLabel: l10n.taskFormFieldTitle,
          hasError: titleError != null,
          reserveErrorSpace: false,
          textInputAction: TextInputAction.done,
          inputFormatters: titleFormatters,
          contentDirection: true,
          foldPastedLineBreaks: true,
          onChanged: c.setTitle,
          onSubmitted: (_) => _trySave(),
        ),
      ),
      gap,
      TfFormField(
        label: l10n.taskFormFieldNotes,
        reserveErrorSpace: false,
        child: TfTextArea(
          key: const ValueKey('task-notes'),
          controller: _notes,
          hintText: l10n.taskFormNotesHint,
          semanticLabel: l10n.taskFormFieldNotes,
          reserveErrorSpace: false,
          contentDirection: true,
          onChanged: c.setNotes,
        ),
      ),
      gap,
      TfFormField(
        label: l10n.taskFormFieldProject,
        reserveErrorSpace: false,
        child: TfEntityPicker<String>.single(
          key: const ValueKey('task-project'),
          options: projectOptions,
          value: v.projectId,
          onChanged: c.setProject,
          labels: projectPickerLabels(context),
          semanticLabel: l10n.taskFormFieldProject,
          hintText: l10n.taskFormProjectHint,
          loading: projects.isLoading,
          onCreate: _createProject,
          reserveErrorSpace: false,
        ),
      ),
      gap,
      TfFormField(
        label: l10n.taskFormFieldTags,
        reserveErrorSpace: false,
        child: TfEntityPicker<String>.multiple(
          key: const ValueKey('task-tags'),
          options: tagOptions,
          values: v.tagIds.toList(),
          onChanged: c.setTags,
          labels: tagPickerLabels(context),
          semanticLabel: l10n.taskFormFieldTags,
          hintText: l10n.taskFormTagsHint,
          loading: tags.isLoading,
          onCreate: _createTag,
          reserveErrorSpace: false,
        ),
      ),
      gap,
      pair(
        TfFormField(
          label: l10n.taskFormFieldStatus,
          reserveErrorSpace: false,
          child: TfSelect<TaskStatus>(
            key: const ValueKey('task-status'),
            semanticLabel: l10n.taskFormFieldStatus,
            emptyMessage: '',
            value: v.status,
            options: [
              for (final s in TaskStatus.values)
                TfSelectOption(value: s, label: statusName(l10n, s)),
            ],
            reserveErrorSpace: false,
            onChanged: c.setStatus,
          ),
        ),
        TfFormField(
          label: l10n.taskFormFieldPriority,
          reserveErrorSpace: false,
          child: TfSelect<Priority>(
            key: const ValueKey('task-priority'),
            semanticLabel: l10n.taskFormFieldPriority,
            emptyMessage: '',
            value: v.priority,
            options: [
              for (final p in Priority.values)
                TfSelectOption(value: p, label: priorityName(l10n, p)),
            ],
            reserveErrorSpace: false,
            onChanged: c.setPriority,
          ),
        ),
      ),
      gap,
      pair(dueField, timeField),
      gap,
      TfFormField(
        label: l10n.taskFormFieldSubtasks,
        reserveErrorSpace: false,
        child: SubtasksEditor(controller: c),
      ),
    ];

    final advanced = <Widget>[
      pair(
        TfFormField(
          label: l10n.taskFormFieldStartDate,
          reserveErrorSpace: false,
          child: TfDateField(
            key: const ValueKey('task-start'),
            value: toTfDate(v.startDate),
            displayText:
                v.startDate == null ? null : dateText(context, v.startDate!),
            hintText: l10n.taskFormDateHint,
            semanticLabel: l10n.taskFormFieldStartDate,
            labels: datePickerLabels(context),
            today: tfToday(today),
            reserveErrorSpace: false,
            onChanged: (d) => c.setStartDate(fromTfDate(d)),
          ),
        ),
        TfFormField(
          label: l10n.taskFormFieldEstimate,
          errorText: estimateError,
          reserveErrorSpace: false,
          child: TfDurationField(
            key: const ValueKey('task-estimate'),
            value: v.estimateMinutes,
            onChanged: c.setEstimate,
            invalidMessage: l10n.taskFormErrEstimateInvalid,
            semanticLabel: l10n.taskFormFieldEstimate,
            hintText: l10n.taskFormEstimateHint,
            reserveErrorSpace: false,
          ),
        ),
      ),
      gap,
      Wrap(
        spacing: TfSpacing.s6,
        runSpacing: TfSpacing.s3,
        children: [
          TfToggle(
            key: const ValueKey('task-someday'),
            value: v.isSomeday,
            label: l10n.taskFormSomeday,
            onChanged: c.setSomeday,
          ),
          TfToggle(
            key: const ValueKey('task-pinned'),
            value: v.isPinned,
            label: l10n.taskFormPinned,
            onChanged: c.setPinned,
          ),
        ],
      ),
      if (v.isSomeday && v.dueDate != null) ...[
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.taskFormSomedayNote,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: c0.textMuted),
        ),
      ],
      gap,
      TfFormField(
        label: l10n.taskFormFieldReminders,
        reserveErrorSpace: false,
        child: RemindersEditor(controller: c, today: today),
      ),
      gap,
      _RecurrenceSection(taskId: widget.taskId, title: c.initial.title),
    ];

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...basic,
        gap,
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.tertiary(
            key: const ValueKey('task-more'),
            label: more ? l10n.taskFormMoreHide : l10n.taskFormMoreShow,
            onPressed: () => setState(() => _more = !more),
          ),
        ),
        if (more) ...[gap, ...advanced],
        if (_editing) ...[
          const SizedBox(height: TfSpacing.s6),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.secondary(
                key: const ValueKey('task-duplicate'),
                label: l10n.taskFormDuplicate,
                disabledReason: l10n.taskFormDuplicateDisabled,
                onPressed: c.isDirty || c.saving ? null : _duplicate,
              ),
              TfButton.destructive(
                key: const ValueKey('task-delete'),
                label: l10n.taskFormDelete,
                onPressed: c.saving ? null : _delete,
              ),
            ],
          ),
        ],
      ],
    );

    final cancel = TfButton.secondary(
      key: const ValueKey('task-cancel'),
      label: l10n.taskFormCancel,
      onPressed: () => Navigator.of(context).maybePop(),
    );
    final saveAdd = TfButton.secondary(
      key: const ValueKey('task-save-add'),
      label: l10n.taskFormSaveAndAdd,
      disabledReason: saveReason,
      onPressed: canSave ? () => _save(addAnother: true) : null,
    );
    final save = TfButton.primary(
      key: const ValueKey('task-save'),
      label: l10n.taskFormSave,
      disabledReason: saveReason,
      onPressed: canSave ? _save : null,
    );
    final footer = DecoratedBox(
      decoration: BoxDecoration(
        color: c0.surface,
        border: Border(top: BorderSide(color: c0.borderDivider)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(TfSpacing.s4),
        child: LayoutBuilder(
          builder: (context, box) {
            // Three buttons fit one row from 440; below that "Save and add
            // another" goes on its own line above Cancel and Save, which
            // keep sharing a row when they fit. A phone's save bar stays two
            // buttons tall, not three.
            final narrow = box.maxWidth < 440 && !_editing;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (narrow) ...[saveAdd, const SizedBox(height: TfSpacing.s3)],
                ActionRow(
                  children: [
                    cancel,
                    if (!_editing && !narrow) saveAdd,
                    save,
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );

    return UnsavedGuard(
      dirty: c.isDirty,
      onSave: () => _save(close: false),
      child: CallbackShortcuts(
        bindings: {
          for (final a in AppShortcutRegistry.formSave.activators) a: _trySave,
        },
        child: Focus(
          autofocus: _editing,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(TfSpacing.s5),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: content,
                ),
              ),
              footer,
            ],
          ),
        ),
      ),
    );
  }

  /// Ctrl+Enter or Enter in the title: saves when valid, otherwise shows why
  /// not.
  void _trySave() {
    final c = _c!;
    if (_editing && !c.isDirty) return;
    unawaited(_save());
  }
}

class _RecurrenceSection extends ConsumerWidget {
  const _RecurrenceSection({required this.taskId, required this.title});

  final String? taskId;

  /// The saved title, for the stop-repeating confirm.
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final id = taskId;
    final launcher = ref.watch(recurrenceEditLauncherProvider);
    final rule = id == null ? null : ref.watch(formRuleProvider(id)).value;
    final reason = id == null
        ? l10n.taskFormRepeatDisabledNew
        : launcher == null
            ? l10n.taskFormRepeatDisabledLater
            : null;
    final muted = TfColorSet.of(context).textMuted;
    return TfFormField(
      label: l10n.taskFormFieldRepeat,
      reserveErrorSpace: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (rule == null)
            Text(l10n.taskFormRepeatNone)
          else
            TfRecurrenceSummary(
              summary: rule.rule.describeFull(),
              state: rule.isPaused
                  ? TfRecurrenceState.paused
                  : TfRecurrenceState.active,
              stateLabel: rule.isPaused ? l10n.taskFormRepeatPaused : null,
            ),
          const SizedBox(height: TfSpacing.s3),
          TfButton.secondary(
            key: const ValueKey('task-repeat-edit'),
            label: l10n.taskFormRepeatEdit,
            disabledReason: reason,
            onPressed: reason != null || id == null
                ? null
                : () => launcher!.open(context, taskId: id),
          ),
          if (rule != null)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: TfButton.tertiary(
                key: const ValueKey('task-repeat-stop'),
                label: l10n.rstopMenu,
                onPressed: () => stopRepeatingFlow(
                  context,
                  ref,
                  ruleId: rule.id,
                  title: title,
                ),
              ),
            ),
          if (reason != null)
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s2),
              child: Text(
                reason,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: muted),
              ),
            ),
        ],
      ),
    );
  }
}
