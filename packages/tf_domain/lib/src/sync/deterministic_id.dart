/// Deterministic ids for naturally unique rows, implementing
/// `docs/specs/04-SYNC-READINESS.md` section 7.
///
/// Some rows are uniquely identified by what they mean rather than by when
/// they were created. "Habit 7 on 3 March" is one fact, and it is the same fact
/// whichever device records it.
///
/// If both devices generate a random id for it offline, the merge has to notice
/// that two rows are really one, and there is no reliable way to do that. Derive
/// the id from the natural key instead and both devices independently compute
/// the same value, so the merge is an ordinary last-writer-wins on a single row.
/// The unique constraint and the primary key then agree by construction.
///
/// This must be right in v1. Changing an id scheme afterwards means rewriting
/// every row and every foreign key pointing at it.
library;

import '../value_objects/local_date.dart';
import 'namespace_root.dart';
import 'uuid.dart';

/// A table whose rows have a natural uniqueness key.
///
/// The table name is the input to its namespace, so this is an enum rather than
/// a string: a typo in a bare string would silently produce a different
/// namespace and therefore a different id for every row of that table, with no
/// error anywhere. That failure would only surface as duplicates on a second
/// device, long after the cause.
enum NaturallyKeyedTable {
  habitCompletions('habit_completions', 2),
  habitSkips('habit_skips', 2),
  routineLogs('routine_logs', 2),
  recurrenceOverrides('recurrence_overrides', 2),
  taskTags('task_tags', 2),
  budgets('budgets', 2),
  moodLogs('mood_logs', 1),
  sleepLogs('sleep_logs', 1),
  rpgProgramDays('rpg_program_days', 1),
  badges('badges', 1),
  rpgCards('rpg_cards', 1);

  const NaturallyKeyedTable(this.tableName, this.keyArity);

  /// The SQL table name. Also the namespace input, so it is frozen: renaming
  /// the table means migrating ids, not editing this string.
  final String tableName;

  /// How many components the natural key has.
  ///
  /// Checked on every derivation. Passing the wrong number of parts is a
  /// programming error that would otherwise produce a valid-looking id for the
  /// wrong fact.
  final int keyArity;

  /// This table's namespace, derived from [taskflowRootNamespace].
  ///
  /// Deriving rather than hardcoding ten constants means there is exactly one
  /// magic value in the file, and adding a table cannot get its namespace
  /// wrong by transcription.
  Uuid get namespace => Uuid.v5(taskflowRootNamespace, tableName);
}

/// The separator between key components.
///
/// Parts containing it are rejected, because `['a|b', 'c']` and `['a', 'b|c']`
/// would otherwise join to the same string and collapse two distinct facts onto
/// one id.
const String _separator = '|';

/// Derives the id for one row of [table] from its natural key.
///
/// ```dart
/// deterministicId(NaturallyKeyedTable.habitCompletions, ['<habit uuid>', '2026-03-03']);
/// ```
Uuid deterministicId(NaturallyKeyedTable table, List<String> keyParts) {
  if (keyParts.length != table.keyArity) {
    throw ArgumentError.value(
      keyParts,
      'keyParts',
      '${table.tableName} has a ${table.keyArity}-part natural key, '
          'got ${keyParts.length}',
    );
  }
  for (final part in keyParts) {
    if (part.isEmpty) {
      throw ArgumentError.value(
        keyParts,
        'keyParts',
        'an empty key component cannot identify anything',
      );
    }
    if (part.contains(_separator)) {
      throw ArgumentError.value(
        part,
        'keyParts',
        'a key component may not contain "$_separator", because two different '
            'keys would then join to the same string and share an id',
      );
    }
  }
  return Uuid.v5(table.namespace, keyParts.join(_separator));
}

// Typed helpers for the keys the domain already models. These exist so the
// argument order cannot be swapped: `(habitId, date)` and `(date, habitId)` are
// both two strings and both compile, but only one is right.

/// The id of the completion of [habitId] on [date].
Uuid habitCompletionId(String habitId, LocalDate date) => deterministicId(
      NaturallyKeyedTable.habitCompletions,
      [habitId, date.toString()],
    );

/// The id of the skip of [habitId] on [date].
Uuid habitSkipId(String habitId, LocalDate date) => deterministicId(
      NaturallyKeyedTable.habitSkips,
      [habitId, date.toString()],
    );

/// The id of the override of [ruleId] at [occurrenceDate].
///
/// Keyed by the *scheduled* date, never the rescheduled one, matching
/// `OccurrenceOverride`. Moving Tuesday's instance to Thursday must not collide
/// with Thursday's own instance.
Uuid recurrenceOverrideId(String ruleId, LocalDate occurrenceDate) =>
    deterministicId(
      NaturallyKeyedTable.recurrenceOverrides,
      [ruleId, occurrenceDate.toString()],
    );

/// The id of the membership of [tagId] on [taskId] (P2 D5).
///
/// Two devices tagging the same task with the same tag offline compute one id,
/// so they merge as one row (add on one device, remove on the other becomes an
/// ordinary last-writer-wins on `deleted_at`).
Uuid taskTagId(String taskId, String tagId) => deterministicId(
      NaturallyKeyedTable.taskTags,
      [taskId, tagId],
    );

/// The id of the budget for [categoryId] in [periodMonth], as `YYYY-MM`.
Uuid budgetId(String categoryId, String periodMonth) => deterministicId(
      NaturallyKeyedTable.budgets,
      [categoryId, periodMonth],
    );

/// The id of the mood log for [date].
Uuid moodLogId(LocalDate date) =>
    deterministicId(NaturallyKeyedTable.moodLogs, [date.toString()]);

/// The id of the sleep log for [date].
Uuid sleepLogId(LocalDate date) =>
    deterministicId(NaturallyKeyedTable.sleepLogs, [date.toString()]);
