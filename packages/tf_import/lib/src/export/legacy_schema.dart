/// The old app's `AppData` v2 shape, copied from
/// `/home/user/taskflow/src/types/index.ts` (read-only) so the exporter and
/// its validator have one list to agree on, and a test fails when a key the
/// exporter emits is not on it.
///
/// What the old importer (`src/lib/sync/import.ts`) does with a file, which
/// the export design rests on:
///
/// * It rejects a file only when `version` or `tasks` is missing/falsy.
/// * `merge` upserts per row by `id`, replacing the WHOLE stored row with the
///   incoming one only when the row is new, or when both rows have an
///   `updatedAt` and the stored one is smaller as a STRING. Rows are never
///   deleted. A table that is absent or empty is skipped.
/// * `replace` first CLEARS ALL ~49 tables, then writes what the file has.
///   Nothing in a file can prevent that: the user must choose Merge.
/// * `settings`, when present, overwrite the old app's settings wholesale
///   (`writeSettings` stores the object as is). The export therefore never
///   includes `settings`.
library;

/// Top-level keys the export may write.
const Set<String> exportedTopLevelKeys = {
  'version',
  'exportedAt',
  'tasks',
  'recurringTasks',
  'taskSchedule',
  'subtasks',
  'badges',
  'areas',
  'projects',
  // Extra keys the old importer ignores (it reads named keys only).
  'exportedBy',
  'mergeOnly',
  'omittedTables',
  'notice',
};

/// Every top-level `AppData` array the old app owns that this app does not
/// write. Replace mode wipes these, which is why the export is merge-only.
const List<String> omittedLegacyTables = [
  'milestones',
  'sections',
  'pages',
  'noteVersions',
  'noteFolders',
  'habits',
  'habitCompletions',
  'habitChallenges',
  'habitSkipLogs',
  'moods',
  'sleepLogs',
  'focusSessions',
  'goals',
  'keyResults',
  'sprints',
  'sprintTasks',
  'readingItems',
  'comments',
  'activityLog',
  'customFields',
  'customFieldValues',
  'automationRules',
  'automationLogs',
  'savedFilterViews',
  'attachments',
  'taskRelations',
  'taskVotes',
  'rpgProfile',
  'rpgCards',
  'rpgProgram',
  'rpgProgramDays',
  'rpgSeasons',
  'routineItems',
  'routineLogs',
  'financeAccounts',
  'financeCategories',
  'financeTransactions',
  'financeTransfers',
  'financeBudgets',
  'financeSavingsGoals',
  'financeDebts',
  'financeRepayments',
];

/// `TaskStatus` and `TaskPriority` in the old types.
const Set<String> legacyStatuses = {
  'completed',
  'in_progress',
  'pending',
  'on_hold',
  'cancelled',
  'not_started',
};
const Set<String> legacyPriorities = {
  'very_high',
  'high',
  'medium',
  'low',
  'very_low',
};
const Set<String> legacyFrequencies = {
  'daily',
  'weekdays',
  'weekly',
  'biweekly',
  'monthly',
  'last_day_of_month',
  'custom',
};
const Set<String> legacyProjectStatuses = {
  'active',
  'paused',
  'completed',
  'archived',
};

/// JS-level type of a field.
enum JsType { string, number, boolean, stringArray, nullableString }

/// One field of an old entity.
final class LegacyField {
  const LegacyField(this.name, this.type, {this.required = true});
  final String name;
  final JsType type;
  final bool required;
}

/// `Task` (types/index.ts:29).
const List<LegacyField> legacyTaskFields = [
  LegacyField('id', JsType.string),
  LegacyField('name', JsType.string),
  LegacyField('description', JsType.string),
  LegacyField('status', JsType.string),
  LegacyField('priority', JsType.string),
  LegacyField('category', JsType.string),
  LegacyField('assignee', JsType.string),
  LegacyField('dueDate', JsType.string),
  LegacyField('tags', JsType.stringArray),
  LegacyField('timeLogged', JsType.number),
  LegacyField('timeEstimate', JsType.number),
  LegacyField('scheduledFor', JsType.nullableString),
  LegacyField('notes', JsType.string),
  LegacyField('blockedBy', JsType.stringArray, required: false),
  LegacyField('sectionId', JsType.string, required: false),
  LegacyField('taskNumber', JsType.number, required: false),
  LegacyField('isPinned', JsType.boolean, required: false),
  LegacyField('color', JsType.string, required: false),
  LegacyField('startDate', JsType.string, required: false),
  LegacyField('coverEmoji', JsType.string, required: false),
  LegacyField('rating', JsType.number, required: false),
  LegacyField('storyPoints', JsType.number, required: false),
  LegacyField('linkedGoalId', JsType.string, required: false),
  LegacyField('linkedProjectId', JsType.string, required: false),
  LegacyField('worldClockTz', JsType.string, required: false),
  LegacyField('voteCount', JsType.number, required: false),
  LegacyField('reminderAt', JsType.string, required: false),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// `RecurringTask`.
const List<LegacyField> legacyRecurringFields = [
  LegacyField('id', JsType.string),
  LegacyField('name', JsType.string),
  LegacyField('frequency', JsType.string),
  LegacyField('interval', JsType.number),
  LegacyField('firstDate', JsType.string),
  LegacyField('category', JsType.string),
  LegacyField('priority', JsType.string),
  LegacyField('assignee', JsType.string),
  LegacyField('isActive', JsType.boolean),
  LegacyField('autoAdvance', JsType.boolean, required: false),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// `TaskScheduleEntry`.
const List<LegacyField> legacyScheduleFields = [
  LegacyField('id', JsType.string),
  LegacyField('recurringId', JsType.string),
  LegacyField('occurrenceDate', JsType.string),
  LegacyField('status', JsType.string),
  LegacyField('overridePriority', JsType.nullableString),
  LegacyField('overrideAssignee', JsType.nullableString),
  LegacyField('overrideDate', JsType.nullableString),
  LegacyField('notes', JsType.string),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// `Subtask`.
const List<LegacyField> legacySubtaskFields = [
  LegacyField('id', JsType.string),
  LegacyField('taskId', JsType.string),
  LegacyField('name', JsType.string),
  LegacyField('isDone', JsType.boolean),
  LegacyField('sortOrder', JsType.number),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// `Area`.
const List<LegacyField> legacyAreaFields = [
  LegacyField('id', JsType.string),
  LegacyField('name', JsType.string),
  LegacyField('color', JsType.string),
  LegacyField('description', JsType.string),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// `Project`.
const List<LegacyField> legacyProjectFields = [
  LegacyField('id', JsType.string),
  LegacyField('areaId', JsType.string, required: false),
  LegacyField('name', JsType.string),
  LegacyField('color', JsType.string),
  LegacyField('icon', JsType.string),
  LegacyField('description', JsType.string),
  LegacyField('status', JsType.string),
  LegacyField('createdAt', JsType.string),
  LegacyField('updatedAt', JsType.string),
];

/// Entity name -> fields, for the validator.
const Map<String, List<LegacyField>> legacyEntities = {
  'tasks': legacyTaskFields,
  'recurringTasks': legacyRecurringFields,
  'taskSchedule': legacyScheduleFields,
  'subtasks': legacySubtaskFields,
  'areas': legacyAreaFields,
  'projects': legacyProjectFields,
};
