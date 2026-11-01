/// `Task.reminderAt` -> an absolute reminder row (P1-T24).
///
/// The old app had one absolute `reminderAt` instant per task. It becomes one
/// `absolute` reminder: the date and minute of that instant on the owner's
/// wall clock (`MapperContext.legacyZone`), floating local time like every
/// other reminder here.
///
/// Deterministic on purpose (no "is it in the future?" test): a mapper that
/// read the clock would give two runs of one file two different plans. A
/// reminder already in the past is imported as it is and the planner simply
/// never fires it. Tasks the old app already finished (`completed`,
/// `cancelled`) get none.
library;

import 'package:tf_domain/tf_domain.dart';

import '../mapping_core.dart';
import 'legacy_time.dart';
import 'mapper_support.dart';
import 'tasks_mapper.dart';

const String remindersTable = 'reminders';

/// [tasks] are the mapped tasks of `mapTasks`.
List<PlannedRow> mapReminders(MapperContext ctx, List<MappedTask> tasks) {
  final zone = legacyLocation(ctx.legacyZone);
  final rows = <PlannedRow>[];
  for (final task in tasks) {
    final t = task.legacy;
    final text = t.reminderAt;
    if (nonBlank(text) == null) continue;

    final moment = legacyLocalMoment(text, zone);
    if (moment == null) {
      ctx.warn(
        'tasks',
        t.id,
        'invalid_reminder_at',
        'reminderAt "$text" is not a date and time; no reminder is imported.',
      );
      continue;
    }
    final status = parseStatus(t.status);
    if (status == TaskStatus.completed || status == TaskStatus.cancelled) {
      ctx.count('quirk.reminders.closedTaskSkipped');
      continue;
    }

    ctx.count('derived.reminders');
    rows.add(
      PlannedRow(
        table: remindersTable,
        id: derivedLegacyId('reminder', [task.id]).toString(),
        legacyCollection: 'reminders',
        legacyId: t.id,
        derived: true,
        contentHash: contentHashOf({'reminderAt': text}),
        dependsOn: [RowRef(tasksTable, task.id)],
        values: {
          'taskId': task.id,
          'remindDate': moment.date,
          'remindMinute': moment.minute,
          'legacyUpdatedAtMillis': parseLegacyInstantMillis(t.updatedAt),
        },
      ),
    );
  }
  return rows;
}
