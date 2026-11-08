/// The folder tree (S-53, O-51): the places notes live, with counts.
///
/// "All notes", "Pinned" and "No folder" come first, then the nested folders.
/// On desktop a folder or a note dragged onto a folder moves into it (a drop
/// that would nest a folder inside itself is refused with a message); on a
/// phone there is no drag, and the folder menu offers a picker instead. The
/// menu also reorders, renames, colours and deletes, so everything a drag does
/// is reachable from the keyboard.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/notes_providers.dart';
import '../../di/platform.dart';
import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import 'folder_form.dart';
import 'folder_picker.dart';
import 'notes_actions.dart';
import 'notes_model.dart';
import 'notes_providers.dart';

/// A folder being dragged.
final class FolderDrag {
  const FolderDrag(this.id);
  final String id;
}

/// A note being dragged.
final class NoteDrag {
  const NoteDrag(this.id);
  final String id;
}

class FolderTreePanel extends ConsumerWidget {
  const FolderTreePanel({
    super.key,
    required this.actions,
    this.onNavigate,
  });

  final NotesActions actions;

  /// Called after a place is chosen (closes the drawer on a phone).
  final VoidCallback? onNavigate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final view = ref.watch(notesViewProvider);
    final tree = ref.watch(noteFolderTreeProvider);
    final counts = ref.watch(noteCountsProvider).value ?? NoteCounts.empty;
    final collapsed = ref.watch(collapsedFoldersProvider);

    void go(NotesScope scope) {
      ref.read(notesViewProvider.notifier).setScope(scope);
      onNavigate?.call();
    }

    return FocusTraversalGroup(
      child: ListView(
        key: const ValueKey('folder-tree'),
        // The panel is also shown inside a sheet that has no fixed height.
        shrinkWrap: true,
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
        children: [
          _PlaceRow(
            keyName: 'place-all',
            icon: TfIcons.destination[TfDestination.notes]!,
            label: l10n.notesPlaceAll,
            count: counts.total,
            selected: view.scope.kind == NotesScopeKind.all,
            onTap: () => go(const NotesScope.all()),
          ),
          _PlaceRow(
            keyName: 'place-pinned',
            icon: TfIcons.pin,
            label: l10n.notesPlacePinned,
            count: counts.pinned,
            selected: view.scope.kind == NotesScopeKind.pinned,
            onTap: () => go(const NotesScope.pinned()),
          ),
          _PlaceRow(
            keyName: 'place-unfiled',
            icon: Icons.notes,
            label: l10n.notesPlaceUnfiled,
            count: counts.unfiled,
            selected: view.scope.kind == NotesScopeKind.unfiled,
            onTap: () => go(const NotesScope.unfiled()),
            dropFolderId: null,
            actions: actions,
            tree: tree.value,
            isDropRoot: true,
          ),
          const SizedBox(height: TfSpacing.s3),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TfSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      l10n.notesFoldersTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
                if (tree.value != null && tree.value!.rootIds.isNotEmpty)
                  TfIconButton(
                    icon: TfIcons.collapseSidebar,
                    semanticLabel: collapsed.isEmpty
                        ? l10n.notesFolderCollapseAll
                        : l10n.notesFolderExpandAll,
                    onPressed: () {
                      final c = ref.read(collapsedFoldersProvider.notifier);
                      if (collapsed.isEmpty) {
                        c.collapseAll([
                          for (final n in tree.value!.flatten())
                            if (n.hasChildren) n.id,
                        ]);
                      } else {
                        c.expandAll();
                      }
                    },
                  ),
                TfIconButton(
                  icon: TfIcons.add,
                  semanticLabel: l10n.notesFolderNew,
                  onPressed: () => _create(context, null, null),
                ),
              ],
            ),
          ),
          tree.when(
            skipLoadingOnReload: true,
            loading: () => Padding(
              padding: const EdgeInsets.all(TfSpacing.s3),
              child: TfSkeletonList(
                semanticLabel: l10n.commonLoading,
                rows: 3,
              ),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(TfSpacing.s3),
              child: TfErrorState.component(
                title: l10n.notesFoldersLoadError,
                retryLabel: l10n.notesRetry,
                onRetry: () => ref.invalidate(noteFoldersProvider),
              ),
            ),
            data: (t) => t.rootIds.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(TfSpacing.s3),
                    child: Text(
                      l10n.notesFoldersEmpty,
                      key: const ValueKey('folders-empty'),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: TfColorSet.of(context).textSecondary,
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (final node in t.flatten(collapsed: collapsed))
                        _FolderRow(
                          key: ValueKey('folder-${node.id}'),
                          node: node,
                          tree: t,
                          count: counts.perFolder[node.id] ?? 0,
                          collapsed: collapsed.contains(node.id),
                          selected: view.scope.kind == NotesScopeKind.folder &&
                              view.scope.folderId == node.id,
                          actions: actions,
                          onOpen: () => go(NotesScope.folder(node.id)),
                          onCreateChild: () =>
                              _create(context, node.id, t.row(node.id)?.name),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _create(
    BuildContext context,
    String? parentId,
    String? parentName,
  ) async {
    final result = await showFolderForm(context, parentName: parentName);
    if (result == null) return;
    await actions.createFolder(
      result.name,
      parentId: parentId,
      colour: result.colour,
    );
  }
}

/// "All notes", "Pinned", "No folder". The last also accepts drops (a note
/// or a folder dragged here goes to the top level).
class _PlaceRow extends ConsumerWidget {
  const _PlaceRow({
    required this.keyName,
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.dropFolderId,
    this.actions,
    this.tree,
    this.isDropRoot = false,
  });

  final String keyName;
  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final String? dropFolderId;
  final NotesActions? actions;
  final FolderTree? tree;
  final bool isDropRoot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = _RowShell(
      key: ValueKey(keyName),
      depth: 0,
      icon: icon,
      label: label,
      count: count,
      selected: selected,
      onTap: onTap,
    );
    if (!isDropRoot ||
        ref.watch(platformKindProvider) != TfPlatformKind.desktop) {
      return row;
    }
    return _DropZone(
      actions: actions!,
      tree: tree,
      targetFolderId: dropFolderId,
      child: row,
    );
  }
}

class _FolderRow extends ConsumerWidget {
  const _FolderRow({
    super.key,
    required this.node,
    required this.tree,
    required this.count,
    required this.collapsed,
    required this.selected,
    required this.actions,
    required this.onOpen,
    required this.onCreateChild,
  });

  final FolderNode node;
  final FolderTree tree;
  final int count;
  final bool collapsed;
  final bool selected;
  final NotesActions actions;
  final VoidCallback onOpen;
  final VoidCallback onCreateChild;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final desktop = ref.watch(platformKindProvider) == TfPlatformKind.desktop;
    final folders = ref.watch(noteFoldersProvider).value ?? const [];
    final folder = folders.where((f) => f.id == node.id).firstOrNull;
    if (folder == null) return const SizedBox.shrink();
    final colour = entityColour(folder.colour);

    Future<void> menu(BuildContext anchor) async {
      final siblings = tree.childrenOf(tree.parentOf(node.id));
      final index = siblings.indexOf(node.id);
      await showTfMenu(
        anchor,
        anchor: anchor,
        semanticLabel: l10n.notesFolderMenuLabel(folder.name),
        entries: [
          TfMenuItem(
            label: l10n.notesFolderNewSub,
            icon: TfIcons.add,
            onSelected: onCreateChild,
          ),
          TfMenuItem(
            label: l10n.notesFolderRename,
            icon: TfIcons.edit,
            onSelected: () async {
              final r = await showFolderForm(anchor, folder: folder);
              if (r == null) return;
              await actions.updateFolder(
                folder.id,
                name: r.name,
                colour: Value(r.colour),
              );
            },
          ),
          TfMenuItem(
            label: l10n.notesFolderMove,
            icon: TfIcons.folderMove,
            onSelected: () async {
              final choice = await pickFolder(
                anchor,
                tree: tree,
                folders: folders,
                title: l10n.notesFolderMove,
                current: tree.parentOf(node.id),
                exclude: {node.id, ...tree.descendants(node.id)},
              );
              if (choice == null) return;
              await actions.moveFolder(tree, node.id, choice.id);
            },
          ),
          TfMenuItem(
            label: l10n.notesFolderMoveUp,
            icon: TfIcons.moveUp,
            onSelected: index > 0
                ? () => actions.reorderFolder(
                      tree.parentOf(node.id),
                      siblings,
                      node.id,
                      -1,
                    )
                : null,
          ),
          TfMenuItem(
            label: l10n.notesFolderMoveDown,
            icon: TfIcons.moveDown,
            onSelected: index >= 0 && index < siblings.length - 1
                ? () => actions.reorderFolder(
                      tree.parentOf(node.id),
                      siblings,
                      node.id,
                      1,
                    )
                : null,
          ),
          const TfMenuDivider(),
          TfMenuItem(
            label: l10n.notesFolderDelete,
            icon: TfIcons.delete,
            destructive: true,
            onSelected: () => actions.deleteFolder(
              tree,
              folder,
              noteCount: count,
            ),
          ),
        ],
      );
    }

    Widget row = _RowShell(
      depth: node.depth,
      icon: Icons.folder_outlined,
      iconColour: colour,
      label: folder.name,
      count: count,
      selected: selected,
      onTap: onOpen,
      expander: node.hasChildren
          ? TfIconButton(
              icon: collapsed ? TfIcons.chevronRight : TfIcons.expandMore,
              semanticLabel: collapsed
                  ? l10n.notesFolderExpand(folder.name)
                  : l10n.notesFolderCollapse(folder.name),
              onPressed: () =>
                  ref.read(collapsedFoldersProvider.notifier).toggle(node.id),
            )
          : null,
      trailing: Builder(
        builder: (ctx) => TfIconButton(
          icon: TfIcons.more,
          semanticLabel: l10n.notesFolderMenuLabel(folder.name),
          onPressed: () => menu(ctx),
        ),
      ),
    );
    if (desktop) {
      row = _DropZone(
        actions: actions,
        tree: tree,
        targetFolderId: node.id,
        child: Draggable<FolderDrag>(
          data: FolderDrag(node.id),
          feedback: _DragChip(label: folder.name),
          childWhenDragging: Opacity(opacity: 0.4, child: row),
          child: row,
        ),
      );
    }
    return row;
  }
}

class _DragChip extends StatelessWidget {
  const _DragChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: TfChip(label: label),
      );
}

/// A place that takes dropped notes and folders.
class _DropZone extends ConsumerWidget {
  const _DropZone({
    required this.actions,
    required this.tree,
    required this.targetFolderId,
    required this.child,
  });

  final NotesActions actions;
  final FolderTree? tree;
  final String? targetFolderId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = TfColorSet.of(context);
    return DragTarget<Object>(
      onWillAcceptWithDetails: (d) =>
          d.data is FolderDrag || d.data is NoteDrag,
      onAcceptWithDetails: (d) async {
        final data = d.data;
        final t = tree;
        if (data is FolderDrag && t != null) {
          await actions.moveFolder(t, data.id, targetFolderId);
        } else if (data is NoteDrag) {
          final note = await ref.read(noteRepositoryProvider).find(data.id);
          if (note == null) return;
          final name = targetFolderId == null
              ? actions.context.l10n.notesFolderTopLevel
              : (t?.row(targetFolderId!)?.name ?? '');
          await actions.moveNote(note, targetFolderId, folderName: name);
        }
      },
      builder: (context, candidates, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: candidates.isEmpty ? null : c.surfaceSubtle,
          borderRadius: BorderRadius.circular(TfRadius.md),
        ),
        child: child,
      ),
    );
  }
}

class _RowShell extends StatelessWidget {
  const _RowShell({
    super.key,
    required this.depth,
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.iconColour,
    this.expander,
    this.trailing,
  });

  final int depth;
  final IconData icon;
  final Color? iconColour;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;
  final Widget? expander;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final l10n = context.l10n;
    return Semantics(
      container: true,
      selected: selected,
      child: Row(
        children: [
          SizedBox(width: TfSpacing.s2 + depth * TfSpacing.s4),
          SizedBox(
            width: TfSize.m,
            child: expander,
          ),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: TfSize.m),
              child: Material(
                color: selected ? c.surfaceSubtle : Colors.transparent,
                borderRadius: BorderRadius.circular(TfRadius.md),
                child: InkWell(
                  borderRadius: BorderRadius.circular(TfRadius.md),
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TfSpacing.s2,
                      vertical: TfSpacing.s2,
                    ),
                    child: Row(
                      children: [
                        Icon(icon,
                            size: 20, color: iconColour ?? c.textSecondary),
                        const SizedBox(width: TfSpacing.s2),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ),
                        const SizedBox(width: TfSpacing.s2),
                        Semantics(
                          label: l10n.notesFolderCount(count),
                          excludeSemantics: true,
                          child: Text(
                            '$count',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: c.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
