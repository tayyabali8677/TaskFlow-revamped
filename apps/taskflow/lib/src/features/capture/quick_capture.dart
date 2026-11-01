/// Quick capture (S-02, basic): one title field, manual chips for due date,
/// project, priority and tags, and "More options" that opens the full form
/// with the typed title carried over.
///
/// Enter adds the task and keeps the overlay open for the next one (rapid
/// entry); Ctrl+Enter adds and closes; Escape closes (asking first when a
/// title is typed). There is no natural-language parsing here: that is P3.
/// A dialog on desktop, a bottom sheet on Android (the sheet rises above the
/// keyboard by itself).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/feedback/write_failed.dart';
import '../../core/forms/open_editors.dart';
import '../../core/forms/unsaved_guard.dart';
import '../../core/undo/undo_service.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../tasks/form/action_row.dart';
import '../tasks/form/form_labels.dart';
import '../tasks/form/form_providers.dart';
import '../tasks/form/task_form_values.dart';
import 'capture_launcher.dart';

/// Project and priority remembered from the last capture, when the user turns
/// "Remember project and priority" on. In memory for the session.
final class CaptureSticky {
  bool enabled = false;
  String? projectId;
  Priority? priority;
}

final captureStickyProvider = Provider<CaptureSticky>((ref) => CaptureSticky());

/// Opens capture; resolves with the prefilled form values when the user chose
/// "More options" (the caller opens the full form), else null.
Future<TaskFormInitial?> showQuickCapture(
  BuildContext context,
  CaptureRequest request,
) {
  final l10n = context.l10n;
  if (request.asSheet) {
    return showTfSheet<TaskFormInitial>(
      context,
      title: l10n.captureTitle,
      dismissLabel: l10n.commonClose,
      builder: (_) => QuickCaptureBody(request: request, asSheet: true),
    );
  }
  // Not through `showTfDialog`: that queues as a modal, and the unsaved-changes
  // dialog of the guard inside capture must be able to open on top of it.
  return tfPushOverlay<TaskFormInitial>(
    context,
    () => tfDialogRoute<TaskFormInitial>(
      context,
      barrierDismissible: true,
      barrierLabel: l10n.commonClose,
      builder: (_) => TfDismissOnEscape(
        child: TfDialog(
          title: l10n.captureTitle,
          maxWidth: 560,
          body: QuickCaptureBody(request: request, asSheet: false),
          actions: const [],
        ),
      ),
    ),
  );
}

class QuickCaptureBody extends ConsumerStatefulWidget {
  const QuickCaptureBody({
    super.key,
    required this.request,
    required this.asSheet,
  });

  final CaptureRequest request;
  final bool asSheet;

  @override
  ConsumerState<QuickCaptureBody> createState() => _QuickCaptureBodyState();
}

class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

class _QuickCaptureBodyState extends ConsumerState<QuickCaptureBody> {
  final _title = TextEditingController();
  final _focus = FocusNode();
  LocalDate? _due;
  String? _projectId;
  Priority? _priority;
  Set<String> _tagIds = {};

  /// Tags made from the picker, by temporary id. Written with the task.
  final Map<String, String> _pendingTags = {};
  bool _sticky = false;
  bool _busy = false;

  late final OpenEditors _editors = ref.read(openEditorsProvider);

  @override
  void initState() {
    super.initState();
    _editors.opened();
    final sticky = ref.read(captureStickyProvider);
    _sticky = sticky.enabled;
    _projectId =
        widget.request.projectId ?? (sticky.enabled ? sticky.projectId : null);
    _priority = sticky.enabled ? sticky.priority : null;
    final tag = widget.request.tagId;
    if (tag != null) _tagIds = {tag};
  }

  @override
  void dispose() {
    _editors.closed();
    _title.dispose();
    _focus.dispose();
    super.dispose();
  }

  String get _trimmed => _title.text.trim();
  bool get _tooLong => _trimmed.length > taskTitleMaxLength;
  bool get _canAdd => _trimmed.isNotEmpty && !_tooLong && !_busy;
  LocalDate get _today => ref.read(todayProvider);

  Future<void> _add({required bool close}) async {
    if (!_canAdd) return;
    final coordinator = ref.read(taskSaveCoordinatorProvider);
    final tasks = ref.read(taskRepositoryProvider);
    final l10n = context.l10n;
    final title = _trimmed;
    if (close) {
      // Add-and-close keeps the dialog (and Add disabled) until it is done.
      _busy = true;
    } else {
      // Rapid entry: the field is free for the next title at once, so a key
      // pressed while this one saves lands in an empty field, not after the
      // old text. A failure puts the old title back (below).
      _title.clear();
    }
    setState(() {});
    final draft = TaskDraft(
      title: title,
      projectId: _projectId,
      priority: _priority ?? Priority.medium,
      dueDate: _due,
      tagIds: _tagIds,
      pendingTags: [
        for (final e in _pendingTags.entries)
          PendingTag(tempId: e.key, name: e.value),
      ],
    );
    TaskBundle? saved;
    final ok = await runWrite(
      context,
      ref,
      where: 'capture.add',
      message: l10n.captureFailed,
      revert: () {
        _busy = false;
        if (!close) {
          // Nothing typed since: the title comes back as it was. Something
          // typed since: both are kept, the failed one first.
          final now = _title.text;
          _title.text = now.trim().isEmpty ? title : '$title $now';
          _title.selection = TextSelection.collapsed(
            offset: _title.text.length,
          );
        }
        if (mounted) setState(() {});
      },
      write: () async {
        saved = await coordinator.create(draft);
      },
    );
    _busy = false;
    if (!mounted) return;
    if (!ok) return;
    final id = saved!.task.id;
    final hlc = saved!.task.hlc;
    showUndoToast(
      context,
      ref,
      message: l10n.captureAdded(title),
      debugLabel: 'capture add',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => (await tasks.find(id))?.hlc == hlc,
        undo: () async {
          await tasks.delete(id);
        },
      ),
    );
    final sticky = ref.read(captureStickyProvider);
    sticky.enabled = _sticky;
    if (_sticky) {
      sticky.projectId = _projectId;
      sticky.priority = _priority;
    } else {
      sticky.projectId = null;
      sticky.priority = null;
    }
    if (close) {
      Navigator.of(context).pop();
      return;
    }
    // The tags made for this task exist now; the next task starts clean of
    // them but keeps the chosen chips (their real ids).
    _tagIds = saved!.tagIds;
    _pendingTags.clear();
    setState(() {});
    _focus.requestFocus();
  }

  void _more() {
    Navigator.of(context).pop(TaskFormInitial(
      title: _trimmed,
      projectId: _projectId,
      priority: _priority,
      dueDate: _due,
      tagIds: _tagIds,
      pendingTags: Map.of(_pendingTags),
      carried: true,
    ));
  }

  Future<_Picked<T>?> _pick<T>(
    BuildContext anchor,
    String label,
    Widget Function(TfPickerClose<_Picked<T>> close) panel,
  ) async {
    return showTfAdaptivePicker<_Picked<T>>(
      context,
      anchor: anchor,
      semanticLabel: label,
      closeLabel: context.l10n.taskFormPickerClose,
      title: label,
      builder: (ctx, close) => panel(close),
    );
  }

  Future<void> _pickDate(BuildContext anchor) async {
    final l10n = context.l10n;
    final picked = await _pick<TfDate?>(
      anchor,
      l10n.captureDuePick,
      (close) => TfDatePickerPanel(
        labels: datePickerLabels(context),
        today: tfToday(_today),
        selected: toTfDate(_due),
        autofocus: true,
        onPicked: (d) => close(_Picked(d)),
      ),
    );
    // Dismissing reports nothing; choosing "No date" reports a null date.
    if (!mounted || picked == null) return;
    setState(() => _due = fromTfDate(picked.value));
  }

  Future<void> _pickProject(BuildContext anchor) async {
    final l10n = context.l10n;
    final projects =
        ref.read(formProjectsProvider).value ?? const <ProjectRow>[];
    final picked = await _pick<String?>(
      anchor,
      l10n.captureProject,
      (close) => TfEntityPickerPanel<String>(
        options: [
          for (final p in projects)
            if (p.status != ProjectStatus.archived.dbValue)
              TfEntityOption(value: p.id, label: p.name),
        ],
        selected: _projectId == null ? const [] : [_projectId!],
        labels: projectPickerLabels(context),
        onChanged: (v) => close(_Picked(v.isEmpty ? null : v.first)),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _projectId = picked.value);
  }

  Future<void> _pickPriority(BuildContext anchor) async {
    final l10n = context.l10n;
    final picked = await _pick<Priority>(
      anchor,
      l10n.capturePriority,
      (close) => TfEntityPickerPanel<Priority>(
        searchable: false,
        options: [
          for (final p in Priority.values)
            TfEntityOption.priority(p, priorityLevel(p), priorityName(l10n, p)),
        ],
        selected: _priority == null ? const [] : [_priority!],
        labels: TfEntityPickerLabels(
          searchHint: l10n.capturePriority,
          searchLabel: l10n.capturePriority,
          noResults: l10n.capturePriority,
          emptyOptions: l10n.capturePriority,
          pickerLabel: l10n.capturePriority,
          closeLabel: l10n.taskFormPickerClose,
          loadingLabel: l10n.commonLoading,
          doneLabel: l10n.taskFormPickerDone,
        ),
        onChanged: (v) {
          if (v.isNotEmpty) close(_Picked(v.first));
        },
      ),
    );
    if (!mounted || picked == null) return;
    setState(() => _priority = picked.value);
  }

  Future<void> _pickTags(BuildContext anchor) async {
    final l10n = context.l10n;
    final tags = ref.read(formTagsProvider).value ?? const <TagRow>[];
    var selected = _tagIds.toList();
    await _pick<void>(
      anchor,
      l10n.captureTags,
      (close) => TfEntityPickerPanel<String>(
        multiple: true,
        options: [
          for (final t in tags) TfEntityOption(value: t.id, label: t.name),
          for (final e in _pendingTags.entries)
            TfEntityOption(value: e.key, label: e.value),
        ],
        selected: selected,
        labels: tagPickerLabels(context),
        onChanged: (v) => selected = v,
        onDone: () => close(const _Picked<void>(null)),
        // Nothing is written here: the tag is made with the task on Add.
        onCreate: (name) async {
          final clean = name.trim();
          if (clean.isEmpty) return null;
          final id = newPendingId('tag');
          _pendingTags[id] = clean;
          return TfEntityOption(value: id, label: clean);
        },
      ),
    );
    if (!mounted) return;
    setState(() => _tagIds = selected.toSet());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final projects = ref.watch(formProjectsProvider).value;
    final tags = ref.watch(formTagsProvider).value;
    String? projectName;
    for (final p in projects ?? const <ProjectRow>[]) {
      if (p.id == _projectId) projectName = p.name;
    }
    final tagNames = [
      for (final t in tags ?? const <TagRow>[])
        if (_tagIds.contains(t.id)) t.name,
      for (final e in _pendingTags.entries)
        if (_tagIds.contains(e.key)) e.value,
    ];
    final today = _today;
    final tomorrow = today.addDays(1);
    final customDue = _due != null && _due != today && _due != tomorrow;

    final reason = _trimmed.isEmpty ? l10n.captureBlank : null;
    final chips = Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      children: [
        TfChip.selectable(
          key: const ValueKey('capture-due-today'),
          label: l10n.captureDueToday,
          selected: _due == today,
          onSelectedChanged: (on) => setState(() => _due = on ? today : null),
        ),
        TfChip.selectable(
          key: const ValueKey('capture-due-tomorrow'),
          label: l10n.captureDueTomorrow,
          selected: _due == tomorrow,
          onSelectedChanged: (on) =>
              setState(() => _due = on ? tomorrow : null),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-due-pick'),
            label: customDue ? dateText(context, _due!) : l10n.captureDuePick,
            selected: customDue,
            onSelectedChanged: (_) => unawaited(_pickDate(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-project'),
            label: projectName ?? l10n.captureProject,
            selected: projectName != null,
            onSelectedChanged: (_) => unawaited(_pickProject(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-priority'),
            label: _priority == null
                ? l10n.capturePriority
                : priorityName(l10n, _priority!),
            selected: _priority != null,
            onSelectedChanged: (_) => unawaited(_pickPriority(ctx)),
          ),
        ),
        Builder(
          builder: (ctx) => TfChip.selectable(
            key: const ValueKey('capture-tags'),
            label: tagNames.isEmpty ? l10n.captureTags : tagNames.join(', '),
            selected: tagNames.isNotEmpty,
            onSelectedChanged: (_) => unawaited(_pickTags(ctx)),
          ),
        ),
      ],
    );

    final muted =
        Theme.of(context).textTheme.bodySmall?.copyWith(color: c.textMuted);
    final form = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TfTextField(
          key: const ValueKey('capture-title'),
          controller: _title,
          focusNode: _focus,
          autofocus: true,
          hintText: l10n.captureInputHint,
          semanticLabel: l10n.captureInputLabel,
          errorText: _tooLong
              ? l10n.taskFormErrTitleTooLong(taskTitleMaxLength)
              : null,
          reserveErrorSpace: false,
          textInputAction: TextInputAction.done,
          inputFormatters: titleFormatters,
          contentDirection: true,
          foldPastedLineBreaks: true,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => unawaited(_add(close: false)),
        ),
        const SizedBox(height: TfSpacing.s4),
        chips,
        const SizedBox(height: TfSpacing.s4),
        Text(
          projectName == null
              ? l10n.captureDestinationInbox
              : l10n.captureDestinationProject(projectName),
          style: muted,
        ),
        const SizedBox(height: TfSpacing.s3),
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfCheckbox(
              key: const ValueKey('capture-sticky'),
              value: _sticky,
              label: l10n.captureSticky,
              onChanged: (v) => setState(() => _sticky = v ?? false),
            )),
        if (!widget.asSheet) ...[
          const SizedBox(height: TfSpacing.s3),
          Text(l10n.captureKeys, style: muted),
        ],
        const SizedBox(height: TfSpacing.s5),
        ActionRow(
          children: [
            TfButton.tertiary(
              key: const ValueKey('capture-more'),
              label: l10n.captureMore,
              onPressed: _busy ? null : _more,
            ),
            TfButton.secondary(
              key: const ValueKey('capture-close'),
              label: l10n.captureClose,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            TfButton.primary(
              key: const ValueKey('capture-add'),
              label: l10n.captureAdd,
              disabledReason: reason,
              onPressed: _canAdd ? () => _add(close: false) : null,
            ),
          ],
        ),
      ],
    );

    return UnsavedGuard(
      dirty: _trimmed.isNotEmpty,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.enter, control: true): () =>
              unawaited(_add(close: true)),
          const SingleActivator(LogicalKeyboardKey.enter, meta: true): () =>
              unawaited(_add(close: true)),
        },
        child: Padding(
          padding: widget.asSheet
              ? const EdgeInsets.fromLTRB(
                  TfSpacing.s5, 0, TfSpacing.s5, TfSpacing.s5)
              : EdgeInsets.zero,
          child: form,
        ),
      ),
    );
  }
}
