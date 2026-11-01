/// The old app's 49 collections and where each one goes.
///
/// `legacyCollectionKeys` is the key list of `exportAppData()` in
/// `/home/user/taskflow/src/lib/sync/export.ts`, in that order. A test parses
/// that file (when present) and fails if this list ever disagrees with it.
///
/// `deferredPhase` follows the P0 plan section 2.C: a collection with no
/// destination table yet is still read, counted and reported in P0, and its raw
/// rows stay in the archived source file until the phase that owns it.
library;

/// All 49 collection keys of `AppData`, in export order.
const List<String> legacyCollectionKeys = [
  // Core
  'tasks', 'recurringTasks', 'taskSchedule', 'subtasks', 'badges',
  // Organisation
  'areas', 'projects', 'milestones', 'sections',
  // Notes
  'pages', 'noteVersions', 'noteFolders',
  // Habits and wellness
  'habits', 'habitCompletions', 'habitChallenges', 'habitSkipLogs',
  'moods', 'sleepLogs',
  // Focus
  'focusSessions',
  // Goals
  'goals', 'keyResults',
  // Sprints
  'sprints', 'sprintTasks',
  // Other
  'readingItems', 'comments', 'activityLog',
  'customFields', 'customFieldValues',
  'automationRules', 'automationLogs',
  'savedFilterViews', 'attachments', 'taskRelations', 'taskVotes',
  // RPG
  'rpgProfile', 'rpgCards', 'rpgProgram', 'rpgProgramDays', 'rpgSeasons',
  // Routine
  'routineItems', 'routineLogs',
  // Finance
  'financeAccounts', 'financeCategories', 'financeTransactions',
  'financeTransfers', 'financeBudgets', 'financeSavingsGoals',
  'financeDebts', 'financeRepayments',
];

/// The five collections the old `AppData` type declares as required (the rest
/// carry `?`). A real file may still omit them; the reader tolerates that.
const Set<String> legacyRequiredCollections = {
  'tasks',
  'recurringTasks',
  'taskSchedule',
  'subtasks',
  'badges',
};

/// The thirteen collections mapped into tf_data tables in P0.
const List<String> mappedCollections = [
  'areas',
  'projects',
  'tasks',
  'subtasks',
  'recurringTasks',
  'taskSchedule',
  'habits',
  'habitCompletions',
  'habitSkipLogs',
  'financeAccounts',
  'financeCategories',
  'financeTransactions',
  'financeTransfers',
];

/// Collections with no destination yet, mapped to the phase that will own them.
const Map<String, String> deferredPhase = {
  'badges': 'P7',
  'milestones': 'P4',
  'sections': 'P1',
  'pages': 'P5',
  'noteVersions': 'P5',
  'noteFolders': 'P5',
  'habitChallenges': 'P4',
  'moods': 'P4',
  'sleepLogs': 'P4',
  'focusSessions': 'P3',
  'goals': 'P4',
  'keyResults': 'P4',
  'sprints': 'P7',
  'sprintTasks': 'P7',
  'readingItems': 'P5',
  'comments': 'P7',
  'activityLog': 'P7',
  'customFields': 'P7',
  'customFieldValues': 'P7',
  'automationRules': 'P7',
  'automationLogs': 'P7',
  'savedFilterViews': 'P3',
  'attachments': 'P7',
  'taskRelations': 'P7',
  'taskVotes': 'P7',
  'rpgProfile': 'P7',
  'rpgCards': 'P7',
  'rpgProgram': 'P7',
  'rpgProgramDays': 'P7',
  'rpgSeasons': 'P7',
  'routineItems': 'P4',
  'routineLogs': 'P4',
  'financeBudgets': 'P6',
  'financeSavingsGoals': 'P6',
  'financeDebts': 'P6',
  'financeRepayments': 'P6',
};
