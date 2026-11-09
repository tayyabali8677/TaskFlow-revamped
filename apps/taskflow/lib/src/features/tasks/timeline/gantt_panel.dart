/// The Gantt with its toolbar and its states, shared by the Timeline mode of
/// the Tasks screen and the roadmap (S-33).
///
/// The caller supplies the tasks (so each caller decides loading and error for
/// them). Everything else is read here, each section on its own: if the
/// dependency arrows fail to load the bars still draw, and the arrows say so.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/canvas_providers.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart';
import '../../areas/areas_providers.dart';
import '../../projects/projects_providers.dart';
import '../../../di/providers.dart' show todayProvider;
import '../form/form_labels.dart';
import 'gantt_actions.dart';
import 'gantt_chart.dart';
import 'gantt_model.dart';
import 'gantt_prefs.dart';

class GanttPanel extends ConsumerStatefulWidget {
  const GanttPanel({
    required this.tasks,
    this.roadmap = false,
    this.emptyChild,
    super.key,
  });

  final List<TaskRow> tasks;

  /// The roadmap groups by project or area; the Timeline mode is flat.
  final bool roadmap;

  /// Shown instead of the chart when no task has a date.
  final Widget? emptyChild;

  @override
  ConsumerState<GanttPanel> createState() => _GanttPanelState();
}

class _GanttPanelState extends ConsumerState<GanttPanel> {
  late final GanttActions _actions = GanttActions(() => context, ref);
  GanttModel _model = GanttModel.empty;

  String _bucketLabel(TimeBucket b, {required bool heading}) {
    final locale = Localizations.localeOf(context).toString();
    DateTime dt(LocalDate d) => DateTime(d.year, d.month, d.day);
    switch (b.unit) {
      case TimeUnit.day:
        return heading
            ? DateFormat.yMMMEd(locale).format(dt(b.start))
            : DateFormat.d(locale).format(dt(b.start));
      case TimeUnit.week:
        return DateFormat.MMMd(locale).format(dt(b.start));
      case TimeUnit.month:
        return heading
            ? DateFormat.yMMMM(locale).format(dt(b.start))
            : DateFormat.MMM(locale).format(dt(b.start));
      case TimeUnit.quarter:
        return context.l10n.ganttQuarter((b.start.month - 1) ~/ 3 + 1);
      case TimeUnit.year:
        return DateFormat.y(locale).format(dt(b.start));
    }
  }

  Future<bool> _reschedule(GanttBar bar, TimelineSpan next) {
    final spans = {
      for (final e in _model.bars.entries) e.key: e.value.span,
    };
    final conflicts = conflictsAfterReschedule(
      taskId: bar.id,
      next: next,
      arcs: _model.arcs,
      spans: spans,
    );
    final names = [
      for (final k in conflicts)
        _model.bars[k.blockerId == bar.id ? k.blockedId : k.blockerId]!.title,
    ];
    return _actions.reschedule(bar, next, conflicts: names);
  }

  Future<void> _sheet(GanttBar bar) async {
    final l10n = context.l10n;
    final today = ref.read(todayProvider);
    final result = await showTfSheet<TimelineSpan>(
      context,
      title: l10n.ganttRescheduleTitle(bar.title),
      dismissLabel: l10n.commonClose,
      builder: (ctx) => _RescheduleForm(bar: bar, today: today),
    );
    if (result != null && mounted) await _reschedule(bar, result);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final prefs = ref.watch(ganttPrefsProvider).value ?? const GanttPrefs();
    final today = ref.watch(todayProvider);
    final projects = ref.watch(projectsAllProvider).value ?? const [];
    final areas = ref.watch(areasAllProvider).value ?? const [];
    final edges = ref.watch(blockedByEdgesProvider);
    final fractions = ref
            .watch(subtaskFractionsProvider(
              taskIdsKey([for (final t in widget.tasks) t.id]),
            ))
            .value ??
        {};
    final names = {
      for (final p in projects) 'p:${p.id}': p.name,
      for (final a in areas) 'a:${a.id}': a.name,
    };
    final grouping = widget.roadmap ? prefs.grouping : GanttGrouping.none;
    _model = buildGanttModel(
      tasks: widget.tasks,
      blockedBy: edges.value ?? const [],
      progress: fractions,
      grouping: grouping,
      collapsed: prefs.collapsed,
      areaOfProject: {for (final p in projects) p.id: p.areaId},
      labelOf: (k) => names[k] ?? k,
      unassignedLabel: grouping == GanttGrouping.area
          ? l10n.ganttNoArea
          : l10n.ganttNoProject,
      withCriticalPath: prefs.critical,
    );
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 600;

    final toolbar = Wrap(
      spacing: TfSpacing.s3,
      runSpacing: TfSpacing.s2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Builder(
          builder: (ctx) => TfButton.secondary(
            key: const ValueKey('gantt-scale'),
            label: l10n.ganttScaleButton(_scaleName(l10n, prefs.scale)),
            onPressed: () => showTfMenu(
              ctx,
              semanticLabel: l10n.ganttScaleLabel,
              entries: [
                for (final s in TimelineScale.values)
                  TfMenuItem(
                    label: _scaleName(l10n, s),
                    checked: s == prefs.scale,
                    onSelected: () =>
                        ref.read(ganttPrefsProvider.notifier).setScale(s),
                  ),
              ],
            ),
          ),
        ),
        if (widget.roadmap)
          Builder(
            builder: (ctx) => TfButton.secondary(
              key: const ValueKey('gantt-group'),
              label: l10n.ganttGroupButton(_groupName(l10n, prefs.grouping)),
              onPressed: () => showTfMenu(
                ctx,
                semanticLabel: l10n.ganttGroupBy,
                entries: [
                  for (final g in GanttGrouping.values)
                    TfMenuItem(
                      label: _groupName(l10n, g),
                      checked: g == prefs.grouping,
                      onSelected: () =>
                          ref.read(ganttPrefsProvider.notifier).setGrouping(g),
                    ),
                ],
              ),
            ),
          ),
        TfButton.tertiary(
          key: const ValueKey('gantt-deps-link'),
          label: l10n.ganttOpenDependencies,
          onPressed: () => const DependenciesRoute().go(context),
        ),
        SizedBox(
          width: compact ? double.infinity : 220,
          child: TfToggle(
            key: const ValueKey('gantt-critical'),
            value: prefs.critical,
            label: l10n.ganttCriticalPath,
            onChanged: (v) =>
                ref.read(ganttPrefsProvider.notifier).setCritical(v),
          ),
        ),
      ],
    );

    final notes = <Widget>[
      if (edges.hasError)
        Text(
          l10n.ganttArrowsFailed,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      if (_model.cyclic.isNotEmpty)
        Text(
          l10n.ganttCycleNote(_model.cyclic.length),
          style: Theme.of(context).textTheme.bodySmall,
        ),
    ];

    final header = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        toolbar,
        const SizedBox(height: TfSpacing.s3),
        Text(
          l10n.ganttLegend,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        for (final n in notes) ...[const SizedBox(height: TfSpacing.s2), n],
        const SizedBox(height: TfSpacing.s3),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The controls never take more than half the height; they scroll
          // when text is large, so the chart always keeps room.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: box.hasBoundedHeight ? box.maxHeight * 0.5 : 400,
            ),
            child: SingleChildScrollView(child: header),
          ),
          Expanded(
            child: _model.barCount == 0
                ? Center(
                    child: SingleChildScrollView(
                      child: widget.emptyChild ??
                          TfEmptyState.unavailable(
                            title: l10n.ganttEmptyTitle,
                            message: l10n.ganttEmptyMessage,
                          ),
                    ),
                  )
                : Semantics(
                    container: true,
                    label:
                        widget.roadmap ? l10n.ganttTitle : l10n.ganttViewName,
                    value: l10n.ganttSummary(_model.barCount),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                            color: TfColorSet.of(context).borderDivider),
                        borderRadius: BorderRadius.circular(TfRadius.md),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(TfRadius.md),
                        child: GanttChart(
                          model: _model,
                          scale: prefs.scale,
                          today: today,
                          compact: compact,
                          bucketLabel: _bucketLabel,
                          onOpen: (id) => TaskDetailRoute(id).push(context),
                          onReschedule: _reschedule,
                          onLabelTap: _sheet,
                          onToggleGroup: (k) => ref
                              .read(ganttPrefsProvider.notifier)
                              .toggleGroup(k),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  String _scaleName(AppLocalizations l10n, TimelineScale s) => switch (s) {
        TimelineScale.day => l10n.ganttScaleDay,
        TimelineScale.week => l10n.ganttScaleWeek,
        TimelineScale.month => l10n.ganttScaleMonth,
        TimelineScale.quarter => l10n.ganttScaleQuarter,
      };

  String _groupName(AppLocalizations l10n, GanttGrouping g) => switch (g) {
        GanttGrouping.none => l10n.ganttGroupNone,
        GanttGrouping.project => l10n.ganttGroupProject,
        GanttGrouping.area => l10n.ganttGroupArea,
      };
}

/// Two date fields, for moving a bar without dragging it.
class _RescheduleForm extends StatefulWidget {
  const _RescheduleForm({required this.bar, required this.today});

  final GanttBar bar;
  final LocalDate today;

  @override
  State<_RescheduleForm> createState() => _RescheduleFormState();
}

class _RescheduleFormState extends State<_RescheduleForm> {
  late LocalDate _start = widget.bar.span.start;
  late LocalDate _end = widget.bar.span.end;

  bool get _single => !widget.bar.span.resizable;
  bool get _valid => !_end.isBefore(_start);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    Widget field(
      String label,
      LocalDate value,
      void Function(LocalDate) set,
      String key,
    ) =>
        TfFormField(
          label: label,
          reserveErrorSpace: false,
          child: TfDateField(
            key: ValueKey(key),
            value: toTfDate(value),
            displayText: dateText(context, value),
            semanticLabel: label,
            labels: datePickerLabels(context),
            today: tfToday(widget.today),
            onChanged: (d) {
              final v = fromTfDate(d);
              if (v != null) setState(() => set(v));
            },
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_single)
            field(l10n.ganttFieldDate, _start, (v) {
              final days = _start.daysUntil(_end);
              _start = v;
              _end = v.addDays(days);
            }, 'gantt-field-date')
          else ...[
            field(l10n.ganttFieldStart, _start, (v) => _start = v,
                'gantt-field-start'),
            const SizedBox(height: TfSpacing.s4),
            field(l10n.ganttFieldDue, _end, (v) => _end = v, 'gantt-field-due'),
          ],
          if (!_valid) ...[
            const SizedBox(height: TfSpacing.s3),
            Text(
              l10n.ganttRangeError,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: TfColorSet.of(context).dangerText,
                  ),
            ),
          ],
          const SizedBox(height: TfSpacing.s5),
          Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            alignment: WrapAlignment.end,
            children: [
              TfButton.tertiary(
                key: const ValueKey('gantt-open-task'),
                label: l10n.ganttOpenTask,
                onPressed: () {
                  Navigator.of(context).pop();
                  TaskDetailRoute(widget.bar.id).push(context);
                },
              ),
              TfButton.primary(
                key: const ValueKey('gantt-save'),
                label: l10n.ganttSave,
                disabledReason: _valid ? null : l10n.ganttRangeError,
                onPressed: _valid
                    ? () => Navigator.of(context).pop(
                          TimelineSpan(_start, _end, widget.bar.span.source),
                        )
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
