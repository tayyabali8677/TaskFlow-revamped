/// Live data of the notes screen (S-51, S-53).
///
/// One provider per part of the screen (folders, the list, the counts, a row's
/// tags and linked tasks), so a part that fails or is slow does not take the
/// others down: a folder tree that cannot load still leaves the notes, and a
/// row whose tags cannot be read still shows its title.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/notes_providers.dart';
import 'notes_model.dart';

/// The screen's scope, tag, sort, layout and search text. Kept for the
/// session, so leaving for another destination and back changes nothing.
final class NotesViewController extends Notifier<NotesView> {
  @override
  NotesView build() => const NotesView();

  void setScope(NotesScope scope) => state = state.copyWith(scope: scope);
  void setTag(String? tagId) => state = state.copyWith(tagId: tagId);
  void setSort(NoteSort sort) => state = state.copyWith(sort: sort);
  void setLayout(NotesLayout layout) => state = state.copyWith(layout: layout);
  void setQuery(String query) => state = state.copyWith(query: query);

  /// Drops the tag and the search, keeps the scope.
  void clearFilters() => state = state.copyWith(tagId: null, query: '');
}

final notesViewProvider =
    NotifierProvider<NotesViewController, NotesView>(NotesViewController.new);

/// The note the third pane shows, on a wide window.
final class SelectedNoteController extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? id) => state = id;
}

final selectedNoteProvider =
    NotifierProvider<SelectedNoteController, String?>(
  SelectedNoteController.new,
);

/// Folders that are collapsed in the tree. A per-device view preference, not
/// data (S-53: "expand and collapse state").
final class CollapsedFoldersController extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String id) {
    final next = {...state};
    if (!next.remove(id)) next.add(id);
    state = next;
  }

  void collapseAll(Iterable<String> ids) => state = {...ids};

  void expandAll() => state = const {};
}

final collapsedFoldersProvider =
    NotifierProvider<CollapsedFoldersController, Set<String>>(
  CollapsedFoldersController.new,
);

/// Every live folder, live.
final noteFoldersProvider = StreamProvider.autoDispose<List<NoteFolderData>>(
  (ref) => ref.watch(noteFolderRepositoryProvider).watchAll(),
);

/// The folder tree built from [noteFoldersProvider]: orphans and cycles are
/// repaired the same way on every device.
final noteFolderTreeProvider = Provider.autoDispose<AsyncValue<FolderTree>>(
  (ref) => ref
      .watch(noteFoldersProvider)
      .whenData(NoteFolderRepository.treeOf),
);

/// Every live note, newest first (the source of the counts).
final allNotesProvider = StreamProvider.autoDispose<List<NoteRow>>(
  (ref) => ref.watch(noteRepositoryProvider).watchList(),
);

/// Counts per place. Falls back to the root for a note whose folder is gone.
final noteCountsProvider = Provider.autoDispose<AsyncValue<NoteCounts>>((ref) {
  final notes = ref.watch(allNotesProvider);
  final folders = ref.watch(noteFoldersProvider);
  final known = {
    for (final f in folders.value ?? const <NoteFolderData>[]) f.id,
  };
  return notes.whenData((rows) {
    final per = <String, int>{};
    var unfiled = 0;
    var pinned = 0;
    for (final n in rows) {
      if (n.pinned) pinned++;
      final f = n.folderId;
      if (f == null || !known.contains(f)) {
        unfiled++;
      } else {
        per[f] = (per[f] ?? 0) + 1;
      }
    }
    return NoteCounts(
      total: rows.length,
      pinned: pinned,
      unfiled: unfiled,
      perFolder: per,
    );
  });
});

/// What the list shows for a view, live. A search text replaces the repository
/// filter with the search (title and body), narrowed by the same scope and
/// tag.
final notesListProvider =
    StreamProvider.autoDispose.family<List<NoteRow>, NotesView>((ref, view) {
  final repo = ref.watch(noteRepositoryProvider);
  if (!view.hasQuery) {
    return repo.watchList(
      filter: view.filter,
      sort: view.sort,
      descending: view.descending,
    );
  }
  final search = ref.watch(noteSearchRepositoryProvider);
  final scope = view.scope;
  return repo
      .watchList(
        filter: view.filter,
        sort: view.sort,
        descending: view.descending,
      )
      .asyncMap((allowed) async {
    final ids = {for (final n in allowed) n.id};
    final hits = await search.search(
      view.query,
      limit: 500,
      folderId: scope.kind == NotesScopeKind.folder ? scope.folderId : null,
      includeSubfolders: true,
      tagId: view.tagId,
    );
    return [
      for (final h in hits)
        if (ids.contains(h.note.id)) h.note,
    ];
  });
});

/// A note's tags, live. A failure here is the row's own: the row still shows.
final noteTagsProvider =
    StreamProvider.autoDispose.family<List<TagRow>, String>(
  (ref, id) => ref.watch(noteRepositoryProvider).watchTagsOf(id),
);

/// Explicit plus text-linked live tasks of a note.
final noteLinkedTaskCountProvider =
    FutureProvider.autoDispose.family<int, String>((ref, id) {
  // Re-read when any note changes (a body edit changes the text links).
  ref.watch(allNotesProvider);
  return ref.watch(noteLinkRepositoryProvider).linkedTaskCount(id);
});

/// One note, live; null once it is deleted.
final noteProvider = StreamProvider.autoDispose.family<NoteRow?, String>(
  (ref, id) => ref
      .watch(noteRepositoryProvider)
      .watchList()
      .map((all) => all.where((n) => n.id == id).firstOrNull),
);
