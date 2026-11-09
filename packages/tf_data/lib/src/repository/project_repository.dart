/// The project repository. Same pattern as `TaskRepository`.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// Reads and writes for the `projects` table.
final class ProjectRepository {
  ProjectRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  Future<ProjectRow> create({
    String? areaId,
    required String name,
    String? description,
    String? colour,
    String? icon,
    ProjectStatus status = ProjectStatus.active,
    int position = 0,
    LocalDate? startDate,
    LocalDate? dueDate,
  }) async {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }

    return _db.transaction(() async {
      await _requireLiveArea(areaId);
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.projects).insert(
            ProjectsCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              areaId: Value(areaId),
              name: name,
              description: Value(description),
              colour: Value(colour),
              icon: Value(icon),
              status: Value(status.dbValue),
              archived: Value(status == ProjectStatus.archived),
              position: Value(position),
              startDate: Value(startDate),
              dueDate: Value(dueDate),
            ),
          );
      return (await find(id))!;
    });
  }

  /// Throws [ArgumentError] unless [areaId] is null or a live area. Call
  /// inside the same transaction as the write it guards.
  Future<void> _requireLiveArea(String? areaId) async {
    if (areaId == null) return;
    final area = await (_db.select(_db.areas)
          ..where((a) => a.id.equals(areaId) & a.deletedAt.isNull()))
        .getSingleOrNull();
    if (area == null) {
      throw ArgumentError.value(areaId, 'areaId', 'is not a live area');
    }
  }

  Future<ProjectRow?> find(String id) => (_db.select(_db.projects)
        ..where((p) => p.id.equals(id) & p.deletedAt.isNull()))
      .getSingleOrNull();

  /// Every live project in [areaId]. `null` returns projects with no area —
  /// see `TaskRepository.listForProject` for why that is the contract rather
  /// than an unfiltered listing.
  Future<List<ProjectRow>> listForArea(String? areaId) {
    final query = _db.select(_db.projects)
      ..where(
        (p) =>
            (areaId == null ? p.areaId.isNull() : p.areaId.equals(areaId)) &
            p.deletedAt.isNull(),
      )
      ..orderBy([(p) => OrderingTerm.asc(p.position)]);
    return query.get();
  }

  Future<ProjectRow> update(
    String id, {
    Value<String?> areaId = const Value.absent(),
    Value<String> name = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<String?> colour = const Value.absent(),
    Value<String?> icon = const Value.absent(),
    Value<ProjectStatus> status = const Value.absent(),
    Value<int> position = const Value.absent(),
    Value<bool> archived = const Value.absent(),
    Value<LocalDate?> startDate = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
  }) async {
    if (name.present && name.value.trim().isEmpty) {
      throw ArgumentError.value(name.value, 'name', 'cannot be blank');
    }

    return _db.transaction(() async {
      if (areaId.present) await _requireLiveArea(areaId.value);
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Project $id does not exist or is deleted.');
      }

      // D12: `status` is the source of truth and `archived` its mirror. A caller
      // may speak either dialect, but not contradict itself.
      ProjectStatus? newStatus = status.present ? status.value : null;
      if (archived.present) {
        if (newStatus != null &&
            (newStatus == ProjectStatus.archived) != archived.value) {
          throw ArgumentError(
              'status ${newStatus.dbValue} contradicts archived: ${archived.value}');
        }
        if (newStatus == null) {
          final current = existing.projectStatus;
          if (archived.value && current != ProjectStatus.archived) {
            newStatus = ProjectStatus.archived;
          } else if (!archived.value && current == ProjectStatus.archived) {
            newStatus = ProjectStatus.active;
          }
        }
      }

      final stamp = _sync.stamp();
      await (_db.update(_db.projects)..where((p) => p.id.equals(id))).write(
        ProjectsCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          areaId: areaId,
          name: name,
          description: description,
          colour: colour,
          icon: icon,
          status: newStatus == null
              ? const Value.absent()
              : Value(newStatus.dbValue),
          position: position,
          archived: newStatus == null
              ? const Value.absent()
              : Value(newStatus == ProjectStatus.archived),
          startDate: startDate,
          dueDate: dueDate,
        ),
      );
      return (await find(id))!;
    });
  }

  /// Sets only the lifecycle status (and the mirrored `archived` flag).
  Future<ProjectRow> setStatus(String id, ProjectStatus status) =>
      update(id, status: Value(status));

  /// Moves [id] into [areaId] (`null` = no area), placing it last there.
  /// Throws [ArgumentError] if the target area is not live.
  Future<ProjectRow> moveToArea(String id, String? areaId) {
    return _db.transaction(() async {
      await _requireLiveArea(areaId);
      final maxPos = _db.projects.position.max();
      final last = await (_db.selectOnly(_db.projects)
            ..addColumns([maxPos])
            ..where((areaId == null
                    ? _db.projects.areaId.isNull()
                    : _db.projects.areaId.equals(areaId)) &
                _db.projects.deletedAt.isNull()))
          .map((r) => r.read(maxPos))
          .getSingle();
      return update(
        id,
        areaId: Value(areaId),
        position: Value((last ?? -1) + 1),
      );
    });
  }

  /// Derived task counts for [projectId], as of [today]: open (not completed
  /// or cancelled), done (completed) and overdue (open with a due date before
  /// [today]). Live, non-template, non-archived tasks only. Never stored.
  Future<ProjectTaskCounts> taskCounts(
      String projectId, LocalDate today) async {
    final rows = await _db.customSelect(_countsSql, variables: [
      Variable<String>(projectId),
      Variable<String>(today.toString())
    ], readsFrom: {
      _db.tasks
    }).get();
    return _parseTaskCounts(rows);
  }

  /// [taskCounts] as a live stream.
  Stream<ProjectTaskCounts> watchTaskCounts(
          String projectId, LocalDate today) =>
      _db
          .customSelect(_countsSql, variables: [
            Variable<String>(projectId),
            Variable<String>(today.toString())
          ], readsFrom: {
            _db.tasks
          })
          .watch()
          .map(_parseTaskCounts);

  static const _countsSql = 'SELECT '
      "COALESCE(SUM(status NOT IN ('completed', 'cancelled')), 0) AS open, "
      "COALESCE(SUM(status = 'completed'), 0) AS done, "
      "COALESCE(SUM(status NOT IN ('completed', 'cancelled') "
      'AND due_date IS NOT NULL AND due_date < ?2), 0) AS overdue '
      'FROM tasks WHERE project_id = ?1 AND deleted_at IS NULL '
      'AND is_template = 0 AND is_archived = 0';

  ProjectTaskCounts _parseTaskCounts(List<QueryRow> rows) {
    final r = rows.single;
    return ProjectTaskCounts(
      open: r.read<int>('open'),
      done: r.read<int>('done'),
      overdue: r.read<int>('overdue'),
    );
  }

  /// Live projects ordered by position, re-emitting on any change.
  Stream<List<ProjectRow>> watchAll() {
    final query = _db.select(_db.projects)
      ..where((p) => p.deletedAt.isNull())
      ..orderBy([(p) => OrderingTerm.asc(p.position)]);
    return query.watch();
  }

  /// Projects grouped under their area: every live area in position order
  /// (empty ones included, so the screen can offer "add project"), then a
  /// final group with a null area for unassigned projects when there are any.
  /// Archived projects are included; the screen filters by status.
  Stream<List<ProjectGroup>> watchGroupedByArea() => _db
      .customSelect('SELECT 1 AS watch_projects_by_area',
          readsFrom: {_db.areas, _db.projects})
      .watch()
      .asyncMap((_) => groupedByArea());

  /// One-shot [watchGroupedByArea].
  Future<List<ProjectGroup>> groupedByArea() async {
    final areas = await (_db.select(_db.areas)
          ..where((a) => a.deletedAt.isNull())
          ..orderBy([(a) => OrderingTerm.asc(a.position)]))
        .get();
    final projects = await (_db.select(_db.projects)
          ..where((p) => p.deletedAt.isNull())
          ..orderBy([(p) => OrderingTerm.asc(p.position)]))
        .get();
    final byArea = <String?, List<ProjectRow>>{};
    for (final p in projects) {
      byArea.putIfAbsent(p.areaId, () => []).add(p);
    }
    final groups = <ProjectGroup>[];
    final seen = <String>{};
    for (final a in areas) {
      seen.add(a.id);
      groups.add(ProjectGroup(a, byArea[a.id] ?? const []));
    }
    // A project pointing at a missing/deleted area is shown as unassigned.
    final loose = [
      for (final p in projects)
        if (p.areaId == null || !seen.contains(p.areaId)) p,
    ];
    if (loose.isNotEmpty) groups.add(ProjectGroup(null, loose));
    return groups;
  }

  /// What [delete] would tombstone, for the confirm dialog; the same walk
  /// [delete] uses.
  Future<SubtreeCounts> deleteCounts(String id) =>
      _tombstones.subtreeCounts('projects', id);

  /// Soft-deletes [id] and its tasks, all the way down.
  Future<SubtreeCounts> delete(String id) =>
      _tombstones.softDelete('projects', id);
}

extension ProjectRowStatus on ProjectRow {
  ProjectStatus get projectStatus => ProjectStatus.fromDb(status);
}

/// Derived task counts of a project. See [ProjectRepository.taskCounts].
final class ProjectTaskCounts {
  const ProjectTaskCounts(
      {required this.open, required this.done, required this.overdue});

  final int open;
  final int done;
  final int overdue;

  @override
  bool operator ==(Object other) =>
      other is ProjectTaskCounts &&
      other.open == open &&
      other.done == done &&
      other.overdue == overdue;

  @override
  int get hashCode => Object.hash(open, done, overdue);

  @override
  String toString() => 'open $open, done $done, overdue $overdue';
}

/// One section of [ProjectRepository.watchGroupedByArea]; [area] is null for
/// projects without an area.
final class ProjectGroup {
  const ProjectGroup(this.area, this.projects);

  final AreaRow? area;
  final List<ProjectRow> projects;
}
