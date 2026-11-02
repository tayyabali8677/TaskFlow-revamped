/// The rule form's state as plain data: what the person typed, whether it
/// makes a valid rule, and what the rule will do that deserves a sentence.
///
/// Only the frozen spec's choices exist (S-19): daily, weekdays, weekly,
/// biweekly, monthly, last day of month, and custom every N days, ending never,
/// on a date or after N times. Nothing here invents weekday pickers or time
/// zones.
library;

import 'package:tf_domain/tf_domain.dart';

/// Largest "every N days" accepted: ten years of days is already absurd, and
/// the cap keeps the arithmetic far from any overflow.
const int ruleMaxInterval = 3650;

/// Largest "after N times" accepted.
const int ruleMaxCount = 10000;

enum RuleEndKind { never, onDate, afterCount }

enum RuleField { title, interval, startDate, endDate, count }

enum RuleProblem {
  titleRequired,
  intervalInvalid,
  intervalTooLarge,
  endDateMissing,
  endBeforeStart,
  countInvalid,
  countTooLarge,
}

/// Facts about the rule worth saying out loud, beside the preview.
enum RuleNote {
  /// Monthly on the 29th, 30th or 31st: short months use their last day.
  shortMonthClamp,

  /// "Last day of each month".
  lastDay,

  /// The start date is a weekend, so the first weekday occurrence is later.
  weekdayStartsLater,

  /// An end date or count is set, but it yields no occurrence from today.
  alreadyEnded,

  /// Custom or other rule with no end: it goes on until stopped.
  neverEnds,
}

/// The rule form's starting point for a repeat phrase typed in quick capture
/// ("every weekday", "every 3 days", "every monday"). [from] is where the
/// series would begin; for a named weekday it is the next such day on or after
/// it.
RuleDraft ruleDraftFor(RecurrenceHint hint, {required LocalDate from}) {
  final weekday = hint.weekday;
  final start =
      weekday == null ? from : from.addDays((weekday - from.weekday + 7) % 7);
  return RuleDraft(
    frequency: hint.frequency,
    startDate: start,
    interval: '${hint.interval}',
  );
}

/// What the person has entered.
final class RuleDraft {
  const RuleDraft({
    required this.frequency,
    required this.startDate,
    this.interval = '1',
    this.endKind = RuleEndKind.never,
    this.endDate,
    this.count = '10',
    this.title = '',
  });

  final Frequency frequency;
  final LocalDate startDate;

  /// Text as typed, so a half-typed or empty number can be reported.
  final String interval;
  final RuleEndKind endKind;
  final LocalDate? endDate;
  final String count;

  /// Only used when a new series is created (the template's title).
  final String title;

  RuleDraft copyWith({
    Frequency? frequency,
    LocalDate? startDate,
    String? interval,
    RuleEndKind? endKind,
    Object? endDate = _keep,
    String? count,
    String? title,
  }) =>
      RuleDraft(
        frequency: frequency ?? this.frequency,
        startDate: startDate ?? this.startDate,
        interval: interval ?? this.interval,
        endKind: endKind ?? this.endKind,
        endDate:
            identical(endDate, _keep) ? this.endDate : endDate as LocalDate?,
        count: count ?? this.count,
        title: title ?? this.title,
      );

  static const Object _keep = Object();

  /// The draft of an existing rule.
  factory RuleDraft.of(RecurrenceRule rule, {String title = ''}) {
    return RuleDraft(
      frequency: rule.frequency,
      startDate: rule.startDate,
      interval: '${rule.interval}',
      endKind: rule.endDate != null
          ? RuleEndKind.onDate
          : rule.totalOccurrences != null
              ? RuleEndKind.afterCount
              : RuleEndKind.never,
      endDate: rule.endDate,
      count: '${rule.totalOccurrences ?? 10}',
      title: title,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RuleDraft &&
      other.frequency == frequency &&
      other.startDate == startDate &&
      other.interval == interval &&
      other.endKind == endKind &&
      other.endDate == endDate &&
      other.count == count &&
      other.title == title;

  @override
  int get hashCode => Object.hash(
        frequency,
        startDate,
        interval,
        endKind,
        endDate,
        count,
        title,
      );
}

/// The outcome of checking a draft.
final class RuleCheck {
  const RuleCheck({this.rule, this.problems = const {}});

  /// The rule, when the draft is valid.
  final RecurrenceRule? rule;
  final Map<RuleField, RuleProblem> problems;

  bool get isValid => rule != null;
}

/// Checks [draft]. [needsTitle] is true when a new template task will be made.
/// Every problem is reported at once, so the form can mark each field.
RuleCheck checkDraft(RuleDraft draft, {bool needsTitle = false}) {
  final problems = <RuleField, RuleProblem>{};
  if (needsTitle && draft.title.trim().isEmpty) {
    problems[RuleField.title] = RuleProblem.titleRequired;
  }
  var interval = 1;
  if (draft.frequency == Frequency.custom) {
    final n = int.tryParse(draft.interval.trim());
    if (n == null || n < 1) {
      problems[RuleField.interval] = RuleProblem.intervalInvalid;
    } else if (n > ruleMaxInterval) {
      problems[RuleField.interval] = RuleProblem.intervalTooLarge;
    } else {
      interval = n;
    }
  }
  RecurrenceEnd end = const RecurrenceEnd.never();
  switch (draft.endKind) {
    case RuleEndKind.never:
      break;
    case RuleEndKind.onDate:
      final d = draft.endDate;
      if (d == null) {
        problems[RuleField.endDate] = RuleProblem.endDateMissing;
      } else if (d < draft.startDate) {
        problems[RuleField.endDate] = RuleProblem.endBeforeStart;
      } else {
        end = RecurrenceEnd.onDate(d);
      }
    case RuleEndKind.afterCount:
      final n = int.tryParse(draft.count.trim());
      if (n == null || n < 1) {
        problems[RuleField.count] = RuleProblem.countInvalid;
      } else if (n > ruleMaxCount) {
        problems[RuleField.count] = RuleProblem.countTooLarge;
      } else {
        end = RecurrenceEnd.afterOccurrences(n);
      }
  }
  if (problems.isNotEmpty) return RuleCheck(problems: problems);
  return RuleCheck(
    rule: RecurrenceRule(
      frequency: draft.frequency,
      startDate: draft.startDate,
      interval: interval,
      end: end,
    ),
  );
}

/// The notes that apply to [rule] as seen on [today].
List<RuleNote> notesFor(RecurrenceRule rule, LocalDate today) {
  final notes = <RuleNote>[];
  if (rule.frequency == Frequency.monthly && rule.startDate.day > 28) {
    notes.add(RuleNote.shortMonthClamp);
  }
  if (rule.frequency == Frequency.lastDayOfMonth) notes.add(RuleNote.lastDay);
  if (rule.frequency == Frequency.weekdays &&
      rule.firstOccurrence != null &&
      rule.firstOccurrence != rule.startDate) {
    notes.add(RuleNote.weekdayStartsLater);
  }
  final hasEnd = rule.endDate != null || rule.totalOccurrences != null;
  if (hasEnd && rule.onOrAfter(today) == null) notes.add(RuleNote.alreadyEnded);
  if (!hasEnd) notes.add(RuleNote.neverEnds);
  return notes;
}

/// The first date in [dates] that is not on [rule]'s own day of month, for the
/// "short months use their last day, for example ..." sentence.
LocalDate? clampExample(RecurrenceRule rule, List<LocalDate> dates) {
  if (rule.frequency != Frequency.monthly) return null;
  for (final d in dates) {
    if (d.day != rule.startDate.day) return d;
  }
  // Not within the preview: find it in the next two years.
  for (final d in rule.between(
    rule.startDate,
    rule.startDate.addDays(800),
  )) {
    if (d.day != rule.startDate.day) return d;
  }
  return null;
}
