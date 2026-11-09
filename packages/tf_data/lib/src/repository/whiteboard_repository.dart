/// Whiteboards and their elements (P7-T14): the data layer only. The canvas,
/// its tools and the document engine are other tasks.
///
/// **One row per element**, so two devices editing different elements, or
/// different fields of one (A moves it, B edits its words), both survive the
/// merge: every edit here writes ONLY the columns that changed, stamped once.
/// An edit that changes nothing writes nothing (no clock bump), so a re-save
/// cannot win a merge it has no right to.
///
/// **Stacking** is a fractional key (`FractionalIndex`) in `z_index`:
/// reordering one element rewrites that one column of that one row, never its
/// neighbours, and two devices that insert at the same place may write the same
/// key (readers break the tie by id).
///
/// **Delete vs edit.** Deleting an element is a tombstone. A concurrent edit
/// from another device never revives it (an edit changes other fields; only a
/// change that writes `deleted_at` can undo the delete), but the edit still
/// merges into the row, so a restore shows it. Deleting a board tombstones its
/// elements with one clock reading.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import '../tables/tables_p7.dart';
import 'live_read.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// A change to one element; absent fields are left alone.
final class ElementPatch {
  const ElementPatch({
    this.x = const Value.absent(),
    this.y = const Value.absent(),
    this.w = const Value.absent(),
    this.h = const Value.absent(),
    this.rotation = const Value.absent(),
    this.styleJson = const Value.absent(),
    this.content = const Value.absent(),
    this.pointsJson = const Value.absent(),
    this.groupId = const Value.absent(),
    this.fromElementId = const Value.absent(),
    this.toElementId = const Value.absent(),
    this.refKind = const Value.absent(),
    this.refId = const Value.absent(),
  });

  final Value<double> x;
  final Value<double> y;
  final Value<double> w;
  final Value<double> h;
  final Value<double> rotation;
  final Value<String> styleJson;
  final Value<String> content;
  final Value<String?> pointsJson;
  final Value<String?> groupId;
  final Value<String?> fromElementId;
  final Value<String?> toElementId;
  final Value<String?> refKind;
  final Value<String?> refId;
}

/// Reads and writes `whiteboards` and `whiteboard_elements`.
/// Thrown by a guarded element write when the element was edited since the
/// caller last saw it (its `hlc` moved). Nothing was written.
final class ElementChangedElsewhere implements Exception {
  const ElementChangedElsewhere(this.id, this.expectedHlc, this.actualHlc);

  final String id;
  final String expectedHlc;
  final String actualHlc;

  @override
  String toString() => 'ElementChangedElsewhere($id: expected $expectedHlc, '
      'found $actualHlc)';
}

final class WhiteboardRepository {
  WhiteboardRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  // ── boards ──────────────────────────────────────────────────────────────

  Future<WhiteboardRow> createBoard({String title = '', String? projectId}) {
    return _db.transaction(() async {
      if (projectId != null && !await _live('projects', projectId)) {
        throw ArgumentError.value(projectId, 'projectId', 'is not a project');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.whiteboards).insert(
            WhiteboardsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              title: Value(title.trim()),
              projectId: Value(projectId),
            ),
          );
      return (await findBoard(id))!;
    });
  }

  Future<WhiteboardRow?> findBoard(String id) => (_db.select(_db.whiteboards)
        ..where((b) => b.id.equals(id) & b.deletedAt.isNull()))
      .getSingleOrNull();

  /// Live boards, newest edit first. [projectId] narrows to one project's
  /// boards; [standalone] to boards of no project (or of a deleted one).
  Future<List<WhiteboardRow>> listBoards({
    String? projectId,
    bool standalone = false,
  }) async {
    final rows = await (_db.select(_db.whiteboards)
          ..where((b) => b.deletedAt.isNull())
          ..orderBy([
            (b) => OrderingTerm.desc(b.updatedAt),
            (b) => OrderingTerm.asc(b.id),
          ]))
        .get();
    if (projectId == null && !standalone) return rows;
    final liveProjects = {
      for (final r in await _db
          .customSelect('SELECT id FROM projects WHERE deleted_at IS NULL')
          .get())
        r.read<String>('id'),
    };
    return [
      for (final b in rows)
        if (projectId != null
            ? b.projectId == projectId
            : (b.projectId == null || !liveProjects.contains(b.projectId)))
          b,
    ];
  }

  /// Renames a board and/or moves it to a project (null: standalone). Writes
  /// only what differs.
  Future<WhiteboardRow> updateBoard(
    String id, {
    Value<String> title = const Value.absent(),
    Value<String?> projectId = const Value.absent(),
  }) {
    return _db.transaction(() async {
      final existing = await findBoard(id);
      if (existing == null) {
        throw StateError('Whiteboard $id does not exist or is deleted.');
      }
      final newTitle = title.present ? title.value.trim() : existing.title;
      final newProject =
          projectId.present ? projectId.value : existing.projectId;
      if (newProject != null && !await _live('projects', newProject)) {
        throw ArgumentError.value(newProject, 'projectId', 'is not a project');
      }
      if (newTitle == existing.title && newProject == existing.projectId) {
        return existing;
      }
      final stamp = _sync.stamp();
      await (_db.update(_db.whiteboards)..where((b) => b.id.equals(id))).write(
        WhiteboardsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          title: newTitle == existing.title
              ? const Value.absent()
              : Value(newTitle),
          projectId: newProject == existing.projectId
              ? const Value.absent()
              : Value(newProject),
        ),
      );
      return (await findBoard(id))!;
    });
  }

  /// How many elements deleting [id] would tombstone.
  Future<SubtreeCounts> deleteBoardCounts(String id) =>
      _tombstones.subtreeCounts('whiteboards', id);

  Future<SubtreeCounts> deleteBoard(String id) =>
      _tombstones.softDelete('whiteboards', id);

  Future<SubtreeCounts> restoreBoard(String id,
          {required String expectedHlc}) =>
      _tombstones.restore('whiteboards', id, expectedHlc: expectedHlc);

  // ── elements ────────────────────────────────────────────────────────────

  /// Adds an element in front of every other (or at [zIndex]).
  Future<WhiteboardElementRow> addElement({
    required String boardId,
    required String kind,
    double x = 0,
    double y = 0,
    double w = 0,
    double h = 0,
    double rotation = 0,
    String styleJson = '{}',
    String content = '',
    String? refKind,
    String? refId,
    String? pointsJson,
    String? groupId,
    String? fromElementId,
    String? toElementId,
    String? zIndex,
    String? id,
  }) {
    if (!whiteboardElementKinds.contains(kind)) {
      throw ArgumentError.value(kind, 'kind', 'is not an element kind');
    }
    if ((refKind == null) != (refId == null)) {
      throw ArgumentError('refKind and refId go together.');
    }
    if (w < 0 || h < 0) {
      throw ArgumentError('An element cannot have a negative size.');
    }
    if (zIndex != null && !FractionalIndex.isValid(zIndex)) {
      throw ArgumentError.value(zIndex, 'zIndex', 'is not a valid key');
    }
    return _db.transaction(() async {
      if (await findBoard(boardId) == null) {
        throw StateError('Whiteboard $boardId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final newId = id ?? Uuid.v7().toString();
      await _db.into(_db.whiteboardElements).insert(
            WhiteboardElementsCompanion.insert(
              id: newId,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              whiteboardId: boardId,
              kind: kind,
              x: Value(x),
              y: Value(y),
              w: Value(w),
              h: Value(h),
              rotation: Value(rotation),
              zIndex: zIndex ?? FractionalIndex.after(await _topKey(boardId)),
              styleJson: Value(styleJson),
              content: Value(content),
              refKind: Value(refKind),
              refId: Value(refId),
              pointsJson: Value(pointsJson),
              groupId: Value(groupId),
              fromElementId: Value(fromElementId),
              toElementId: Value(toElementId),
            ),
          );
      return (await findElement(newId))!;
    });
  }

  Future<String?> _topKey(String boardId) async {
    final row = await _db.customSelect(
      'SELECT MAX(z_index) AS z FROM whiteboard_elements '
      'WHERE whiteboard_id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(boardId)],
      readsFrom: {_db.whiteboardElements},
    ).getSingle();
    return row.read<String?>('z');
  }

  Future<String?> _bottomKey(String boardId) async {
    final row = await _db.customSelect(
      'SELECT MIN(z_index) AS z FROM whiteboard_elements '
      'WHERE whiteboard_id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(boardId)],
      readsFrom: {_db.whiteboardElements},
    ).getSingle();
    return row.read<String?>('z');
  }

  Future<WhiteboardElementRow?> findElement(String id) =>
      (_db.select(_db.whiteboardElements)
            ..where((e) => e.id.equals(id) & e.deletedAt.isNull()))
          .getSingleOrNull();

  /// Live query: the boards, newest edit first.
  Stream<List<WhiteboardRow>> watchBoards() =>
      liveRead(_db, [_db.whiteboards], listBoards);

  /// Live query: the elements of [boardId], back to front. Re-emits when any
  /// element changes, including one that arrives from another device.
  Stream<List<WhiteboardElementRow>> watchElements(String boardId) =>
      liveRead(_db, [_db.whiteboardElements], () => elementsOf(boardId));

  /// The live elements of [boardId], back to front (ties by id).
  Future<List<WhiteboardElementRow>> elementsOf(String boardId) => (_db
          .select(_db.whiteboardElements)
        ..where((e) => e.whiteboardId.equals(boardId) & e.deletedAt.isNull())
        ..orderBy([
          (e) => OrderingTerm.asc(e.zIndex),
          (e) => OrderingTerm.asc(e.id),
        ]))
      .get();

  Future<int> elementCount(String boardId) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM whiteboard_elements WHERE whiteboard_id = ? '
      'AND deleted_at IS NULL',
      variables: [Variable<String>(boardId)],
      readsFrom: {_db.whiteboardElements},
    ).getSingle();
    return row.read<int>('n');
  }

  /// Applies [patch] to one element, writing only the columns whose value
  /// differs, in one stamped write. Returns the element (unchanged and
  /// unstamped when nothing differs).
  ///
  /// With [expectedHlc] (the element's `hlc` as the caller last saw it) an
  /// element edited since throws [ElementChangedElsewhere] and nothing is
  /// written: a drag or resize never lands a stale value over a newer one.
  Future<WhiteboardElementRow> updateElement(
    String id,
    ElementPatch patch, {
    String? expectedHlc,
  }) {
    return _db.transaction(() async {
      final existing = await findElement(id);
      if (existing == null) {
        throw StateError('Element $id does not exist or is deleted.');
      }
      if (expectedHlc != null && existing.hlc != expectedHlc) {
        throw ElementChangedElsewhere(id, expectedHlc, existing.hlc);
      }
      if (await _apply(existing, patch)) return (await findElement(id))!;
      return existing;
    });
  }

  /// Moves several elements to new positions in one transaction (a group or a
  /// multi-select drag). Elements that do not exist are skipped; returns the
  /// ids it moved.
  ///
  /// With [expectedHlcs] each listed element must still have that `hlc`; one
  /// that moved on throws [ElementChangedElsewhere] and the whole call is
  /// rolled back (a group moves whole or not at all).
  Future<List<String>> moveElements(
    Map<String, ({double x, double y})> positions, {
    Map<String, String>? expectedHlcs,
  }) {
    return _db.transaction(() async {
      final moved = <String>[];
      for (final id in positions.keys.toList()..sort()) {
        final existing = await findElement(id);
        if (existing == null) continue;
        final expected = expectedHlcs?[id];
        if (expected != null && existing.hlc != expected) {
          throw ElementChangedElsewhere(id, expected, existing.hlc);
        }
        final p = positions[id]!;
        if (await _apply(
          existing,
          ElementPatch(x: Value(p.x), y: Value(p.y)),
        )) {
          moved.add(id);
        }
      }
      return moved;
    });
  }

  /// Writes the differing columns of [patch]; returns whether it wrote.
  Future<bool> _apply(WhiteboardElementRow e, ElementPatch p) async {
    bool differs<T>(Value<T> v, T current) => v.present && v.value != current;
    final nextRefKind = p.refKind.present ? p.refKind.value : e.refKind;
    final nextRefId = p.refId.present ? p.refId.value : e.refId;
    if ((nextRefKind == null) != (nextRefId == null)) {
      throw ArgumentError('refKind and refId go together.');
    }
    final nextW = p.w.present ? p.w.value : e.w;
    final nextH = p.h.present ? p.h.value : e.h;
    if (nextW < 0 || nextH < 0) {
      throw ArgumentError('An element cannot have a negative size.');
    }
    final companion = WhiteboardElementsCompanion(
      x: differs(p.x, e.x) ? p.x : const Value.absent(),
      y: differs(p.y, e.y) ? p.y : const Value.absent(),
      w: differs(p.w, e.w) ? p.w : const Value.absent(),
      h: differs(p.h, e.h) ? p.h : const Value.absent(),
      rotation:
          differs(p.rotation, e.rotation) ? p.rotation : const Value.absent(),
      styleJson: differs(p.styleJson, e.styleJson)
          ? p.styleJson
          : const Value.absent(),
      content: differs(p.content, e.content) ? p.content : const Value.absent(),
      pointsJson: differs(p.pointsJson, e.pointsJson)
          ? p.pointsJson
          : const Value.absent(),
      groupId: differs(p.groupId, e.groupId) ? p.groupId : const Value.absent(),
      fromElementId: differs(p.fromElementId, e.fromElementId)
          ? p.fromElementId
          : const Value.absent(),
      toElementId: differs(p.toElementId, e.toElementId)
          ? p.toElementId
          : const Value.absent(),
      refKind: differs(p.refKind, e.refKind) ? p.refKind : const Value.absent(),
      refId: differs(p.refId, e.refId) ? p.refId : const Value.absent(),
    );
    if (!companion.toColumns(false).keys.any(_isContentColumn)) return false;
    final stamp = _sync.stamp();
    await (_db.update(_db.whiteboardElements)..where((r) => r.id.equals(e.id)))
        .write(
      companion.copyWith(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
      ),
    );
    return true;
  }

  static bool _isContentColumn(String name) => !const {
        'id',
        'hlc',
        'updated_at',
        'last_device_id',
        'deleted_at',
      }.contains(name);

  // ── stacking ────────────────────────────────────────────────────────────

  /// Moves [id] in front of every other element of its board. Writes nothing
  /// when it is already in front.
  Future<WhiteboardElementRow> bringToFront(String id) =>
      _restack(id, (e) async {
        final top = await _topKey(e.whiteboardId);
        if (top == e.zIndex && await _isUniqueAt(e, top)) return null;
        return FractionalIndex.after(top);
      });

  /// Moves [id] behind every other element of its board.
  Future<WhiteboardElementRow> sendToBack(String id) => _restack(id, (e) async {
        final bottom = await _bottomKey(e.whiteboardId);
        if (bottom == e.zIndex && await _isUniqueAt(e, bottom)) return null;
        return FractionalIndex.before(bottom);
      });

  /// Puts [id] between two siblings: [afterId] below it and/or [beforeId]
  /// above it (either may be null for an end).
  Future<WhiteboardElementRow> placeBetween(
    String id, {
    String? afterId,
    String? beforeId,
  }) =>
      _restack(id, (e) async {
        final below = afterId == null ? null : await findElement(afterId);
        final above = beforeId == null ? null : await findElement(beforeId);
        if ((afterId != null && below == null) ||
            (beforeId != null && above == null)) {
          throw ArgumentError('A neighbour does not exist.');
        }
        final lo = below?.zIndex;
        final hi = above?.zIndex;
        if (lo != null && hi != null && lo.compareTo(hi) >= 0) {
          throw ArgumentError('The neighbours are not in stacking order.');
        }
        final key = FractionalIndex.between(lo, hi);
        return key == e.zIndex ? null : key;
      });

  Future<bool> _isUniqueAt(WhiteboardElementRow e, String? key) async {
    final row = await _db.customSelect(
      'SELECT COUNT(*) AS n FROM whiteboard_elements WHERE whiteboard_id = ? '
      'AND z_index = ? AND deleted_at IS NULL',
      variables: [Variable<String>(e.whiteboardId), Variable<String>(key!)],
      readsFrom: {_db.whiteboardElements},
    ).getSingle();
    return row.read<int>('n') == 1;
  }

  Future<WhiteboardElementRow> _restack(
    String id,
    Future<String?> Function(WhiteboardElementRow e) next,
  ) {
    return _db.transaction(() async {
      final existing = await findElement(id);
      if (existing == null) {
        throw StateError('Element $id does not exist or is deleted.');
      }
      final key = await next(existing);
      if (key == null) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.whiteboardElements)..where((r) => r.id.equals(id)))
          .write(
        WhiteboardElementsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          zIndex: Value(key),
        ),
      );
      return (await findElement(id))!;
    });
  }

  // ── delete ──────────────────────────────────────────────────────────────

  /// Deletes an element (a tombstone). Connectors that name it keep their end
  /// ids; readers draw a dangling end as free ([connectorsOf]).
  Future<SubtreeCounts> deleteElement(String id) =>
      _tombstones.softDelete('whiteboard_elements', id);

  /// Undoes [deleteElement]; [expectedHlc] is `SubtreeCounts.deleteHlc`. Refused
  /// when the element changed since (including a tombstone written elsewhere)
  /// or its board is gone.
  Future<SubtreeCounts> restoreElement(String id,
          {required String expectedHlc}) =>
      _tombstones.restore('whiteboard_elements', id, expectedHlc: expectedHlc);

  /// Deletes [ids] and every live connector attached to them in ONE
  /// transaction: all go or none do. Returns each deleted id with the
  /// `deleteHlc` that undoes it.
  Future<Map<String, String>> deleteElementsWithConnectors(Set<String> ids) {
    return _db.transaction(() async {
      final all = <String>{...ids};
      for (final id in ids) {
        for (final c in await connectorsOf(id)) {
          all.add(c.id);
        }
      }
      final hlcs = <String, String>{};
      for (final id in all) {
        hlcs[id] = (await deleteElement(id)).deleteHlc!;
      }
      return hlcs;
    });
  }

  /// Undoes [deleteElementsWithConnectors]: every element comes back or none
  /// does. [hlcs] is its result (id to delete hlc).
  Future<void> restoreElements(Map<String, String> hlcs) {
    return _db.transaction(() async {
      for (final e in hlcs.entries) {
        await restoreElement(e.key, expectedHlc: e.value);
      }
    });
  }

  /// Deletes [ids] (no connector discovery) in one transaction; returns each
  /// id with its undo hlc.
  Future<Map<String, String>> deleteElements(Iterable<String> ids) {
    return _db.transaction(() async => {
          for (final id in ids) id: (await deleteElement(id)).deleteHlc!,
        });
  }

  /// The live connectors with an end on [elementId].
  Future<List<WhiteboardElementRow>> connectorsOf(String elementId) =>
      (_db.select(_db.whiteboardElements)
            ..where((e) =>
                e.deletedAt.isNull() &
                e.kind.equals('connector') &
                (e.fromElementId.equals(elementId) |
                    e.toElementId.equals(elementId)))
            ..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .get();

  Future<bool> _live(String table, String id) async => (await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;
}
