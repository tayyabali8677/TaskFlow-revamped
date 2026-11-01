# P1 progress

## P1-T05 Domain additions (tf_domain): done

New pure-Dart files under `packages/tf_domain/lib/src/`, all exported from `tf_domain.dart`:
`tasks/{smart_view,due_label,position,task_number,task_snapshot}.dart`,
`recurrence/occurrence_projector.dart`, `reminders/reminder_planner.dart`,
`search/search_source.dart`, `value_objects/local_moment.dart`.
Tests: 377 total in tf_domain (new: smart_view, task_misc, occurrence_projector,
reminder_planner, search_source), green under TZ=UTC, Asia/Karachi and
Pacific/Kiritimati. Line coverage of the new files is 100%.

How the other tasks consume it:
- T02: map a task row to `TaskSnapshot`; `SmartView.x.rule` is data
  (`dueAfterDays`, `dueOnOrBeforeDays`, `orScheduledToday`, `orUndatedNotInbox`,
  `orSomedayFlag`, `orOnHold`, `excludeSomedayFlag`, `isInbox`) so the SQL
  translation can be generated from it, and `rule.matches` is the oracle for
  the fixture-matrix tests. `Position` is the gap allocator for `reorder`.
- T19: `OccurrenceProjector.project(binding, template, from, to, overrides)`.
- T20: `ReminderPlanner.plan(...)` returns `PlannedNotification` with a stable
  31-bit `id`; `ReminderSpec`, `RecurrenceBinding` and `QuietHours` are the
  input value types (tf_data maps rows to them).

Not done / for the schema lane: `ReminderSpec` and `TaskSnapshot` are my
guesses at the T01 row shapes; adjust the mapper, not the planner, if T01 differs.
