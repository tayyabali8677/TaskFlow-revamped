/// Plan row 2 of section 2.C: tags and task-tag links.
///
/// The old app has no Tag entity; `Task.tags` is a list of free-text strings.
/// A tag is identified by its trimmed name compared case-insensitively. The
/// first spelling met (in task-number allocation order) is the name the tag
/// keeps.
library;

import 'package:tf_domain/tf_domain.dart';

import '../mapping_core.dart';
import 'mapper_support.dart';
import 'tasks_mapper.dart';

const String tagsTable = 'tags';
const String taskTagsTable = 'task_tags';

final class TagsPlan {
  TagsPlan({required this.tagRows, required this.taskTagRows});

  final List<PlannedRow> tagRows;
  final List<PlannedRow> taskTagRows;
}

/// The identity of a tag: trimmed and lower-cased with full Unicode rules.
///
/// (The writer's `ensureTag` folds only ASCII when it looks for an existing
/// tag, so two tags that differ only in non-ASCII case are merged here, by the
/// mapper, before the database is involved.)
String tagKey(String name) => name.trim().toLowerCase();

/// [tasks] must be in allocation order (as returned by `mapTasks`).
TagsPlan mapTags(MapperContext ctx, List<MappedTask> tasks) {
  final displayByKey = <String, String>{};
  final tagIdByKey = <String, String>{};
  final tagRows = <PlannedRow>[];
  final taskTagRows = <PlannedRow>[];

  for (final task in tasks) {
    final seenForTask = <String>{};
    for (final raw in task.legacy.tags) {
      final name = raw.trim();
      if (name.isEmpty) {
        ctx.count('quirk.tags.emptyDropped');
        ctx.warn(
          'tasks',
          task.legacy.id,
          'empty_tag',
          'The task has an empty tag, which is not imported.',
        );
        continue;
      }
      final key = tagKey(name);

      var tagId = tagIdByKey[key];
      if (tagId == null) {
        tagId = derivedLegacyId('tag', [escapeIdPart(key)]).toString();
        tagIdByKey[key] = tagId;
        displayByKey[key] = name;
        ctx.count('derived.tags');
        tagRows.add(
          PlannedRow(
            table: tagsTable,
            id: tagId,
            legacyCollection: 'tags',
            legacyId: key,
            derived: true,
            contentHash: contentHashOf({'name': name}),
            values: {'name': name, 'colour': null},
          ),
        );
      } else if (displayByKey[key] != name) {
        ctx.count('quirk.tags.respelled');
      }

      if (!seenForTask.add(key)) {
        ctx.count('quirk.tags.repeatedOnTask');
        continue;
      }

      ctx.count('derived.taskTags');
      taskTagRows.add(
        PlannedRow(
          table: taskTagsTable,
          id: derivedLegacyId('taskTag', [task.id, tagId]).toString(),
          legacyCollection: 'taskTags',
          legacyId: '${task.legacy.id}|$key',
          derived: true,
          contentHash: contentHashOf({'task': task.legacy.id, 'tag': key}),
          dependsOn: [RowRef(tasksTable, task.id), RowRef(tagsTable, tagId)],
          values: {'taskId': task.id, 'tagId': tagId},
          // `ensureTag` may hand back an existing tag with another id (one the
          // user made in TaskFlow). The runner then re-derives this row's id
          // from the id it got back.
          meta: {'tagKey': key},
        ),
      );
    }
  }

  return TagsPlan(tagRows: tagRows, taskTagRows: taskTagRows);
}
