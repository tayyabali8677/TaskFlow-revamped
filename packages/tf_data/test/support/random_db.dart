/// Fills every backed-up table with random, constraint-respecting rows.
///
/// Schema-driven (column types and foreign keys come from SQLite itself), so a
/// table added later is covered with no change here. Rows the database
/// refuses (a unique index, a CHECK) are skipped; what matters is that what
/// lands is varied, includes tombstones and awkward values, and is valid.
library;

import 'dart:math';

import 'package:drift/drift.dart';
import 'package:tf_data/tf_data.dart';

Future<void> fillRandomly(
  TaskFlowDatabase db,
  Random rnd, {
  int rowsPerTable = 12,
}) async {
  final ids = <String, List<String>>{};
  var counter = 0;

  String text() {
    const pool = [
      '',
      'plain',
      "it's \"quoted\"",
      'line\nbreak\ttab',
      'emoji 😀 and 中文 and العربية',
      r'back\slash $blob',
      '  padded  ',
    ];
    return rnd.nextBool()
        ? pool[rnd.nextInt(pool.length)]
        : 'v${rnd.nextInt(1 << 30)}';
  }

  for (final table in backupTablesInInsertOrder()) {
    final cols =
        await db.customSelect('PRAGMA table_info(${quoteIdent(table)})').get();
    final fks = await db
        .customSelect('PRAGMA foreign_key_list(${quoteIdent(table)})')
        .get();
    final fkParent = {
      for (final f in fks) f.read<String>('from'): f.read<String>('table'),
    };
    final createSql = (await db.customSelect(
      'SELECT sql FROM sqlite_master WHERE name = ?',
      variables: [Variable<String>(table)],
    ).getSingle())
        .read<String>('sql');
    ids[table] = [];

    for (var i = 0; i < rowsPerTable; i++) {
      final values = <String, Object?>{};
      var skip = false;
      for (final c in cols) {
        final name = c.read<String>('name');
        final type = c.read<String>('type').toUpperCase();
        final notNull = c.read<int>('notnull') == 1;
        final isPk = c.read<int>('pk') > 0;
        counter++;

        if (fkParent.containsKey(name)) {
          final parents = ids[fkParent[name]] ?? const [];
          if (parents.isNotEmpty && (notNull || rnd.nextInt(3) > 0)) {
            values[name] = parents[rnd.nextInt(parents.length)];
          } else if (notNull) {
            skip = true;
          } else {
            values[name] = null;
          }
        } else if (name == 'deleted_at') {
          values[name] = rnd.nextInt(4) == 0 ? 1700000000000 + counter : null;
        } else if (createSql.contains('"$name" IN (0, 1)')) {
          // A drift bool column: INTEGER with a CHECK for 0 or 1.
          values[name] = rnd.nextInt(2);
        } else if (_constrained['$table.$name'] != null) {
          values[name] = _constrained['$table.$name']!(rnd, counter);
        } else if (name == 'due_time_minute' ||
            name == 'scheduled_start_minute') {
          values[name] = rnd.nextInt(1440);
        } else if (table == 'energy_zones' && name == 'start_minute') {
          values[name] = rnd.nextInt(700);
        } else if (table == 'energy_zones' && name == 'end_minute') {
          values[name] = 720 + rnd.nextInt(720);
        } else if (table == 'files' && name == 'sha256') {
          values[name] = [
            for (var k = 0; k < 64; k++) rnd.nextInt(16).toRadixString(16),
          ].join();
        } else if (table == 'files' && name == 'storage_key') {
          final sha = values['sha256']! as String;
          values[name] = '${sha.substring(0, 2)}/$sha';
        } else if (table == 'focus_sessions' &&
            (name == 'planned_seconds' || name == 'actual_seconds')) {
          values[name] = rnd.nextInt(6000);
        } else if (table == 'focus_sessions' && name == 'started_at') {
          values[name] = 1700000000000 + rnd.nextInt(1 << 20);
        } else if (table == 'focus_sessions' && name == 'ended_at') {
          values[name] = (values['started_at']! as int) + rnd.nextInt(1 << 20);
        } else if (name == 'id' || isPk) {
          values[name] = 'id-$table-$counter';
        } else if (name == 'hlc') {
          values[name] =
              '${(1700000000000 + counter).toRadixString(16).padLeft(12, '0')}'
              '-${(counter % 65535).toRadixString(16).padLeft(4, '0')}-'
              '${rnd.nextInt(1 << 30).toRadixString(16).padLeft(16, '0')}';
        } else if (!notNull && rnd.nextInt(4) == 0) {
          values[name] = null;
        } else if (name == 'task_number' || name == 'name') {
          values[name] = '${text()}#$counter';
        } else if (type.contains('INT')) {
          values[name] = switch (rnd.nextInt(5)) {
            0 => 0,
            1 => -rnd.nextInt(1 << 30),
            2 => 1 << 62,
            3 => 1,
            _ => rnd.nextInt(1 << 31),
          };
        } else if (type.contains('REAL') || type.contains('DOUB')) {
          values[name] = switch (rnd.nextInt(4)) {
            0 => 5.0,
            1 => -0.5,
            2 => 1e21,
            _ => rnd.nextDouble() * 1000,
          };
        } else {
          values[name] = text();
        }
      }
      if (skip) continue;

      final names = values.keys.toList();
      try {
        await db.customInsert(
          'INSERT INTO ${quoteIdent(table)} '
          '(${names.map(quoteIdent).join(', ')}) '
          'VALUES (${List.filled(names.length, '?').join(', ')})',
          variables: [for (final n in names) Variable(values[n])],
        );
        final pk = cols.firstWhere((c) => c.read<int>('pk') > 0);
        ids[table]!.add(values[pk.read<String>('name')]! as String);
      } on Object {
        // Refused by a unique index or CHECK. Skip; others will land.
      }
    }
  }
}

String _hhmm(Random r) => '${r.nextInt(24).toString().padLeft(2, '0')}:'
    '${r.nextInt(60).toString().padLeft(2, '0')}';

/// Columns whose CHECK needs a value of a specific shape (schema v6). Dates
/// are made unique per row so the natural-key indexes accept most of them.
final Map<String, Object? Function(Random, int)> _constrained = {
  'mood_logs.level': (r, _) => 1 + r.nextInt(5),
  'sleep_logs.bedtime': (r, _) => _hhmm(r),
  'sleep_logs.wake_time': (r, _) => _hhmm(r),
  'sleep_logs.quality': (r, _) => r.nextBool() ? null : 1 + r.nextInt(5),
  'routine_items.kind': (r, _) => r.nextBool() ? 'check' : 'counter',
  'routine_items.target': (r, _) => 1 + r.nextInt(9),
  'routine_logs.value': (r, _) => r.nextInt(20),
  'wellness_days.water_count': (r, _) => r.nextInt(12),
  'wellness_days.steps': (r, _) => r.nextInt(20000),
  'gratitude_entries.position': (r, _) => r.nextInt(3),
  'goals.quarter': (r, _) => '2026-Q${1 + r.nextInt(4)}',
  'goals.status': (r, _) =>
      const ['active', 'achieved', 'abandoned'][r.nextInt(3)],
  'key_results.current_value': (r, _) => r.nextDouble() * 100,
  'key_results.target_value': (r, _) => 1 + r.nextDouble() * 100,
  'goal_links.target_type': (r, _) =>
      const ['task', 'habit', 'project'][r.nextInt(3)],
  'milestones.status': (r, _) =>
      const ['upcoming', 'in_progress', 'completed', 'missed'][r.nextInt(4)],
  'habit_challenges.target_days': (r, _) => 1 + r.nextInt(30),
  'habit_challenges.start_date': (r, _) => '2026-01-01',
  'habit_challenges.end_date': (r, _) => '2026-02-01',
  'habit_challenges.status': (r, _) =>
      const ['active', 'completed', 'failed', 'abandoned'][r.nextInt(4)],
  'ritual_logs.kind': (r, _) => r.nextBool() ? 'morning' : 'evening',
  'ritual_logs.step': (r, _) => r.nextInt(5),
  'weekly_reviews.step': (r, _) => r.nextInt(5),
  // Schema v7.
  'note_folders.position': (r, _) => r.nextInt(8),
  'note_folders.parent_id': (r, _) => null,
  'notes.body_format': (r, _) => 'delta_v1',
  'notes.body': (r, c) => '[{"insert":"note $c with text\\n"}]',
  'note_versions.reason': (r, _) => const [
        'autosave',
        'manual',
        'pre_restore',
        'conflict_loser'
      ][r.nextInt(4)],
  'note_versions.saved_at': (r, _) => r.nextInt(1 << 30),
  'reading_items.status': (r, _) =>
      const ['to_read', 'reading', 'read', 'abandoned'][r.nextInt(4)],
  'reading_items.est_minutes': (r, _) => r.nextBool() ? null : r.nextInt(300),
  'reading_items.rating': (r, _) => r.nextBool() ? null : 1 + r.nextInt(5),
  'templates.kind': (r, _) => const ['task', 'project', 'note'][r.nextInt(3)],
  'templates.estimated_days': (r, _) => r.nextBool() ? null : r.nextInt(60),
  'templates.is_builtin': (r, _) => 0,
  'template_items.item_kind': (r, _) => r.nextBool() ? 'task' : 'milestone',
  'template_items.day_offset': (r, _) => r.nextInt(30),
  'template_items.estimate_minutes': (r, _) =>
      r.nextBool() ? null : r.nextInt(240),
  'template_items.position': (r, _) => r.nextInt(10),
  // Schema v8: the finance tables. Money is a positive magnitude, links are
  // left unset (a link to itself would break a CHECK), dates are well formed.
  'accounts.kind': (r, _) =>
      const ['cash', 'bank', 'card', 'wallet'][r.nextInt(4)],
  'accounts.currency': (r, _) => 'PKR',
  'accounts.position': (r, _) => r.nextInt(8),
  'finance_categories.kind': (r, _) => r.nextBool() ? 'income' : 'expense',
  'finance_categories.position': (r, _) => r.nextInt(8),
  ..._ledger('transactions'),
  'transactions.entry_type': (r, _) => r.nextBool() ? 'income' : 'expense',
  ..._ledger('transfers'),
  'transfers.fee_minor': (r, _) => r.nextInt(100),
  ..._ledger('savings_contributions'),
  'savings_contributions.kind': (r, _) =>
      r.nextBool() ? 'contribution' : 'withdrawal',
  ..._ledger('debt_repayments'),
  'debt_repayments.kind': (r, _) => r.nextBool() ? 'payment' : 'reversal',
  'savings_goals.target_minor': (r, _) => 1 + r.nextInt(1 << 30),
  'savings_goals.currency': (r, _) => 'PKR',
  'savings_goals.position': (r, _) => r.nextInt(8),
  'savings_goals.target_date': (r, _) => r.nextBool() ? null : _date(r),
  'savings_goals.achieved_at': (r, _) =>
      r.nextBool() ? null : r.nextInt(1 << 30),
  'debts.direction': (r, _) => r.nextBool() ? 'lent' : 'borrowed',
  'debts.original_minor': (r, _) => 1 + r.nextInt(1 << 30),
  'debts.currency': (r, _) => 'PKR',
  'debts.date': (r, _) => _date(r),
  'debts.settled_at': (r, _) => r.nextBool() ? null : r.nextInt(1 << 30),
  'budgets.period_month': (r, _) =>
      '2026-${(1 + r.nextInt(12)).toString().padLeft(2, '0')}',
  'budgets.limit_minor': (r, _) => 1 + r.nextInt(1 << 30),
  'budgets.currency': (r, _) => 'PKR',
  'budgets.alert_threshold_pct': (r, _) => 1 + r.nextInt(100),
  'files.size_bytes': (r, _) => r.nextInt(1 << 20),
  'files.mime_type': (r, _) => 'image/jpeg',
  'files.width': (r, _) => r.nextBool() ? null : 1 + r.nextInt(4000),
  'files.height': (r, _) => r.nextBool() ? null : 1 + r.nextInt(4000),
  // Schema v9: the P7 tables. Enumerations and ranges the CHECKs name, links
  // that must pair up, and identifiers that may not be empty.
  'tasks.story_points': (r, _) => r.nextBool() ? null : r.nextInt(1000),
  'custom_field_defs.field_type': (r, _) =>
      const ['text', 'number', 'select', 'rating', 'date'][r.nextInt(5)],
  'custom_field_defs.position': (r, _) => r.nextInt(8),
  'assignees.position': (r, _) => r.nextInt(8),
  'task_votes.voter_id': (r, c) => 'voter-$c',
  'task_relations.kind': (r, _) => r.nextBool() ? 'blocked_by' : 'parent_of',
  'sprints.start_date': (r, _) => '2026-01-01',
  'sprints.end_date': (r, _) => '2026-02-01',
  'sprints.status': (r, _) =>
      const ['planned', 'active', 'completed'][r.nextInt(3)],
  'whiteboard_elements.kind': (r, _) => const [
        'sticky',
        'text',
        'rectangle',
        'ellipse',
        'connector',
        'frame',
      ][r.nextInt(6)],
  'whiteboard_elements.x': (r, _) => r.nextDouble() * 1000,
  'whiteboard_elements.y': (r, _) => r.nextDouble() * 1000,
  'whiteboard_elements.w': (r, _) => r.nextDouble() * 200,
  'whiteboard_elements.h': (r, _) => r.nextDouble() * 200,
  'whiteboard_elements.rotation': (r, _) => r.nextDouble() * 360,
  'whiteboard_elements.z_index': (r, c) => 'z${c.toRadixString(36)}',
  'whiteboard_elements.ref_kind': (r, _) => null,
  'whiteboard_elements.ref_id': (r, _) => null,
  'xp_events.kind': (r, _) =>
      const ['task_complete', 'habit_complete', 'focus_session'][r.nextInt(3)],
  'xp_events.source_kind': (r, _) => 'task',
  'xp_events.source_id': (r, c) => 'source-$c',
  'xp_events.direction': (r, _) => r.nextBool() ? 'grant' : 'revoke',
  'xp_events.ordinal': (r, _) => r.nextInt(3),
  'xp_events.xp': (r, _) => r.nextInt(100),
  'xp_events.stat': (r, _) => null,
  'xp_events.stat_xp': (r, _) => 0,
  'xp_events.occurred_on': (r, _) => _date(r),
  'xp_events.occurred_at_ms': (r, _) => r.nextInt(1 << 30),
  'badges.badge_key': (r, c) => 'badge-$c',
  'badges.earned_on': (r, _) => _date(r),
  'badges.earned_at_ms': (r, _) => r.nextInt(1 << 30),
  'rpg_cards.card_key': (r, c) => 'card-$c',
  'rpg_cards.earned_on': (r, _) => _date(r),
  'rpg_cards.earned_at_ms': (r, _) => r.nextInt(1 << 30),
  'rpg_profiles.id': (r, _) => '55a5d40a-5f07-58cb-ad0e-37ccc37493ae',
  'rpg_programs.start_date': (r, _) => _date(r),
  'rpg_programs.archived_at': (r, _) =>
      r.nextBool() ? null : r.nextInt(1 << 30),
  'rpg_program_days.day': (r, _) => 1 + r.nextInt(66),
  'rpg_program_days.date': (r, _) => _date(r),
  'automation_rules.priority': (r, _) => r.nextInt(10),
  'automation_logs.status': (r, _) => r.nextBool() ? 'success' : 'failed',
  'automation_logs.action_index': (r, _) => r.nextInt(4),
  'automation_logs.at_ms': (r, _) => r.nextInt(1 << 30),
  'automation_logs.occurred_on': (r, _) => _date(r),
  'automation_logs.depth': (r, _) => r.nextInt(3),
  'scheduled_triggers.minute_of_day': (r, _) => r.nextInt(1440),
  'scheduled_triggers.weekdays_mask': (r, _) => 1 + r.nextInt(127),
  'activity_log.action_kind': (r, _) =>
      const ['created', 'completed', 'updated', 'deleted'][r.nextInt(4)],
  'activity_log.entity_type': (r, _) => 'task',
  'activity_log.at_ms': (r, _) => r.nextInt(1 << 30),
  'activity_log.occurred_on': (r, _) => _date(r),
  'subjects.credits_tenths': (r, _) => r.nextInt(60),
  'subjects.position': (r, _) => r.nextInt(8),
  'assignments.title': (r, c) => 'assignment $c',
  'assignments.assignment_type': (r, _) =>
      const ['homework', 'quiz', 'exam', 'project', 'lab'][r.nextInt(5)],
  'assignments.due_date': (r, _) => r.nextBool() ? null : _date(r),
  'assignments.status': (r, _) => r.nextBool() ? 'todo' : 'done',
  'assignments.grade_bp': (r, _) => r.nextBool() ? null : r.nextInt(10001),
  'assignments.weight_bp': (r, _) => r.nextInt(10001),
  'exams.exam_date': (r, _) => _date(r),
  'exams.grade_bp': (r, _) => r.nextBool() ? null : r.nextInt(10001),
  'exams.weight_bp': (r, _) => r.nextInt(10001),
  'study_logs.minutes': (r, _) => 1 + r.nextInt(600),
  'study_logs.on_date': (r, _) => _date(r),
  'dashboard_widgets.kind': (r, c) => 'widget-$c',
  'dashboard_widgets.position': (r, c) => 'p${c.toRadixString(36)}',
  'dashboard_widgets.size': (r, _) =>
      const ['small', 'medium', 'large'][r.nextInt(3)],
};

String _date(Random r) =>
    '2026-${(1 + r.nextInt(12)).toString().padLeft(2, '0')}-'
    '${(1 + r.nextInt(28)).toString().padLeft(2, '0')}';

/// The columns every ledger table shares (amount, currency, date, an unset
/// chain, a void marker that is either absent or well formed).
Map<String, Object? Function(Random, int)> _ledger(String t) => {
      '$t.amount_minor': (r, _) => 1 + r.nextInt(1 << 30),
      '$t.currency': (r, _) => 'PKR',
      '$t.date': (r, _) => _date(r),
      '$t.supersedes_id': (r, _) => null,
      '$t.superseded_by_id': (r, _) => null,
      '$t.reverses_id': (r, _) => null,
      '$t.voided_at': (r, _) => r.nextInt(4) == 0 ? r.nextInt(1 << 30) : null,
    };
