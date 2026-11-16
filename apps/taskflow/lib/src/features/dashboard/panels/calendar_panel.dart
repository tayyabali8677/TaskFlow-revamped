/// The mini month (P12-T01): this month's days with a small mark under each
/// day that has open work, and today's date in the signal (the today label).
/// Each day is one spoken label ("Sunday, November 15, today, 2 tasks"); the
/// marks are decoration over that sentence.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart' show TodayDayMarker;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../di/providers.dart';
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart' show calendarPath;
import '../../calendar/calendar_labels.dart' show dateTimeOf;
import '../../calendar/calendar_model.dart' show monthCells;
import '../../calendar/calendar_providers.dart' show weekStartProvider;
import '../today_board_providers.dart';
import 'panel_frame.dart';

class CalendarPanel extends ConsumerWidget {
  const CalendarPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final month = LocalMonth.of(today);
    return TodayPanelFrame(
      key: const ValueKey('today-calendar'),
      title: l10n.tdashCalendarMonth(dateTimeOf(month.start)),
      linkLabel: l10n.tdashOpenNamed(
        destinationLabel(context, TfDestination.calendar),
      ),
      linkPath: calendarPath,
      child: ErrorBoundary<Map<LocalDate, TodayDayMarker>>(
        value: ref.watch(todayMonthMarkersProvider(month)),
        level: ErrorBoundaryLevel.component,
        reportAs: 'TodayCalendar',
        onRetry: () => ref.invalidate(todayMonthMarkersProvider(month)),
        loading: (_) => const PanelLoading(),
        data: (context, markers) => MiniMonth(
          today: today,
          cells: monthCells(today, ref.watch(weekStartProvider)),
          markers: markers,
        ),
      ),
    );
  }
}

class MiniMonth extends StatelessWidget {
  const MiniMonth({
    super.key,
    required this.today,
    required this.cells,
    required this.markers,
  });

  final LocalDate today;

  /// Whole weeks, in display order.
  final List<LocalDate> cells;
  final Map<LocalDate, TodayDayMarker> markers;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final weeks = [
      for (var i = 0; i + 7 <= cells.length; i += 7) cells.sublist(i, i + 7),
    ];
    return Column(
      key: const ValueKey('today-mini-month'),
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final d in cells.take(7))
                Expanded(
                  child: Center(
                    child: Text(
                      l10n.tdashCalendarWeekday(dateTimeOf(d)),
                      style: text.bodySmall?.copyWith(color: c.textMuted),
                      maxLines: 1,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: TfSpacing.s2),
        for (final week in weeks)
          Row(
            children: [
              for (final d in week)
                Expanded(
                  child: _Day(
                    date: d,
                    inMonth: d.month == today.month,
                    isToday: d == today,
                    marker: markers[d],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.marker,
  });

  final LocalDate date;
  final bool inMonth;
  final bool isToday;
  final TodayDayMarker? marker;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    final count = marker?.count ?? 0;
    final number = Text(
      TfFormatScope.of(context).formatInt(date.day),
      maxLines: 1,
      style: style?.copyWith(
        color:
            isToday ? c.signalText : (inMonth ? c.textPrimary : c.textDisabled),
        fontWeight: isToday ? FontWeight.w600 : null,
      ),
    );
    return Semantics(
      container: true,
      label: l10n.calDaySemantics(
        dateTimeOf(date),
        isToday ? 'yes' : 'no',
        count,
      ),
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TfSpacing.s1),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TfSpacing.s2,
                vertical: TfSpacing.s1,
              ),
              decoration: isToday
                  ? BoxDecoration(
                      color: c.signalSoft,
                      borderRadius: BorderRadius.circular(TfRadius.sm),
                    )
                  : null,
              child: FittedBox(fit: BoxFit.scaleDown, child: number),
            ),
            const SizedBox(height: TfSpacing.s1),
            SizedBox(
              height: 4,
              child: count > 0 && inMonth
                  ? Container(
                      width: marker!.hasHigh ? 10 : 4,
                      decoration: BoxDecoration(
                        color: c.copperFill,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
