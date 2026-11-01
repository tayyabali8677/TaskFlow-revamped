/// The pickers the list and the bulk bar share: due date, project, tag and
/// priority, each anchored to the control that opened it (a popover on desktop,
/// a sheet on Android).
library;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';

TfDate tfDateOf(LocalDate d) => TfDate(d.year, d.month, d.day);
LocalDate localDateOf(TfDate d) => LocalDate(d.year, d.month, d.day);

String priorityName(AppLocalizations l10n, Priority p) => switch (p) {
      Priority.veryHigh => l10n.priorityVeryHigh,
      Priority.high => l10n.priorityHigh,
      Priority.medium => l10n.priorityMedium,
      Priority.low => l10n.priorityLow,
      Priority.veryLow => l10n.priorityVeryLow,
    };

TfPriorityLevel priorityLevel(Priority p) => switch (p) {
      Priority.veryHigh => TfPriorityLevel.veryHigh,
      Priority.high => TfPriorityLevel.high,
      Priority.medium => TfPriorityLevel.medium,
      Priority.low => TfPriorityLevel.low,
      Priority.veryLow => TfPriorityLevel.veryLow,
    };

String statusName(AppLocalizations l10n, TaskStatus s) => switch (s) {
      TaskStatus.completed => l10n.tasklistStatusCompleted,
      TaskStatus.inProgress => l10n.tasklistStatusInProgress,
      TaskStatus.pending => l10n.tasklistStatusPending,
      TaskStatus.notStarted => l10n.tasklistStatusNotStarted,
      TaskStatus.onHold => l10n.tasklistStatusOnHold,
      TaskStatus.cancelled => l10n.tasklistStatusCancelled,
    };

TfEntityPickerLabels _labels(
  BuildContext context, {
  required String pickerLabel,
  String? clearLabel,
}) {
  final l10n = context.l10n;
  return TfEntityPickerLabels(
    searchHint: l10n.tasklistPickerSearch,
    searchLabel: l10n.tasklistPickerSearchLabel,
    noResults: l10n.tasklistPickerNoResults,
    emptyOptions: l10n.tasklistPickerEmpty,
    pickerLabel: pickerLabel,
    closeLabel: l10n.commonClose,
    loadingLabel: l10n.commonLoading,
    doneLabel: l10n.tasklistPickerDone,
    clearLabel: clearLabel,
  );
}

TfDatePickerLabels datePickerLabels(BuildContext context) {
  final l10n = context.l10n;
  final locale = Localizations.localeOf(context).toString();
  DateTime dt(TfDate d) => DateTime(d.year, d.month, d.day);
  return TfDatePickerLabels(
    weekdayNames: [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale).format(DateTime(2024, 1, 1 + i)),
    ],
    monthTitle: (d) => DateFormat.yMMMM(locale).format(dt(d)),
    dayName: (d) => DateFormat.yMMMMEEEEd(locale).format(dt(d)),
    previousMonth: l10n.tasklistDatePrevMonth,
    nextMonth: l10n.tasklistDateNextMonth,
    todayLabel: l10n.tasklistDateToday,
    tomorrowLabel: l10n.tasklistDateTomorrow,
    nextWeekLabel: l10n.tasklistDateNextWeek,
    weekendLabel: l10n.tasklistDateWeekend,
    clearLabel: l10n.tasklistDateNone,
    hasContentLabel: l10n.tasklistDateHasTasks,
    todayMarker: l10n.tasklistDateTodayMarker,
    pickerLabel: l10n.tasklistDatePickerLabel,
    closeLabel: l10n.commonClose,
  );
}

/// `null` result: cancelled. `(date: null)`: "No date".
Future<({LocalDate? date})?> pickDueDate(
  BuildContext anchor, {
  required LocalDate today,
  LocalDate? current,
}) {
  final labels = datePickerLabels(anchor);
  return showTfAdaptivePicker<({LocalDate? date})>(
    anchor,
    semanticLabel: labels.pickerLabel,
    closeLabel: labels.closeLabel,
    title: labels.pickerLabel,
    popoverWidth: 340,
    builder: (ctx, close) => TfDatePickerPanel(
      labels: labels,
      today: tfDateOf(today),
      selected: current == null ? null : tfDateOf(current),
      onPicked: (d) => close((date: d == null ? null : localDateOf(d))),
    ),
  );
}

Future<({String? id})?> pickProject(
  BuildContext anchor, {
  required List<ProjectRow> projects,
  String? current,
  bool allowNone = true,
}) {
  final l10n = anchor.l10n;
  final labels = _labels(
    anchor,
    pickerLabel: l10n.tasklistPickProjectLabel,
    clearLabel: allowNone ? l10n.tasklistNoProject : null,
  );
  return showTfAdaptivePicker<({String? id})>(
    anchor,
    semanticLabel: labels.pickerLabel,
    closeLabel: l10n.commonClose,
    title: labels.pickerLabel,
    builder: (ctx, close) => TfEntityPickerPanel<String>(
      options: [
        for (final p in projects)
          TfEntityOption(
            value: p.id,
            label: p.name,
            color: TfPaletteColour.fromKey(p.colour)?.color,
          ),
      ],
      selected: [if (current != null) current],
      labels: labels,
      onChanged: (v) => close((id: v.isEmpty ? null : v.first)),
    ),
  );
}

Future<String?> pickTag(
  BuildContext anchor, {
  required List<TagRow> tags,
  String? current,
  String? title,
}) async {
  final l10n = anchor.l10n;
  final labels = _labels(anchor, pickerLabel: title ?? l10n.tasklistPickTag);
  final result = await showTfAdaptivePicker<({String id})>(
    anchor,
    semanticLabel: labels.pickerLabel,
    closeLabel: l10n.commonClose,
    title: labels.pickerLabel,
    builder: (ctx, close) => TfEntityPickerPanel<String>(
      options: [
        for (final t in tags)
          TfEntityOption(
            value: t.id,
            label: t.name,
            color: TfPaletteColour.fromKey(t.colour)?.color,
          ),
      ],
      selected: [if (current != null) current],
      labels: labels,
      onChanged: (v) {
        if (v.isNotEmpty) close((id: v.first));
      },
    ),
  );
  return result?.id;
}

/// A clear choice: null is cancel, an empty set is "none".
Future<({Set<Priority> values})?> pickPriorities(
  BuildContext anchor, {
  required Set<Priority> current,
  bool multiple = true,
}) {
  final l10n = anchor.l10n;
  final labels = _labels(anchor, pickerLabel: l10n.tasklistPickPriority);
  return showTfAdaptivePicker<({Set<Priority> values})>(
    anchor,
    semanticLabel: labels.pickerLabel,
    closeLabel: l10n.commonClose,
    title: labels.pickerLabel,
    builder: (ctx, close) => _PriorityPanel(
      labels: labels,
      current: current,
      multiple: multiple,
      l10n: l10n,
      close: close,
    ),
  );
}

class _PriorityPanel extends StatefulWidget {
  const _PriorityPanel({
    required this.labels,
    required this.current,
    required this.multiple,
    required this.l10n,
    required this.close,
  });

  final TfEntityPickerLabels labels;
  final Set<Priority> current;
  final bool multiple;
  final AppLocalizations l10n;
  final TfPickerClose<({Set<Priority> values})> close;

  @override
  State<_PriorityPanel> createState() => _PriorityPanelState();
}

class _PriorityPanelState extends State<_PriorityPanel> {
  late Set<Priority> _chosen = {...widget.current};

  @override
  Widget build(BuildContext context) => TfEntityPickerPanel<Priority>(
        searchable: false,
        multiple: widget.multiple,
        options: [
          for (final p in Priority.values)
            TfEntityOption.priority(
              p,
              priorityLevel(p),
              priorityName(widget.l10n, p),
            ),
        ],
        selected: _chosen.toList(),
        labels: widget.labels,
        onChanged: (v) {
          if (widget.multiple) {
            _chosen = v.toSet();
          } else if (v.isNotEmpty) {
            widget.close((values: {v.first}));
          }
        },
        onDone: () => widget.close((values: _chosen)),
      );
}

/// Open statuses, for the filter.
Future<({Set<TaskStatus> values})?> pickStatuses(
  BuildContext anchor, {
  required Set<TaskStatus> current,
}) {
  final l10n = anchor.l10n;
  final labels = _labels(anchor, pickerLabel: l10n.tasklistPickStatus);
  var chosen = {...current};
  return showTfAdaptivePicker<({Set<TaskStatus> values})>(
    anchor,
    semanticLabel: labels.pickerLabel,
    closeLabel: l10n.commonClose,
    title: labels.pickerLabel,
    builder: (ctx, close) => TfEntityPickerPanel<TaskStatus>(
      searchable: false,
      multiple: true,
      options: [
        for (final s in const [
          TaskStatus.notStarted,
          TaskStatus.inProgress,
          TaskStatus.pending,
          TaskStatus.onHold,
        ])
          TfEntityOption(value: s, label: statusName(l10n, s)),
      ],
      selected: chosen.toList(),
      labels: labels,
      onChanged: (v) => chosen = v.toSet(),
      onDone: () => close((values: chosen)),
    ),
  );
}
