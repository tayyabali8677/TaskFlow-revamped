/// Which part of the app each database table belongs to, so Database health
/// can show "Tasks: 1,204 items" instead of 60 table names.
///
/// A table that is not listed falls into [HealthGroup.other] rather than
/// failing: a schema change by someone else must never break this screen. The
/// test `table_groups_test.dart` lists every registered table that lands in
/// "other", so a new table is noticed and given a home.
library;

import 'package:tf_data/tf_data.dart';

enum HealthGroup {
  tasks,
  organise,
  time,
  habits,
  wellness,
  notes,
  money,
  system,
  other,
}

const Map<HealthGroup, Set<String>> _members = {
  HealthGroup.tasks: {
    'tasks',
    'subtasks',
    'task_tags',
    'templates',
    'template_items',
    'recurrence_rules',
    'recurrence_overrides',
    'reminders',
    'reminder_registrations',
  },
  HealthGroup.organise: {
    'areas',
    'projects',
    'tags',
    'milestones',
    'goals',
    'key_results',
    'goal_links',
  },
  HealthGroup.time: {'focus_sessions', 'focus_timer_state', 'energy_zones'},
  HealthGroup.habits: {
    'habits',
    'habit_challenges',
    'habit_completions',
    'habit_skips',
    'routine_items',
    'routine_logs',
    'ritual_logs',
    'weekly_reviews',
  },
  HealthGroup.wellness: {
    'mood_logs',
    'sleep_logs',
    'wellness_days',
    'gratitude_entries',
  },
  HealthGroup.notes: {
    'notes',
    'note_folders',
    'note_tags',
    'note_task_links',
    'note_link_index',
    'note_versions',
    'reading_items',
    'reading_item_tags',
  },
  HealthGroup.money: {
    'accounts',
    'finance_categories',
    'transactions',
    'transfers',
    'savings_goals',
    'savings_contributions',
    'debts',
    'debt_repayments',
    'budgets',
    'files',
    'transaction_receipts',
  },
  HealthGroup.system: {
    'device',
    'device_preferences',
    'import_runs',
    'import_records',
    'sync_field_clock',
    'sync_outbox',
    'sync_apply_state',
    'sync_state',
    'sync_peer',
    'sync_conflict',
    'sync_parked',
  },
};

/// The group of [table].
HealthGroup healthGroupOf(String table) {
  for (final e in _members.entries) {
    if (e.value.contains(table)) return e.key;
  }
  return HealthGroup.other;
}

/// Rows of one group.
final class GroupCount {
  const GroupCount(this.group, this.live, this.deleted);

  final HealthGroup group;
  final int live;
  final int deleted;
}

/// Adds the per-table counts up by group, in [HealthGroup] order, leaving out
/// groups that hold nothing at all.
List<GroupCount> groupCounts(List<TableCount> tables) {
  final live = <HealthGroup, int>{};
  final deleted = <HealthGroup, int>{};
  for (final t in tables) {
    final g = healthGroupOf(t.table);
    live[g] = (live[g] ?? 0) + t.live;
    deleted[g] = (deleted[g] ?? 0) + t.deleted;
  }
  return [
    for (final g in HealthGroup.values)
      if ((live[g] ?? 0) + (deleted[g] ?? 0) > 0)
        GroupCount(g, live[g] ?? 0, deleted[g] ?? 0),
  ];
}
