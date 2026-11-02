/// Project milestones and the tasks that count toward them (P4-T11).
///
/// Only the user's own `upcoming` / `in_progress` / `completed` is stored.
/// Whether a milestone is MISSED and how many days remain are derived from its
/// due date and today ([MilestoneState.derive]), and its completeness from the
/// tasks linked to it ([MilestoneView]).
///
/// A task counts toward a milestone through `tasks.milestone_id`, a Class 1
/// field of the task and a SOFT reference (no foreign key, no edge: see the
/// column). Deleting a milestone KEEPS its tasks and clears the link on each of
/// them in the same transaction ([MilestoneDeletion] remembers which, so the
/// undo can put them back). A concurrent link from another device can still
/// leave a task pointing at a deleted milestone; every read here treats that as
/// no link.
library;

import 'package:drift/drift.dart';
import 'package:tf_domain/tf_domain.dart';

import '../database.dart';
import 'sync_context.dart';
import 'tombstones.dart';

/// A milestone's state today.
enum MilestoneState {
  upcoming,
  inProgress,
  completed,
  missed;

  /// Derives the state: a completed milestone stays completed; otherwise one
  /// whose due date has passed is missed; otherwise the user's own
  /// `upcoming` / `in_progress`.
  static MilestoneState derive({
    required String storedStatus,
    required LocalDate? dueDate,
    required LocalDate today,
  }) {
    if (storedStatus == 'completed') return MilestoneState.completed;
    if (dueDate != null && dueDate < today) return MilestoneState.missed;
    return storedStatus == 'in_progress'
        ? MilestoneState.inProgress
        : MilestoneState.upcoming;
  }
}

/// A milestone with everything derived for display.
final class MilestoneView {
  const MilestoneView({
    required this.milestone,
    required this.state,
    required this.daysRemaining,
    required this.taskCount,
    required this.doneCount,
  });

  final MilestoneRow milestone;
  final MilestoneState state;

  /// Days from today to the due date (negative once past); null without one.
  final int? daysRemaining;

  /// Live linked tasks, cancelled ones not counted.
  final int taskCount;
  final int doneCount;

  /// 0..1; 0 when no task is linked (nothing to measure, not 100).
  double get completeness => taskCount == 0 ? 0 : doneCount / taskCount;

  bool get hasTasks => taskCount > 0;
}

/// What a milestone delete did, for its undo.
final class MilestoneDeletion {
  const MilestoneDeletion(this.counts, this.unlinkedTaskHlcs);

  final SubtreeCounts counts;

  /// Each task that was unlinked, with the hlc the unlink left on it. The undo
  /// relinks only a task that is still at that hlc.
  final Map<String, String> unlinkedTaskHlcs;
}

/// Reads and writes `milestones` and `tasks.milestone_id`.
final class MilestoneRepository {
  MilestoneRepository(this._db, this._sync, this._tombstones);

  final TaskFlowDatabase _db;
  final SyncContext _sync;
  final TombstoneService _tombstones;

  /// The statuses a person sets. `missed` is derived, never set.
  static const _settable = {'upcoming', 'in_progress', 'completed'};

  Future<MilestoneRow> create({
    required String projectId,
    required String name,
    String? description,
    LocalDate? dueDate,
    int? position,
  }) {
    _checkName(name);
    return _db.transaction(() async {
      if (!await _live('projects', projectId)) {
        throw StateError('Project $projectId does not exist or is deleted.');
      }
      final stamp = _sync.stamp();
      final id = Uuid.v7().toString();
      await _db.into(_db.milestones).insert(
            MilestonesCompanion.insert(
              id: id,
              hlc: stamp.hlcSql,
              updatedAt: stamp.updatedAt,
              lastDeviceId: stamp.deviceSql,
              projectId: projectId,
              name: name,
              description: Value(description),
              dueDate: Value(dueDate),
              position: Value(position ?? await _nextPosition(projectId)),
            ),
          );
      return (await find(id))!;
    });
  }

  Future<int> _nextPosition(String projectId) async {
    final row = await _db.customSelect(
      'SELECT COALESCE(MAX(position), -1) + 1 AS p FROM milestones '
      'WHERE project_id = ? AND deleted_at IS NULL',
      variables: [Variable<String>(projectId)],
      readsFrom: {_db.milestones},
    ).getSingle();
    return row.read<int>('p');
  }

  Future<bool> _live(String table, String id) async => (await _db.customSelect(
        'SELECT 1 FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable<String>(id)],
      ).get())
          .isNotEmpty;

  Future<MilestoneRow?> find(String id) => (_db.select(_db.milestones)
        ..where((m) => m.id.equals(id) & m.deletedAt.isNull()))
      .getSingleOrNull();

  /// A project's live milestones: by position, then due date.
  Future<List<MilestoneRow>> listForProject(String projectId) =>
      _listQuery(projectId).get();

  Stream<List<MilestoneRow>> watchForProject(String projectId) =>
      _listQuery(projectId).watch();

  SimpleSelectStatement<$MilestonesTable, MilestoneRow> _listQuery(
    String projectId,
  ) =>
      _db.select(_db.milestones)
        ..where((m) => m.projectId.equals(projectId) & m.deletedAt.isNull())
        ..orderBy([
          (m) => OrderingTerm.asc(m.position),
          (m) => OrderingTerm.asc(m.dueDate),
          (m) => OrderingTerm.asc(m.id),
        ]);

  /// Every live milestone of every live project, soonest due first (the
  /// cross-project overview); milestones without a date last.
  Future<List<MilestoneRow>> listAll() async {
    final rows = await _db.customSelect(
      'SELECT m.* FROM milestones m JOIN projects p ON p.id = m.project_id '
      'AND p.deleted_at IS NULL WHERE m.deleted_at IS NULL '
      'ORDER BY m.due_date IS NULL, m.due_date, m.position, m.id',
      readsFrom: {_db.milestones, _db.projects},
    ).get();
    return [for (final r in rows) _db.milestones.map(r.data)];
  }

  Future<MilestoneRow> update(
    String id, {
    Value<String> name = const Value.absent(),
    Value<String?> description = const Value.absent(),
    Value<LocalDate?> dueDate = const Value.absent(),
    Value<String> status = const Value.absent(),
  }) {
    if (name.present) _checkName(name.value);
    if (status.present && !_settable.contains(status.value)) {
      throw ArgumentError.value(
        status.value,
        'status',
        'must be upcoming, in_progress or completed (missed is derived)',
      );
    }
    return _db.transaction(() async {
      final existing = await find(id);
      if (existing == null) {
        throw StateError('Milestone $id does not exist or is deleted.');
      }
      final changed = (name.present && name.value != existing.name) ||
          (description.present && description.value != existing.description) ||
          (dueDate.present && dueDate.value != existing.dueDate) ||
          (status.present && status.value != existing.status);
      if (!changed) return existing;
      final stamp = _sync.stamp();
      await (_db.update(_db.milestones)..where((m) => m.id.equals(id))).write(
        MilestonesCompanion(
          hlc: Value(stamp.hlcSql),
          updatedAt: Value(stamp.updatedAt),
          lastDeviceId: Value(stamp.deviceSql),
          name: name,
          description: description,
          dueDate: dueDate,
          status: status,
        ),
      );
      return (await find(id))!;
    });
  }

  Future<MilestoneRow> complete(String id) =>
      update(id, status: const Value('completed'));

  Future<MilestoneRow> reopen(String id) =>
      update(id, status: const Value('in_progress'));

  /// Renumbers [orderedIds] (all of one project) 0..n-1 in one transaction and
  /// one clock reading; unmoved milestones are not rewritten.
  Future<void> reorder(List<String> orderedIds) {
    if (orderedIds.toSet().length != orderedIds.length) {
      throw ArgumentError.value(orderedIds, 'orderedIds', 'has duplicates');
    }
    return _db.transaction(() async {
      final rows = await (_db.select(_db.milestones)
            ..where((m) => m.id.isIn(orderedIds) & m.deletedAt.isNull()))
          .get();
      final byId = {for (final r in rows) r.id: r};
      final missing = orderedIds.where((id) => !byId.containsKey(id)).toList();
      if (missing.isNotEmpty) {
        throw ArgumentError.value(
            missing, 'orderedIds', 'are not live milestones');
      }
      final stamp = _sync.stamp();
      for (var i = 0; i < orderedIds.length; i++) {
        if (byId[orderedIds[i]]!.position == i) continue;
        await (_db.update(_db.milestones)
              ..where((m) => m.id.equals(orderedIds[i])))
            .write(
          MilestonesCompanion(
            hlc: Value(stamp.hlcSql),
            updatedAt: Value(stamp.updatedAt),
            lastDeviceId: Value(stamp.deviceSql),
            position: Value(i),
          ),
        );
      }
    });
  }

  // ── tasks ───────────────────────────────────────────────────────────────

  /// Counts [taskId] toward [milestoneId]. The task must be a live task of the
  /// milestone's own project. Linking again changes nothing.
  Future<void> linkTask(String milestoneId, String taskId) {
    return _db.transaction(() async {
      final milestone = await find(milestoneId);
      if (milestone == null) {
        throw StateError(
            'Milestone $milestoneId does not exist or is deleted.');
      }
      final task = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (task == null) {
        throw StateError('Task $taskId does not exist or is deleted.');
      }
      if (task.projectId != milestone.projectId) {
        throw ArgumentError.value(
          taskId,
          'taskId',
          'belongs to another project than the milestone',
        );
      }
      if (task.milestoneId == milestoneId) return;
      await _setTaskMilestone([taskId], milestoneId);
    });
  }

  /// Stops [taskId] counting toward its milestone. Returns whether it did.
  Future<bool> unlinkTask(String taskId) {
    return _db.transaction(() async {
      final task = await (_db.select(_db.tasks)
            ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
          .getSingleOrNull();
      if (task == null || task.milestoneId == null) return false;
      await _setTaskMilestone([taskId], null);
      return true;
    });
  }

  /// One stamped write of `tasks.milestone_id` over [taskIds]; returns the
  /// hlc it left on them.
  Future<String> _setTaskMilestone(
      List<String> taskIds, String? milestoneId) async {
    final stamp = _sync.stamp();
    await (_db.update(_db.tasks)..where((t) => t.id.isIn(taskIds))).write(
      TasksCompanion(
        hlc: Value(stamp.hlcSql),
        updatedAt: Value(stamp.updatedAt),
        lastDeviceId: Value(stamp.deviceSql),
        milestoneId: Value(milestoneId),
      ),
    );
    return stamp.hlcSql;
  }

  /// The live tasks linked to [milestoneId], by position.
  Future<List<TaskRow>> tasksOf(String milestoneId) => (_db.select(_db.tasks)
        ..where((t) =>
            t.milestoneId.equals(milestoneId) &
            t.deletedAt.isNull() &
            t.isTemplate.equals(false))
        ..orderBy([
          (t) => OrderingTerm.asc(t.position),
          (t) => OrderingTerm.asc(t.id),
        ]))
      .get();

  /// The milestone [taskId] counts toward, if it is live.
  Future<MilestoneRow?> milestoneOfTask(String taskId) async {
    final task = await (_db.select(_db.tasks)
          ..where((t) => t.id.equals(taskId) & t.deletedAt.isNull()))
        .getSingleOrNull();
    final id = task?.milestoneId;
    return id == null ? null : find(id);
  }

  // ── derived view ────────────────────────────────────────────────────────

  /// [listForProject] with state, days remaining and completeness for [today].
  Future<List<MilestoneView>> viewsForProject(
    String projectId,
    LocalDate today,
  ) async {
    final milestones = await listForProject(projectId);
    return _views(milestones, today);
  }

  /// [listAll] as views.
  Future<List<MilestoneView>> viewsAll(LocalDate today) async =>
      _views(await listAll(), today);

  Future<List<MilestoneView>> _views(
    List<MilestoneRow> milestones,
    LocalDate today,
  ) async {
    if (milestones.isEmpty) return const [];
    final rows = await _db.customSelect(
      'SELECT milestone_id, COUNT(*) AS n, '
      "SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS done "
      'FROM tasks WHERE deleted_at IS NULL AND milestone_id IS NOT NULL '
      // A recurrence template host is not a task anyone does: counting it
      // would hold the milestone below 100% with nothing visible to finish.
      "AND is_template = 0 AND status <> 'cancelled' GROUP BY milestone_id",
      readsFrom: {_db.tasks},
    ).get();
    final counts = {
      for (final r in rows)
        r.read<String>('milestone_id'): (
          r.read<int>('n'),
          r.read<int?>('done') ?? 0,
        ),
    };
    return [
      for (final m in milestones)
        MilestoneView(
          milestone: m,
          state: MilestoneState.derive(
            storedStatus: m.status,
            dueDate: m.dueDate,
            today: today,
          ),
          daysRemaining:
              m.dueDate == null ? null : m.dueDate!.epochDay - today.epochDay,
          taskCount: counts[m.id]?.$1 ?? 0,
          doneCount: counts[m.id]?.$2 ?? 0,
        ),
    ];
  }

  // ── delete ──────────────────────────────────────────────────────────────

  /// Deletes the milestone and keeps its tasks: each linked task is unlinked
  /// (one stamped write) and the milestone tombstoned, in ONE transaction.
  Future<MilestoneDeletion> delete(String id) {
    return _db.transaction(() async {
      // Every linked row, template hosts included: none may keep naming a
      // deleted milestone.
      final linked = await (_db.select(_db.tasks)
            ..where((t) => t.milestoneId.equals(id) & t.deletedAt.isNull()))
          .get();
      var hlc = '';
      if (linked.isNotEmpty) {
        hlc = await _setTaskMilestone([for (final t in linked) t.id], null);
      }
      final counts = await _tombstones.softDelete('milestones', id);
      return MilestoneDeletion(
        counts,
        {for (final t in linked) t.id: hlc},
      );
    });
  }

  /// Undoes [delete]: revives the milestone and relinks each unlinked task that
  /// is still live, still unlinked and still at the hlc the unlink left, so a
  /// task edited since stays as it is. One transaction.
  Future<SubtreeCounts> restore(String id, {required MilestoneDeletion from}) {
    return _tombstones.restore(
      'milestones',
      id,
      expectedHlc: from.counts.deleteHlc!,
      inTransaction: () async {
        final ids = <String>[];
        for (final e in from.unlinkedTaskHlcs.entries) {
          final t = await (_db.select(_db.tasks)
                ..where((r) => r.id.equals(e.key) & r.deletedAt.isNull()))
              .getSingleOrNull();
          if (t != null && t.hlc == e.value && t.milestoneId == null) {
            ids.add(t.id);
          }
        }
        if (ids.isNotEmpty) await _setTaskMilestone(ids, id);
      },
    );
  }

  static void _checkName(String name) {
    if (name.trim().isEmpty) {
      throw ArgumentError.value(name, 'name', 'cannot be blank');
    }
  }
}
