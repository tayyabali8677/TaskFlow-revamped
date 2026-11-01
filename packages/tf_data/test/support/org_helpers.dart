/// Shared helpers for the organisation repository tests.
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import 'fixture.dart';

int _n = 0;

Future<String> insertTask(
  Fixture f, {
  String? projectId,
  TaskStatus status = TaskStatus.notStarted,
  LocalDate? due,
  bool template = false,
  bool archived = false,
}) =>
    f.insert('tasks', {
      'project_id': projectId,
      'task_number': 'T-${_n++}',
      'title': 'Task',
      'status': status.dbValue,
      'priority': Priority.medium.dbValue,
      'position': 0,
      'due_date': due?.toString(),
      'is_template': template ? 1 : 0,
      'is_archived': archived ? 1 : 0,
    });

TombstoneService tombstonesFor(Fixture f) => TombstoneService(f.db, f.sync);

/// Soft-deletes a task through the tombstone service (the task repository is
/// owned by another lane and not needed here).
Future<SubtreeCounts> deleteTask(Fixture f, String id) =>
    tombstonesFor(f).softDelete('tasks', id);
