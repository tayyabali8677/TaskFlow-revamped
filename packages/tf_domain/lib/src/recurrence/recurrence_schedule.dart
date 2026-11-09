/// Occurrences with their exceptions applied.
///
/// A [RecurrenceRule] says when something repeats. Most occurrences are
/// exactly what the rule says, so nothing is stored for them. An occurrence
/// the user has touched gets an [OccurrenceOverride] row, keyed by the date
/// the rule originally produced.
///
/// That key matters. Identity is the **scheduled** date, not the date the
/// occurrence was moved to. Rescheduling Tuesday's instance to Thursday must
/// not collide with Thursday's own instance, and moving it again must update
/// the same row rather than create a second one.
library;

import '../enums/priority.dart';
import '../enums/task_status.dart';
import '../value_objects/local_date.dart';
import 'recurrence_rule.dart';

/// A stored exception to one occurrence of a rule.
final class OccurrenceOverride {
  const OccurrenceOverride({
    required this.scheduledDate,
    this.status = TaskStatus.pending,
    this.rescheduledTo,
    this.priority,
    this.notes,
  });

  /// The date the rule produced. This is the identity of the occurrence and
  /// never changes, even after a reschedule.
  ///
  /// Unique per rule: `UNIQUE(rule_id, scheduled_date)` in the schema.
  final LocalDate scheduledDate;

  final TaskStatus status;

  /// Where the user moved it, if anywhere.
  final LocalDate? rescheduledTo;

  /// Priority for this occurrence only. Null means inherit from the rule.
  final Priority? priority;

  final String? notes;

  /// The date this occurrence actually lands on.
  LocalDate get effectiveDate => rescheduledTo ?? scheduledDate;

  bool get isRescheduled => rescheduledTo != null;

  OccurrenceOverride copyWith({
    TaskStatus? status,
    LocalDate? rescheduledTo,
    Priority? priority,
    String? notes,
    bool clearReschedule = false,
    bool clearPriority = false,
  }) =>
      OccurrenceOverride(
        scheduledDate: scheduledDate,
        status: status ?? this.status,
        rescheduledTo:
            clearReschedule ? null : rescheduledTo ?? this.rescheduledTo,
        priority: clearPriority ? null : priority ?? this.priority,
        notes: notes ?? this.notes,
      );

  @override
  bool operator ==(Object other) =>
      other is OccurrenceOverride &&
      other.scheduledDate == scheduledDate &&
      other.status == status &&
      other.rescheduledTo == rescheduledTo &&
      other.priority == priority &&
      other.notes == notes;

  @override
  int get hashCode =>
      Object.hash(scheduledDate, status, rescheduledTo, priority, notes);

  @override
  String toString() => 'OccurrenceOverride($scheduledDate '
      '${isRescheduled ? '-> $rescheduledTo ' : ''}${status.dbValue})';
}

/// One occurrence, after the rule and any override have been combined.
final class Occurrence {
  const Occurrence({
    required this.scheduledDate,
    required this.effectiveDate,
    required this.status,
    required this.priority,
    this.notes,
    this.isAutoAdvanced = false,
  });

  /// The date the rule produced. Stable identity.
  final LocalDate scheduledDate;

  /// Where it actually lands, after a reschedule or an auto-advance.
  final LocalDate effectiveDate;

  final TaskStatus status;

  /// The rule's priority unless this occurrence overrides it.
  final Priority priority;

  final String? notes;

  /// True when smart skip moved this forward rather than the user.
  final bool isAutoAdvanced;

  bool get isRescheduled => effectiveDate != scheduledDate;
  bool get isOpen => status.isOpen;

  @override
  bool operator ==(Object other) =>
      other is Occurrence &&
      other.scheduledDate == scheduledDate &&
      other.effectiveDate == effectiveDate &&
      other.status == status &&
      other.priority == priority &&
      other.notes == notes &&
      other.isAutoAdvanced == isAutoAdvanced;

  @override
  int get hashCode => Object.hash(
      scheduledDate, effectiveDate, status, priority, notes, isAutoAdvanced);

  @override
  String toString() =>
      'Occurrence($scheduledDate${isRescheduled ? ' -> $effectiveDate' : ''}, '
      '${status.dbValue})';
}

/// A rule plus its stored exceptions.
final class RecurrenceSchedule {
  RecurrenceSchedule({
    required this.rule,
    required this.defaultPriority,
    Iterable<OccurrenceOverride> overrides = const [],
    this.autoAdvance = false,
  }) : _overrides = {
          for (final o in overrides) o.scheduledDate: o,
        };

  final RecurrenceRule rule;

  /// Priority applied to occurrences with no override of their own.
  final Priority defaultPriority;

  /// Smart skip. When true, an open occurrence whose date has passed is
  /// carried forward to today rather than sitting in the past.
  ///
  /// Missed days collapse: three missed occurrences do not become three items
  /// due today, they become one. The old app's `runSmartSkip` advanced each
  /// missed occurrence by a single day per run, so the backlog only cleared
  /// if the app was opened every day, which is precisely when it was not.
  final bool autoAdvance;

  final Map<LocalDate, OccurrenceOverride> _overrides;

  /// The stored exceptions, ordered by the date the rule produced.
  List<OccurrenceOverride> get overrides {
    final list = _overrides.values.toList()
      ..sort((a, b) => a.scheduledDate.compareTo(b.scheduledDate));
    return List.unmodifiable(list);
  }

  /// The override for [scheduledDate], if the user has touched it.
  OccurrenceOverride? overrideFor(LocalDate scheduledDate) =>
      _overrides[scheduledDate];

  /// Occurrences whose **scheduled** dates fall in [from]..[to].
  ///
  /// Use this to answer "what does this rule produce in March". To answer
  /// "what is due in March", use [occurrencesLandingBetween], because a
  /// rescheduled occurrence lands somewhere other than where it was scheduled.
  List<Occurrence> between(LocalDate from, LocalDate to, {LocalDate? today}) =>
      rule
          .between(from, to)
          .map((date) => _resolve(date, today: today))
          .toList(growable: false);

  /// Occurrences whose **effective** dates fall in [from]..[to].
  ///
  /// This is the calendar's view. It widens the underlying scan, because an
  /// occurrence scheduled outside the window can be rescheduled into it.
  List<Occurrence> occurrencesLandingBetween(
    LocalDate from,
    LocalDate to, {
    LocalDate? today,
    int slackDays = 370,
  }) {
    if (to < from) return const [];

    final scanned =
        rule.between(from.addDays(-slackDays), to.addDays(slackDays));
    final result = <Occurrence>[];
    for (final date in scanned) {
      final occurrence = _resolve(date, today: today);
      if (occurrence.effectiveDate >= from && occurrence.effectiveDate <= to) {
        result.add(occurrence);
      }
    }
    result.sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
    return List.unmodifiable(result);
  }

  /// The next [count] occurrences on or after [from], for the rule form's
  /// live preview.
  List<Occurrence> preview(int count, {LocalDate? from, LocalDate? today}) =>
      rule
          .preview(count, from: from)
          .map((date) => _resolve(date, today: today))
          .toList(growable: false);

  /// The single occurrence for [scheduledDate], whether or not it is stored.
  Occurrence resolve(LocalDate scheduledDate, {LocalDate? today}) =>
      _resolve(scheduledDate, today: today);

  /// Open occurrences that were due before [today] and have not been dealt
  /// with. Empty when [autoAdvance] is on, because those are carried forward
  /// instead of left behind.
  List<Occurrence> overdueAsOf(LocalDate today, {int lookBackDays = 370}) {
    if (autoAdvance) return const [];
    return between(today.addDays(-lookBackDays), today.addDays(-1),
            today: today)
        .where((o) => o.isOpen && o.effectiveDate < today)
        .toList(growable: false);
  }

  Occurrence _resolve(LocalDate scheduledDate, {LocalDate? today}) {
    final override = _overrides[scheduledDate];
    final status = override?.status ?? TaskStatus.pending;
    var effective = override?.effectiveDate ?? scheduledDate;
    var advanced = false;

    // Smart skip only moves work that is still open and genuinely in the
    // past. A completed occurrence stays on the day it was completed, and a
    // user's explicit reschedule into the past is still their decision, so it
    // is carried forward the same way rather than overruled.
    if (autoAdvance && today != null && status.isOpen && effective < today) {
      effective = today;
      advanced = true;
    }

    return Occurrence(
      scheduledDate: scheduledDate,
      effectiveDate: effective,
      status: status,
      priority: override?.priority ?? defaultPriority,
      notes: override?.notes,
      isAutoAdvanced: advanced,
    );
  }

  /// Returns a copy with [override] stored, replacing any existing exception
  /// for the same scheduled date.
  RecurrenceSchedule withOverride(OccurrenceOverride override) {
    if (!rule.includes(override.scheduledDate)) {
      throw ArgumentError.value(
        override.scheduledDate,
        'override.scheduledDate',
        'is not an occurrence of this rule (${rule.describe()} '
            'from ${rule.startDate})',
      );
    }
    return RecurrenceSchedule(
      rule: rule,
      defaultPriority: defaultPriority,
      autoAdvance: autoAdvance,
      overrides: [
        ..._overrides.values.where(
          (o) => o.scheduledDate != override.scheduledDate,
        ),
        override,
      ],
    );
  }

  /// Returns a copy with the exception for [scheduledDate] removed, so the
  /// occurrence goes back to whatever the rule says.
  RecurrenceSchedule withoutOverride(LocalDate scheduledDate) =>
      RecurrenceSchedule(
        rule: rule,
        defaultPriority: defaultPriority,
        autoAdvance: autoAdvance,
        overrides: _overrides.values
            .where((o) => o.scheduledDate != scheduledDate)
            .toList(growable: false),
      );
}
