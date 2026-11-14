/// The week (or three days, or one day) as a time grid (S-21).
///
/// Data in, writes out through [ScheduleActions]: the grid reports one move,
/// resize or created range when a gesture ends, this view writes it, and the
/// block only changes place when the data stream says so. A failed write
/// therefore leaves the block where it was and the toast says so.
///
/// Desktop: seven columns from 900 px, three from 560, drag to move, drag the
/// bottom edge to resize, drag empty space to create, Tab to a block and use
/// the arrow keys. Android: one day under a week strip; tap an empty slot to
/// add, long-press a block to move it, tap a block to edit its time and
/// length in a sheet.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/platform.dart';
import '../../di/providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../../shell/android_shell.dart' show androidFabSize;
import '../recurrence/occurrence_providers.dart';
import 'block_dialogs.dart';
import 'calendar_grid.dart';
import 'calendar_labels.dart';
import 'calendar_model.dart';
import 'calendar_providers.dart';
import 'schedule_actions.dart';

/// First minute the grid scrolls to when today is not in view.
const int _morningMinute = 7 * 60;

/// Space kept under the grid on Android so the shell's add button never
/// covers the last hour.
const double _fabClearance = androidFabSize + TfSpacing.s5;

class WeekView extends ConsumerStatefulWidget {
  const WeekView({super.key, required this.columns});

  /// 1, 3 or 7: how many day columns fit.
  final int columns;

  @override
  ConsumerState<WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends ConsumerState<WeekView> {
  Timer? _tick;
  List<LocalDate> _days = const [];
  Map<String, CalendarItem> _byId = const {};

  @override
  void initState() {
    super.initState();
    // The current-time line moves once a minute.
    _tick = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  bool get _touch => ref.read(platformKindProvider) == TfPlatformKind.android;

  void _openTask(String? taskId) {
    if (taskId == null) return;
    TaskDetailRoute(taskId).go(context);
  }

  Future<void> _blockTapped(String id) async {
    final item = _byId[id];
    if (item == null) return;
    if (!_touch || !item.editable) return _openTask(item.taskId);
    final edit = await showBlockEditor(context, item);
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
        await actions.unschedule(taskId, title: item.title);
    }
  }

  void _moved(String id, int dayIndex, int start) {
    final item = _byId[id];
    if (item == null || !item.editable || dayIndex >= _days.length) return;
    unawaited(
      ScheduleActions(context, ref).move(
        item.taskId!,
        title: item.title,
        date: _days[dayIndex],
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

  Future<void> _create(int dayIndex, int start, int end) async {
    if (dayIndex >= _days.length) return;
    final date = _days[dayIndex];
    final title = await showBlockCreateDialog(
      context,
      date: date,
      startMinute: start,
      endMinute: end,
    );
    if (title == null || !mounted) return;
    await ScheduleActions(context, ref).createBlock(
      title: title,
      date: date,
      startMinute: start,
      estimateMinutes: end - start,
    );
  }

  /// Seven day buttons need 7 x 48 dp (the touch target minimum); on a 360 px
  /// phone the page padding leaves 328, so the strip bleeds into the padding.
  Widget _bleedToSevenTargets(Widget strip) => LayoutBuilder(
        builder: (context, box) {
          const need = 7 * 48.0;
          if (box.maxWidth >= need || !box.hasBoundedWidth) return strip;
          return IntrinsicHeight(
            child: OverflowBox(
              minWidth: need,
              maxWidth: need,
              child: strip,
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final view = ref.watch(calendarViewProvider);
    final weekStart = ref.watch(weekStartProvider);
    final today = ref.watch(todayProvider);
    final now = ref.watch(clockProvider)();
    final nowMinute = now.hour * 60 + now.minute;
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;

    final days = weekViewDays(view.anchor, widget.columns, weekStart);
    final strip =
        windowDates(view.anchor, PlanWindow.week, weekStart: weekStart);
    final window = (
      from: days.first < strip.first ? days.first : strip.first,
      to: days.last > strip.last ? days.last : strip.last,
    );
    _days = days;

    final items = ref.watch(calendarItemsProvider(window));
    final colours =
        ref.watch(projectColourKeysProvider).value ?? const <String, String?>{};

    if (items.hasError && !items.hasValue) {
      return Center(
        child: TfErrorState.component(
          title: l10n.calLoadErrorTitle,
          message: l10n.calLoadError,
          retryLabel: l10n.calRetry,
          onRetry: () {
            ref
              ..invalidate(calendarTasksProvider(window))
              ..invalidate(calendarFocusProvider(window))
              ..invalidate(recurrenceSeriesProvider);
          },
        ),
      );
    }

    final loading = !items.hasValue;
    final byDay = groupByDay(
      items.value ?? const <CalendarItem>[],
      filters: view.filters,
    );
    _byId = {
      for (final list in byDay.values)
        for (final i in list) i.id: i,
    };

    final shownDays = [
      for (final d in days)
        gridDay(
          context,
          date: d,
          items: byDay[d] ?? const [],
          colourKeys: colours,
          today: today,
          nowMinute: nowMinute,
          rangeStart: 0,
          rangeEnd: minutesPerDay,
        ),
    ];
    final empty =
        !loading && !days.any((d) => (byDay[d] ?? const []).isNotEmpty);
    final todayInView = days.contains(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.columns == 1)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: _bleedToSevenTargets(TfWeekStrip(
              label: l10n.calStripLabel,
              selectedIndex: strip.indexOf(view.anchor).clamp(0, 6),
              onSelect: (i) =>
                  ref.read(calendarViewProvider.notifier).goTo(strip[i]),
              days: [
                for (final d in strip)
                  TfWeekStripDay(
                    weekdayText: l10n.calStripWeekday(dateTimeOf(d)),
                    dayText: l10n.calStripDay(dateTimeOf(d)),
                    semanticLabel: l10n.calDaySemantics(
                      dateTimeOf(d),
                      d == today ? 'yes' : 'no',
                      totalsOf(byDay[d] ?? const []).count,
                    ),
                    isToday: d == today,
                    contentCount: totalsOf(byDay[d] ?? const []).count,
                  ),
              ],
            )),
          ),
        if (loading)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s2),
            child: TfProgressBar(semanticLabel: l10n.commonLoading),
          ),
        if (empty)
          Padding(
            padding: const EdgeInsets.only(bottom: TfSpacing.s3),
            child: Text(
              android ? l10n.calEmptyTouch : l10n.calEmptyPointer,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: TfColorSet.of(context).textSecondary,
                  ),
            ),
          ),
        Expanded(
          child: TfTimeGrid(
            key: ValueKey('week-grid-${widget.columns}'),
            days: shownDays,
            labels: timeGridLabels(context, days: days),
            initialScrollMinute:
                todayInView ? (nowMinute - 60).clamp(0, 1380) : _morningMinute,
            onBlockTap: _blockTapped,
            onAllDayTap: (id) => _openTask(_byId[id]?.taskId),
            onBlockMoved: _moved,
            onBlockResized: _resized,
            onSlotTap: android
                ? (d, m) => _create(d, m, (m + 60).clamp(m + 15, 1440))
                : null,
            onRangeCreated: android ? null : _create,
          ),
        ),
        if (android) const SizedBox(height: _fabClearance),
      ],
    );
  }
}
