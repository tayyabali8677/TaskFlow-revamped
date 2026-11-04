/// What the notes screen is looking at (S-51): a scope (all notes, pinned,
/// unfiled, one folder), a tag, a sort, a layout and a search text. Pure data,
/// no widgets.
library;

import 'package:tf_data/tf_data.dart';

enum NotesScopeKind { all, pinned, unfiled, folder }

/// The set of notes a list shows before the tag and the search narrow it.
final class NotesScope {
  const NotesScope.all()
      : kind = NotesScopeKind.all,
        folderId = null;
  const NotesScope.pinned()
      : kind = NotesScopeKind.pinned,
        folderId = null;
  const NotesScope.unfiled()
      : kind = NotesScopeKind.unfiled,
        folderId = null;
  const NotesScope.folder(String this.folderId) : kind = NotesScopeKind.folder;

  final NotesScopeKind kind;
  final String? folderId;

  @override
  bool operator ==(Object other) =>
      other is NotesScope && other.kind == kind && other.folderId == folderId;

  @override
  int get hashCode => Object.hash(kind, folderId);
}

enum NotesLayout { list, grid }

/// The state of the notes screen. The sort direction is the natural one of
/// each key: newest first for the dates, A to Z for the title.
final class NotesView {
  const NotesView({
    this.scope = const NotesScope.all(),
    this.tagId,
    this.sort = NoteSort.updated,
    this.layout = NotesLayout.list,
    this.query = '',
  });

  final NotesScope scope;
  final String? tagId;
  final NoteSort sort;
  final NotesLayout layout;
  final String query;

  bool get hasQuery => query.trim().isNotEmpty;

  /// Whether anything narrows the list beyond its scope.
  bool get isNarrowed => tagId != null || hasQuery;

  bool get descending => sort != NoteSort.title;

  NotesView copyWith({
    NotesScope? scope,
    Object? tagId = _keep,
    NoteSort? sort,
    NotesLayout? layout,
    String? query,
  }) =>
      NotesView(
        scope: scope ?? this.scope,
        tagId: identical(tagId, _keep) ? this.tagId : tagId as String?,
        sort: sort ?? this.sort,
        layout: layout ?? this.layout,
        query: query ?? this.query,
      );

  /// The repository filter of this view (the search is separate).
  NoteFilter get filter => switch (scope.kind) {
        NotesScopeKind.all => NoteFilter(tagId: tagId),
        NotesScopeKind.pinned => NoteFilter(pinnedOnly: true, tagId: tagId),
        NotesScopeKind.unfiled => NoteFilter(unfiled: true, tagId: tagId),
        NotesScopeKind.folder => NoteFilter(
            folderId: scope.folderId,
            includeSubfolders: true,
            tagId: tagId,
          ),
      };

  @override
  bool operator ==(Object other) =>
      other is NotesView &&
      other.scope == scope &&
      other.tagId == tagId &&
      other.sort == sort &&
      other.layout == layout &&
      other.query == query;

  @override
  int get hashCode => Object.hash(scope, tagId, sort, layout, query);
}

const Object _keep = Object();

/// How many notes are in each place, for the folder tree and the counts.
final class NoteCounts {
  const NoteCounts({
    required this.total,
    required this.pinned,
    required this.unfiled,
    required this.perFolder,
  });

  final int total;
  final int pinned;
  final int unfiled;

  /// Notes directly in each folder (not its subfolders).
  final Map<String, int> perFolder;

  static const empty =
      NoteCounts(total: 0, pinned: 0, unfiled: 0, perFolder: {});
}
