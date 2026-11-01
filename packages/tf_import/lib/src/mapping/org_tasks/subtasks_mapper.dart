/// Plan row 5 of section 2.C: `subtasks`.
library;

import '../../legacy/v2/legacy_models.dart';
import '../mapping_core.dart';
import 'areas_projects_mapper.dart' show compareByCreated;
import 'legacy_time.dart';
import 'mapper_support.dart';
import 'tasks_mapper.dart';

const String subtasksTable = 'subtasks';

/// [tasks] is in allocation order; subtasks are emitted grouped by their task
/// in that order, ranked by `sortOrder` (then creation time, then id) within
/// the task. `position` is the rank, so it is dense and unique per task even
/// when the legacy `sortOrder` repeats or has gaps.
List<PlannedRow> mapSubtasks(
  MapperContext ctx,
  List<LegacySubtask> subtasks,
  List<MappedTask> tasks,
  Map<String, String> taskIds,
) {
  final book = IdBook('subtasks', ctx);
  final byTask = <String, List<_Sub>>{};

  for (final s in subtasks) {
    reportFieldIssues(ctx, 'subtasks', s.id, s.issues);
    final id = book.admit(s.id);
    if (id == null) continue;

    final parentLegacy = nonBlank(s.taskId);
    final parent = parentLegacy == null ? null : taskIds[parentLegacy];
    if (parent == null) {
      book.skipOrphan(
        s.id,
        'orphan_task',
        parentLegacy == null
            ? 'The subtask has no taskId.'
            : 'The subtask belongs to task "$parentLegacy", which is not in '
                'this import (deleted, or skipped for an invalid field).',
      );
      continue;
    }
    if (nonBlank(s.name) == null) {
      book.skipInvalid(s.id, 'blank_name', 'The subtask has no name.');
      continue;
    }
    (byTask[parent] ??= []).add(_Sub(s, id, parent));
  }

  final rows = <PlannedRow>[];
  for (final task in tasks) {
    final group = byTask[task.id];
    if (group == null) continue;
    group.sort((a, b) {
      final ao = a.src.sortOrder ?? double.infinity;
      final bo = b.src.sortOrder ?? double.infinity;
      final byOrder = ao.compareTo(bo);
      if (byOrder != 0) return byOrder;
      return compareByCreated(
        parseLegacyInstantMillis(a.src.createdAt),
        a.src.id,
        parseLegacyInstantMillis(b.src.createdAt),
        b.src.id,
      );
    });
    for (var i = 0; i < group.length; i++) {
      final s = group[i].src;
      book.ok();
      if (s.isDone == null) {
        ctx.warn(
          'subtasks',
          s.id,
          'missing_is_done',
          'isDone is missing; the subtask is imported as not done.',
        );
      }
      rows.add(
        PlannedRow(
          table: subtasksTable,
          id: group[i].id,
          legacyCollection: 'subtasks',
          legacyId: s.id,
          contentHash: contentHashOf(s.raw),
          dependsOn: [RowRef(tasksTable, task.id)],
          values: {
            'taskId': task.id,
            'title': s.name!.trim(),
            'done': s.isDone ?? false,
            'position': i,
            'legacyJson': legacyJsonOf(s.raw, _mappedSubtaskKeys),
            'legacyUpdatedAtMillis':
                updatedMillis(ctx, 'subtasks', s.id, s.updatedAt),
          },
        ),
      );
    }
  }
  return rows;
}

/// `sortOrder` stays in legacy_json: positions are re-ranked 0..n, and the
/// export restores the original numbers while the order is unchanged.
const Set<String> _mappedSubtaskKeys = {
  'id',
  'taskId',
  'name',
  'isDone',
};

final class _Sub {
  _Sub(this.src, this.id, this.taskId);
  final LegacySubtask src;
  final String id;
  final String taskId;
}
