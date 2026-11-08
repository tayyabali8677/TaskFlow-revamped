/// Notes (S-51) with its folders (S-53).
///
/// Width decides the panes (03 section 6.2): from [threePaneWidth] the folder
/// tree, the list and the selected note sit side by side; from
/// [twoPaneWidth] the tree and the list, and a note opens as its own route;
/// below that only the list, with the tree in a drawer-like panel. Each pane
/// has its own loading and error state, so a failing folder tree never hides
/// the notes.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tags/tags_providers.dart';
import 'folder_tree_panel.dart';
import 'note_pane.dart';
import 'notes_actions.dart';
import 'notes_list.dart';
import 'notes_model.dart';
import 'notes_providers.dart';

/// Content width from which three panes fit.
const double threePaneWidth = 1000;

/// Content width from which the folder tree is a permanent pane.
const double twoPaneWidth = 640;

class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key, this.link});

  final NotesRoute? link;

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  late final NotesActions _actions = NotesActions(context, ref);
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    final folder = widget.link?.folderId;
    if (folder != null) {
      Future.microtask(() {
        if (mounted) {
          ref
              .read(notesViewProvider.notifier)
              .setScope(NotesScope.folder(folder));
        }
      });
    }
    _search.text = ref.read(notesViewProvider).query;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create(bool wide) async {
    final scope = ref.read(notesViewProvider).scope;
    final id = await _actions.createNote(
      folderId: scope.kind == NotesScopeKind.folder ? scope.folderId : null,
    );
    if (id == null || !mounted) return;
    _open(id, wide);
  }

  void _open(String id, bool wide) {
    if (wide) {
      ref.read(selectedNoteProvider.notifier).select(id);
    } else {
      NoteDetailRoute(id).push(context);
    }
  }

  Future<void> _showFolders() {
    final l10n = context.l10n;
    return showTfPanel<void>(
      context,
      title: l10n.notesFoldersTitle,
      closeLabel: l10n.commonClose,
      resizeLabel: l10n.notesFoldersResize,
      compact: TfPanelCompact.bottomSheet,
      initialWidth: 360,
      builder: (ctx) => FolderTreePanel(
        actions: _actions,
        onNavigate: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final view = ref.watch(notesViewProvider);
    final selected = ref.watch(selectedNoteProvider);
    final counts = ref.watch(noteCountsProvider).value;

    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final three = width >= threePaneWidth;
        final two = width >= twoPaneWidth;
        final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

        final header = Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s4,
          runSpacing: TfSpacing.s3,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.notesTitle,
                    style: theme.textTheme.headlineLarge,
                  ),
                ),
                if (counts != null)
                  Text(
                    l10n.notesCountTotal(counts.total),
                    key: const ValueKey('notes-total'),
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: TfSpacing.s3,
              runSpacing: TfSpacing.s3,
              children: [
                TfButton.tertiary(
                  label: l10n.notesReadingLink,
                  onPressed: () => const ReadingRoute().go(context),
                ),
                TfButton.primary(
                  label: l10n.notesNew,
                  onPressed: () => _create(three),
                ),
              ],
            ),
          ],
        );

        final listPane = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // At large text the controls can be taller than the window: they
            // scroll within a share of the height so the list keeps room.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: box.maxHeight * 0.35),
              child: SingleChildScrollView(
                child: _Toolbar(
                  search: _search,
                  view: view,
                  showFoldersButton: !two,
                  onFolders: _showFolders,
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Expanded(
              child: NotesList(
                view: view,
                actions: _actions,
                selectedId: three ? selected : null,
                onOpen: (n) => _open(n.id, three),
                onCreate: () => _create(three),
              ),
            ),
          ],
        );

        final body = three
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 240,
                    child: FolderTreePanel(actions: _actions),
                  ),
                  const SizedBox(width: TfSpacing.s5),
                  SizedBox(width: 380, child: listPane),
                  const SizedBox(width: TfSpacing.s5),
                  Expanded(child: NotePane(noteId: selected)),
                ],
              )
            : two
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 220,
                        child: FolderTreePanel(actions: _actions),
                      ),
                      const SizedBox(width: TfSpacing.s5),
                      Expanded(child: listPane),
                    ],
                  )
                : listPane;

        return Padding(
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.3),
                child: SingleChildScrollView(child: header),
              ),
              const SizedBox(height: TfSpacing.s4),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}

/// Search, tag filter, sort and layout.
class _Toolbar extends ConsumerWidget {
  const _Toolbar({
    required this.search,
    required this.view,
    required this.showFoldersButton,
    required this.onFolders,
  });

  final TextEditingController search;
  final NotesView view;
  final bool showFoldersButton;
  final VoidCallback onFolders;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final ctl = ref.read(notesViewProvider.notifier);
    // A tag list that fails to load leaves the other controls working.
    final tags = ref.watch(tagsAllProvider).value ?? const <TagRow>[];
    const none = '';
    return Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (showFoldersButton)
          TfButton.secondary(
            label: l10n.notesFoldersTitle,
            onPressed: onFolders,
          ),
        SizedBox(
          width: 220,
          child: TfSearchField(
            controller: search,
            clearLabel: l10n.notesSearchClear,
            hintText: l10n.notesSearchHint,
            semanticLabel: l10n.notesSearchLabel,
            onChanged: ctl.setQuery,
            onCleared: () => ctl.setQuery(''),
          ),
        ),
        SizedBox(
          width: 160,
          child: TfSelect<String>(
            options: [
              TfSelectOption(value: none, label: l10n.notesTagAll),
              for (final t in tags) TfSelectOption(value: t.id, label: t.name),
            ],
            value: view.tagId ?? none,
            semanticLabel: l10n.notesTagFilterLabel,
            sheetTitle: l10n.notesTagFilterLabel,
            emptyMessage: l10n.notesTagAll,
            reserveErrorSpace: false,
            onChanged: (v) => ctl.setTag(v == none ? null : v),
          ),
        ),
        SizedBox(
          width: 160,
          child: TfSelect<NoteSort>(
            options: [
              TfSelectOption(
                value: NoteSort.updated,
                label: l10n.notesSortUpdated,
              ),
              TfSelectOption(
                value: NoteSort.created,
                label: l10n.notesSortCreated,
              ),
              TfSelectOption(value: NoteSort.title, label: l10n.notesSortTitle),
            ],
            value: view.sort,
            semanticLabel: l10n.notesSortLabel,
            sheetTitle: l10n.notesSortLabel,
            emptyMessage: l10n.notesSortLabel,
            reserveErrorSpace: false,
            onChanged: ctl.setSort,
          ),
        ),
        TfIconButton(
          icon: view.layout == NotesLayout.list
              ? Icons.grid_view
              : Icons.view_list,
          semanticLabel: view.layout == NotesLayout.list
              ? l10n.notesLayoutGrid
              : l10n.notesLayoutList,
          onPressed: () => ctl.setLayout(
            view.layout == NotesLayout.list
                ? NotesLayout.grid
                : NotesLayout.list,
          ),
        ),
      ],
    );
  }
}
