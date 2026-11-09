/// The view modes of the Tasks workspace (S-07). Which one was last used is
/// remembered per device (03 section 5), next to the smart view and sort.
library;

enum TasksViewMode {
  list,
  board,
  table,
  gallery,
  files,
  timeline,
  mindmap;

  /// The stored name; an unknown one (an older or newer build) reads as null.
  static TasksViewMode? fromName(String? name) {
    if (name == null) return null;
    for (final m in values) {
      if (m.name == name) return m;
    }
    return null;
  }
}
