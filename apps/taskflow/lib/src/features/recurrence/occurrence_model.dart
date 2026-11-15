/// Which occurrences of repeating tasks appear in which list, as plain data.
///
/// Occurrences are never rows. A rule says when, overrides say what the person
/// changed, and this file asks `OccurrenceProjector` for the open ones in a
/// bounded window per smart view. Counts and lists call the same function, so a
/// tab count can never disagree with its list.
///
/// Windows (decision recorded in DECISIONS, P1-T19):
///  * Today: effective date from [occurrenceLookBackDays] before today up to
///    today. Open occurrences older than that collapse into one "N overdue"
///    row, counted back at most [occurrenceCountFloorDays] days.
///  * Upcoming: tomorrow through 30 days ahead (the Upcoming rule for tasks).
///  * All: the Today window plus 14 days ahead.
///  * Inbox, Anytime, Someday: none (an occurrence always has a date, and it
///    is neither unsorted nor parked).
library;

import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// How far back an open occurrence is still listed one by one.
const int occurrenceLookBackDays = 30;

/// How far back overdue occurrences are counted at all.
const int occurrenceCountFloorDays = 400;

/// How far ahead the All view looks.
const int occurrenceAllAheadDays = 14;

/// The effective-date window of [view], or null when the view shows none.
({LocalDate from, LocalDate to})? occurrenceWindow(
  SmartView view,
  LocalDate today,
) =>
    switch (view) {
      SmartView.today => (
          from: today.addDays(-occurrenceLookBackDays),
          to: today,
        ),
      SmartView.upcoming => (
          from: today.addDays(1),
          to: today.addDays(30),
        ),
      SmartView.all => (
          from: today.addDays(-occurrenceLookBackDays),
          to: today.addDays(occurrenceAllAheadDays),
        ),
      SmartView.inbox || SmartView.anytime || SmartView.someday => null,
    };

/// One occurrence as a list row sees it.
final class OccurrenceItem {
  const OccurrenceItem({
    required this.ruleId,
    required this.taskId,
    required this.title,
    required this.scheduledDate,
    required this.effectiveDate,
    required this.status,
    required this.priority,
    required this.hasOverride,
    required this.rule,
    required this.templatePriority,
    this.notes,
    this.projectId,
    this.dueTimeMinute,
    this.estimateMinutes,
  });

  final String ruleId;

  /// The template host task (never shown as a task itself).
  final String taskId;
  final String title;

  /// Identity: the day the rule produced it.
  final LocalDate scheduledDate;

  /// Where it lands (the scheduled day unless rescheduled).
  final LocalDate effectiveDate;
  final TaskStatus status;
  final Priority priority;
  final String? notes;
  final String? projectId;
  final int? dueTimeMinute;
  final int? estimateMinutes;

  /// A stored exception exists for this occurrence.
  final bool hasOverride;
  final RecurrenceRule rule;

  /// The repeating task's own priority: what "no change" means.
  final Priority templatePriority;

  /// Unique and stable across edits of the occurrence.
  String get key => '$ruleId|$scheduledDate';

  bool get isRescheduled => effectiveDate != scheduledDate;
  bool get isOpen => status.isOpen;
}

/// Open occurrences older than the look-back window, collapsed.
final class OlderOverdue {
  const OlderOverdue(this.datesByRule);

  /// Scheduled dates still open, per rule id.
  final Map<String, List<LocalDate>> datesByRule;

  int get count => datesByRule.values.fold(0, (a, b) => a + b.length);
  bool get isEmpty => count == 0;

  static const OlderOverdue none = OlderOverdue({});
}

/// What one list shows from repeating tasks.
final class OccurrenceList {
  const OccurrenceList({
    this.items = const [],
    this.older = OlderOverdue.none,
  });

  /// Open occurrences in the window, by effective date.
  final List<OccurrenceItem> items;
  final OlderOverdue older;

  /// Open occurrences this list stands for: the rows plus every one hidden
  /// inside the collapsed overdue row. This is what a tab count adds.
  int get openCount => items.length + older.count;

  bool get isEmpty => items.isEmpty && older.isEmpty;

  static const OccurrenceList none = OccurrenceList();
}

/// A filter an occurrence can be tested against (the Tasks list filters).
final class OccurrenceFilter {
  const OccurrenceFilter({
    this.text = '',
    this.projectId,
    this.tagTaskIds,
    this.priorities = const {},
    this.statuses = const {},
  });

  final String text;
  final String? projectId;

  /// Template ids that carry the filtered tag, or null for no tag filter.
  final Set<String>? tagTaskIds;
  final Set<Priority> priorities;
  final Set<TaskStatus> statuses;

  bool get isEmpty =>
      text.trim().isEmpty &&
      projectId == null &&
      tagTaskIds == null &&
      priorities.isEmpty &&
      statuses.isEmpty;

  bool accepts(OccurrenceItem item) {
    final needle = text.trim().toLowerCase();
    if (needle.isNotEmpty && !item.title.toLowerCase().contains(needle)) {
      return false;
    }
    if (projectId != null && item.projectId != projectId) return false;
    if (tagTaskIds != null && !tagTaskIds!.contains(item.taskId)) return false;
    if (priorities.isNotEmpty && !priorities.contains(item.priority)) {
      return false;
    }
    // An open occurrence is "pending": it matches a status filter that names
    // any open status.
    if (statuses.isNotEmpty && !statuses.any((s) => s.isOpen)) return false;
    return true;
  }
}

/// The occurrences [view] shows on [today]. [filter] narrows the rows; the
/// collapsed overdue row is dropped while a filter is active, because its
/// contents were not tested against it.
OccurrenceList occurrencesFor({
  required List<RecurrenceSeries> series,
  required SmartView view,
  required LocalDate today,
  OccurrenceFilter filter = const OccurrenceFilter(),
}) {
  final window = occurrenceWindow(view, today);
  if (window == null || series.isEmpty) return OccurrenceList.none;
  final items = <OccurrenceItem>[];
  final older = <String, List<LocalDate>>{};
  final countsOlder = window.from < today;
  for (final s in series) {
    if (s.entry.isPaused) continue;
    for (final p in OccurrenceProjector.project(
      binding: s.binding,
      template: s.snapshot,
      from: window.from,
      to: window.to,
      overrides: s.overrides,
      today: today,
      openOnly: true,
    )) {
      items.add(_itemOf(s, p));
    }
    if (countsOlder) {
      final dates = olderOpenDates(s, today);
      if (dates.isNotEmpty) older[s.entry.id] = dates;
    }
  }
  _sortItems(items);
  if (filter.isEmpty) {
    return OccurrenceList(items: items, older: OlderOverdue(older));
  }
  return OccurrenceList(items: items.where(filter.accepts).toList());
}

void _sortItems(List<OccurrenceItem> items) => items.sort((a, b) {
      final byDay = a.effectiveDate.compareTo(b.effectiveDate);
      if (byDay != 0) return byDay;
      final byTime =
          (a.dueTimeMinute ?? 24 * 60).compareTo(b.dueTimeMinute ?? 24 * 60);
      if (byTime != 0) return byTime;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });

/// The open occurrences of every active rule whose effective date lies in
/// [from]..[to] (both included), in list order. The Schedule screen (S-20)
/// asks for the next 30 days with this; it is the same projector call and
/// ordering the Tasks lists use, so the two can never disagree.
List<OccurrenceItem> occurrencesBetween({
  required List<RecurrenceSeries> series,
  required LocalDate from,
  required LocalDate to,
  required LocalDate today,
}) {
  final items = <OccurrenceItem>[];
  for (final s in series) {
    if (s.entry.isPaused) continue;
    for (final p in OccurrenceProjector.project(
      binding: s.binding,
      template: s.snapshot,
      from: from,
      to: to,
      overrides: s.overrides,
      today: today,
      openOnly: true,
    )) {
      items.add(_itemOf(s, p));
    }
  }
  _sortItems(items);
  return items;
}

/// Scheduled dates of [s]'s occurrences that are still open and landed before
/// the look-back window (and no earlier than [occurrenceCountFloorDays]).
/// Cheap by construction: untouched dates come from one `between` call and only
/// the overrides are inspected individually.
List<LocalDate> olderOpenDates(RecurrenceSeries s, LocalDate today) {
  if (s.entry.isPaused) return const [];
  final rule = s.entry.rule;
  final ceil = today.addDays(-occurrenceLookBackDays - 1);
  final floor = today.addDays(-occurrenceCountFloorDays);
  final byDate = {
    for (final o in s.overrides)
      if (rule.includes(o.scheduledDate)) o.scheduledDate: o,
  };
  final out = <LocalDate>[];
  for (final d in rule.between(floor, ceil)) {
    final o = byDate[d];
    if (o == null) {
      out.add(d);
    } else if (o.status.isOpen &&
        o.effectiveDate >= floor &&
        o.effectiveDate <= ceil) {
      out.add(d);
    }
  }
  // Rescheduled from a date outside the scanned range into it.
  for (final o in byDate.values) {
    final d = o.scheduledDate;
    if (d >= floor && d <= ceil) continue;
    if (o.status.isOpen &&
        o.effectiveDate >= floor &&
        o.effectiveDate <= ceil) {
      out.add(d);
    }
  }
  out.sort();
  return out;
}

/// The next open occurrence of [s] landing on or after [today], or null when
/// the rule is paused or has no more. Looks 90 days ahead first (the common
/// case, cheap), then two years.
OccurrenceItem? nextOccurrence(RecurrenceSeries s, LocalDate today) {
  if (s.entry.isPaused) return null;
  for (final (from, to) in [
    (today, today.addDays(90)),
    (today.addDays(91), today.addDays(800)),
  ]) {
    for (final p in OccurrenceProjector.project(
      binding: s.binding,
      template: s.snapshot,
      from: from,
      to: to,
      overrides: s.overrides,
      today: today,
      openOnly: true,
    )) {
      return _itemOf(s, p);
    }
  }
  return null;
}

OccurrenceItem _itemOf(RecurrenceSeries s, ProjectedOccurrence p) =>
    OccurrenceItem(
      ruleId: s.entry.id,
      taskId: s.entry.taskId,
      title: p.title,
      scheduledDate: p.scheduledDate,
      effectiveDate: p.effectiveDate,
      status: p.status,
      priority: p.occurrence.priority,
      notes: p.occurrence.notes,
      hasOverride: s.overrides.any((o) => o.scheduledDate == p.scheduledDate),
      rule: s.entry.rule,
      templatePriority: s.template.priority,
      projectId: s.template.projectId,
      dueTimeMinute: p.dueTimeMinute,
      estimateMinutes: p.estimateMinutes,
    );

/// The occurrences inside the collapsed overdue row, one by one, so each can
/// be completed or skipped on its own ("Show each one"). Bounded by the same
/// [occurrenceCountFloorDays] window the count uses; oldest first.
List<OccurrenceItem> olderOccurrenceItems({
  required List<RecurrenceSeries> series,
  required OlderOverdue older,
  required LocalDate today,
}) {
  final items = <OccurrenceItem>[];
  final floor = today.addDays(-occurrenceCountFloorDays);
  final ceil = today.addDays(-occurrenceLookBackDays - 1);
  for (final s in series) {
    final wanted = older.datesByRule[s.entry.id]?.toSet();
    if (wanted == null || wanted.isEmpty) continue;
    for (final p in OccurrenceProjector.project(
      binding: s.binding,
      template: s.snapshot,
      from: floor,
      to: ceil,
      overrides: s.overrides,
      today: today,
      openOnly: true,
    )) {
      if (wanted.contains(p.scheduledDate)) items.add(_itemOf(s, p));
    }
  }
  items.sort((a, b) => a.effectiveDate.compareTo(b.effectiveDate));
  return items;
}
