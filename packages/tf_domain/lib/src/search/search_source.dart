/// The contract between the command palette and anything searchable.
///
/// The palette (P1-T22) holds a list of [SearchSource]s, asks each for
/// results as the user types and merges them. Sources live in the app layer
/// (they read repositories); this interface is pure so the merging logic and
/// its tests need no database.
library;

enum SearchKind { task, project, area, tag, command }

final class SearchResult {
  const SearchResult({
    required this.kind,
    required this.id,
    required this.title,
    this.subtitle,
    this.score = 0,
  });

  final SearchKind kind;
  final String id;
  final String title;
  final String? subtitle;

  /// Higher ranks first when results from several sources are merged.
  final double score;

  @override
  bool operator ==(Object other) =>
      other is SearchResult &&
      other.kind == kind &&
      other.id == id &&
      other.title == title &&
      other.subtitle == subtitle &&
      other.score == score;

  @override
  int get hashCode => Object.hash(kind, id, title, subtitle, score);
}

abstract interface class SearchSource {
  /// The kind of result this source returns.
  SearchKind get kind;

  /// Results for [query], best first, at most [limit]. An empty or blank
  /// query returns an empty list; it is not "everything".
  Future<List<SearchResult>> search(String query, {int limit = 20});
}
