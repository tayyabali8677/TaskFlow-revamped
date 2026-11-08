/// TaskFlow data layer.
///
/// Everything that touches SQLite lives here. Feature code never sees a Drift
/// type, never stamps a clock, and never filters a tombstone by hand: those are
/// repository concerns, enforced here and verified by tests, because a rule
/// that depends on every feature author remembering it is not a rule.
library tf_data;

// Repository update methods take `Value` (absent = leave alone, `Value(null)` =
// clear); the app may not import drift, so the one type is re-exported.
export 'package:drift/drift.dart' show Value;

// The generated row and companion classes come with it: repositories need
// them, and hiding them would only push callers into raw SQL.
export 'src/backup/auto_backup.dart';
export 'src/backup/auto_backup_policy.dart';
export 'src/backup/backup_format.dart';
export 'src/backup/backup_service.dart';
export 'src/backup/backup_storage.dart';
export 'src/backup/canonical_dump.dart';
export 'src/backup/preference_store.dart';
export 'src/database.dart';
export 'src/import/import_ledger.dart';
export 'src/import/import_readback.dart';
export 'src/import/import_writer.dart';
export 'src/import/task_number_allocator.dart';
export 'src/registry/table_registry.dart';
export 'src/repository/area_repository.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/custom_field_repository.dart';
export 'src/repository/assignee_repository.dart';
export 'src/repository/vote_repository.dart';
export 'src/repository/relation_repository.dart';
export 'src/repository/sprint_repository.dart';
export 'src/repository/whiteboard_repository.dart';
export 'src/repository/write_events.dart';
export 'src/repository/rpg_award_repository.dart';
export 'src/repository/rpg_awarder.dart';
export 'src/repository/rpg_program_repository.dart';
export 'src/repository/automation_repository.dart';
export 'src/repository/automation_runner.dart';
export 'src/repository/student_repository.dart';
export 'src/repository/dashboard_widget_repository.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/custom_field_repository.dart';
export 'src/repository/assignee_repository.dart';
export 'src/repository/vote_repository.dart';
export 'src/repository/relation_repository.dart';
export 'src/repository/sprint_repository.dart';
export 'src/repository/whiteboard_repository.dart';
export 'src/repository/write_events.dart';
export 'src/repository/rpg_award_repository.dart';
export 'src/repository/rpg_awarder.dart';
export 'src/repository/rpg_program_repository.dart';
export 'src/repository/automation_repository.dart';
export 'src/repository/automation_runner.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/custom_field_repository.dart';
export 'src/repository/assignee_repository.dart';
export 'src/repository/vote_repository.dart';
export 'src/repository/relation_repository.dart';
export 'src/repository/sprint_repository.dart';
export 'src/repository/whiteboard_repository.dart';
export 'src/repository/write_events.dart';
export 'src/repository/rpg_award_repository.dart';
export 'src/repository/rpg_awarder.dart';
export 'src/repository/rpg_program_repository.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/custom_field_repository.dart';
export 'src/repository/assignee_repository.dart';
export 'src/repository/vote_repository.dart';
export 'src/repository/relation_repository.dart';
export 'src/repository/sprint_repository.dart';
export 'src/repository/whiteboard_repository.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/custom_field_repository.dart';
export 'src/repository/assignee_repository.dart';
export 'src/repository/vote_repository.dart';
export 'src/repository/relation_repository.dart';
export 'src/repository/sprint_repository.dart';
export 'src/repository/p7_ids.dart';
export 'src/tables/tables_p7.dart'
    show
        assignmentTypes,
        customFieldTypes,
        taskRelationKinds,
        whiteboardElementKinds;
export 'src/repository/builtin_templates.dart';
export 'src/repository/device_provisioning.dart';
export 'src/repository/energy_zone_repository.dart';
export 'src/repository/focus_session_repository.dart';
export 'src/repository/focus_timer_state_store.dart';
export 'src/repository/goal_repository.dart';
export 'src/repository/habit_repository.dart';
export 'src/repository/life_ids.dart';
export 'src/repository/milestone_repository.dart';
export 'src/repository/note_folder_repository.dart';
export 'src/repository/note_indexer.dart';
export 'src/repository/note_link_repository.dart';
export 'src/repository/note_repository.dart';
export 'src/repository/note_search_repository.dart';
export 'src/repository/note_version_repository.dart';
export 'src/repository/notes_ids.dart';
export 'src/repository/project_repository.dart';
export 'src/repository/reading_repository.dart';
export 'src/repository/reflection_repository.dart';
export 'src/repository/routine_repository.dart';
export 'src/repository/scheduling_repository.dart';
export 'src/repository/subtask_repository.dart';
export 'src/repository/sync_context.dart';
export 'src/repository/tag_repository.dart';
export 'src/repository/template_repository.dart';
export 'src/repository/task_repository.dart';
export 'src/repository/task_tag_repository.dart';
export 'src/repository/time_ids.dart';
export 'src/repository/tombstones.dart';
export 'src/repository/wellness_repository.dart';
export 'src/sync/drift_replica_store.dart';
export 'src/sync/sync_capture.dart';
export 'src/sync/sync_maintenance.dart';
export 'src/sync/sync_resolvers.dart';
export 'src/sync/sync_schema_adapter.dart';
export 'src/sync/sync_service.dart';
export 'src/sync/sync_trigger_installer.dart';
export 'src/tables/converters.dart';
export 'src/tables/sync_tables.dart';
export 'src/tables/tables.dart';
export 'src/repository/task_queries.dart';
export 'src/repository/recurrence_override_repository.dart';
export 'src/repository/recurrence_rule_repository.dart';
export 'src/repository/reminder_registration_store.dart';
export 'src/repository/reminder_repository.dart';
export 'src/util/coalesce.dart';
export 'src/repository/task_save_coordinator.dart';

// Files and receipts (P6-T06).
export 'src/files/file_repository.dart';
export 'src/files/file_store.dart';
export 'src/files/file_store_io.dart';
export 'src/files/receipt_repository.dart';

// Finance (schema v8, P6).
export 'src/repository/finance/account_repository.dart';
export 'src/repository/finance/budget_repository.dart';
export 'src/repository/finance/debt_repository.dart';
export 'src/repository/finance/finance_category_repository.dart';
export 'src/repository/finance/finance_ids.dart';
export 'src/repository/finance/ledger_read_model.dart';
export 'src/repository/finance/ledger_rows.dart'
    show deadRows, effectiveSuperseders;
export 'src/repository/finance/ledger_rule.dart';
export 'src/repository/finance/savings_repository.dart';
export 'src/repository/finance/transaction_repository.dart';
export 'src/repository/finance/transfer_repository.dart';
