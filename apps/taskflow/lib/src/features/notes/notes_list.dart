/// The list of notes (S-51): rows or cards with title, excerpt, tags, word
/// count, updated date, pin state and linked task count, in their four states
/// (loading, error, empty, no matches).
///
/// A row's tags and linked-task count load on their own, so one failing does
/// not blank the row; a note that cannot be read as text still shows its title.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/notes_providers.dart';
import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import 'folder_picker.dart';
import 'folder_tree_panel.dart';
import 'notes_actions.dart';
import 'notes_model.dart';
import 'notes_providers.dart';

class NotesList extends ConsumerWidget {
  const NotesList({
    super.key,
    required this.view,
    required this.actions,
    required this.selectedId,
    required this.onOpen,
    required this.onCreate,
  });

  final NotesView view;
  final NotesActions actions;
  final String? selectedId;
  final ValueChanged<NoteRow> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final list = ref.watch(notesListProvider(view));
    final counts = ref.watch(noteCountsProvider).value ?? NoteCounts.empty;
    return list.when(
      skipLoadingOnReload: true,
      loading: () => SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(TfSpacing.s3),
          child: TfSkeletonList(
            key: const ValueKey('notes-loading'),
            semanticLabel: l10n.commonLoading,
            rows: 5,
            twoLines: true,
          ),
        ),
      ),
      error: (e, _) => TfErrorState.component(
        key: const ValueKey('notes-error'),
        title: l10n.notesLoadErrorTitle,
        message: l10n.notesLoadError,
        retryLabel: l10n.notesRetry,
        onRetry: () => ref.invalidate(notesListProvider(view)),
      ),
      data: (notes) {
        if (notes.isEmpty) {
          // Scrolls when large text leaves less height than the message.
          return SingleChildScrollView(
            child: _Empty(view: view, total: counts.total, onCreate: onCreate),
          );
        }
        final grid = view.layout == NotesLayout.grid;
        return LayoutBuilder(
          builder: (context, box) {
            final columns = grid ? (box.maxWidth ~/ 260).clamp(1, 4) : 1;
            if (columns == 1) {
              return ListView.builder(
                key: const ValueKey('notes-list'),
                padding: const EdgeInsets.only(bottom: TfSpacing.s8),
                itemCount: notes.length,
                itemBuilder: (context, i) => NoteTile(
                  key: ValueKey('note-${notes[i].id}'),
                  note: notes[i],
                  selected: notes[i].id == selectedId,
                  card: grid,
                  actions: actions,
                  onOpen: () => onOpen(notes[i]),
                ),
              );
            }
            return GridView.builder(
              key: const ValueKey('notes-grid'),
              padding: const EdgeInsets.only(bottom: TfSpacing.s8),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisExtent: 190,
                crossAxisSpacing: TfSpacing.s3,
                mainAxisSpacing: TfSpacing.s3,
              ),
              itemCount: notes.length,
              itemBuilder: (context, i) => NoteTile(
                key: ValueKey('note-${notes[i].id}'),
                note: notes[i],
                selected: notes[i].id == selectedId,
                card: true,
                actions: actions,
                onOpen: () => onOpen(notes[i]),
              ),
            );
          },
        );
      },
    );
  }
}

/// No notes at all, an empty place, or nothing matching: three different
/// situations with three different messages (S-51).
class _Empty extends ConsumerWidget {
  const _Empty({
    required this.view,
    required this.total,
    required this.onCreate,
  });

  final NotesView view;
  final int total;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (view.isNarrowed) {
      return TfEmptyState.noResults(
        key: const ValueKey('notes-no-results'),
        title: l10n.notesNoResultsTitle,
        message: view.hasQuery
            ? l10n.notesNoResultsQuery(view.query.trim())
            : l10n.notesNoResultsTag,
        totalLabel: total == 0 ? null : l10n.notesNoResultsTotal(total),
        clearLabel: l10n.notesClearFilters,
        onClear: () => ref.read(notesViewProvider.notifier).clearFilters(),
      );
    }
    if (total == 0) {
      return TfEmptyState.firstUse(
        icon: TfIcons.destination[TfDestination.notes]!,
        key: const ValueKey('notes-empty-all'),
        title: l10n.notesEmptyTitle,
        message: l10n.notesEmptyBody,
        actionLabel: l10n.notesEmptyAction,
        onAction: onCreate,
      );
    }
    if (view.scope.kind == NotesScopeKind.pinned) {
      return TfEmptyState.allDone(
        key: const ValueKey('notes-empty-pinned'),
        title: l10n.notesEmptyPinnedTitle,
        message: l10n.notesEmptyPinnedBody,
      );
    }
    return TfEmptyState.firstUse(
      key: const ValueKey('notes-empty-place'),
      title: l10n.notesEmptyPlaceTitle,
      message: l10n.notesEmptyPlaceBody,
      actionLabel: l10n.notesEmptyPlaceAction,
      onAction: onCreate,
    );
  }
}

/// What a list shows of a note's body, derived and remembered per version of
/// the row so scrolling does not parse every body again.
final Map<String, NoteSummary> _summaries = {};

NoteSummary summaryFor(NoteRow note) {
  final key = '${note.id}:${note.hlc}';
  final cached = _summaries[key];
  if (cached != null) return cached;
  if (_summaries.length > 400) _summaries.clear();
  return _summaries[key] = NoteRepository.summaryOf(note);
}

/// One note, as a row or a card.
class NoteTile extends ConsumerWidget {
  const NoteTile({
    super.key,
    required this.note,
    required this.selected,
    required this.card,
    required this.actions,
    required this.onOpen,
  });

  final NoteRow note;
  final bool selected;
  final bool card;
  final NotesActions actions;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final desktop = ref.watch(platformKindProvider) == TfPlatformKind.desktop;
    final summary = summaryFor(note);
    final tags = ref.watch(noteTagsProvider(note.id)).value ?? const [];
    final linked = ref.watch(noteLinkedTaskCountProvider(note.id)).value ?? 0;
    final title = note.title.trim().isEmpty ? l10n.notesUntitled : note.title;
    final accent = entityColour(note.colour);
    final edited = DateTime.fromMillisecondsSinceEpoch(note.updatedAt);

    final meta = <Widget>[
      Text(
        l10n.notesRowEdited(edited),
        style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
      ),
      Text(
        l10n.notesRowWords(summary.wordCount),
        style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
      ),
      if (linked > 0)
        Text(
          l10n.notesRowLinkedTasks(linked),
          style: theme.textTheme.bodySmall?.copyWith(color: c.textSecondary),
        ),
    ];

    final body = Padding(
      padding: const EdgeInsets.all(TfSpacing.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                note.icon == null
                    ? Icons.description_outlined
                    : TfIcons.projectIcons[note.icon] ??
                        Icons.description_outlined,
                size: 20,
                color: accent ?? c.textSecondary,
              ),
              const SizedBox(width: TfSpacing.s3),
              Expanded(
                child: TfBidiText(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              if (note.pinned)
                Padding(
                  padding:
                      const EdgeInsetsDirectional.only(start: TfSpacing.s2),
                  child: Icon(
                    TfIcons.pin,
                    size: 16,
                    semanticLabel: l10n.notesPinnedMark,
                    color: c.textSecondary,
                  ),
                ),
              Builder(
                builder: (ctx) => TfIconButton(
                  icon: TfIcons.more,
                  semanticLabel: l10n.notesMenuLabel(title),
                  onPressed: () => _menu(ctx, ref, title),
                ),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            summary.excerpt.isEmpty ? l10n.notesNoExcerpt : summary.excerpt,
            maxLines: card ? 3 : 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(color: c.textSecondary),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: TfSpacing.s2),
            Wrap(
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: [
                for (final t in tags.take(3))
                  TfChip(
                    label: t.name,
                    color: entityColour(t.colour),
                    maxWidth: 120,
                  ),
                if (tags.length > 3)
                  TfChip(label: l10n.notesRowMoreTags(tags.length - 3)),
              ],
            ),
          ],
          const SizedBox(height: TfSpacing.s2),
          Wrap(spacing: TfSpacing.s4, runSpacing: TfSpacing.s1, children: meta),
        ],
      ),
    );

    Widget tile = Semantics(
      container: true,
      selected: selected,
      child: Material(
        color: selected ? c.surfaceSubtle : Colors.transparent,
        shape: card
            ? RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(TfRadius.lg),
                side: BorderSide(color: c.borderDivider),
              )
            : Border(bottom: BorderSide(color: c.borderDivider)),
        child: InkWell(
          onTap: onOpen,
          child: body,
        ),
      ),
    );
    if (desktop) {
      tile = Draggable<NoteDrag>(
        data: NoteDrag(note.id),
        feedback: Material(
          color: Colors.transparent,
          child: TfChip(label: title),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: tile),
        child: tile,
      );
    }
    return tile;
  }

  Future<void> _menu(BuildContext anchor, WidgetRef ref, String title) async {
    final l10n = anchor.l10n;
    await showTfMenu(
      anchor,
      anchor: anchor,
      semanticLabel: l10n.notesMenuLabel(title),
      entries: [
        TfMenuItem(label: l10n.notesActionOpen, onSelected: onOpen),
        TfMenuItem(
          label: note.pinned ? l10n.notesActionUnpin : l10n.notesActionPin,
          icon: TfIcons.pin,
          onSelected: () => actions.setPinned(note, !note.pinned),
        ),
        TfMenuItem(
          label: l10n.notesActionDuplicate,
          onSelected: () => actions.duplicate(note),
        ),
        TfMenuItem(
          label: l10n.notesActionMove,
          icon: TfIcons.folderMove,
          onSelected: () => _move(anchor, ref),
        ),
        const TfMenuDivider(),
        TfMenuItem(
          label: l10n.notesActionDelete,
          icon: TfIcons.delete,
          destructive: true,
          onSelected: () => actions.deleteNote(note),
        ),
      ],
    );
  }

  Future<void> _move(BuildContext anchor, WidgetRef ref) async {
    final folders = await ref.read(noteFolderRepositoryProvider).list();
    if (!anchor.mounted) return;
    final tree = NoteFolderRepository.treeOf(folders);
    final title = anchor.l10n.notesActionMove;
    final topLevel = anchor.l10n.notesFolderTopLevel;
    final choice = await pickFolder(
      anchor,
      tree: tree,
      folders: folders,
      title: title,
      current: note.folderId,
    );
    if (choice == null) return;
    await actions.moveNote(
      note,
      choice.id,
      folderName:
          choice.id == null ? topLevel : tree.row(choice.id!)?.name ?? '',
    );
  }
}
