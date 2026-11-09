/// The Today dashboard's widget layout (T29, stored in schema step E).
///
/// Each widget is a Class 1 row: its kind, its JSON config, an order key
/// (`FractionalIndex`, so reordering writes one row) and a size hint
/// (`small`, `medium`, `large`; the column count comes from the breakpoint on
/// each device). The default layout is seeded with deterministic ids
/// (`builtinDashboardWidgetId`), so every device writes the same rows; a
/// built-in the person removed is not seeded again (its tombstone is kept).
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'p7_ids.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// The widget sizes.
const List<String> dashboardWidgetSizes = ['small', 'medium', 'large'];

/// Reads and writes `dashboard_widgets`.
final class DashboardWidgetRepository {
  DashboardWidgetRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<DashboardWidgetRow> add({
    required String kind,
    String configJson = '{}',
    String size = 'medium',
    String? id,
    String? afterId,
  }) {
    if (kind.trim().isEmpty) {
      throw ArgumentError.value(kind, 'kind', 'cannot be blank');
    }
    if (!dashboardWidgetSizes.contains(size)) {
      throw ArgumentError.value(size, 'size', 'is not a widget size');
    }
    return _db.transaction(() async {
      if (afterId != null) await _untie();
      final live = await list();
      String position;
      if (afterId == null) {
        position =
            FractionalIndex.after(live.isEmpty ? null : live.last.position);
      } else {
        final i = live.indexWhere((w) => w.id == afterId);
        if (i < 0) throw ArgumentError.value(afterId, 'afterId', 'not found');
        position = FractionalIndex.between(
          live[i].position,
          i + 1 < live.length ? live[i + 1].position : null,
        );
      }
      final stamp = _sync.stamp();
      final newId = id ?? Uuid.v7().toString();
      await _db.into(_db.dashboardWidgets).insert(
            DashboardWidgetsCompanion.insert(
              id: newId,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              kind: kind.trim(),
              configJson: Value(configJson),
              position: position,
              size: Value(size),
            ),
          );
      return (await find(newId))!;
    });
  }

  Future<DashboardWidgetRow?> find(String id) =>
      (_db.select(_db.dashboardWidgets)
            ..where((w) => w.id.equals(id) & w.deletedAt.isNull()))
          .getSingleOrNull();

  /// Live widgets in display order.
  Future<List<DashboardWidgetRow>> list() => (_db.select(_db.dashboardWidgets)
        ..where((w) => w.deletedAt.isNull())
        ..orderBy([
          (w) => OrderingTerm.asc(w.position),
          (w) => OrderingTerm.asc(w.id),
        ]))
      .get();

  /// Gives widgets that share one order key their own keys, keeping the order
  /// they already show in (key, then id).
  ///
  /// Two devices that each move a widget into the same gap write the same key
  /// (a midpoint is a function of its neighbours), and after the merge two rows
  /// tie. `FractionalIndex.between` refuses a tied pair, so without this the
  /// person could neither drag a widget between them nor add one after them.
  /// Only the rows after the first of a tie are written, one column each.
  Future<void> _untie() async {
    final rows = await list();
    String? previous;
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (previous == null || row.position != rows[i - 1].position) {
        previous = row.position;
        continue;
      }
      var j = i;
      while (j < rows.length && rows[j].position == row.position) {
        j++;
      }
      final upper = j < rows.length ? rows[j].position : null;
      final key = FractionalIndex.between(previous, upper);
      final stamp = _sync.stamp();
      await (_db.update(_db.dashboardWidgets)
            ..where((r) => r.id.equals(row.id)))
          .write(
        DashboardWidgetsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          position: Value(key),
        ),
      );
      previous = key;
    }
  }

  /// Seeds the built-in widgets of [kinds] that have never been seeded (no
  /// row at all, live or removed). Returns the ids it wrote.
  Future<List<String>> seedDefaults(List<String> kinds) {
    return _db.transaction(() async {
      final written = <String>[];
      for (final kind in kinds) {
        final id = builtinDashboardWidgetId(kind);
        final seen = await _db.customSelect(
          'SELECT 1 FROM dashboard_widgets WHERE id = ?',
          variables: [Variable<String>(id)],
        ).get();
        if (seen.isNotEmpty) continue;
        await add(kind: kind, id: id);
        written.add(id);
      }
      return written;
    });
  }

  /// Changes config, size or whether it shows; writes only what differs.
  Future<DashboardWidgetRow> update(
    String id, {
    String? configJson,
    String? size,
    bool? enabled,
  }) {
    if (size != null && !dashboardWidgetSizes.contains(size)) {
      throw ArgumentError.value(size, 'size', 'is not a widget size');
    }
    return _db.transaction(() async {
      final w = await find(id);
      if (w == null)
        throw StateError('Widget $id does not exist or is deleted.');
      final companion = DashboardWidgetsCompanion(
        configJson: configJson == null || configJson == w.configJson
            ? const Value.absent()
            : Value(configJson),
        size:
            size == null || size == w.size ? const Value.absent() : Value(size),
        enabled: enabled == null || enabled == w.enabled
            ? const Value.absent()
            : Value(enabled),
      );
      if (companion.toColumns(false).isEmpty) return w;
      final stamp = _sync.stamp();
      await (_db.update(_db.dashboardWidgets)..where((r) => r.id.equals(id)))
          .write(
        companion.copyWith(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
        ),
      );
      return (await find(id))!;
    });
  }

  /// Moves [id] between two neighbours (either may be null for an end): one
  /// row, one column.
  Future<DashboardWidgetRow> move(
    String id, {
    String? afterId,
    String? beforeId,
  }) {
    return _db.transaction(() async {
      await _untie();
      final w = await find(id);
      if (w == null)
        throw StateError('Widget $id does not exist or is deleted.');
      final below = afterId == null ? null : await find(afterId);
      final above = beforeId == null ? null : await find(beforeId);
      if ((afterId != null && below == null) ||
          (beforeId != null && above == null)) {
        throw ArgumentError('A neighbour does not exist.');
      }
      final key = FractionalIndex.between(below?.position, above?.position);
      if (key == w.position) return w;
      final stamp = _sync.stamp();
      await (_db.update(_db.dashboardWidgets)..where((r) => r.id.equals(id)))
          .write(
        DashboardWidgetsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          position: Value(key),
        ),
      );
      return (await find(id))!;
    });
  }

  Future<SubtreeCounts> remove(String id) =>
      _tombstones.softDelete('dashboard_widgets', id);

  Future<SubtreeCounts> restore(String id, {required String expectedHlc}) =>
      _tombstones.restore('dashboard_widgets', id, expectedHlc: expectedHlc);
}
