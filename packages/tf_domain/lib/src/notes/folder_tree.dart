/// The note folder tree (S-53), built from flat rows.
///
/// Folders sync as independent rows, so the tree on disk can be briefly
/// inconsistent after a merge: device A moves folder X under Y while device B
/// moves Y under X, or a parent was tombstoned on the other device. The tree
/// never trusts the rows blindly:
///
/// - a folder whose parent is missing is shown at the root;
/// - a cycle is broken deterministically, the folder with the smallest id in
///   the cycle becomes a root, so both devices draw the same tree.
///
/// Sibling order is `position`, then name (case-insensitive), then id.
library;

/// A folder row as the repository hands it over.
final class NoteFolderRow {
  const NoteFolderRow({
    required this.id,
    required this.name,
    this.parentId,
    this.position = 0,
  });

  final String id;
  final String name;
  final String? parentId;
  final int position;
}

/// What deleting a folder does (S-53): its notes go to the root and its child
/// folders move up to the deleted folder's own parent. Nothing is deleted
/// except the folder itself.
final class FolderDeletePlan {
  const FolderDeletePlan({
    required this.folderId,
    required this.childFolderIds,
    required this.newParentId,
  });

  final String folderId;

  /// Direct children, in display order.
  final List<String> childFolderIds;

  /// The parent the children move to; null means the root.
  final String? newParentId;
}

/// One visible row of a flattened tree.
final class FolderNode {
  const FolderNode({
    required this.id,
    required this.depth,
    required this.hasChildren,
  });

  final String id;
  final int depth;
  final bool hasChildren;
}

final class FolderTree {
  factory FolderTree(Iterable<NoteFolderRow> rows) {
    final byId = <String, NoteFolderRow>{};
    for (final row in rows) {
      byId[row.id] = row;
    }
    final parent = <String, String?>{
      for (final row in byId.values)
        row.id: byId.containsKey(row.parentId) ? row.parentId : null,
    };
    _breakCycles(parent);

    final children = <String?, List<String>>{};
    for (final id in parent.keys) {
      (children[parent[id]] ??= []).add(id);
    }
    int compare(String a, String b) {
      final x = byId[a]!;
      final y = byId[b]!;
      final byPos = x.position.compareTo(y.position);
      if (byPos != 0) return byPos;
      final byName = x.name.toLowerCase().compareTo(y.name.toLowerCase());
      return byName != 0 ? byName : a.compareTo(b);
    }

    for (final list in children.values) {
      list.sort(compare);
    }
    return FolderTree._(byId, parent, children);
  }

  FolderTree._(this._rows, this._parent, this._children);

  final Map<String, NoteFolderRow> _rows;
  final Map<String, String?> _parent;
  final Map<String?, List<String>> _children;

  int get length => _rows.length;

  bool contains(String id) => _rows.containsKey(id);

  NoteFolderRow? row(String id) => _rows[id];

  /// Top-level folders in display order.
  List<String> get rootIds => List.unmodifiable(_children[null] ?? const []);

  /// Direct children of [id], or the roots for null.
  List<String> childrenOf(String? id) =>
      List.unmodifiable(_children[id] ?? const []);

  /// The folder [id] sits under after orphan and cycle repair.
  String? parentOf(String id) {
    _require(id);
    return _parent[id];
  }

  /// 0 for a root folder.
  int depth(String id) => ancestors(id).length;

  /// From the root down to the parent of [id], excluding [id].
  List<String> ancestors(String id) {
    _require(id);
    final chain = <String>[];
    var node = _parent[id];
    while (node != null) {
      chain.add(node);
      node = _parent[node];
    }
    return chain.reversed.toList(growable: false);
  }

  /// Folder names from the root down to [id], for a breadcrumb.
  List<String> pathNames(String id) => [
    for (final a in ancestors(id)) _rows[a]!.name,
    _rows[id]!.name,
  ];

  /// Every folder below [id], depth first in display order.
  List<String> descendants(String id) {
    _require(id);
    final out = <String>[];
    void walk(String node) {
      for (final child in _children[node] ?? const <String>[]) {
        out.add(child);
        walk(child);
      }
    }

    walk(id);
    return out;
  }

  /// Whether moving [folderId] under [newParentId] would create a cycle.
  /// Moving to the root (null) never does.
  bool wouldCycle(String folderId, String? newParentId) {
    _require(folderId);
    if (newParentId == null) return false;
    _require(newParentId);
    return newParentId == folderId ||
        descendants(folderId).contains(newParentId);
  }

  /// Whether the move is allowed: no cycle.
  bool canMove(String folderId, String? newParentId) =>
      !wouldCycle(folderId, newParentId);

  /// The effect of deleting [id].
  FolderDeletePlan planDelete(String id) {
    _require(id);
    return FolderDeletePlan(
      folderId: id,
      childFolderIds: childrenOf(id),
      newParentId: _parent[id],
    );
  }

  /// The tree as a flat list in display order. Children of folders in
  /// [collapsed] are left out.
  List<FolderNode> flatten({Set<String> collapsed = const {}}) {
    final out = <FolderNode>[];
    void walk(String id, int depth) {
      final kids = _children[id] ?? const <String>[];
      out.add(FolderNode(id: id, depth: depth, hasChildren: kids.isNotEmpty));
      if (collapsed.contains(id)) return;
      for (final kid in kids) {
        walk(kid, depth + 1);
      }
    }

    for (final root in _children[null] ?? const <String>[]) {
      walk(root, 0);
    }
    return out;
  }

  /// Notes per folder. [noteFolderIds] has one entry per live note, null for
  /// a note at the root. With [includeDescendants] a folder's count also
  /// includes the notes in folders below it. A note pointing at an unknown
  /// folder counts as a root note.
  ({Map<String, int> perFolder, int root}) noteCounts(
    Iterable<String?> noteFolderIds, {
    bool includeDescendants = false,
  }) {
    final direct = <String, int>{for (final id in _rows.keys) id: 0};
    var root = 0;
    for (final folderId in noteFolderIds) {
      if (folderId == null || !direct.containsKey(folderId)) {
        root++;
      } else {
        direct[folderId] = direct[folderId]! + 1;
      }
    }
    if (!includeDescendants) return (perFolder: direct, root: root);

    final total = {...direct};
    for (final id in _rows.keys) {
      for (final ancestor in ancestors(id)) {
        total[ancestor] = total[ancestor]! + direct[id]!;
      }
    }
    return (perFolder: total, root: root);
  }

  void _require(String id) {
    if (!_rows.containsKey(id)) {
      throw ArgumentError.value(id, 'id', 'unknown folder');
    }
  }

  static void _breakCycles(Map<String, String?> parent) {
    final done = <String>{};
    for (final start in parent.keys.toList()..sort()) {
      if (done.contains(start)) continue;
      final path = <String>[];
      final onPath = <String, int>{};
      String? node = start;
      while (node != null && !done.contains(node)) {
        final at = onPath[node];
        if (at != null) {
          final cycle = path.sublist(at)..sort();
          parent[cycle.first] = null;
          break;
        }
        onPath[node] = path.length;
        path.add(node);
        node = parent[node];
      }
      done.addAll(path);
    }
  }
}
