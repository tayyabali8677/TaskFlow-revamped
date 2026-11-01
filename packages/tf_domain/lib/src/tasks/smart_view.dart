/// Smart views as data, ported from the old app's `smartViews.ts`.
///
/// Each view is a [SmartViewRule]: a plain description of the filter. The
/// same description is evaluated here ([SmartViewRule.matches]) and can be
/// translated to SQL by tf_data, so the two cannot drift apart.
///
/// Defaults from plan decisions D1 and D2:
///  * Inbox: open, not parked, no project, no category, and (no due date or
///    created in the last 24 hours). The 24h clause is the old app's rule.
///  * Today: open, due on or before today (overdue included), or scheduled
///    for today.
///  * Upcoming: due in (today, today + 30 days].
///  * Anytime: due in (today + 30, today + 365], plus open undated tasks that
///    are not in the Inbox (the old app showed those nowhere).
///  * Someday: the someday flag, status on hold, or due after today + 365.
///  * All: every open, non-archived task.
/// Template host tasks of recurrence rules are never part of any view.
///
/// Today, Upcoming and Anytime leave out tasks flagged someday (an explicit
/// parking), but not tasks merely on hold, which the old app kept in the
/// date views when they were dated.
library;

import '../enums/task_status.dart';
import '../value_objects/local_date.dart';
import 'task_snapshot.dart';

enum SmartView {
  all('all'),
  inbox('inbox'),
  today('today'),
  upcoming('upcoming'),
  anytime('anytime'),
  someday('someday');

  const SmartView(this.dbValue);

  final String dbValue;

  SmartViewRule get rule => smartViewRules[this]!;

  static SmartView fromDb(String value) => values.firstWhere(
        (v) => v.dbValue == value,
        orElse: () => throw ArgumentError.value(value, 'value', 'unknown view'),
      );
}

/// Days after which a dated task counts as Upcoming rather than Today.
const int upcomingDays = 30;

/// Days after which a dated task counts as Someday rather than Anytime.
const int anytimeDays = 365;

/// Hours a new task stays in the Inbox even when it has a date.
const int inboxFreshHours = 24;

/// The filter behind one view. All offsets are days relative to today.
final class SmartViewRule {
  const SmartViewRule({
    this.dueAfterDays,
    this.dueOnOrBeforeDays,
    this.orScheduledToday = false,
    this.orUndatedNotInbox = false,
    this.orSomedayFlag = false,
    this.orOnHold = false,
    this.excludeSomedayFlag = false,
    this.isInbox = false,
  });

  /// Due date must be strictly after today + this. Null means no lower bound.
  final int? dueAfterDays;

  /// Due date must be on or before today + this. Null means no upper bound.
  final int? dueOnOrBeforeDays;

  /// Also match tasks scheduled for today.
  final bool orScheduledToday;

  /// Also match undated tasks that the Inbox rule does not claim.
  final bool orUndatedNotInbox;

  /// Also match tasks flagged someday.
  final bool orSomedayFlag;

  /// Also match tasks that are on hold.
  final bool orOnHold;

  /// Never match tasks flagged someday (they belong to the Someday view).
  final bool excludeSomedayFlag;

  /// This is the Inbox rule, which has its own shape.
  final bool isInbox;

  /// Whether the view has any date window at all.
  bool get hasDueWindow => dueAfterDays != null || dueOnOrBeforeDays != null;

  /// True for the unfiltered view: every open task qualifies.
  bool get matchesEveryOpenTask =>
      !isInbox && !hasDueWindow && !orSomedayFlag && !orOnHold;

  /// Evaluates the rule. [today] is the device-local date; [now] the instant.
  bool matches(
    TaskSnapshot task, {
    required LocalDate today,
    required DateTime now,
  }) {
    if (task.isTemplate || task.isArchived || task.status.isClosed) {
      return false;
    }
    if (isInbox) return _inbox(task, now);
    if (matchesEveryOpenTask) return true;

    if (task.isSomeday) return orSomedayFlag;
    if (orOnHold && task.status == TaskStatus.onHold) return true;
    if (orScheduledToday && task.scheduledDate == today) return true;

    final due = task.dueDate;
    // Undated tasks reach Anytime only when not parked: an undated on-hold
    // task belongs to Someday alone (the old app never put undated tasks in
    // Anytime at all).
    if (due == null) {
      return orUndatedNotInbox && !task.isParked && !_inbox(task, now);
    }

    final after = dueAfterDays;
    final upTo = dueOnOrBeforeDays;
    if (after != null && due <= today.addDays(after)) return false;
    if (upTo != null && due > today.addDays(upTo)) return false;
    return true;
  }

  static bool _inbox(TaskSnapshot task, DateTime now) {
    if (task.isParked) return false;
    if (task.projectId != null || task.hasCategory) return false;
    if (task.dueDate == null) return true;
    return now.difference(task.createdAt) <
        const Duration(hours: inboxFreshHours);
  }
}

/// The six view definitions.
const Map<SmartView, SmartViewRule> smartViewRules = {
  SmartView.all: SmartViewRule(),
  SmartView.inbox: SmartViewRule(isInbox: true),
  SmartView.today: SmartViewRule(
    dueOnOrBeforeDays: 0,
    orScheduledToday: true,
    excludeSomedayFlag: true,
  ),
  SmartView.upcoming: SmartViewRule(
    dueAfterDays: 0,
    dueOnOrBeforeDays: upcomingDays,
    excludeSomedayFlag: true,
  ),
  SmartView.anytime: SmartViewRule(
    dueAfterDays: upcomingDays,
    dueOnOrBeforeDays: anytimeDays,
    orUndatedNotInbox: true,
    excludeSomedayFlag: true,
  ),
  SmartView.someday: SmartViewRule(
    dueAfterDays: anytimeDays,
    orSomedayFlag: true,
    orOnHold: true,
  ),
};
