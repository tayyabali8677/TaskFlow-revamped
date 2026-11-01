/// Plan rows 3 and 4 of section 2.C: `recurringTasks` and `taskSchedule`.
///
/// A legacy `RecurringTask` is a template with no task behind it, while
/// `recurrence_rules.task_id` is a NOT NULL foreign key. Each template
/// therefore yields a **host task** and a rule that points at it. The host is a
/// real `tasks` row (it will show in task lists); an inactive template's host
/// is `on_hold` so it does not look due.
library;

import 'package:tf_domain/tf_domain.dart';

import '../../legacy/v2/legacy_models.dart';
import '../mapping_core.dart';
import 'areas_projects_mapper.dart' show compareByCreated;
import 'legacy_time.dart';
import 'mapper_support.dart';
import 'tasks_mapper.dart' show tasksTable;

const String recurrenceRulesTable = 'recurrence_rules';
const String recurrenceOverridesTable = 'recurrence_overrides';

final class RecurrencePlan {
  RecurrencePlan({
    required this.hostTaskRows,
    required this.ruleRows,
    required this.overrideRows,
  });

  /// Host tasks, in the order the writer must be called (after every real
  /// task, so real tasks get the lower task numbers).
  final List<PlannedRow> hostTaskRows;
  final List<PlannedRow> ruleRows;
  final List<PlannedRow> overrideRows;
}

RecurrencePlan mapRecurrence(
  MapperContext ctx,
  List<LegacyRecurringTask> templates,
  List<LegacyScheduleEntry> entries,
) {
  // ── templates -> host task + rule ──────────────────────────────────────
  final book = IdBook('recurringTasks', ctx);
  final ruleStart = <String, LocalDate>{};
  final candidates = <_Template>[];

  for (final r in templates) {
    reportFieldIssues(ctx, 'recurringTasks', r.id, r.issues);
    final ruleId = book.admit(r.id);
    if (ruleId == null) continue;

    if (nonBlank(r.name) == null) {
      book.skipInvalid(r.id, 'blank_name', 'The recurring task has no name.');
      continue;
    }
    final frequency = parseFrequency(r.frequency);
    if (frequency == null) {
      book.skipInvalid(
        r.id,
        'unknown_frequency',
        'Frequency "${r.frequency ?? ''}" is not one of daily, weekdays, '
            'weekly, biweekly, monthly, last_day_of_month or custom; the '
            'recurring task is not imported.',
      );
      continue;
    }
    final start = legacyDatePart(r.firstDate);
    if (start == null) {
      book.skipInvalid(
        r.id,
        'invalid_first_date',
        'firstDate "${r.firstDate ?? ''}" is not a YYYY-MM-DD date; a '
            'recurrence cannot start without one, so it is not imported.',
      );
      continue;
    }
    candidates.add(
      _Template(
          r, ruleId, frequency, start, parseLegacyInstantMillis(r.createdAt)),
    );
  }

  // Creation order, so host task numbers do not depend on file order.
  candidates.sort(
    (a, b) => compareByCreated(a.created, a.src.id, b.created, b.src.id),
  );

  final hostRows = <PlannedRow>[];
  final ruleRows = <PlannedRow>[];
  for (final c in candidates) {
    final r = c.src;
    book.ok();
    ruleStart[c.ruleId] = c.start;

    var priority = parsePriority(r.priority);
    if (priority == null) {
      ctx.warn(
        'recurringTasks',
        r.id,
        'priority_defaulted',
        'Priority "${r.priority ?? ''}" is not valid; medium is used.',
      );
      priority = Priority.medium;
    }

    var interval = 1;
    if (c.frequency == Frequency.custom) {
      final legacyInterval = r.interval;
      if (legacyInterval == null || legacyInterval < 1) {
        // The old engine used Math.max(1, interval) here; same result,
        // but reported instead of silent.
        ctx.warn(
          'recurringTasks',
          r.id,
          'interval_defaulted',
          'A custom recurrence needs an interval of at least 1 day; '
              '${legacyInterval ?? 'none'} was given, 1 is used.',
        );
      } else {
        interval = legacyInterval;
      }
    }

    var active = true;
    if (r.isActive == null) {
      ctx.warn(
        'recurringTasks',
        r.id,
        'missing_is_active',
        'isActive is missing; the recurring task is treated as active.',
      );
    } else {
      active = r.isActive!;
    }
    if (!active) ctx.count('quirk.recurrence.inactiveRules');

    // category and assignee ride in the rule's legacy_json; autoAdvance has
    // no behaviour here yet but is carried too.
    gap(ctx, 'recurringTasks.autoAdvance', r.autoAdvance ?? false);
    gap(ctx, 'recurringTasks.assignee', nonBlank(r.assignee) != null);

    final updated = updatedMillis(ctx, 'recurringTasks', r.id, r.updatedAt);
    final hash = contentHashOf(r.raw);
    final hostId =
        derivedLegacyId('recurringTask', [escapeIdPart(r.id)]).toString();

    ctx.count('derived.hostTasks');
    ctx.count('quirk.recurrence.hostDueDateOmitted');
    hostRows.add(
      PlannedRow(
        table: tasksTable,
        id: hostId,
        legacyCollection: 'recurringTasks.host',
        legacyId: r.id,
        derived: true,
        contentHash: hash,
        values: {
          'projectId': null,
          'title': r.name!.trim(),
          'notes': null,
          'status': active ? TaskStatus.notStarted : TaskStatus.onHold,
          'priority': priority,
          // The host is a template, never a task the owner does (T01).
          'isTemplate': true,
          'category': nonBlank(r.category),
          // The old app never listed templates as tasks; a due date would make
          // the host look overdue. See DECISIONS (is_template, P1).
          'dueDate': null,
          'scheduledDate': null,
          'completedAt': null,
          'position': 0,
          'legacyUpdatedAtMillis': updated,
        },
      ),
    );
    ruleRows.add(
      PlannedRow(
        table: recurrenceRulesTable,
        id: c.ruleId,
        legacyCollection: 'recurringTasks',
        legacyId: r.id,
        contentHash: hash,
        dependsOn: [RowRef(tasksTable, hostId)],
        values: {
          'taskId': hostId,
          'frequency': c.frequency,
          'interval': interval,
          'startDate': c.start,
          'endDate': null,
          'endAfterOccurrences': null,
          // Paused <=> the old `isActive` was false. When it was paused is
          // unknown; the record's own updatedAt (or creation time) is the
          // nearest fact, and it keeps the plan deterministic.
          'pausedAt': active ? null : (updated ?? c.created ?? 0),
          'legacyJson': legacyJsonOf(r.raw, _mappedRuleKeys),
          'legacyUpdatedAtMillis': updated,
        },
      ),
    );
  }

  // ── schedule entries -> overrides ──────────────────────────────────────
  final overrideRows = _mapOverrides(ctx, entries, book, ruleStart);

  return RecurrencePlan(
    hostTaskRows: hostRows,
    ruleRows: ruleRows,
    overrideRows: overrideRows,
  );
}

List<PlannedRow> _mapOverrides(
  MapperContext ctx,
  List<LegacyScheduleEntry> entries,
  IdBook rules,
  Map<String, LocalDate> ruleStart,
) {
  final book = IdBook('taskSchedule', ctx);
  final candidates = <_Override>[];

  for (final e in entries) {
    reportFieldIssues(ctx, 'taskSchedule', e.id, e.issues);
    final entryId = book.admit(e.id);
    if (entryId == null) continue;

    final parentLegacy = nonBlank(e.recurringId);
    final ruleId = parentLegacy == null ? null : rules[parentLegacy];
    if (ruleId == null) {
      book.skipOrphan(
        e.id,
        'orphan_recurring_task',
        parentLegacy == null
            ? 'The schedule entry has no recurringId.'
            : 'The schedule entry belongs to recurring task "$parentLegacy", '
                'which is not in this import.',
      );
      continue;
    }
    final occurrence = legacyDatePart(e.occurrenceDate);
    if (occurrence == null) {
      book.skipInvalid(
        e.id,
        'invalid_occurrence_date',
        'occurrenceDate "${e.occurrenceDate ?? ''}" is not a YYYY-MM-DD date.',
      );
      continue;
    }
    final status = parseStatus(e.status);
    if (status == null) {
      book.skipInvalid(
        e.id,
        'unknown_status',
        'Status "${e.status ?? ''}" is not a task status; the schedule entry '
            'is not imported.',
      );
      continue;
    }

    Priority? priority;
    if (nonBlank(e.overridePriority) != null) {
      priority = parsePriority(e.overridePriority);
      if (priority == null) {
        ctx.warn(
          'taskSchedule',
          e.id,
          'override_priority_ignored',
          'overridePriority "${e.overridePriority}" is not a priority; the '
              'occurrence keeps the rule\'s priority.',
        );
      }
    }

    LocalDate? rescheduledTo;
    if (nonBlank(e.overrideDate) != null) {
      rescheduledTo = legacyDatePart(e.overrideDate);
      if (rescheduledTo == null) {
        ctx.warn(
          'taskSchedule',
          e.id,
          'override_date_ignored',
          'overrideDate "${e.overrideDate}" is not a YYYY-MM-DD date; the '
              'occurrence is not rescheduled.',
        );
      }
    }
    if (occurrence < ruleStart[ruleId]!) {
      ctx.warn(
        'taskSchedule',
        e.id,
        'occurrence_before_start',
        'The occurrence date $occurrence is before the rule starts '
            '(${ruleStart[ruleId]}); it is imported as it is.',
      );
    }
    gap(ctx, 'taskSchedule.overrideAssignee',
        nonBlank(e.overrideAssignee) != null);

    candidates.add(
      _Override(
        e,
        entryId,
        ruleId,
        occurrence,
        status,
        priority,
        rescheduledTo,
        parseLegacyInstantMillis(e.updatedAt),
      ),
    );
  }

  // Several entries for one (rule, date) collapse into one row, the natural
  // key. The most recently updated wins; ties go to the greater id, so the
  // choice does not depend on file order.
  final winners = <String, _Override>{};
  for (final c in candidates) {
    final key = '${c.ruleId}|${c.occurrence}';
    final current = winners[key];
    if (current == null || _newer(c, current)) {
      if (current != null) {
        book.collapse(
          current.src.id,
          'duplicate_occurrence',
          'Another schedule entry for the same recurring task and date '
              '(${c.src.id}) is newer; this one is merged into it.',
        );
      }
      winners[key] = c;
    } else {
      book.collapse(
        c.src.id,
        'duplicate_occurrence',
        'Another schedule entry for the same recurring task and date '
            '(${current.src.id}) is newer; this one is merged into it.',
      );
    }
  }

  final ordered = winners.values.toList()
    ..sort((a, b) {
      final byRule = a.ruleId.compareTo(b.ruleId);
      return byRule != 0 ? byRule : a.occurrence.compareTo(b.occurrence);
    });

  final rows = <PlannedRow>[];
  for (final c in ordered) {
    book.ok();
    final e = c.src;
    rows.add(
      PlannedRow(
        table: recurrenceOverridesTable,
        id: recurrenceOverrideId(c.ruleId, c.occurrence).toString(),
        legacyCollection: 'taskSchedule',
        legacyId: e.id,
        contentHash: contentHashOf(e.raw),
        dependsOn: [RowRef(recurrenceRulesTable, c.ruleId)],
        values: {
          'ruleId': c.ruleId,
          'occurrenceDate': c.occurrence,
          'rescheduledTo': c.rescheduledTo,
          'status': c.status,
          'priority': c.priority,
          'notes': nonBlank(e.notes) == null ? null : e.notes,
          'legacyUpdatedAtMillis':
              updatedMillis(ctx, 'taskSchedule', e.id, e.updatedAt),
        },
      ),
    );
  }
  return rows;
}

bool _newer(_Override a, _Override b) {
  final am = a.updated ?? -(1 << 62);
  final bm = b.updated ?? -(1 << 62);
  final byTime = am.compareTo(bm);
  return byTime != 0 ? byTime > 0 : a.src.id.compareTo(b.src.id) > 0;
}

/// `interval` stays in legacy_json too: only `custom` rules use it here, but
/// the old record may carry a value for other frequencies.
const Set<String> _mappedRuleKeys = {
  'id',
  'name',
  'frequency',
  'firstDate',
  'priority',
  'isActive',
};

final class _Template {
  _Template(this.src, this.ruleId, this.frequency, this.start, this.created);
  final LegacyRecurringTask src;
  final String ruleId;
  final Frequency frequency;
  final LocalDate start;
  final int? created;
}

final class _Override {
  _Override(
    this.src,
    this.entryId,
    this.ruleId,
    this.occurrence,
    this.status,
    this.priority,
    this.rescheduledTo,
    this.updated,
  );
  final LegacyScheduleEntry src;
  final String entryId;
  final String ruleId;
  final LocalDate occurrence;
  final TaskStatus status;
  final Priority? priority;
  final LocalDate? rescheduledTo;
  final int? updated;
}
