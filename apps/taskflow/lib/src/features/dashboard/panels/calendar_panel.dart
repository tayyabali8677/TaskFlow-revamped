/// The mini month (P12-T01): this month's days with a small mark under each
/// day that has open work, and today's date in the signal (the today label).
/// Each day is one spoken label ("Sunday, November 15, today, 2 tasks"); the
/// marks are decoration over that sentence.
///
/// P16-K1: a day opens in Calendar (the week view on that day). A tap or a
/// click opens the day under the pointer. The grid is one focus stop and one
/// accessible control: arrows move a chosen day (a week up and down, mirrored
/// in right-to-left languages), Home and End go to the first and last day of
/// the month, Enter or Space opens it; a screen reader hears the chosen day
/// and can step it (increase, decrease) and open it. The days themselves
/// carry no tap action, so no cell is a tap target smaller than 48 px.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_data/tf_data.dart' show TodayDayMarker;
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../core/errors/error_boundary.dart';
import '../../../di/providers.dart';
import '../../../l10n/format_scope.dart';
import '../../../l10n/l10n.dart';
import '../../../router/app_routes.dart'
    show CalendarRoute, CalendarView, calendarPath;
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
          onOpen: (day) => context.go(
            CalendarRoute(view: CalendarView.week, date: day).location,
          ),
        ),
      ),
    );
  }
}

class MiniMonth extends StatefulWidget {
  const MiniMonth({
    super.key,
    required this.today,
    required this.cells,
    required this.markers,
    this.onOpen,
  });

  final LocalDate today;

  /// Whole weeks, in display order.
  final List<LocalDate> cells;
  final Map<LocalDate, TodayDayMarker> markers;

  /// Opens a day (in Calendar). Null leaves the days as text only.
  final ValueChanged<LocalDate>? onOpen;

  @override
  State<MiniMonth> createState() => _MiniMonthState();
}

class _MiniMonthState extends State<MiniMonth> {
  final _focus = FocusNode(debugLabel: 'mini month');

  /// The chosen day of the keyboard and the screen reader; starts on today.
  late LocalDate _chosen = widget.today;

  @override
  void didUpdateWidget(MiniMonth old) {
    super.didUpdateWidget(old);
    if (old.today != widget.today) _chosen = widget.today;
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  LocalDate get _first => LocalMonth.of(widget.today).start;
  LocalDate get _last => LocalMonth.of(widget.today).end;

  void _choose(LocalDate day) {
    if (day < _first || day > _last) return;
    setState(() => _chosen = day);
  }

  void _open(LocalDate day) => widget.onOpen?.call(day);

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    LocalDate? next;
    if (key == LogicalKeyboardKey.arrowUp) {
      next = _chosen.addDays(-7);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      next = _chosen.addDays(7);
    } else if (key == LogicalKeyboardKey.arrowLeft) {
      next = _chosen.addDays(rtl ? 1 : -1);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      next = _chosen.addDays(rtl ? -1 : 1);
    } else if (key == LogicalKeyboardKey.home) {
      next = _first;
    } else if (key == LogicalKeyboardKey.end) {
      next = _last;
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space) {
      _open(_chosen);
      return KeyEventResult.handled;
    }
    if (next == null) return KeyEventResult.ignored;
    _choose(next);
    return KeyEventResult.handled;
  }

  String _daySentence(LocalDate d) => context.l10n.calDaySemantics(
        dateTimeOf(d),
        d == widget.today ? 'yes' : 'no',
        widget.markers[d]?.count ?? 0,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final cells = widget.cells;
    final today = widget.today;
    final opens = widget.onOpen != null;
    final weeks = [
      for (var i = 0; i + 7 <= cells.length; i += 7) cells.sublist(i, i + 7),
    ];
    final grid = Column(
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
                    key: ValueKey('today-mini-day-$d'),
                    date: d,
                    inMonth: d.month == today.month,
                    isToday: d == today,
                    marker: widget.markers[d],
                    label: _daySentence(d),
                    chosen: opens && _focus.hasFocus && d == _chosen,
                    onTap: opens ? () => _open(d) : null,
                  ),
                ),
            ],
          ),
      ],
    );
    if (!opens) return grid;
    LocalDate? step(int days) {
      final next = _chosen.addDays(days);
      return next < _first || next > _last ? null : next;
    }

    final later = step(1);
    final earlier = step(-1);
    return Semantics(
      container: true,
      label: l10n.tdashCalendarGridLabel(_daySentence(_chosen)),
      hint: l10n.tdashCalendarOpenDay,
      onTap: () => _open(_chosen),
      onIncrease: later == null ? null : () => _choose(later),
      onDecrease: earlier == null ? null : () => _choose(earlier),
      child: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        onFocusChange: (_) => setState(() {}),
        child: DecoratedBox(
          key: const ValueKey('today-mini-month-frame'),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TfRadius.sm),
            border: Border.all(
              color: _focus.hasFocus ? c.focusRing : Colors.transparent,
              width: 2,
            ),
          ),
          child: grid,
        ),
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.marker,
    required this.label,
    required this.chosen,
    this.onTap,
  });

  final LocalDate date;
  final bool inMonth;
  final bool isToday;
  final TodayDayMarker? marker;
  final String label;

  /// The keyboard's chosen day while the grid has focus: outlined.
  final bool chosen;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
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
    Widget day = Semantics(
      container: true,
      label: label,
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
              decoration: isToday || chosen
                  ? BoxDecoration(
                      color: isToday ? c.signalSoft : null,
                      borderRadius: BorderRadius.circular(TfRadius.sm),
                      border: chosen
                          ? Border.all(color: c.focusRing, width: 2)
                          : null,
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
                        color: c.accentFill,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
    final tap = onTap;
    if (tap != null) {
      // The pointer's way in; the grid around it is the accessible one.
      day = MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: tap,
          child: day,
        ),
      );
    }
    return day;
  }
}
