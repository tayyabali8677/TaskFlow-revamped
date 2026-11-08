/// The note editor (S-52): title, formatting toolbar, rich text body, tags,
/// save state, related items and version history, as one widget that both the
/// full-screen route and the third pane of the notes screen use.
///
/// **It must never lose typed text.** The rules, in one place:
///
/// * Typing goes to a [NoteSaveMachine]. A save is due 800 ms after the last
///   key, and is also forced when the app leaves the foreground, when the
///   title or the body loses focus, when the route is popped and when the
///   widget is torn down. `dispose` starts a last save that no longer needs
///   the widget.
/// * A stored value never overwrites typing. The note is read once, when the
///   editor opens. A later change underneath (another device synced) is
///   followed only while nothing is unsaved and the person is not typing in
///   it; otherwise the typed text stays and is written on the next save, and
///   the repository's Class 6 handling keeps the other text as a conflict
///   loser, which the history panel offers for restore.
/// * A failed save keeps the text where it is, says so (chip and banner) and
///   offers a retry. Leaving with unsaved text asks first (O-04).
/// * Nothing editable is shown before the body has loaded, so there is no
///   flash of an empty document that could be typed into.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/shortcuts/shortcut_registry.dart';
import '../../../core/feedback/write_failed.dart';
import '../../../di/notes_providers.dart';
import '../../../di/platform.dart';
import '../../../di/providers.dart';
import '../../../router/app_routes.dart';
import '../../../l10n/l10n.dart';
import '../../tags/tags_providers.dart';
import '../../tasks/task_pickers.dart';
import '../notes_actions.dart';
import '../notes_providers.dart';
import '../versions/version_history_panel.dart';
import 'editor_toolbar.dart';
import 'note_editor_controller.dart';
import 'note_editor_providers.dart';
import 'note_link_picker.dart';
import 'related_panel.dart';

/// How long after the last key a save is written.
const Duration noteAutosaveDelay = Duration(milliseconds: 800);

enum _Phase { loading, ready, missing, failed }

/// Title and body as the save machine sees them: one string, so "dirty" means
/// either changed.
String _payload(String title, String body) => jsonEncode([title, body]);

({String title, String body}) _unpack(String payload) {
  final list = jsonDecode(payload) as List<Object?>;
  return (title: list[0] as String, body: list[1] as String);
}

class NoteEditorView extends ConsumerStatefulWidget {
  const NoteEditorView({
    super.key,
    required this.noteId,
    this.embedded = false,
    this.onLeave,
  });

  final String noteId;

  /// In the notes screen's pane rather than on its own route.
  final bool embedded;

  /// Called when the note is gone (deleted here) and the host should close
  /// the editor.
  final VoidCallback? onLeave;

  @override
  ConsumerState<NoteEditorView> createState() => _NoteEditorViewState();
}

class _NoteEditorViewState extends ConsumerState<NoteEditorView>
    with WidgetsBindingObserver {
  late final NoteEditorStore _store = ref.read(noteEditorStoreProvider);
  late final NoteEditorController _controller = ref.read(
    noteEditorControllerFactoryProvider,
  )();
  final TextEditingController _title = TextEditingController();
  final FocusNode _titleFocus = FocusNode(debugLabel: 'note title');

  late String _id = widget.noteId;
  _Phase _phase = _Phase.loading;
  NoteSaveMachine? _machine;
  Timer? _timer;
  String _lastStoredBody = '';
  int _words = 0;
  int? _savedAtOrEdited;
  bool _leaving = false;
  bool _disposed = false;
  bool _loadingNow = false;

  /// The host asked for another note while one was still loading.
  bool _loadAgain = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _titleFocus.addListener(_onFocusChange);
    _controller.focusNode.addListener(_onBodyFocus);
    _load();
  }

  @override
  void didUpdateWidget(NoteEditorView old) {
    super.didUpdateWidget(old);
    if (old.noteId != widget.noteId) {
      // The host swapped notes under this state: write what is typed for the
      // old one first (once more even after a failure: nobody is left to
      // ask), then open the new one.
      _flushNow(lastChance: true);
      _detach();
      _phase = _Phase.loading;
      _load();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _flushNow(lastChance: true);
    _detach();
    _titleFocus
      ..removeListener(_onFocusChange)
      ..dispose();
    _title.dispose();
    // The machine's last save holds a snapshot string and the store, not this
    // state, so it can finish after the editor is gone.
    _controller.focusNode.removeListener(_onBodyFocus);
    _controller.dispose();
    super.dispose();
  }

  void _detach() {
    _controller.contentChanges.removeListener(_onEdit);
    _title.removeListener(_onEdit);
    _machine?.removeListener(_onStatus);
    _machine = null;
  }

  // ── loading ─────────────────────────────────────────────────────────────

  Future<void> _load() async {
    if (_loadingNow) {
      // A read is under way for the note shown before; when it returns it is
      // read again for the one asked for now, never applied to this widget.
      _loadAgain = true;
      return;
    }
    _loadingNow = true;
    try {
      do {
        _loadAgain = false;
        final wanted = widget.noteId;
        _id = wanted;
        setState(() => _phase = _Phase.loading);
        final NoteRow? note;
        try {
          note = await _store.load(wanted);
        } catch (_) {
          if (_loadAgain && mounted) continue;
          if (mounted) setState(() => _phase = _Phase.failed);
          return;
        }
        if (!mounted) return;
        if (_loadAgain) continue;
        if (note == null) {
          setState(() => _phase = _Phase.missing);
          return;
        }
        _apply(note);
        setState(() => _phase = _Phase.ready);
      } while (_loadAgain);
    } finally {
      _loadingNow = false;
    }
  }

  /// Puts [note] into the editor and starts a clean save machine.
  void _apply(NoteRow note) {
    _detach();
    final delta = note.bodyFormat == bodyFormatDeltaV1
        ? note.body
        : deltaFromPlainText(note.body);
    _controller.loadDelta(delta);
    _title.text = note.title;
    _lastStoredBody = note.body;
    _words =
        NoteDocument.tryParse(note.body, format: note.bodyFormat)?.wordCount ??
            0;
    _savedAtOrEdited = note.updatedAt;
    // The stored body this editor's text was built on. A save over a stored
    // body that is something else keeps the other text as a version.
    var base = note.body;
    final machine = NoteSaveMachine(
      save: (payload) async {
        final p = _unpack(payload);
        await _store.save(
          note.id,
          title: p.title,
          body: p.body,
          baseBody: base,
        );
        base = p.body;
        if (note.id == _id) _lastStoredBody = p.body;
      },
      clock: ref.read(clockProvider),
      initialContent: _payload(_title.text, _controller.deltaJson),
      debounce: noteAutosaveDelay,
    );
    machine.addListener(_onStatus);
    _machine = machine;
    _controller.contentChanges.addListener(_onEdit);
    _title.addListener(_onEdit);
  }

  // ── saving ──────────────────────────────────────────────────────────────

  // A save goes to the note id bound when the machine is made (see `_apply`),
  // so one that outlives this widget, or a switch to another note, still
  // lands in the note it was typed in; `widget` is not read there.

  void _onEdit() {
    final machine = _machine;
    if (machine == null) return;
    machine.edit(_payload(_title.text, _controller.deltaJson));
    _timer?.cancel();
    _timer = Timer(noteAutosaveDelay, () {
      // After a failure the person decides when to try again.
      if (machine.status != NoteSaveStatus.failed) machine.flush();
    });
  }

  void _onStatus(NoteSaveStatus status) {
    if (_disposed) return;
    if (status == NoteSaveStatus.saved) {
      _words = NoteDocument.tryParse(
            _unpack(_machine!.lastSavedContent).body,
          )?.wordCount ??
          _words;
      _savedAtOrEdited = _machine!.lastSavedAt?.millisecondsSinceEpoch;
    }
    if (mounted) setState(() {});
  }

  /// Leaving the title or the body is a natural moment to write.
  void _onFocusChange() {
    if (!_titleFocus.hasFocus) _flushNow();
  }

  void _onBodyFocus() {
    if (!_controller.focusNode.hasFocus) _flushNow();
  }

  /// Starts a save of whatever is unsaved; errors are the machine's to show.
  /// After a failed save nothing is retried by itself (the person decides),
  /// except when the editor is about to go away with the text still in it:
  /// [lastChance] tries once more, because there is nobody left to ask.
  void _flushNow({bool lastChance = false}) {
    if (_leaving) return;
    final machine = _machine;
    if (machine == null || !machine.hasUnsavedChanges) return;
    if (machine.status == NoteSaveStatus.failed && !lastChance) return;
    unawaited(machine.flush().catchError((Object _) => false));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _flushNow();
  }

  Future<bool> _retry() async {
    final machine = _machine;
    if (machine == null) return true;
    return machine.retry();
  }

  /// Leaving: save first; only when that fails ask what to do (O-04).
  Future<bool> _confirmLeave(BuildContext context) async {
    final machine = _machine;
    if (machine == null) return true;
    if (await machine.close()) return true;
    if (!context.mounted) return false;
    final l10n = context.l10n;
    final choice = await showTfUnsavedChangesDialog(
      context,
      title: l10n.neditLeaveTitle,
      message: l10n.neditLeaveMessage,
      discardLabel: l10n.neditLeaveDiscard,
      cancelLabel: l10n.commonUnsavedKeepEditing,
      saveLabel: l10n.neditRetry,
    );
    return switch (choice) {
      TfUnsavedChoice.discard => _discard(),
      TfUnsavedChoice.cancel => false,
      TfUnsavedChoice.save => await machine.retry() && machine.canClose,
    };
  }

  bool _discard() {
    _leaving = true;
    _timer?.cancel();
    return true;
  }

  // ── external changes ────────────────────────────────────────────────────

  /// A stored note changed underneath (sync, restore from history). Followed
  /// only when nothing is unsaved and the person is not typing in it.
  void _onStored(NoteRow? note) {
    if (note == null || _phase != _Phase.ready) return;
    final machine = _machine;
    if (machine == null) return;
    if (note.body == _lastStoredBody &&
        note.title == _unpack(machine.lastSavedContent).title) {
      return;
    }
    final typing = _titleFocus.hasFocus || _controller.focusNode.hasFocus;
    if (machine.hasUnsavedChanges ||
        machine.status == NoteSaveStatus.saving ||
        typing) {
      return;
    }
    setState(() => _apply(note));
  }

  // ── commands ────────────────────────────────────────────────────────────

  Future<void> _link() async {
    final l10n = context.l10n;
    final result = await showTfDialog<String>(
      context,
      builder: (ctx) => _LinkDialog(
        initial: _controller.linkUnderSelection,
        title: l10n.neditLinkTitle,
      ),
    );
    if (result == null || !mounted) return;
    _controller.applyLink(result);
    _controller.focusNode.requestFocus();
  }

  Future<void> _insertCard(NoteCardKind kind) async {
    final picked = await pickLinkTarget(
      context,
      kind: kind,
      excludeId: widget.noteId,
    );
    if (picked == null || !mounted) return;
    _controller.insertCard(kind, picked.id);
    _controller.focusNode.requestFocus();
  }

  Future<void> _saveVersion() async {
    final machine = _machine;
    if (machine == null) return;
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final ok = await machine.flush();
    if (!ok || !mounted) return;
    final saved = await runWrite(
      context,
      ref,
      where: 'notes.saveVersion',
      write: () => _store.save(
        widget.noteId,
        title: _title.text,
        body: _unpack(machine.lastSavedContent).body,
        reason: VersionReason.manual,
        baseBody: _unpack(machine.lastSavedContent).body,
      ),
    );
    if (saved) {
      scope?.showToast(
        TfToastData(
          message: l10n.neditVersionSaved,
          dismissLabel: l10n.commonDismiss,
        ),
      );
    }
  }

  Future<void> _history() async {
    final machine = _machine;
    if (machine != null) await machine.flush();
    if (!mounted) return;
    await showVersionHistory(context, noteId: widget.noteId);
  }

  Future<void> _related() {
    final l10n = context.l10n;
    return showTfPanel<void>(
      context,
      title: l10n.neditRelatedTitle,
      closeLabel: l10n.commonClose,
      resizeLabel: l10n.neditRelatedResize,
      compact: TfPanelCompact.bottomSheet,
      initialWidth: 380,
      builder: (ctx) => RelatedPanel(
        noteId: widget.noteId,
        onNavigate: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  Future<void> _addTag(List<TagRow> tags, List<TagRow> current) async {
    final have = {for (final t in current) t.id};
    final id = await pickTag(
      context,
      tags: [
        for (final t in tags)
          if (!have.contains(t.id)) t,
      ],
      title: context.l10n.neditAddTag,
    );
    if (id == null || !mounted) return;
    await runWrite(
      context,
      ref,
      where: 'notes.addTag',
      write: () => ref.read(noteRepositoryProvider).addTag(widget.noteId, id),
    );
  }

  Future<void> _removeTag(String tagId) => runWrite(
        context,
        ref,
        where: 'notes.removeTag',
        write: () =>
            ref.read(noteRepositoryProvider).removeTag(widget.noteId, tagId),
      );

  Future<void> _menu(BuildContext anchor, NoteRow? note) async {
    final l10n = context.l10n;
    final actions = NotesActions(context, ref);
    await showTfMenu(
      context,
      anchor: anchor,
      semanticLabel: l10n.neditMenu,
      entries: [
        TfMenuItem(label: l10n.neditSaveVersion, onSelected: _saveVersion),
        TfMenuItem(label: l10n.neditHistory, onSelected: _history),
        TfMenuItem(label: l10n.neditRelatedTitle, onSelected: _related),
        if (note != null) ...[
          const TfMenuDivider(),
          TfMenuItem(
            label: note.pinned ? l10n.notesActionUnpin : l10n.notesActionPin,
            onSelected: () => actions.setPinned(note, !note.pinned),
          ),
          TfMenuItem(
            label: l10n.notesActionDuplicate,
            onSelected: () async {
              await _machine?.flush();
              final fresh = await _store.load(widget.noteId);
              if (fresh != null) await actions.duplicate(fresh);
            },
          ),
          const TfMenuDivider(),
          TfMenuItem(
            label: l10n.notesActionDelete,
            destructive: true,
            onSelected: () async {
              // What was typed a moment ago is part of the note Undo brings
              // back, so it is written before the note is deleted.
              await _machine?.flush();
              final fresh = await _store.load(widget.noteId) ?? note;
              if (await actions.deleteNote(fresh)) {
                _discard();
                widget.onLeave?.call();
              }
            },
          ),
        ],
      ],
    );
  }

  // ── build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Follow the stored note (deleted elsewhere, synced, restored).
    ref.listen<AsyncValue<NoteRow?>>(
      noteProvider(widget.noteId),
      (_, next) => next.whenData(_onStored),
    );
    final stored = ref.watch(noteProvider(widget.noteId)).value;

    switch (_phase) {
      case _Phase.loading:
        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: TfSkeletonList(
            key: const ValueKey('editor-loading'),
            semanticLabel: l10n.commonLoading,
            rows: 4,
            twoLines: true,
          ),
        );
      case _Phase.failed:
        return TfErrorState.component(
          key: const ValueKey('editor-load-error'),
          title: l10n.neditLoadErrorTitle,
          message: l10n.neditLoadError,
          retryLabel: l10n.notesRetry,
          onRetry: _load,
        );
      case _Phase.missing:
        return Center(
          child: Text(
            l10n.notesPaneGone,
            key: const ValueKey('editor-gone'),
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        );
      case _Phase.ready:
        break;
    }

    final machine = _machine!;
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final conflicts =
        ref.watch(noteBodyConflictsProvider(widget.noteId)).value ??
            const <NoteBodyConflict>[];
    final deletedElsewhere = ref.watch(noteProvider(widget.noteId)).hasValue &&
        stored == null &&
        !_leaving;

    final toolbar = EditorToolbar(
      controller: _controller,
      scrollable: android,
      onLink: _link,
      onInsertNote: () => _insertCard(NoteCardKind.note),
      onInsertTask: () => _insertCard(NoteCardKind.task),
    );

    final content = CallbackShortcuts(
      bindings: {
        for (final a in AppShortcutRegistry.noteLink.activators) a: _link,
        for (final a in AppShortcutRegistry.noteSave.activators)
          a: _saveVersion,
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (machine.status == NoteSaveStatus.failed)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: TfBanner(
                key: const ValueKey('editor-save-failed'),
                kind: TfBannerKind.error,
                message: machine.failure?.retryable == false
                    ? l10n.neditSaveRejected
                    : l10n.neditSaveFailed,
                actionLabel: machine.failure?.retryable == false
                    ? null
                    : l10n.neditRetry,
                onAction: machine.failure?.retryable == false ? null : _retry,
              ),
            ),
          if (deletedElsewhere)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: TfBanner(
                key: const ValueKey('editor-deleted'),
                kind: TfBannerKind.warning,
                message: l10n.neditDeletedElsewhere,
              ),
            ),
          if (conflicts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: TfSpacing.s3),
              child: TfBanner(
                key: const ValueKey('editor-conflict'),
                message: l10n.neditConflict,
                actionLabel: l10n.neditConflictOpen,
                onAction: _history,
              ),
            ),
          _Header(
            title: _title,
            titleFocus: _titleFocus,
            status: machine.status,
            savedAt: _savedAtOrEdited,
            words: _words,
            onRetry: _retry,
            onSubmitted: () => _controller.focusNode.requestFocus(),
            menu: Builder(
              builder: (ctx) => TfIconButton(
                icon: TfIcons.more,
                semanticLabel: l10n.neditMenu,
                onPressed: () => _menu(ctx, stored),
              ),
            ),
          ),
          _TagRow(noteId: widget.noteId, onAdd: _addTag, onRemove: _removeTag),
          if (!android) ...[const SizedBox(height: TfSpacing.s2), toolbar],
          const SizedBox(height: TfSpacing.s2),
          Expanded(
            child: _controller.buildEditor(
              context,
              placeholder: l10n.neditBodyHint,
              semanticLabel: l10n.neditBodyLabel,
              cardBuilder: (ctx, kind, id) => LinkCard(kind: kind, id: id),
            ),
          ),
          if (android) toolbar,
        ],
      ),
    );

    return TfUnsavedGuard(
      dirty: machine.hasUnsavedChanges && !_leaving,
      confirmDiscard: _confirmLeave,
      child: content,
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.title,
    required this.titleFocus,
    required this.status,
    required this.savedAt,
    required this.words,
    required this.onRetry,
    required this.onSubmitted,
    required this.menu,
  });

  final TextEditingController title;
  final FocusNode titleFocus;
  final NoteSaveStatus status;
  final int? savedAt;
  final int words;
  final Future<bool> Function() onRetry;
  final VoidCallback onSubmitted;
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                textField: true,
                label: l10n.neditTitleLabel,
                child: TextField(
                  key: const ValueKey('editor-title'),
                  controller: title,
                  focusNode: titleFocus,
                  // One line: Enter moves to the text. A long title scrolls in
                  // the field rather than pushing the text out of a small
                  // window at large type.
                  maxLines: 1,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => onSubmitted(),
                  style: theme.textTheme.headlineMedium,
                  decoration: InputDecoration.collapsed(
                    hintText: l10n.neditTitleHint,
                    hintStyle: theme.textTheme.headlineMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            menu,
          ],
        ),
        const SizedBox(height: TfSpacing.s2),
        Wrap(
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s1,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SaveStatusChip(status: status, savedAt: savedAt, onRetry: onRetry),
            Text(
              l10n.notesRowWords(words),
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Saving", "Saved 10:24", "Not saved yet" or "Not saved. Try again".
class SaveStatusChip extends StatelessWidget {
  const SaveStatusChip({
    super.key,
    required this.status,
    required this.savedAt,
    required this.onRetry,
  });

  final NoteSaveStatus status;
  final int? savedAt;
  final Future<bool> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(color: c.textSecondary);
    switch (status) {
      case NoteSaveStatus.failed:
        return Semantics(
          button: true,
          label: l10n.neditChipFailed,
          child: InkWell(
            key: const ValueKey('save-chip-failed'),
            onTap: onRetry,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: Center(
                widthFactor: 1,
                child: Text(
                  l10n.neditChipFailed,
                  style: style?.copyWith(color: c.dangerText),
                ),
              ),
            ),
          ),
        );
      case NoteSaveStatus.saving:
        return Text(
          l10n.neditChipSaving,
          key: const ValueKey('save-chip-saving'),
          style: style,
        );
      case NoteSaveStatus.dirty:
        return Text(
          l10n.neditChipDirty,
          key: const ValueKey('save-chip-dirty'),
          style: style,
        );
      case NoteSaveStatus.idle:
      case NoteSaveStatus.saved:
        final at = savedAt;
        return Text(
          at == null
              ? l10n.neditChipSaved
              : l10n.neditChipSavedAt(DateTime.fromMillisecondsSinceEpoch(at)),
          key: const ValueKey('save-chip-saved'),
          style: style,
        );
    }
  }
}

class _TagRow extends ConsumerWidget {
  const _TagRow({
    required this.noteId,
    required this.onAdd,
    required this.onRemove,
  });

  final String noteId;
  final Future<void> Function(List<TagRow> all, List<TagRow> current) onAdd;
  final Future<void> Function(String tagId) onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    // A tag list that fails leaves the editor working: no chips, no crash.
    final current = ref.watch(noteTagsProvider(noteId)).value ?? const [];
    final all = ref.watch(tagsAllProvider).value ?? const <TagRow>[];
    return Padding(
      padding: const EdgeInsets.only(top: TfSpacing.s2),
      child: Wrap(
        spacing: TfSpacing.s2,
        runSpacing: TfSpacing.s2,
        children: [
          for (final t in current)
            TfChip.removable(
              label: t.name,
              color: TfPaletteColour.fromKey(t.colour)?.color,
              removeLabel: l10n.neditRemoveTag(t.name),
              onRemove: () => onRemove(t.id),
            ),
          TfChip.add(label: l10n.neditAddTag, onAdd: () => onAdd(all, current)),
        ],
      ),
    );
  }
}

/// A note or task link inside the document: its current title, a quiet
/// fallback when the target is gone, and a tap that opens it.
class LinkCard extends ConsumerWidget {
  const LinkCard({super.key, required this.kind, required this.id});

  final NoteCardKind kind;
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final AsyncValue<String?> async = switch (kind) {
      NoteCardKind.note =>
        ref.watch(noteProvider(id)).whenData((n) => n?.title),
      NoteCardKind.task => ref.watch(linkedTaskTitleProvider(id)),
    };
    final title = async.value;
    final text = title == null
        ? (async.hasValue
            ? (kind == NoteCardKind.note
                ? l10n.neditCardMissingNote
                : l10n.neditCardMissingTask)
            : l10n.commonLoading)
        : (title.trim().isEmpty ? l10n.notesUntitled : title);
    return Semantics(
      link: true,
      label: kind == NoteCardKind.note
          ? l10n.neditCardNote(text)
          : l10n.neditCardTask(text),
      child: InkWell(
        borderRadius: BorderRadius.circular(TfRadius.md),
        onTap: title == null
            ? null
            : () => kind == NoteCardKind.note
                ? NoteDetailRoute(id).go(context)
                : TaskDetailRoute(id).go(context),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TfSpacing.s3,
            vertical: TfSpacing.s1,
          ),
          decoration: BoxDecoration(
            color: c.surfaceSubtle,
            borderRadius: BorderRadius.circular(TfRadius.md),
            border: Border.all(color: c.borderDivider),
          ),
          child: Text(
            text,
            style: theme.textTheme.bodyMedium,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _LinkDialog extends StatefulWidget {
  const _LinkDialog({required this.title, this.initial});

  final String title;
  final String? initial;

  @override
  State<_LinkDialog> createState() => _LinkDialogState();
}

class _LinkDialogState extends State<_LinkDialog> {
  late final TextEditingController _url = TextEditingController(
    text: widget.initial ?? '',
  );

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return TfDialog(
      title: widget.title,
      body: TfTextField(
        controller: _url,
        autofocus: true,
        semanticLabel: l10n.neditLinkField,
        hintText: 'https://',
        keyboardType: TextInputType.url,
        textInputAction: TextInputAction.done,
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        if (widget.initial != null)
          TfButton.tertiary(
            label: l10n.neditLinkRemove,
            onPressed: () => Navigator.of(context).pop(''),
          ),
        TfButton.secondary(
          label: l10n.notesFormCancel,
          onPressed: () => Navigator.of(context).pop(),
        ),
        TfButton.primary(
          label: l10n.neditLinkApply,
          onPressed: () => Navigator.of(context).pop(_url.text),
        ),
      ],
    );
  }
}
