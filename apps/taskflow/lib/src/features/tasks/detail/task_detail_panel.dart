/// The task detail (S-08): everything about one task, edited in place.
///
/// Every field saves as it is changed through `TaskRepository.bulkUpdate` (one
/// transaction, stamped by the repository). Notes and the title are text, so
/// they save after a short pause and show a visible saved or unsaved state;
/// text that is typed is never lost: it is flushed when the panel closes, when
/// the route pops, when the app is backgrounded and when the panel is
/// disposed.
///
/// Newer data is never overwritten silently either. Every write carries the
/// hlc this panel last saw (`expectedHlcs`); a task that moved meanwhile makes
/// the write fail with `TaskChangedElsewhere` and the panel shows the conflict
/// banner with the typed text kept.
///
/// The task is watched live. A change that did not come from this panel (an
/// import, another screen, later another device) refreshes what is shown and
/// says so in a banner. If the person has unsaved text edits at that moment
/// the panel asks instead of overwriting either side.
///
/// When the panel is disposed with text that cannot be saved (a failed write,
/// a pending conflict, a task deleted elsewhere) that text is parked in the
/// [ParkedTextStore], a toast says so, and the next detail of that task offers
/// to restore or discard it. A pending conflict is never flushed on dispose.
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
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../core/errors/error_reporter.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../core/routes/unavailable_route_state.dart';
import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../di/providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../form/form_labels.dart' show offsetLabel, titleFormatters;
import '../form/form_providers.dart';
import '../../projects/projects_providers.dart';
import '../form/task_form.dart';
import '../task_actions.dart';
import '../task_list_providers.dart';
import '../task_pickers.dart';
import '../tasks_providers.dart';
import 'detail_providers.dart';
import 'draft_store.dart';
import 'subtasks_section.dart';
import 'task_extras_section.dart';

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

class _TaskDetailPanelState extends ConsumerState<TaskDetailPanel>
    with WidgetsBindingObserver {
  // Read in initState: dispose must not touch `ref`.
  late final TaskRepository _repo;
  late final ErrorReporter _reporter;
  late final ParkedTextStore _drafts;

  // Captured while the context is alive: the dispose-time toast outlives it.
  TfOverlayController? _toasts;
  GoRouter? _router;
  late AppLocalizations _strings;

  /// The strings captured while the context was alive (for dispose-time
  /// toasts).
  AppLocalizations get l10n => _strings;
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

  /// The hlc of the newest version this panel knows is the stored one: the
  /// stamp of its own last write, or of the newest row it adopted. Every write
  /// is guarded with it.
  String? _knownHlc;

  /// Own writes run one after another, so each guard sees the stamp of the
  /// one before it (and the dispose flush waits for an in-flight save).
  Future<void> _queue = Future.value();

  /// Unsaved text parked by an earlier visit, offered for restore.
  ParkedText? _pendingDraft;

  /// The task disappeared (deleted elsewhere) while the panel was open.
  bool _gone = false;

  /// This panel is deleting the task itself: not "deleted elsewhere".
  bool _deleting = false;

  /// The person chose to drop the unsaved text: dispose must not park or
  /// flush it.
  bool _discarded = false;

  String get _id => widget.taskId;

  bool get _titleDirty =>
      _baseline != null && _title.text.trim() != _baseline!.title;
  bool get _notesDirty =>
      _baseline != null && _notes.text != (_baseline!.notes ?? '');
  bool get _hasUnsaved =>
      !_gone &&
      (_titleDirty ||
          _notesDirty ||
          _notesState == NotesSave.saving ||
          _notesState == NotesSave.failed);

  @override
  void initState() {
    super.initState();
    _repo = ref.read(taskRepositoryProvider);
    _reporter = ref.read(errorReporterProvider);
    _drafts = ref.read(parkedTextStoreProvider);
    _pendingDraft = _drafts.of(_id);
    _drafts.addListener(_onDrafts);
    WidgetsBinding.instance.addObserver(this);
    _titleFocus.addListener(() {
      if (!_titleFocus.hasFocus) _commitTitle();
    });
    ref.listenManual<AsyncValue<TaskRow?>>(
      taskByIdProvider(_id),
      (previous, next) {
        if (!next.hasValue) return;
        final row = next.value;
        if (row == null) {
          _taskGone();
          return;
        }
        if (_gone) setState(() => _gone = false); // brought back (Undo)
        _latest = row;
        _handleRow(row);
      },
      fireImmediately: true,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _toasts = TfOverlayScope.maybeOf(context);
    _router = GoRouter.maybeOf(context);
    _strings = context.l10n;
  }

  void _onDrafts() {
    // The store can change while another panel is being torn down.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final draft = _drafts.of(_id);
      if (draft != _pendingDraft) setState(() => _pendingDraft = draft);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.inactive) {
      unawaited(_flushNow());
    }
  }

  /// Saves typed text now (the app is going away: the debounce must not be the
  /// only thing standing between the text and the database).
  Future<void> _flushNow() async {
    _debounce?.cancel();
    if (_disposed || _baseline == null || _conflict != null || _gone) return;
    await _commitTitle();
    if (!_disposed && _notesDirty) await _saveNotes();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _drafts.removeListener(_onDrafts);
    _debounce?.cancel();
    if (!_discarded) _parkOrFlush();
    _title.dispose();
    _notes.dispose();
    _titleFocus.dispose();
    _notesFocus.dispose();
    _rootFocus.dispose();
    super.dispose();
  }

  /// Text that was typed is never lost to a pop. Nothing here reads widget
  /// state: only fields captured while the panel was alive.
  ///
  /// * a pending conflict is NOT written (it would overwrite the newer
  ///   version unseen): the text is parked and the person told;
  /// * a task deleted elsewhere cannot take the text: parked, with Copy;
  /// * otherwise the text is parked first, then written with the expected
  ///   hlc; success un-parks it, any failure leaves it parked and says so.
  void _parkOrFlush() {
    final base = _baseline;
    if (base == null) return;
    final title = _titleDirty && _title.text.trim().isNotEmpty
        ? _title.text.trim()
        : null;
    final notes = _notesDirty ? _notes.text : null;
    if (title == null && notes == null) return;

    if (_gone) {
      _park(title, notes, DraftReason.taskDeleted);
      _deletedToast(title, notes);
      return;
    }
    if (_conflict != null) {
      _park(title, notes, DraftReason.conflict);
      _restoreToast(l10n.taskdetailDraftConflictToast);
      return;
    }
    final before = _drafts.of(_id);
    final stored = _park(title, notes, DraftReason.saveFailed);
    unawaited(_flushParked(title, notes, before, stored));
  }

  ParkedText? _park(String? title, String? notes, DraftReason reason) =>
      _drafts.keep(
        _id,
        ParkedText(title: title, notes: notes, reason: reason),
      );

  Future<void> _flushParked(
    String? title,
    String? notes,
    ParkedText? before,
    ParkedText? stored,
  ) async {
    final patch = TaskPatch(
      title: title != null ? PatchValue(title) : const PatchValue.absent(),
      notes: notes != null
          ? PatchValue(notes.isEmpty ? null : notes)
          : const PatchValue.absent(),
    );
    try {
      await _queue; // an in-flight save of ours settles first
      final known = _knownHlc;
      final result = await _repo.bulkUpdate(
        {_id},
        patch,
        expectedHlcs: known == null ? null : {_id: known},
      );
      if (result.isComplete && result.updated.isNotEmpty) {
        // Saved: un-park what this flush wrote, keep whatever was parked
        // before it for another field.
        _drafts.resolve(_id, stored, remaining: before?.without(title, notes));
        return;
      }
      final gone =
          result.failed.any((f) => f.reason == BulkFailureReason.notFound);
      if (gone) {
        _drafts.keep(
          _id,
          ParkedText(
              title: title, notes: notes, reason: DraftReason.taskDeleted),
        );
        _deletedToast(title, notes);
      } else {
        _reporter.report(
          StateError('detail flush refused: ${result.failed}'),
          StackTrace.current,
          where: 'detail.flush',
        );
        _restoreToast(l10n.taskdetailDraftToast);
      }
    } on TaskChangedElsewhere {
      _drafts.keep(
        _id,
        ParkedText(title: title, notes: notes, reason: DraftReason.conflict),
      );
      _restoreToast(l10n.taskdetailDraftConflictToast);
    } catch (error, stack) {
      _reporter.report(error, stack, where: 'detail.flush');
      _restoreToast(l10n.taskdetailDraftToast);
    }
  }

  /// A toast through the scope captured at start; tapping it reopens the task,
  /// where the draft waits behind a Restore / Discard banner.
  void _restoreToast(String message) {
    final router = _router;
    final id = _id;
    _toast(
      TfToastData(
        message: message,
        dismissLabel: _strings.commonDismiss,
        kind: TfToastKind.warning,
        // A draft that can be restored is not offered for a few seconds only.
        persistent: true,
        actionLabel: router == null ? null : _strings.taskdetailDraftRestore,
        onAction: router == null
            ? null
            : () => router.go(TaskDetailRoute(id).location),
      ),
    );
  }

  void _deletedToast(String? title, String? notes) {
    final text =
        [if (title != null) title, if (notes != null) notes].join('\n\n');
    _toast(
      TfToastData(
        message: l10n.taskdetailDraftDeletedToast,
        dismissLabel: _strings.commonDismiss,
        kind: TfToastKind.warning,
        duration: const Duration(seconds: 12),
        actionLabel: _strings.taskdetailDraftCopy,
        onAction: () => unawaited(Clipboard.setData(ClipboardData(text: text))),
      ),
    );
  }

  void _toast(TfToastData data) {
    // Not now: dispose runs while the tree is locked, and showing a toast
    // rebuilds the toast host. The next frame is safe.
    final scope = _toasts;
    if (scope == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        scope.showToast(data);
      } on Object {
        // The whole app is going away with the panel: nothing left to tell.
      }
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  // ─── Live row, changed elsewhere ───────────────────────────────────────

  void _handleRow(TaskRow row) {
    final base = _baseline;
    if (base == null) {
      _adopt(row);
      return;
    }
    if (row.hlc == base.hlc) return;
    // A late emission of a version older than one already known.
    final known = _knownHlc;
    if (known != null && row.hlc.compareTo(known) < 0) return;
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
    final known = _knownHlc;
    if (known == null || row.hlc.compareTo(known) >= 0) _knownHlc = row.hlc;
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
      _knownHlc = row.hlc;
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
      _knownHlc = row.hlc;
      _title.text = row.title;
      _notes.text = row.notes ?? '';
      _notesState = NotesSave.saved;
      _changedNotice = true;
    });
  }

  // ─── Writes ────────────────────────────────────────────────────────────

  /// Runs [op] after every earlier own write has settled.
  Future<T> _serial<T>(Future<T> Function() op) {
    final done = Completer<void>();
    final prev = _queue;
    _queue = done.future;
    return () async {
      await prev;
      try {
        return await op();
      } finally {
        done.complete();
      }
    }();
  }

  /// Writes [patch] through the repository, guarded by the hlc this panel last
  /// saw. Throws when it was not applied; the caller's [runWrite] reports and
  /// the UI, which renders from the live row, shows the old value again.
  ///
  /// A task that moved meanwhile throws [TaskChangedElsewhere] after the
  /// conflict (or the refresh) has been shown; nothing was written.
  Future<void> _writePatch(TaskPatch patch) {
    _inflight++;
    return _serial(() async {
      try {
        final known = _knownHlc;
        final result = await _repo.bulkUpdate(
          {_id},
          patch,
          expectedHlcs: known == null ? null : {_id: known},
        );
        if (!result.isComplete || result.updated.isEmpty) {
          throw StateError('detail write refused: ${result.failed}');
        }
        final hlc = result.hlcs[_id];
        if (hlc != null) {
          _ownHlcs.add(hlc);
          _knownHlc = hlc;
        }
      } on TaskChangedElsewhere {
        await _outsideChange();
        rethrow;
      } finally {
        _inflight--;
      }
    });
  }

  /// A write to the task row made by a section of the panel (assignee, story
  /// points, a button field). It runs in the same queue as the panel's own
  /// writes, counts as in flight while it settles, and the hlc it returns is
  /// registered as ours, so neither a "changed elsewhere" banner nor a stale
  /// guard follows it.
  Future<void> _ownTaskWrite(Future<String?> Function() op) {
    _inflight++;
    return _serial(() async {
      try {
        final hlc = await op();
        if (hlc != null) {
          _ownHlcs.add(hlc);
          final known = _knownHlc;
          if (known == null || hlc.compareTo(known) >= 0) _knownHlc = hlc;
        }
      } finally {
        _inflight--;
      }
    }).whenComplete(() {
      if (!_disposed) _afterWrite();
    });
  }

  /// A write found the task moved: look at the stored version now and show it
  /// (the conflict banner when there is typed text, else a refresh).
  Future<void> _outsideChange() async {
    final row = await _repo.find(_id);
    if (_disposed) return;
    if (row == null) {
      _taskGone();
      return;
    }
    _latest = row;
    if (_titleDirty || _notesDirty) {
      _conflictTitle = _titleDirty;
      _conflictNotes = _notesDirty;
      if (mounted) setState(() => _conflict = row);
    } else {
      _adopt(row);
      if (mounted) setState(() => _changedNotice = true);
    }
  }

  /// The task is gone (deleted elsewhere). Typed text cannot be saved: it is
  /// parked, and the panel says so and offers Copy.
  void _taskGone() {
    if (_deleting || _baseline == null || _disposed) return;
    _debounce?.cancel();
    final title = _titleDirty && _title.text.trim().isNotEmpty
        ? _title.text.trim()
        : null;
    final notes = _notesDirty ? _notes.text : null;
    if (title != null || notes != null) {
      _park(title, notes, DraftReason.taskDeleted);
    }
    if (mounted) setState(() => _gone = true);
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
    if (base == null || _conflict != null || _gone) return;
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
    // Never write over what was not seen, nor into a deleted task.
    if (_conflict != null || _gone) return false;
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
    } on TaskChangedElsewhere {
      // The conflict (or refresh) is already showing; the text stays.
      if (!_disposed) setState(() => _notesState = NotesSave.unsaved);
      _afterWrite();
      return false;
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
    if (_gone) {
      // The text is parked and was announced; nothing can be saved.
      widget.onClose();
      return;
    }
    await _commitTitle();
    if (_titleDirty ||
        _notesDirty ||
        _notesState == NotesSave.failed ||
        _conflict != null) {
      final ok = await _saveNotes() && !_titleDirty;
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
        // Discard: the pending text must not be parked or flushed by dispose.
        _discarded = true;
        _drafts.clear(_id);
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
    _deleting = true; // the row vanishing is ours, not "deleted elsewhere"
    final deleted = await _actions.delete({task.id});
    if (deleted) {
      _discarded = true; // never flush or park text for a task we deleted
      if (mounted) widget.onClose();
    } else {
      _deleting = false;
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
    if (AppShortcutRegistry.escape.usesKey(k)) {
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
    if (AppShortcutRegistry.detailEdit.usesKey(k)) {
      unawaited(_edit(task));
      return KeyEventResult.handled;
    }
    if (AppShortcutRegistry.detailComplete.usesKey(k)) {
      unawaited(_toggleComplete(task));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ─── Build ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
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
              ? _unavailable(context, toList)
              : _body(context, task),
        ),
      ),
    );
  }

  /// No task: the calm unavailable state, and when text was being typed, the
  /// message that it could not be saved with a way to keep it.
  Widget _unavailable(BuildContext context, VoidCallback toList) {
    final l10n = context.l10n;
    final unavailable = UnavailableRouteState(
      actionLabel: l10n.routeUnavailableGoToTasks,
      onAction: toList,
    );
    final draft = _gone ? _drafts.of(_id) : null;
    if (draft == null) return unavailable;
    final text = [
      if (draft.title != null) draft.title!,
      if (draft.notes != null) draft.notes!,
    ].join('\n\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(TfSpacing.s4),
          child: TfBanner(
            key: const ValueKey('detail-deleted-banner'),
            kind: TfBannerKind.warning,
            title: l10n.taskdetailDeletedTitle,
            message: l10n.taskdetailDeletedMessage,
            actionLabel: l10n.taskdetailDraftCopy,
            onAction: () {
              unawaited(Clipboard.setData(ClipboardData(text: text)));
              _toasts?.showToast(
                TfToastData(
                  message: l10n.taskdetailDraftCopied,
                  dismissLabel: l10n.commonDismiss,
                ),
              );
            },
          ),
        ),
        Expanded(child: unavailable),
      ],
    );
  }

  /// Offers the text an earlier visit could not save.
  Widget _draftBanner(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TfBanner(
            key: const ValueKey('detail-draft-banner'),
            kind: TfBannerKind.warning,
            message: l10n.taskdetailDraftBanner,
          ),
          const SizedBox(height: TfSpacing.s3),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              TfButton.primary(
                key: const ValueKey('detail-draft-restore'),
                label: l10n.taskdetailDraftRestore,
                onPressed: _restoreDraft,
              ),
              TfButton.secondary(
                key: const ValueKey('detail-draft-discard'),
                label: l10n.taskdetailDraftDiscard,
                onPressed: _discardDraft,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Puts the parked text back into the editors (as unsaved edits, saved by
  /// the usual autosave). Notes already typed since are kept below it.
  void _restoreDraft() {
    final draft = _pendingDraft;
    if (draft == null || _baseline == null) return;
    _drafts.clear(_id);
    setState(() {
      _pendingDraft = null;
      final title = draft.title;
      if (title != null && !_titleDirty) _title.text = title;
      final notes = draft.notes;
      if (notes != null) {
        final typed = _notes.text;
        _notes.text =
            _notesDirty && typed != notes ? '$notes\n\n$typed' : notes;
      }
      _notesState = _notesDirty ? NotesSave.unsaved : _notesState;
    });
    if (_notesDirty) _scheduleNotes();
    if (_titleDirty) unawaited(_commitTitle());
  }

  void _discardDraft() {
    _drafts.clear(_id);
    setState(() => _pendingDraft = null);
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
                if (_pendingDraft != null) _draftBanner(context),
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
                    padding: const EdgeInsetsDirectional.only(
                      start: TfTouchTarget.desktop + TfSpacing.s3,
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
                TaskExtrasSection(taskId: task.id, ownWrite: _ownTaskWrite),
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
      child: LayoutBuilder(
          builder: (context, box) => Row(
                children: [
                  if (!widget.embedded)
                    TfIconButton(
                      icon: TfIcons.back,
                      semanticLabel: l10n.taskdetailBack,
                      onPressed: () => unawaited(_close()),
                    ),
                  Expanded(
                    child: Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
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
                  // Wraps inside a third of the window at a big text scale instead of
                  // pushing the more-menu off the bar.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: box.maxWidth / 3,
                    ),
                    child: IntrinsicWidth(
                      child: TfButton.secondary(
                        key: const ValueKey('detail-edit'),
                        label: l10n.taskdetailEdit,
                        onPressed: () => unawaited(_edit(task)),
                      ),
                    ),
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
              )),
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
          // 48 on touch (the checkbox's own target), 32 on desktop.
          width: tfIsTouchPlatform(context)
              ? TfTouchTarget.android
              : TfTouchTarget.desktop,
          height: tfIsTouchPlatform(context)
              ? TfTouchTarget.android
              : TfTouchTarget.desktop,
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
            const SizedBox(width: TfSpacing.s3),
            // The state and the retry button wrap instead of overflowing the
            // narrow drawer (the failed state is the widest).
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: TfSpacing.s3,
                children: [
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
