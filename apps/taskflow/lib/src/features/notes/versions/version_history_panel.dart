/// Version history of a note (S-54): the saved versions, a preview, a line
/// comparison with the current text or another version, restore with a
/// confirmation, delete with a guarded Undo, and the texts that lost a
/// concurrent edit on another device, offered for keeping.
///
/// Restore is reversible: the repository first keeps the text it is about to
/// replace as a "before a restore" version, so restoring that version puts
/// everything back. At 640 px and wider the list and the preview sit side by
/// side; below that the list opens a preview that has its own back control.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/feedback/write_failed.dart';
import '../../../core/undo/undo_service.dart';
import '../../../di/notes_providers.dart';
import '../../../l10n/l10n.dart';
import '../../projects/undo_toaster.dart';
import '../editor/note_editor_providers.dart';
import '../notes_providers.dart';
import 'text_diff.dart';

/// Opens the history of [noteId] in a panel (a bottom sheet on a phone).
Future<void> showVersionHistory(
  BuildContext context, {
  required String noteId,
}) {
  final l10n = context.l10n;
  return showTfPanel<void>(
    context,
    title: l10n.nverTitle,
    closeLabel: l10n.commonClose,
    resizeLabel: l10n.nverResize,
    compact: TfPanelCompact.fullRoute,
    initialWidth: 720,
    maxWidth: 960,
    builder: (ctx) => VersionHistoryPanel(noteId: noteId),
  );
}

/// What a row of the list is: a saved version, or a lost text waiting to be
/// kept.
sealed class _Entry {
  const _Entry();
  int get at;
  String get body;
  String get id;
}

final class _Saved extends _Entry {
  const _Saved(this.row);
  final NoteVersionRow row;
  @override
  int get at => row.savedAt;
  @override
  String get body => row.body;
  @override
  String get id => row.id;
}

final class _Pending extends _Entry {
  const _Pending(this.conflict);
  final NoteBodyConflict conflict;
  @override
  int get at => conflict.createdAt;
  @override
  String get body => conflict.lostBody;
  @override
  String get id => 'conflict-${conflict.id}';
}

String _plain(String body, String format) =>
    (NoteDocument.tryParse(body, format: format) ??
            NoteDocument.fromPlainText(body))
        .plainText;

class VersionHistoryPanel extends ConsumerStatefulWidget {
  const VersionHistoryPanel({super.key, required this.noteId});

  final String noteId;

  @override
  ConsumerState<VersionHistoryPanel> createState() =>
      _VersionHistoryPanelState();
}

/// What the preview compares against.
const String _vsCurrent = 'current';

class _VersionHistoryPanelState extends ConsumerState<VersionHistoryPanel> {
  String? _selected;
  String _against = _vsCurrent;
  bool _detail = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final versions = ref.watch(noteVersionsProvider(widget.noteId));
    final conflicts =
        ref.watch(noteBodyConflictsProvider(widget.noteId)).value ??
            const <NoteBodyConflict>[];
    final note = ref.watch(noteProvider(widget.noteId)).value;

    return versions.when(
      skipLoadingOnReload: true,
      loading: () => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: TfSkeletonList(
          key: const ValueKey('versions-loading'),
          semanticLabel: l10n.commonLoading,
          rows: 4,
          twoLines: true,
        ),
      ),
      error: (e, _) => TfErrorState.component(
        key: const ValueKey('versions-error'),
        title: l10n.nverErrorTitle,
        message: l10n.nverError,
        retryLabel: l10n.notesRetry,
        onRetry: () => ref.invalidate(noteVersionsProvider(widget.noteId)),
      ),
      data: (rows) {
        final entries = <_Entry>[
          for (final c in conflicts) _Pending(c),
          for (final v in rows) _Saved(v),
        ];
        if (entries.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.nverEmptyTitle,
                  key: const ValueKey('versions-empty'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: TfSpacing.s2),
                Text(l10n.nverEmptyBody),
              ],
            ),
          );
        }
        final selected = entries.where((e) => e.id == _selected).firstOrNull ??
            (MediaQuery.sizeOf(context).width >= 640 || _detail
                ? entries.first
                : null);
        return LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 640;
            final list = _List(
              entries: entries,
              selectedId: selected?.id,
              onSelect: (e) => setState(() {
                _selected = e.id;
                _detail = true;
                _against = _vsCurrent;
              }),
            );
            final preview = selected == null
                ? const SizedBox.shrink()
                : _Preview(
                    key: ValueKey('preview-${selected.id}'),
                    noteId: widget.noteId,
                    entry: selected,
                    entries: entries,
                    note: note,
                    against: _against,
                    onAgainst: (v) => setState(() => _against = v),
                    onBack: wide ? null : () => setState(() => _detail = false),
                    onGone: () => setState(() {
                      _selected = null;
                      _detail = false;
                    }),
                  );
            if (wide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 260, child: list),
                  const SizedBox(width: TfSpacing.s4),
                  Expanded(child: preview),
                ],
              );
            }
            return _detail && selected != null ? preview : list;
          },
        );
      },
    );
  }
}

class _List extends StatelessWidget {
  const _List({
    required this.entries,
    required this.selectedId,
    required this.onSelect,
  });

  final List<_Entry> entries;
  final String? selectedId;
  final ValueChanged<_Entry> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return ListView(
      key: const ValueKey('versions-list'),
      shrinkWrap: true,
      children: [
        for (final e in entries)
          Semantics(
            selected: e.id == selectedId,
            button: true,
            child: InkWell(
              key: ValueKey('version-${e.id}'),
              onTap: () => onSelect(e),
              child: Container(
                constraints: const BoxConstraints(minHeight: 56),
                padding: const EdgeInsets.symmetric(
                  horizontal: TfSpacing.s3,
                  vertical: TfSpacing.s2,
                ),
                color: e.id == selectedId ? c.surfaceSubtle : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_when(l10n, e.at), style: theme.textTheme.bodyMedium),
                    Text(
                      _reasonLabel(l10n, e),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

String _when(AppLocalizations l10n, int millis) {
  final d = DateTime.fromMillisecondsSinceEpoch(millis);
  return l10n.nverWhen(d, d);
}

String _reasonLabel(AppLocalizations l10n, _Entry e) => switch (e) {
      _Pending() => l10n.nverReasonPending,
      _Saved(:final row) => switch (VersionReason.fromDb(row.reason)) {
          VersionReason.autosave => l10n.nverReasonAutosave,
          VersionReason.manual => l10n.nverReasonManual,
          VersionReason.preRestore => l10n.nverReasonPreRestore,
          VersionReason.conflictLoser => l10n.nverReasonConflict,
        },
    };

class _Preview extends ConsumerWidget {
  const _Preview({
    super.key,
    required this.noteId,
    required this.entry,
    required this.entries,
    required this.note,
    required this.against,
    required this.onAgainst,
    required this.onBack,
    required this.onGone,
  });

  final String noteId;
  final _Entry entry;
  final List<_Entry> entries;
  final NoteRow? note;
  final String against;
  final ValueChanged<String> onAgainst;
  final VoidCallback? onBack;
  final VoidCallback onGone;

  String get _entryText => switch (entry) {
        _Saved(:final row) => _plain(row.body, row.bodyFormat),
        _Pending(:final conflict) => _plain(
            conflict.lostBody,
            note?.bodyFormat ?? bodyFormatDeltaV1,
          ),
      };

  String? _baseText() {
    if (against == _vsCurrent) {
      final n = note;
      return n == null ? null : _plain(n.body, n.bodyFormat);
    }
    final other = entries.where((e) => e.id == against).firstOrNull;
    if (other == null) return null;
    return switch (other) {
      _Saved(:final row) => _plain(row.body, row.bodyFormat),
      _Pending(:final conflict) => _plain(
          conflict.lostBody,
          note?.bodyFormat ?? bodyFormatDeltaV1,
        ),
    };
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final versionEntry = entry;
    if (versionEntry is! _Saved) return;
    final confirmed = await showTfConfirmDialog(
      context,
      title: l10n.nverRestoreTitle,
      message: l10n.nverRestoreBody,
      confirmLabel: l10n.nverRestoreConfirm,
      cancelLabel: l10n.nverRestoreKeep,
    );
    if (!confirmed || !context.mounted) return;
    final scope = TfOverlayScope.maybeOf(context);
    final repo = ref.read(noteVersionRepositoryProvider);
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.restoreVersion',
      write: () async {
        await repo.restore(versionEntry.row.id);
      },
    );
    if (ok) {
      scope?.showToast(
        TfToastData(
          message: l10n.nverRestoredToast,
          dismissLabel: l10n.commonDismiss,
        ),
      );
    }
  }

  Future<void> _keep(BuildContext context, WidgetRef ref) async {
    final e = entry;
    if (e is! _Pending) return;
    final repo = ref.read(noteVersionRepositoryProvider);
    await runWrite(
      context,
      ref,
      where: 'notes.keepConflict',
      write: () async {
        await repo.keepConflictAsVersion(e.conflict.id);
      },
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final e = entry;
    if (e is! _Saved) return;
    final l10n = context.l10n;
    final toaster = UndoToaster(context, ref);
    final repo = ref.read(noteVersionRepositoryProvider);
    SubtreeCounts? result;
    final ok = await runWrite(
      context,
      ref,
      where: 'notes.deleteVersion',
      write: () async => result = await repo.delete(e.row.id),
    );
    if (!ok) return;
    onGone();
    final hlc = result?.deleteHlc;
    toaster.show(
      message: l10n.nverDeletedToast,
      debugLabel: 'notes.deleteVersion',
      undo: UndoGuard.ifUnchanged(
        stillMatches: () async => hlc != null,
        undo: () => mapRestoreErrors(
          () => repo.restoreDeleted(e.row.id, expectedHlc: hlc!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final text = _entryText;
    final base = _baseText();
    final diff = base == null ? null : diffLines(base, text);
    final pending = entry is _Pending;
    final others = [
      for (final e in entries)
        if (e.id != entry.id) e,
    ];
    return ListView(
      key: const ValueKey('version-preview'),
      shrinkWrap: true,
      children: [
        if (onBack != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.tertiary(label: l10n.nverBack, onPressed: onBack),
          ),
        Text(_when(l10n, entry.at), style: theme.textTheme.titleMedium),
        Text(
          _reasonLabel(l10n, entry),
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (pending)
              TfButton.primary(
                label: l10n.nverKeepAsVersion,
                onPressed: () => _keep(context, ref),
              )
            else ...[
              TfButton.primary(
                label: l10n.nverRestore,
                onPressed: () => _restore(context, ref),
              ),
              TfButton.secondary(
                label: l10n.nverDelete,
                onPressed: () => _delete(context, ref),
              ),
            ],
            SizedBox(
              width: 220,
              child: TfSelect<String>(
                options: [
                  TfSelectOption(value: _vsCurrent, label: l10n.nverVsCurrent),
                  for (final e in others)
                    TfSelectOption(value: e.id, label: _when(l10n, e.at)),
                ],
                value: against,
                semanticLabel: l10n.nverCompareWith,
                sheetTitle: l10n.nverCompareWith,
                emptyMessage: l10n.nverVsCurrent,
                reserveErrorSpace: false,
                onChanged: onAgainst,
              ),
            ),
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Text(l10n.nverChanges, style: theme.textTheme.titleSmall),
        const SizedBox(height: TfSpacing.s2),
        if (diff == null)
          Text(l10n.nverNoBase)
        else if (!hasChanges(diff))
          Text(l10n.nverSame, key: const ValueKey('version-same'))
        else
          Column(
            key: const ValueKey('version-diff'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final line in diff) _DiffRow(line: line)],
          ),
        const SizedBox(height: TfSpacing.s4),
        Text(l10n.nverText, style: theme.textTheme.titleSmall),
        const SizedBox(height: TfSpacing.s2),
        SelectableText(
          text.isEmpty ? l10n.notesNoExcerpt : text,
          key: const ValueKey('version-text'),
          style: theme.textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _DiffRow extends StatelessWidget {
  const _DiffRow({required this.line});

  final DiffLine line;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final (Color? bg, String mark, String prefix) = switch (line.kind) {
      DiffKind.added => (c.successSoft, '+', l10n.nverAdded),
      DiffKind.removed => (c.dangerSoft, '-', l10n.nverRemoved),
      DiffKind.same => (null, ' ', ''),
    };
    return Semantics(
      label: prefix.isEmpty ? line.text : '$prefix: ${line.text}',
      excludeSemantics: true,
      child: Container(
        color: bg,
        padding: const EdgeInsets.symmetric(
          horizontal: TfSpacing.s2,
          vertical: 2,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 16, child: Text(mark)),
            Expanded(child: Text(line.text.isEmpty ? ' ' : line.text)),
          ],
        ),
      ),
    );
  }
}
