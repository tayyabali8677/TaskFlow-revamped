/// Deterministic ids for the P4 naturally keyed tables.
///
/// Where tf_domain already owns the scheme (`habitCompletionId`,
/// `habitSkipId`, `moodLogId`, `sleepLogId`, and `deterministicId` for the
/// routine logs) this file defers to it. The other keys (a wellness day, a
/// gratitude slot, a ritual, a weekly review, a goal link) are keyed by this
/// package's own namespace, like `time_ids.dart`: they are not in the domain's
/// `NaturallyKeyedTable` list.
///
/// **Frozen.** Changing a namespace or a key format changes every id already
/// written on every device, so the same fact would exist twice after the next
/// sync.
library;

import 'package:tf_domain/tf_domain.dart';

final Uuid _lifeNamespace = Uuid.parse('3e0a7c52-8d7b-4f0c-b1c6-52d19a6c0e44');

String _v5(String table, List<String> key) {
  for (final part in key) {
    if (part.isEmpty || part.contains('|')) {
      throw ArgumentError.value(key, 'key', 'a part is empty or contains "|"');
    }
  }
  return Uuid.v5(_lifeNamespace, '$table|${key.join('|')}').toString();
}

/// The routine log of [itemId] on [date].
String routineLogId(String itemId, LocalDate date) => deterministicId(
      NaturallyKeyedTable.routineLogs,
      [itemId, date.toString()],
    ).toString();

/// The mood log of [date].
String moodLogRowId(LocalDate date) => moodLogId(date).toString();

/// The sleep log of [date].
String sleepLogRowId(LocalDate date) => sleepLogId(date).toString();

/// The water and steps row of [date].
String wellnessDayId(LocalDate date) => _v5('wellness_days', [date.toString()]);

/// The gratitude line at [position] of [date].
String gratitudeEntryId(LocalDate date, int position) =>
    _v5('gratitude_entries', [date.toString(), '$position']);

/// The [kind] (`morning` or `evening`) ritual of [date].
String ritualLogId(String kind, LocalDate date) =>
    _v5('ritual_logs', [kind, date.toString()]);

/// The review of the week starting on [weekStart] (a Monday).
String weeklyReviewId(LocalDate weekStart) =>
    _v5('weekly_reviews', [weekStart.toString()]);

/// The link from [goalId] to the [targetType] row [targetId].
String goalLinkId(String goalId, String targetType, String targetId) =>
    _v5('goal_links', [goalId, targetType, targetId]);
