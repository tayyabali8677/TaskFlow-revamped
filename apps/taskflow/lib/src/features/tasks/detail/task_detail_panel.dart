/// The task detail (S-08): everything about one task, edited in place.
///
/// Every field saves as it is changed through `TaskRepository.bulkUpdate` (one
/// transaction, stamped by the repository). Notes and the title are text, so
/// they save after a short pause and show a visible saved or unsaved state;
/// text that is typed is never lost: it is flushed when the panel closes, when
/// the route pops and when the panel is disposed.
///
/// The task is watched live. A change that did not come from this panel (an
/// import, another screen, later another device) refreshes what is shown and
/// says so in a banner. If the person has unsaved text edits at that moment
/// the panel asks instead of overwriting either side.
///
/// Not built, because no data model backs them: assignee, comments,
/// attachments, links and relations, time zone, votes, custom fields, story
/// points, colour and cover, an activity feed (only the created and edited
/// times that exist), and time logged (arrives with focus sessions).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../core/errors/error_reporter.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../core/routes/unavailable_route_state.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../form/form_labels.dart' show offsetLabel, titleFormatters;
import '../form/form_providers.dart';
import '../../projects/projects_providers.dart';
import '../form/task_form.dart';
import '../task_actions.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';
import '../tasks_providers.dart';
import 'detail_providers.dart';
import 'subtasks_section.dart';

/// How long typing must pause before notes are saved.
const Duration notesAutosaveDelay = Duration(milliseconds: 800);

enum NotesSave { saved, unsaved, saving, failed }

class TaskDetailPanel extends ConsumerStatefulWidget {
  const TaskDetailPanel({
    super.key,
    required this.taskId,
    required this.onClose,
    this.embedded = false,
  });

  final String taskId;

  /// Leaves the detail (back to the list).
  final VoidCallback onClose;

  /// True in the desktop drawer (close button), false as a full route (back
  /// button).
  final bool embedded;

  @override
  ConsumerState<TaskDetailPanel> createState() => _TaskDetailPanelState();
}

class _TaskDetailPanelState extends ConsumerState<TaskDetailPanel> {
  // Read in initState: dispose must not touch `ref`.
  late final TaskRepository _repo;
  late final ErrorReporter _reporter;
  late final TaskActions _actions = TaskActions(() => context, ref);

  final _title = TextEditingController();
  final _notes = TextEditingController();
  final _titleFocus = FocusNode(debugLabel: 'detail title');
  final _notesFocus = FocusNode(debugLabel: 'detail notes');
  final _rootFocus = FocusNode(debugLabel: 'detail root');

  /// The row the editors were last brought in line with.
  TaskRow? _baseline;

  /// The newest row the stream delivered.
  TaskRow? _latest;

  /// Stamps this panel's own writes produced, so its own changes arriving back
  /// through the stream are not mistaken for changes made elsewhere.
  final Set<String> _ownHlcs = {};
  int _inflight = 0;

  NotesSave _notesState = NotesSave.saved;
  Timer? _debounce;

  /// An outside change that arrived while there were unsaved text edits.
  TaskRow? _conflict;

  bool _conflictTitle = false;
  bool _conflictNotes = false;

  /// An outside change was applied: show the notice until dismissed.
  bool _changedNotice = false;

  bool _disposed = false;

  String get _id => widget.taskId;

  bool get _titleDirty =>
      _baseline != null && _title.text.trim() != _baseline!.title;
  bool get _notesDirty =>
      _baseline != null && _notes.text != (_baseline!.notes ?? '');
  bool get _hasUnsaved =>
      _titleDirty ||
      _notesDirty ||
      _notesState == NotesSave.saving ||
      _notesState == NotesSave.failed;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(taskRepositoryProvider);
    _reporter = ref.read(errorReporterProvider);
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus) _commitTitle();
    });
    ref.listenManual<AsyncValue<TaskRow?>>(
      taskByIdProvider(_id),
      (previous, next) {
        final row = next.value;
        if (row == null) return;
        _latest = row;
        _handleRow(row);
      },
      fireImmediately: true,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    // Text that was typed is never lost to a pop: write what is pending with
    // the repository captured at start (no widget state is read after this).
    final base = _baseline;
    if (base != null) {
      final patch = TaskPatch(
        title: _titleDirty && _title.text.trim().isNotEmpty
            ? PatchValue(_title.text.trim())
            : const PatchValue.absent(),
        notes: _notesDirty
            ? PatchValue(_notes.text.isEmpty ? null : _notes.text)
            : const PatchValue.absent(),
      );
      if (!patch.isEmpty) {
        unawaited(
          _repo.bulkUpdate({_id}, patch).then<void>((_) {}).catchError(
                (Object error, StackTrace stack) =>
                    _reporter.report(error, stack, where: 'detail.flush'),
              ),
        );
      }
    }
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    _notesFocus.dispose();
    _rootFocus.dispose();
    super.dispose();
  }

  // ─── Live row, changed elsewhere ───────────────────────────────────────

  void _handleRow(TaskRow row) {
    final base = _baseline;
    if (base == null) {
      _adopt(row);
      return;
    }
    if (row.hlc == base.hlc) return;
    if (_ownHlcs.contains(row.hlc)) {
      _adopt(row);
      return;
    }
    // A write of ours is still settling: judge once it has (its own stamp may
    // be the newer row).
    if (_inflight > 0) return;
    if (_titleDirty || _notesDirty) {
      _conflictTitle = _titleDirty;
      _conflictNotes = _notesDirty;
      if (mounted) setState(() => _conflict = row);
    } else {
      _adopt(row);
      if (mounted) setState(() => _changedNotice = true);
    }
  }

  /// Brings the editors to [row], keeping text the person is still typing.
  void _adopt(TaskRow row) {
    final keepTitle = _titleDirty;
    final keepNotes = _notesDirty;
    _baseline = row;
    if (!keepTitle && _title.text != row.title) _title.text = row.title;
    final notes = row.notes ?? '';
    if (!keepNotes && _notes.text != notes) _notes.text = notes;
    if (!keepNotes && _notesState != NotesSave.saving) {
      _notesState = NotesSave.saved;
    }
    if (mounted) setState(() {});
  }

  void _afterWrite() {
    if (_inflight == 0 && _latest != null && !_disposed) {
      _handleRow(_latest!);
    }
  }

  void _keepMine() {
    final row = _conflict;
    if (row == null) return;
    setState(() {
      _conflict = null;
      _baseline = row;
      // Only what was being edited is kept; the rest follows the new version.
      if (!_conflictTitle) _title.text = row.title;
      if (!_conflictNotes) _notes.text = row.notes ?? '';
      _changedNotice = true;
    });
    if (_notesDirty) _scheduleNotes();
    if (_titleDirty) _commitTitle();
  }

  void _useLatest() {
    final row = _conflict;
    if (row == null) return;
    _debounce?.cancel();
    setState(() {
      _conflict = null;
      _baseline = row;
      _title.text = row.title;
      _notes.text = row.notes ?? '';
      _notesState = NotesSave.saved;
      _changedNotice = true;
    });
  }

  // ─── Writes ────────────────────────────────────────────────────────────

  /// Writes [patch] through the repository. Returns true when it was
  /// applied; on failure the caller's [runWrite] reports and the UI, which
  /// renders from the live row, shows the old value again.
  Future<void> _writePatch(TaskPatch patch) async {
    _inflight++;
    try {
      final result = await _repo.bulkUpdate({_id}, patch);
      if (!result.isComplete || result.updated.isEmpty) {
        throw StateError('detail write refused: ${result.failed}');
      }
      final hlc = result.hlcs[_id];
      if (hlc != null) _ownHlcs.add(hlc);
    } finally {
      _inflight--;
    }
  }

  Future<bool> _field(TaskPatch patch, {String where = 'detail.field'}) async {
    final ok = await runWrite(
      context,
      ref,
      where: where,
      message: context.l10n.taskdetailSaveFailed,
      write: () => _writePatch(patch),
    );
    _afterWrite();
    return ok;
  }

  Future<void> _commitTitle() async {
    final base = _baseline;
    if (base == null || _conflict != null) return;
    final value = _title.text.trim();
    if (value.isEmpty) {
      _title.text = base.title; // a blank title is not a rename
      return;
    }
    if (value == base.title) return;
    final ok = await _field(
      TaskPatch(title: PatchValue(value)),
      where: 'detail.title',
    );
    if (!ok && mounted && !_titleFocus.hasFocus) {
      _title.text = _latest?.title ?? base.title;
    }
  }

  void _notesChanged(String _) {
    setState(() {
      _notesState = _notesDirty ? NotesSave.unsaved : NotesSave.saved;
    });
    if (_notesDirty) _scheduleNotes();
  }

  void _scheduleNotes() {
    _debounce?.cancel();
    if (_conflict != null) return; // never write over what was not seen
    _debounce = Timer(notesAutosaveDelay, () => unawaited(_saveNotes()));
  }

  /// Saves the notes now (also the retry after a failure).
  Future<bool> _saveNotes() async {
    _debounce?.cancel();
    if (_disposed || _baseline == null) return true;
    final text = _notes.text;
    if (text == (_baseline!.notes ?? '') && _notesState != NotesSave.failed) {
      return true;
    }
    setState(() => _notesState = NotesSave.saving);
    try {
      await _writePatch(
        TaskPatch(notes: PatchValue(text.isEmpty ? null : text)),
      );
      if (_disposed) return true;
      setState(() {
        _notesState = _notes.text == text ? NotesSave.saved : NotesSave.unsaved;
      });
      _afterWrite();
      if (_notesState == NotesSave.unsaved) _scheduleNotes();
      return true;
    } catch (error, stack) {
      _reporter.report(error, stack, where: 'detail.notes');
      if (!_disposed) setState(() => _notesState = NotesSave.failed);
      _afterWrite();
      return false;
    }
  }

  /// Saves pending text, then leaves. When the notes cannot be saved the
  /// person decides, instead of the text disappearing.
  Future<void> _close() async {
    await _commitTitle();
    if (_notesDirty || _notesState == NotesSave.failed) {
      final ok = await _saveNotes();
      if (!ok && mounted) {
        final l10n = context.l10n;
        final choice = await showTfUnsavedChangesDialog(
          context,
          title: l10n.taskdetailUnsavedTitle,
          message: l10n.taskdetailUnsavedMessage,
          discardLabel: l10n.commonUnsavedDiscard,
          cancelLabel: l10n.commonUnsavedKeepEditing,
        );
        if (choice != TfUnsavedChoice.discard) return;
        // Discard: the pending text must not be re-flushed by dispose.
        _notes.text = _baseline?.notes ?? '';
      }
    }
    if (mounted) widget.onClose();
  }

  Future<void> _toggleComplete(TaskRow task) {
    final done = task.status.isClosed;
    return _field(
      TaskPatch(
        status: PatchValue(done ? TaskStatus.notStarted : TaskStatus.completed),
      ),
      where: 'detail.complete',
    );
  }

  Future<void> _edit(TaskRow task) async {
    // The form saves the whole task; settle typed text first so the form
    // starts from what is on screen.
    await _commitTitle();
    await _saveNotes();
    if (!mounted) return;
    await showTaskForm(context, taskId: task.id);
  }

  Future<void> _delete(TaskRow task) async {
    // Typed text is moot for a deleted task.
    _debounce?.cancel();
    final deleted = await _actions.delete({task.id});
    if (deleted && mounted) {
      _notes.text = _baseline?.notes ?? '';
      widget.onClose();
    }
  }

  // ─── Keyboard ──────────────────────────────────────────────────────────

  bool get _typing {
    final focus = FocusManager.instance.primaryFocus;
    final ctx = focus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    final kb = HardwareKeyboard.instance;
    if (k == LogicalKeyboardKey.escape) {
      if (_typing) {
        if (_titleFocus.hasFocus && _titleDirty) {
          _title.text = _baseline!.title; // Escape in the title reverts it
        }
        _rootFocus.requestFocus(); // leaving the field flushes its text
        return KeyEventResult.handled;
      }
      unawaited(_close());
      return KeyEventResult.handled;
    }
    if (_typing || kb.isControlPressed || kb.isMetaPressed || kb.isAltPressed) {
      return KeyEventResult.ignored;
    }
    final task = _latest;
    if (task == null) return KeyEventResult.ignored;
    if (k == LogicalKeyboardKey.keyE) {
      unawaited(_edit(task));
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.space) {
      unawaited(_toggleComplete(task));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ─── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final async = ref.watch(taskByIdProvider(_id));
    void toList() => widget.onClose();
    return PopScope(
      canPop: !_hasUnsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_close());
      },
      child: Focus(
        focusNode: _rootFocus,
        autofocus: true,
        onKeyEvent: _onKey,
        child: ErrorBoundary<TaskRow?>(
          value: async,
          reportAs: 'TaskDetailPanel',
          onRetry: () => ref.invalidate(taskByIdProvider(_id)),
          onBack: toList,
          data: (context, task) => task == null
              ? UnavailableRouteState(
                  actionLabel: l10n.routeUnavailableGoToTasks,
                  onAction: toList,
                )
              : _body(context, task),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, TaskRow task) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final projects = ref.watch(taskListProjectsProvider);
    final project = task.projectId == null ? null : projects[task.projectId];
    final completed = task.status.isClosed;
    final number = TaskNumber.tryParse(task.taskNumber)?.display;

    return Column(
      key: ValueKey('task-detail:$_id'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _topBar(context, task, project),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              TfSpacing.s6,
              TfSpacing.s3,
              TfSpacing.s6,
              TfSpacing.s7,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_conflict != null) _conflictBanner(context),
                if (_changedNotice && _conflict == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                    child: TfBanner(
                      key: const ValueKey('detail-changed-banner'),
                      message: l10n.taskdetailChangedElsewhere,
                      onDismiss: () => setState(() => _changedNotice = false),
                      dismissLabel: l10n.commonDismiss,
                    ),
                  ),
                _titleRow(context, task, completed),
                if (number != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      left: TfTouchTarget.desktop + TfSpacing.s3,
                      top: TfSpacing.s2,
                    ),
                    child: Text(
                      number,
                      style: text.bodySmall?.copyWith(color: c.textMuted),
                    ),
                  ),
                const SizedBox(height: TfSpacing.s6),
                _fields(context, task, project),
                const SizedBox(height: TfSpacing.s6),
                _notesSection(context),
                const SizedBox(height: TfSpacing.s6),
                SubtasksSection(taskId: task.id),
                const SizedBox(height: TfSpacing.s6),
                _meta(context, task),
                const SizedBox(height: TfSpacing.s6),
                _footerActions(context, task),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _topBar(BuildContext context, TaskRow task, ProjectRow? project) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TfSpacing.s4,
        TfSpacing.s3,
        TfSpacing.s4,
        TfSpacing.s2,
      ),
      child: Row(
        children: [
          if (!widget.embedded)
            TfIconButton(
              icon: TfIcons.back,
              semanticLabel: l10n.taskdetailBack,
              onPressed: () => unawaited(_close()),
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
              child: Text(
                project == null
                    ? l10n.taskdetailBreadcrumb
                    : l10n.taskdetailBreadcrumbIn(project.name),
                key: const ValueKey('detail-breadcrumb'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(color: c.textSecondary),
              ),
            ),
          ),
          TfButton.secondary(
            key: const ValueKey('detail-edit'),
            label: l10n.taskdetailEdit,
            onPressed: () => unawaited(_edit(task)),
          ),
          const SizedBox(width: TfSpacing.s2),
          Builder(
            builder: (ctx) => TfIconButton(
              icon: TfIcons.more,
              semanticLabel: l10n.taskdetailMore,
              onPressed: () => showTfMenu(
                ctx,
                semanticLabel: l10n.taskdetailMore,
                entries: [
                  TfMenuItem(
                    label: l10n.taskdetailDuplicate,
                    onSelected: () => _actions.duplicate(task.id),
                  ),
                  TfMenuItem(
                    label: l10n.taskdetailDelete,
                    destructive: true,
                    onSelected: () => unawaited(_delete(task)),
                  ),
                ],
              ),
            ),
          ),
          if (widget.embedded)
            TfIconButton(
              icon: TfIcons.close,
              semanticLabel: l10n.taskdetailClose,
              onPressed: () => unawaited(_close()),
            ),
        ],
      ),
    );
  }

  Widget _conflictBanner(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfBanner(
            key: const ValueKey('detail-conflict-banner'),
            kind: TfBannerKind.warning,
            title: l10n.taskdetailConflictTitle,
            message: l10n.taskdetailConflictMessage,
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                key: const ValueKey('detail-conflict-keep'),
                label: l10n.taskdetailConflictKeep,
                onPressed: _keepMine,
              ),
              TfButton.secondary(
                key: const ValueKey('detail-conflict-latest'),
                label: l10n.taskdetailConflictLatest,
                onPressed: _useLatest,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _titleRow(BuildContext context, TaskRow task, bool completed) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: TfTouchTarget.desktop,
          height: TfTouchTarget.desktop,
          child: Center(
            child: TfCheckboxBare(
              key: const ValueKey('detail-complete'),
              value: completed,
              onChanged: (_) => unawaited(_toggleComplete(task)),
              semanticLabel: completed
                  ? l10n.tasklistReopenLabel(task.title)
                  : l10n.tasklistCompleteLabel(task.title),
            ),
          ),
        ),
        const SizedBox(width: TfSpacing.s3),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s2),
            child: TextField(
              key: const ValueKey('detail-title'),
              controller: _title,
              focusNode: _titleFocus,
              inputFormatters: titleFormatters,
              maxLines: null,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _rootFocus.requestFocus(),
              style: text.headlineSmall?.copyWith(
                color: completed ? c.textMuted : c.textPrimary,
                decoration: completed ? TextDecoration.lineThrough : null,
              ),
              decoration: InputDecoration.collapsed(
                hintText: l10n.taskdetailTitleHint,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Fields ────────────────────────────────────────────────────────────

  Widget _fields(BuildContext context, TaskRow task, ProjectRow? project) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final tags = ref.watch(tagsOfTaskProvider(task.id)).value ?? const [];
    final reminders =
        ref.watch(taskRemindersProvider(task.id)).value ?? const [];
    final rule = ref.watch(formRuleProvider(task.id)).value;
    final launcher = ref.watch(recurrenceEditLauncherProvider);
    final locale = Localizations.localeOf(context).toString();

    String date(LocalDate d) =>
        DateFormat.yMMMEd(locale).format(DateTime(d.year, d.month, d.day));
    String clock(int minute) => MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay(hour: minute ~/ 60, minute: minute % 60));

    final due = task.dueDate;
    final dueText = due == null
        ? null
        : task.dueTimeMinute == null
            ? date(due)
            : l10n.taskdetailDueAt(date(due), clock(task.dueTimeMinute!));

    return Column(
      key: const ValueKey('detail-fields'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldRow(
          label: l10n.taskFormFieldStatus,
          child: TfSelect<TaskStatus>(
            key: const ValueKey('detail-status'),
            semanticLabel: l10n.taskFormFieldStatus,
            sheetTitle: l10n.taskFormFieldStatus,
            emptyMessage: l10n.taskFormFieldStatus,
            reserveErrorSpace: false,
            value: task.status,
            options: [
              for (final s in TaskStatus.values)
                TfSelectOption(value: s, label: statusName(l10n, s)),
            ],
            onChanged: (s) => _field(
              TaskPatch(status: PatchValue(s)),
              where: 'detail.status',
            ),
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldPriority,
          child: TfSelect<Priority>(
            key: const ValueKey('detail-priority'),
            semanticLabel: l10n.taskFormFieldPriority,
            sheetTitle: l10n.taskFormFieldPriority,
            emptyMessage: l10n.taskFormFieldPriority,
            reserveErrorSpace: false,
            value: task.priority,
            options: [
              for (final p in Priority.values)
                TfSelectOption(value: p, label: priorityName(l10n, p)),
            ],
            onChanged: (p) => _field(
              TaskPatch(priority: PatchValue(p)),
              where: 'detail.priority',
            ),
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldDueDate,
          child: _ValueButton(
            key: const ValueKey('detail-due'),
            semanticLabel: l10n.taskFormFieldDueDate,
            text: dueText,
            hint: l10n.taskFormDateHint,
            onOpen: (anchor) async {
              final picked =
                  await pickDueDate(anchor, today: today, current: due);
              if (picked == null) return;
              await _field(
                TaskPatch(dueDate: PatchValue(picked.date)),
                where: 'detail.due',
              );
            },
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldStartDate,
          child: _ValueButton(
            key: const ValueKey('detail-start'),
            semanticLabel: l10n.taskFormFieldStartDate,
            text: task.startDate == null ? null : date(task.startDate!),
            hint: l10n.taskFormDateHint,
            onOpen: (anchor) async {
              final picked = await pickDueDate(
                anchor,
                today: today,
                current: task.startDate,
              );
              if (picked == null) return;
              await _field(
                TaskPatch(startDate: PatchValue(picked.date)),
                where: 'detail.start',
              );
            },
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldProject,
          child: _ValueButton(
            key: const ValueKey('detail-project'),
            semanticLabel: l10n.taskFormFieldProject,
            text: project?.name,
            hint: l10n.taskFormProjectHint,
            onOpen: (anchor) async {
              final all = await ref.read(projectsAllProvider.future);
              if (!anchor.mounted) return;
              final picked = await pickProject(
                anchor,
                projects: all,
                current: task.projectId,
              );
              if (picked == null) return;
              await _field(
                TaskPatch(projectId: PatchValue(picked.id)),
                where: 'detail.project',
              );
            },
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldTags,
          child: Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final t in tags)
                TfChip.removable(
                  key: ValueKey('detail-tag-${t.id}'),
                  label: t.name,
                  color: TfPaletteColour.fromKey(t.colour)?.color,
                  removeLabel: l10n.taskdetailTagRemove(t.name),
                  onRemove: () => _removeTag(task.id, t.id),
                ),
              Builder(
                builder: (ctx) => TfChip.add(
                  key: const ValueKey('detail-tag-add'),
                  label: l10n.taskFormTagsHint,
                  onAdd: () => _addTag(ctx, task.id, tags),
                ),
              ),
            ],
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldEstimate,
          child: TfDurationField(
            key: ValueKey('detail-estimate-${task.estimateMinutes}'),
            value: task.estimateMinutes,
            invalidMessage: l10n.taskFormErrEstimateInvalid,
            semanticLabel: l10n.taskFormFieldEstimate,
            hintText: l10n.taskFormEstimateHint,
            reserveErrorSpace: false,
            onChanged: (m) => _field(
              TaskPatch(estimateMinutes: PatchValue(m)),
              where: 'detail.estimate',
            ),
          ),
        ),
        _FieldRow(
          label: l10n.taskdetailFlags,
          child: Wrap(
            spacing: TfSpacing.s6,
            runSpacing: TfSpacing.s2,
            children: [
              TfToggle(
                key: const ValueKey('detail-pinned'),
                value: task.isPinned,
                label: l10n.taskFormPinned,
                onChanged: (v) => _field(
                  TaskPatch(isPinned: PatchValue(v)),
                  where: 'detail.pinned',
                ),
              ),
              TfToggle(
                key: const ValueKey('detail-someday'),
                value: task.isSomeday,
                label: l10n.taskFormSomeday,
                onChanged: (v) => _field(
                  TaskPatch(isSomeday: PatchValue(v)),
                  where: 'detail.someday',
                ),
              ),
            ],
          ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldReminders,
          child: reminders.isEmpty
              ? Text(
                  l10n.taskdetailNoReminders,
                  key: const ValueKey('detail-reminders'),
                  style: text.bodyMedium?.copyWith(color: c.textSecondary),
                )
              : Column(
                  key: const ValueKey('detail-reminders'),
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final r in reminders)
                      Padding(
                        padding: const EdgeInsets.only(bottom: TfSpacing.s2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              TfIcons.reminder,
                              size: TfIcons.inline,
                              color: c.textSecondary,
                            ),
                            const SizedBox(width: TfSpacing.s3),
                            Flexible(
                              child: Text(
                                _reminderText(l10n, r, date, clock),
                                style: text.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
        _FieldRow(
          label: l10n.taskFormFieldRepeat,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (rule == null)
                Text(
                  l10n.taskFormRepeatNone,
                  key: const ValueKey('detail-repeat'),
                  style: text.bodyMedium?.copyWith(color: c.textSecondary),
                )
              else
                TfRecurrenceSummary(
                  key: const ValueKey('detail-repeat'),
                  summary: rule.rule.describeFull(),
                  state: rule.isPaused
                      ? TfRecurrenceState.paused
                      : TfRecurrenceState.active,
                  stateLabel: rule.isPaused ? l10n.taskFormRepeatPaused : null,
                ),
              if (launcher != null) ...[
                const SizedBox(height: TfSpacing.s2),
                TfButton.tertiary(
                  key: const ValueKey('detail-repeat-edit'),
                  label: l10n.taskFormRepeatEdit,
                  onPressed: () => launcher.open(context, taskId: task.id),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _reminderText(
    AppLocalizations l10n,
    ReminderSpec r,
    String Function(LocalDate) date,
    String Function(int) clock,
  ) =>
      switch (r.mode) {
        ReminderMode.atDue => l10n.taskFormReminderAtDue,
        ReminderMode.beforeDue => offsetLabel(l10n, r.offsetMinutes ?? 0),
        ReminderMode.absolute => l10n.taskdetailReminderAt(
            date(r.remindDate!),
            clock(r.remindMinute!),
          ),
      };

  Future<void> _addTag(
    BuildContext anchor,
    String taskId,
    List<TagRow> current,
  ) async {
    final all = await ref.read(taskListTagsProvider.future);
    if (!anchor.mounted) return;
    final have = {for (final t in current) t.id};
    final id = await pickTag(
      anchor,
      tags: [
        for (final t in all)
          if (!have.contains(t.id)) t,
      ],
    );
    if (id == null || !mounted) return;
    await runWrite(
      context,
      ref,
      where: 'detail.tag.add',
      message: context.l10n.taskdetailSaveFailed,
      write: () async {
        await ref
            .read(taskTagRepositoryProvider)
            .add(taskId: taskId, tagId: id);
      },
    );
  }

  Future<void> _removeTag(String taskId, String tagId) => runWrite(
        context,
        ref,
        where: 'detail.tag.remove',
        message: context.l10n.taskdetailSaveFailed,
        write: () => ref
            .read(taskTagRepositoryProvider)
            .remove(taskId: taskId, tagId: tagId),
      );

  // ─── Notes ─────────────────────────────────────────────────────────────

  Widget _notesSection(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final (label, color) = switch (_notesState) {
      NotesSave.saved => (l10n.taskdetailNotesSaved, c.textMuted),
      NotesSave.unsaved => (l10n.taskdetailNotesUnsaved, c.warningText),
      NotesSave.saving => (l10n.taskdetailNotesSaving, c.textSecondary),
      NotesSave.failed => (l10n.taskdetailNotesFailed, c.dangerText),
    };
    return Column(
      key: const ValueKey('detail-notes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Semantics(
              header: true,
              child: Text(l10n.taskFormFieldNotes, style: text.titleSmall),
            ),
            const Spacer(),
            Semantics(
              liveRegion: true,
              child: Text(
                label,
                key: const ValueKey('detail-notes-state'),
                style: text.bodySmall?.copyWith(color: color),
              ),
            ),
            if (_notesState == NotesSave.failed)
              TfButton.tertiary(
                key: const ValueKey('detail-notes-retry'),
                label: l10n.errorRetry,
                onPressed: () => unawaited(_saveNotes()),
              ),
          ],
        ),
        const SizedBox(height: TfSpacing.s3),
        TfTextArea(
          key: const ValueKey('detail-notes-field'),
          controller: _notes,
          focusNode: _notesFocus,
          hintText: l10n.taskFormNotesHint,
          semanticLabel: l10n.taskFormFieldNotes,
          reserveErrorSpace: false,
          contentDirection: true,
          onChanged: _notesChanged,
        ),
      ],
    );
  }

  // ─── Activity, actions ─────────────────────────────────────────────────

  Widget _meta(BuildContext context, TaskRow task) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final fmt =
        DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_jm();
    final created = fmt.format(taskCreatedAt(task).toLocal());
    final edited =
        fmt.format(DateTime.fromMillisecondsSinceEpoch(task.updatedAt));
    final done = task.completedAt == null
        ? null
        : fmt.format(DateTime.fromMillisecondsSinceEpoch(task.completedAt!));
    final style = text.bodySmall?.copyWith(color: c.textSecondary);
    return Column(
      key: const ValueKey('detail-meta'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.taskdetailActivity, style: text.titleSmall),
        ),
        const SizedBox(height: TfSpacing.s3),
        Text(l10n.taskdetailCreated(created), style: style),
        const SizedBox(height: TfSpacing.s2),
        Text(l10n.taskdetailEdited(edited), style: style),
        if (done != null && task.status.isClosed) ...[
          const SizedBox(height: TfSpacing.s2),
          Text(l10n.taskdetailCompleted(done), style: style),
        ],
      ],
    );
  }

  Widget _footerActions(BuildContext context, TaskRow task) {
    final l10n = context.l10n;
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        TfButton.secondary(
          key: const ValueKey('detail-duplicate'),
          label: l10n.taskdetailDuplicate,
          onPressed: () => _actions.duplicate(task.id),
        ),
        TfButton.destructive(
          key: const ValueKey('detail-delete'),
          label: l10n.taskdetailDelete,
          onPressed: () => unawaited(_delete(task)),
        ),
      ],
    );
  }
}

/// A label and its control, aligned in two columns.
class _FieldRow extends StatelessWidget {
  const _FieldRow({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s3),
              child: Text(
                label,
                style: text.labelMedium?.copyWith(color: c.textSecondary),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

/// A select-shaped button that opens a picker anchored to itself.
class _ValueButton extends StatelessWidget {
  const _ValueButton({
    super.key,
    required this.semanticLabel,
    required this.text,
    required this.hint,
    required this.onOpen,
  });

  final String semanticLabel;
  final String? text;
  final String hint;
  final Future<void> Function(BuildContext anchor) onOpen;

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodyMedium;
    return Builder(
      builder: (anchor) => Semantics(
        button: true,
        label: semanticLabel,
        value: text ?? hint,
        excludeSemantics: true,
        child: TfInteractive(
          onActivate: () => unawaited(onOpen(anchor)),
          builder: (context, state) => Container(
            constraints: BoxConstraints(
              minHeight: TfDensityScope.controlHeight(context),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: TfSpacing.s4,
              vertical: TfSpacing.s2,
            ),
            decoration: BoxDecoration(
              color: state.hovered ? c.surfaceSubtle : c.surface,
              borderRadius: BorderRadius.circular(TfRadius.md),
              border: Border.all(color: c.borderInteractive),
              boxShadow: tfFocusRing(c, focused: state.focused),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text ?? hint,
                    style: style?.copyWith(
                      color: text == null ? c.textMuted : c.textPrimary,
                    ),
                  ),
                ),
                Icon(
                  TfIcons.expandMore,
                  size: TfIcons.dense,
                  color: c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
