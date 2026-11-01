/// Mapping layer v1 for organisation, tasks, tags and recurrence (P0-T20).
///
/// Pure: no database, no clock, no randomness, no machine time zone. The same
/// dataset always yields byte-identical plans (asserted by a golden test), and
/// the same plan on any device yields the same destination ids.
library;

import '../../legacy/v2/legacy_dataset.dart';
import '../mapping_core.dart';
import 'areas_projects_mapper.dart';
import 'recurrence_mapper.dart';
import 'reminders_mapper.dart';
import 'subtasks_mapper.dart';
import 'tags_mapper.dart';
import 'tasks_mapper.dart';

/// Maps areas, projects, tasks, tags, subtasks, recurring tasks and schedule
/// entries.
///
/// [MappingResult.rows] come in dependency order, so a runner can apply them
/// as listed: areas, projects, tasks (in task-number allocation order), host
/// tasks, tags, task-tag links, reminders, subtasks, recurrence rules, overrides.
MappingResult mapOrganisationAndTasks(
  LegacyDataset data, {
  String legacyZone = 'Asia/Karachi',
}) {
  final ctx = MapperContext(legacyZone: legacyZone);

  final org = mapAreasAndProjects(ctx, data.areas, data.projects);
  final tasks = mapTasks(ctx, data.tasks, org.projectIds);
  final tags = mapTags(ctx, tasks.tasks);
  final reminders = mapReminders(ctx, tasks.tasks);
  final subtasks = mapSubtasks(ctx, data.subtasks, tasks.tasks, tasks.taskIds);
  final recurrence =
      mapRecurrence(ctx, data.recurringTasks, data.scheduleEntries);

  return ctx.finish([
    ...org.areaRows,
    ...org.projectRows,
    ...tasks.rows,
    ...recurrence.hostTaskRows,
    ...tags.tagRows,
    ...tags.taskTagRows,
    ...reminders,
    ...subtasks,
    ...recurrence.ruleRows,
    ...recurrence.overrideRows,
  ]);
}
