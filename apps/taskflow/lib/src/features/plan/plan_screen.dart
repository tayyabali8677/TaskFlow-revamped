/// The daily plan (S-06): one day as a time grid with the energy zones behind
/// it, the tasks still without a time beside it (a sheet on Android), and how
/// full the day is.
///
/// Building the day:
///  * drag a candidate onto the grid (pointer), or select it and then pick a
///    time slot (touch and keyboard; every half hour becomes a button);
///  * drag a block to move it, drag its lower edge to resize it (that edits
///    the estimate), or open it to type a time and length or to send it back
///    to the list.
/// Every change is a guarded write (see `schedule_actions.dart`): the grid
/// only moves a block when the data does, so a failed write leaves it where
/// it was and says so.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../calendar/block_dialogs.dart';
import '../calendar/calendar_grid.dart';
import '../calendar/calendar_labels.dart';
import '../calendar/calendar_model.dart';
import '../calendar/calendar_providers.dart';
import '../calendar/schedule_actions.dart';
import '../recurrence/occurrence_providers.dart';
import '../tasks/task_pickers.dart' show pickDueDate;
import 'capacity_summary.dart';
import 'energy_labels.dart';
import 'energy_providers.dart';
import 'plan_model.dart';
import 'plan_providers.dart';
import 'unscheduled_list.dart';

/// Window width from which the candidates sit beside the grid.
const double planSideColumnFrom = 900;
const double _sideColumnWidth = 420;

class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key, this.link});

  /// A deep link's day; null (or empty) keeps the day last planned.
  final PlanRoute? link;

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  final ScrollController _scroll = ScrollController();
  Timer? _tick;
  PlanTab _tab = PlanTab.all;

  /// The candidate chosen for placing; the grid then offers its slots.
  TaskRow? _placing;

  Map<String, CalendarItem> _byId = const {};
  ({int start, int end}) _range =
      (start: planDefaultStart, end: planDefaultEnd);

  @override
  void didUpdateWidget(PlanScreen old) {
    super.didUpdateWidget(old);
    if (old.link != widget.link) _applyLink();
  }

  /// Moves the planned day to the link's, after the frame: a provider may not
  /// change while the tree builds.
  void _applyLink() {
    final date = widget.link?.date;
    if (date == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(planDateProvider.notifier).goTo(date);
    });
  }

  @override
  void initState() {
    super.initState();
    _applyLink();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  LocalDate get _date => ref.read(planDateProvider);

  // ---- writes -----------------------------------------------------------

  Future<void> _place(TaskRow task, int minute) async {
    setState(() => _placing = null);
    await ScheduleActions(context, ref).schedule(
      task.id,
      title: task.title,
      date: _date,
      startMinute: minute,
      estimateMinutes: task.estimateMinutes,
    );
  }

  void _moved(String id, int dayIndex, int start) {
    final item = _byId[id];
    if (item == null || !item.editable) return;
    unawaited(
      ScheduleActions(context, ref).move(
        item.taskId!,
        title: item.title,
        date: _date,
        startMinute: start,
      ),
    );
  }

  void _resized(String id, int endMinute) {
    final item = _byId[id];
    if (item == null || !item.editable) return;
    final minutes = endMinute - item.startMinute!;
    if (minutes < 1) return;
    unawaited(
      ScheduleActions(context, ref).resize(
        item.taskId!,
        title: item.title,
        estimateMinutes: minutes,
      ),
    );
  }

  void _openTask(String? id) {
    if (id != null) TaskDetailRoute(id).go(context);
  }

  Future<void> _blockTapped(String id) async {
    final item = _byId[id];
    if (item == null) return;
    if (!item.editable) return _openTask(item.taskId);
    final edit = await showBlockEditor(
      context,
      item,
      unscheduleLabel: context.l10n.planBackToList,
    );
    if (edit == null || !mounted) return;
    final actions = ScheduleActions(context, ref);
    final taskId = item.taskId!;
    switch (edit) {
      case BlockEditSave(:final startMinute, :final minutes):
        await actions.update(
          taskId,
          title: item.title,
          startMinute: startMinute,
          estimateMinutes: minutes,
        );
      case BlockEditOpen():
        _openTask(taskId);
      case BlockEditComplete(:final completed):
        await actions.setCompleted(
          taskId,
          title: item.title,
          completed: completed,
        );
      case BlockEditUnschedule():
        // Back to the list: the day stays, the time goes.
        await actions.unschedule(taskId, title: item.title, keepDate: true);
    }
  }

  // ---- dropping from the list -------------------------------------------

  /// Pixels per minute of the grid: 56 per hour, or what the text size needs.
  double get _ppm {
    final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return math.max(56.0, 32 * scale) / 60;
  }

  void _dropped(TaskRow task, Offset global) {
    final position = _scroll.hasClients ? _scroll.position : null;
    final box = position?.context.storageContext.findRenderObject();
    if (position == null || box is! RenderBox || !box.attached) return;
    final local = box.globalToLocal(global);
    final minute = dropMinute(
      viewportDy: local.dy,
      scrollOffset: position.pixels,
      pixelsPerMinute: _ppm,
      rangeStart: _range.start,
      rangeEnd: _range.end,
      length: task.estimateMinutes ?? defaultBlockMinutes,
    );
    unawaited(_place(task, minute));
  }

  // ---- navigation ---------------------------------------------------------

  void _jumpToNow() {
    final now = ref.read(clockProvider)();
    final minute = now.hour * 60 + now.minute;
    if (!_scroll.hasClients) return;
    final offset = (minute - 60 - _range.start) * _ppm;
    final target = offset.clamp(0.0, _scroll.position.maxScrollExtent);
    // Reduced motion (a11y audit): jump instead of gliding.
    if (TfMotion.of(context).reduced) {
      _scroll.jumpTo(target.toDouble());
      return;
    }
    _scroll.animateTo(
      target.toDouble(),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
  }

  Future<void> _pickDay(BuildContext anchor) async {
    final picked = await pickDueDate(
      anchor,
      today: ref.read(todayProvider),
      current: _date,
    );
    final date = picked?.date;
    if (date != null) ref.read(planDateProvider.notifier).goTo(date);
  }

  Future<void> _openCandidates() async {
    final picked = await showTfSheet<TaskRow>(
      context,
      title: context.l10n.planUnscheduledTitle,
      dismissLabel: context.l10n.commonClose,
      handleLabel: context.l10n.planSheetHandle,
      snapSizes: const [0.5, 0.9],
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final rows =
              ref.watch(unscheduledProvider(ref.watch(planDateProvider)));
          return SingleChildScrollView(
            padding: const EdgeInsets.all(TfSpacing.s5),
            child: StatefulBuilder(
              builder: (ctx, setSheet) => UnscheduledList(
                rows: rows.value ?? const [],
                tab: _tab,
                onTab: (t) {
                  setState(() => _tab = t);
                  setSheet(() {});
                },
                onPlace: (task) => Navigator.of(ctx).pop(task),
              ),
            ),
          );
        },
      ),
    );
    if (picked != null && mounted) setState(() => _placing = picked);
  }

  // ---- build --------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final date = ref.watch(planDateProvider);
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider)();
    final nowMinute = now.hour * 60 + now.minute;
    final touch = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;

    final window = (from: date, to: date);
    final items = ref.watch(calendarItemsProvider(window));
    final zones = ref.watch(energyProfileProvider).value ?? const [];
    final candidates = ref.watch(unscheduledProvider(date));
    final colours =
        ref.watch(projectColourKeysProvider).value ?? const <String, String?>{};

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth - 2 * gutter >= planSideColumnFrom;
        final bodyHeight = box.maxHeight * 0.55;

        Widget body;
        if (items.hasError && !items.hasValue) {
          body = Center(
            child: TfErrorState.component(
              title: l10n.planLoadErrorTitle,
              message: l10n.planLoadError,
              retryLabel: l10n.calRetry,
              onRetry: () {
                ref
                  ..invalidate(calendarTasksProvider(window))
                  ..invalidate(calendarFocusProvider(window))
                  ..invalidate(recurrenceSeriesProvider)
                  ..invalidate(unscheduledProvider(date));
              },
            ),
          );
        } else {
          final loading = !items.hasValue;
          final dayItems =
              groupByDay(items.value ?? const <CalendarItem>[])[date] ??
                  const <CalendarItem>[];
          // The plan draws what has a time. A task that only has a day is in
          // the list beside it, not in an all-day row.
          final all = [
            for (final i in dayItems)
              if (i.isTimed) i,
          ];
          _byId = {for (final i in all) i.id: i};
          _range = planRange(all);
          final capacity = planCapacity(all, zones);
          // Narrow: the page scrolls and the grid keeps a height it can be used
          // at, whatever the text size makes of the hint above it.
          final gridHeight = wide ? null : math.max(360.0, bodyHeight - 112);
          final plan = _grid(
            context,
            gridHeight: gridHeight,
            date: date,
            today: today,
            nowMinute: nowMinute,
            items: all,
            zones: zones,
            colours: colours,
            loading: loading,
            empty: !loading && all.isEmpty,
            touch: touch,
          );
          final rows = candidates.value ?? const <TaskRow>[];
          if (wide) {
            body = Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: plan),
                const SizedBox(width: TfSpacing.s6),
                SizedBox(
                  width: _sideColumnWidth,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CapacitySummary(capacity: capacity),
                        const SizedBox(height: TfSpacing.s6),
                        _candidates(rows, candidates),
                      ],
                    ),
                  ),
                ),
              ],
            );
          } else {
            // One scroll for the page: at large text the capacity and the
            // grid together are taller than the screen.
            body = SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Narrow windows keep the list behind a button and say the
                  // capacity in one line, then give the grid the screen; the
                  // full summary is under it. A day that is over-committed
                  // says so before the grid, not under it.
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: TfSpacing.s4,
                    runSpacing: TfSpacing.s2,
                    children: [
                      TfButton.primary(
                        label: l10n.planOpenCandidates(rows.length),
                        onPressed: _openCandidates,
                      ),
                      Text(
                        l10n.planCapacityLine(
                          durationText(l10n, capacity.scheduledMinutes),
                          durationText(l10n, capacity.availableMinutes),
                        ),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  if (capacity.isOverCommitted) ...[
                    const SizedBox(height: TfSpacing.s3),
                    TfBanner(
                      kind: TfBannerKind.warning,
                      message: l10n.planOverCommittedTitle,
                    ),
                  ],
                  const SizedBox(height: TfSpacing.s4),
                  plan,
                  const SizedBox(height: TfSpacing.s5),
                  CapacitySummary(capacity: capacity),
                  const SizedBox(height: TfSpacing.s3),
                ],
              ),
            );
          }
        }

        return Padding(
          key: const ValueKey('plan-screen'),
          padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight * 0.45),
                child: SingleChildScrollView(
                  child: _Header(onPickDay: _pickDay, onNow: _jumpToNow),
                ),
              ),
              const SizedBox(height: TfSpacing.s4),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }

  Widget _candidates(List<TaskRow> rows, AsyncValue<List<TaskRow>> async) {
    final l10n = context.l10n;
    if (async.hasError && !async.hasValue) {
      return TfErrorState.component(
        title: l10n.planLoadErrorTitle,
        message: l10n.planLoadError,
        retryLabel: l10n.calRetry,
        onRetry: () => ref.invalidate(unscheduledProvider(_date)),
      );
    }
    if (!async.hasValue) {
      return TfSkeletonList(semanticLabel: l10n.commonLoading, rows: 4);
    }
    return UnscheduledList(
      rows: rows,
      tab: _tab,
      onTab: (t) => setState(() => _tab = t),
      onPlace: (task) => setState(() => _placing = task),
      placingId: _placing?.id,
    );
  }

  Widget _grid(
    BuildContext context, {
    required double? gridHeight,
    required LocalDate date,
    required LocalDate today,
    required int nowMinute,
    required List<CalendarItem> items,
    required List<EnergyZone> zones,
    required Map<String, String?> colours,
    required bool loading,
    required bool empty,
    required bool touch,
  }) {
    final l10n = context.l10n;
    final placing = _placing;
    final day = gridDay(
      context,
      date: date,
      items: items,
      colourKeys: colours,
      today: today,
      nowMinute: nowMinute,
      rangeStart: _range.start,
      rangeEnd: _range.end,
      zones: gridZones(
        context,
        zones,
        nowMinute: date == today ? nowMinute : null,
      ),
      showTotals: false,
    );
    final grid = DragTarget<TaskRow>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (d) => _dropped(d.data, d.offset),
      builder: (context, _, __) => TfTimeGrid(
        key: const ValueKey('plan-grid'),
        days: [day],
        labels: timeGridLabels(context, days: [date]),
        startMinute: _range.start,
        endMinute: _range.end,
        scrollController: _scroll,
        placeMode: placing != null,
        initialScrollMinute:
            date == today ? math.max(_range.start, nowMinute - 60) : null,
        onSlotTap:
            placing == null ? null : (_, minute) => _place(placing, minute),
        onBlockTap: _blockTapped,
        onAllDayTap: (id) => _openTask(_byId[id]?.taskId),
        onBlockMoved: _moved,
        onBlockResized: _resized,
      ),
    );
    return Column(
      mainAxisSize: gridHeight == null ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (loading)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s2),
            child: TfProgressBar(semanticLabel: l10n.commonLoading),
          ),
        if (placing != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: TfBanner(
              message: l10n.planPlacing(placing.title),
              actionLabel: l10n.planPlacingCancel,
              onAction: () => setState(() => _placing = null),
            ),
          )
        else if (empty)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: Text(
              touch ? l10n.planEmptyTouch : l10n.planEmptyPointer,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
          ),
        if (gridHeight == null)
          Expanded(child: grid)
        else
          SizedBox(height: gridHeight, child: grid),
      ],
    );
  }
}

/// Title, day navigation, "Now" and the way to the energy zones.
class _Header extends ConsumerWidget {
  const _Header({required this.onPickDay, required this.onNow});

  final Future<void> Function(BuildContext anchor) onPickDay;
  final VoidCallback onNow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final date = ref.watch(planDateProvider);
    final today = ref.watch(todayProvider);
    final notifier = ref.read(planDateProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(l10n.planTitle, style: theme.textTheme.headlineLarge),
        ),
        Text(
          l10n.calDayTitle(dateTimeOf(date)),
          style: theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
        ),
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: TfSpacing.s2,
          runSpacing: TfSpacing.s2,
          children: [
            TfIconButton(
              icon: TfIcons.previous,
              semanticLabel: l10n.calPreviousDay,
              onPressed: () => notifier.goTo(date.addDays(-1)),
            ),
            Builder(
              builder: (anchor) => TfButton.secondary(
                label: l10n.planPickDay,
                onPressed: () => onPickDay(anchor),
              ),
            ),
            TfIconButton(
              icon: TfIcons.next,
              semanticLabel: l10n.calNextDay,
              onPressed: () => notifier.goTo(date.addDays(1)),
            ),
            TfButton.secondary(
              label: l10n.calToday,
              onPressed: () => notifier.goTo(today),
            ),
            TfButton.secondary(label: l10n.planNow, onPressed: onNow),
            TfButton.tertiary(
              label: l10n.planEnergyLink,
              onPressed: () => const EnergyZonesRoute().go(context),
            ),
          ],
        ),
      ],
    );
  }
}
