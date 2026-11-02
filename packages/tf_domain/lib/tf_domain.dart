/// TaskFlow domain layer.
///
/// Pure Dart. This package must never import Flutter, Drift, or anything from
/// the app. That constraint is what makes the rules here fast to test and
/// impossible to couple to a widget.
library tf_domain;

export 'src/enums/project_status.dart';
export 'src/enums/priority.dart';
export 'src/enums/task_status.dart';
export 'src/finance/account_reconciliation.dart';
export 'src/finance/budget_resolver.dart';
export 'src/finance/budget_status.dart';
export 'src/finance/category_flow.dart';
export 'src/finance/debt_position.dart';
export 'src/finance/debt_repayment.dart';
export 'src/finance/ledger.dart';
export 'src/finance/finance_analytics.dart';
export 'src/finance/ledger_record.dart';
export 'src/finance/loan_schedule.dart';
export 'src/finance/savings_contribution.dart';
export 'src/finance/savings_progress.dart';
export 'src/finance/statement_builder.dart';
export 'src/habits/habit_schedule.dart';
export 'src/habits/habit_stats.dart';
export 'src/habits/streak.dart';
export 'src/notes/delta_text.dart';
export 'src/notes/excerpt.dart';
export 'src/notes/folder_tree.dart';
export 'src/notes/link_extractor.dart';
export 'src/notes/note_document.dart';
export 'src/notes/note_save_machine.dart';
export 'src/notes/version_policy.dart';
export 'src/notes/word_count.dart';
export 'src/recurrence/occurrence_projector.dart';
export 'src/recurrence/recurrence_rule.dart';
export 'src/recurrence/recurrence_schedule.dart';
export 'src/nlp/parsed_token.dart';
export 'src/nlp/parser_vocabulary.dart';
export 'src/nlp/task_parser.dart';
export 'src/reminders/reminder_planner.dart';
export 'src/search/search_source.dart';
export 'src/time/block_layout.dart';
export 'src/time/energy_profile.dart';
export 'src/time/focus_timer.dart';
export 'src/time/plan_capacity.dart';
export 'src/time/schedule_entry.dart';
export 'src/time/week_math.dart';
export 'src/time/week_range.dart';
export 'src/sync/device_id.dart';
export 'src/sync/legacy_id.dart';
export 'src/sync/deterministic_id.dart';
export 'src/sync/sync_class.dart';
export 'src/sync/uuid.dart';
export 'src/value_objects/hlc.dart';
export 'src/tasks/due_label.dart';
export 'src/tasks/position.dart';
export 'src/tasks/smart_view.dart';
export 'src/tasks/task_number.dart';
export 'src/tasks/task_snapshot.dart';
export 'src/value_objects/local_date.dart';
export 'src/value_objects/local_month.dart';
export 'src/value_objects/local_moment.dart';
export 'src/value_objects/zone_resolver.dart';
export 'src/value_objects/money.dart';
