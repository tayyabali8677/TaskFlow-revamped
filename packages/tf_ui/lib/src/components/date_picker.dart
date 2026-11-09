/// Date field and date picker, C-15, O-70.
///
///  * [TfCalendar]: the month grid. Keyboard: arrows move a day or a week,
///    Home and End go to the start and end of the week, PageUp and PageDown
///    change month (with Shift, year), Enter or Space pick. The grid is one
///    Tab stop. The week start is a parameter, and "has content" markers come
///    from a callback.
///  * [TfDatePickerPanel]: quick picks (today, tomorrow, next week, weekend)
///    above a calendar.
///  * [TfDateField]: the closed field. The panel opens as a popover on desktop
///    and a sheet on Android ([showTfAdaptivePicker]).
///
/// The panel never reads the clock: the caller passes `today`. All text comes
/// from [TfDatePickerLabels].
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show HardwareKeyboard, KeyDownEvent, KeyRepeatEvent, LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../foundation/disabled_reason.dart';
import '../foundation/picker_field.dart';
import '../foundation/tf_date.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'adaptive_picker.dart';
import 'button.dart';
import 'chip.dart';

/// Every string a date picker shows. Supplied by the app (tf_ui has no l10n).
@immutable
final class TfDatePickerLabels {
  const TfDatePickerLabels({
    required this.weekdayNames,
    required this.monthTitle,
    required this.dayName,
    required this.previousMonth,
    required this.nextMonth,
    required this.todayLabel,
    required this.tomorrowLabel,
    required this.nextWeekLabel,
    required this.weekendLabel,
    required this.clearLabel,
    required this.hasContentLabel,
    required this.todayMarker,
    required this.pickerLabel,
    required this.closeLabel,
  });

  /// Seven short names starting on Monday ("Mon" ... "Sun"). The grid rotates
  /// them to the week start.
  final List<String> weekdayNames;

  /// "November 2026".
  final String Function(TfDate month) monthTitle;

  /// The full date as read aloud, "Sunday 1 November 2026".
  final String Function(TfDate date) dayName;
  final String previousMonth;
  final String nextMonth;
  final String todayLabel;
  final String tomorrowLabel;
  final String nextWeekLabel;
  final String weekendLabel;

  /// "No date": removes the date.
  final String clearLabel;

  /// Appended to a day's spoken name when it has tasks, "has tasks".
  final String hasContentLabel;

  /// Appended to today's spoken name, "today".
  final String todayMarker;

  /// Name of the popover or sheet, "Choose a date".
  final String pickerLabel;
  final String closeLabel;
}

/// A month grid.
final class TfCalendar extends StatefulWidget {
  const TfCalendar({
    required this.labels,
    required this.today,
    required this.onSelected,
    this.selected,
    this.rangeEnd,
    this.weekStart = DateTime.monday,
    this.minDate,
    this.maxDate,
    this.hasContent,
    this.disabledReason,
    this.initialMonth,
    this.autofocus = false,
    super.key,
  }) : assert(weekStart >= DateTime.monday && weekStart <= DateTime.sunday);

  final TfDatePickerLabels labels;

  /// Marked as today. Passed in so the widget never reads the clock.
  final TfDate today;
  final TfDate? selected;

  /// With [selected], draws an inclusive range; [selected] is its start.
  final TfDate? rangeEnd;

  /// `DateTime.monday` (1) to `DateTime.sunday` (7).
  final int weekStart;
  final TfDate? minDate;
  final TfDate? maxDate;

  /// Whether a day has tasks, habits or notes; drawn as a dot (C-15).
  final bool Function(TfDate date)? hasContent;

  /// Why a day cannot be picked ("Before the start date"), or null when it
  /// can. A day with a reason is disabled and says why in a tooltip and to
  /// screen readers; min and max dates are disabled without a reason.
  final String? Function(TfDate date)? disabledReason;
  final ValueChanged<TfDate> onSelected;

  /// The month shown first; default the selection's, else today's.
  final TfDate? initialMonth;

  /// Focus the grid's tab stop when first built (a keyboard-opened popover).
  final bool autofocus;

  @override
  State<TfCalendar> createState() => TfCalendarState();
}

final class TfCalendarState extends State<TfCalendar> {
  final Map<TfDate, FocusNode> _nodes = {};
  late TfDate _month =
      (widget.initialMonth ?? widget.selected ?? widget.today).firstOfMonth;
  late TfDate _focused = _initialFocus();

  /// The month currently shown (first day of it). Public for tests.
  TfDate get month => _month;

  /// The date holding the grid's tab stop. Public for tests.
  TfDate get focusedDate => _focused;

  TfDate _initialFocus() {
    final pick = widget.selected ?? widget.today;
    if (pick.year == _month.year && pick.month == _month.month) return pick;
    return _month;
  }

  FocusNode _node(TfDate d) =>
      _nodes.putIfAbsent(d, () => FocusNode(debugLabel: 'TfCalendar $d'));

  @override
  void initState() {
    super.initState();
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _node(_focused).requestFocus();
      });
    }
  }

  @override
  void dispose() {
    for (final n in _nodes.values) {
      n.dispose();
    }
    super.dispose();
  }

  bool _disabled(TfDate d) =>
      (widget.minDate != null && d.isBefore(widget.minDate!)) ||
      (widget.maxDate != null && d.isAfter(widget.maxDate!)) ||
      widget.disabledReason?.call(d) != null;

  void _showMonth(TfDate month, {TfDate? focus}) {
    setState(() {
      _month = month.firstOfMonth;
      _focused = focus ?? _focused;
      if (focus == null) {
        // Keep the tab stop inside the visible month.
        final day = _focused.day.clamp(
          1,
          tfDaysInMonth(_month.year, _month.month),
        );
        _focused = TfDate(_month.year, _month.month, day);
      }
    });
  }

  void _moveFocus(TfDate target) {
    final sameMonth =
        target.year == _month.year && target.month == _month.month;
    if (sameMonth) {
      // The cell is already built: move straight away, so keys that arrive
      // before the next frame (key repeat) keep walking from the right place.
      setState(() => _focused = target);
      _node(target).requestFocus();
    } else {
      _showMonth(target, focus: target);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _node(target).requestFocus();
      });
    }
  }

  KeyEventResult _onKey(TfDate cell, KeyEvent event) {
    // Walk from the logical position, not from the cell that happened to
    // receive the event (keys can arrive faster than frames).
    final d = _focused;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final shift = HardwareKeyboard.instance.isShiftPressed;
    TfDate? target;
    if (key == LogicalKeyboardKey.arrowLeft) {
      target = d.addDays(-1);
    } else if (key == LogicalKeyboardKey.arrowRight) {
      target = d.addDays(1);
    } else if (key == LogicalKeyboardKey.arrowUp) {
      target = d.addDays(-7);
    } else if (key == LogicalKeyboardKey.arrowDown) {
      target = d.addDays(7);
    } else if (key == LogicalKeyboardKey.home) {
      target = d.addDays(-tfWeekdayOffset(d, widget.weekStart));
    } else if (key == LogicalKeyboardKey.end) {
      target = d.addDays(6 - tfWeekdayOffset(d, widget.weekStart));
    } else if (key == LogicalKeyboardKey.pageUp) {
      target = d.addMonths(shift ? -12 : -1);
    } else if (key == LogicalKeyboardKey.pageDown) {
      target = d.addMonths(shift ? 12 : 1);
    } else if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space)) {
      if (!_disabled(d)) widget.onSelected(d);
      return KeyEventResult.handled;
    } else {
      return KeyEventResult.ignored;
    }
    _moveFocus(target);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final text = Theme.of(context).textTheme;
    final labels = widget.labels;
    final grid = tfMonthGrid(_month, weekStart: widget.weekStart);
    final names = [
      for (var i = 0; i < 7; i++)
        labels.weekdayNames[(widget.weekStart - 1 + i) % 7],
    ];
    final range = widget.selected != null && widget.rangeEnd != null
        ? (widget.selected!.isAfter(widget.rangeEnd!)
            ? (widget.rangeEnd!, widget.selected!)
            : (widget.selected!, widget.rangeEnd!))
        : null;

    return Padding(
      padding: const EdgeInsets.all(TfSpacing.s3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TfIconButton(
                icon: Symbols.chevron_left,
                semanticLabel: labels.previousMonth,
                onPressed: () => _showMonth(_month.addMonths(-1)),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  header: true,
                  child: Text(
                    labels.monthTitle(_month),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                ),
              ),
              TfIconButton(
                icon: Symbols.chevron_right,
                semanticLabel: labels.nextMonth,
                onPressed: () => _showMonth(_month.addMonths(1)),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s2),
          ExcludeSemantics(
            child: Row(
              children: [
                for (final name in names)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: TfSpacing.s2,
                      ),
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: text.bodySmall?.copyWith(color: c.textMuted),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          for (var row = 0; row < 6; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: _DayCell(
                      key: ValueKey(grid[row * 7 + col]),
                      date: grid[row * 7 + col],
                      inMonth: grid[row * 7 + col].month == _month.month,
                      isToday: grid[row * 7 + col] == widget.today,
                      isSelected: grid[row * 7 + col] == widget.selected ||
                          grid[row * 7 + col] == widget.rangeEnd,
                      inRange: range != null &&
                          grid[row * 7 + col].compareTo(range.$1) >= 0 &&
                          grid[row * 7 + col].compareTo(range.$2) <= 0,
                      disabled: _disabled(grid[row * 7 + col]),
                      hasContent:
                          widget.hasContent?.call(grid[row * 7 + col]) ?? false,
                      reason: widget.disabledReason?.call(grid[row * 7 + col]),
                      isTabStop: grid[row * 7 + col] == _focused,
                      focusNode: _node(grid[row * 7 + col]),
                      labels: labels,
                      onKey: _onKey,
                      onPick: () {
                        setState(() => _focused = grid[row * 7 + col]);
                        widget.onSelected(grid[row * 7 + col]);
                      },
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

final class _DayCell extends StatefulWidget {
  const _DayCell({
    required super.key,
    required this.date,
    required this.inMonth,
    required this.isToday,
    required this.isSelected,
    required this.inRange,
    required this.disabled,
    required this.hasContent,
    required this.reason,
    required this.isTabStop,
    required this.focusNode,
    required this.labels,
    required this.onKey,
    required this.onPick,
  });

  final TfDate date;
  final bool inMonth;
  final bool isToday;
  final bool isSelected;
  final bool inRange;
  final bool disabled;
  final bool hasContent;
  final String? reason;
  final bool isTabStop;
  final FocusNode focusNode;
  final TfDatePickerLabels labels;
  final KeyEventResult Function(TfDate, KeyEvent) onKey;
  final VoidCallback onPick;

  @override
  State<_DayCell> createState() => _DayCellState();
}

final class _DayCellState extends State<_DayCell> {
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_changed);
  }

  @override
  void didUpdateWidget(_DayCell old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_changed);
      widget.focusNode.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final focused = w.focusNode.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    final minHeight = tfIsTouchPlatform(context)
        ? TfTouchTarget.android
        : TfDensityScope.of(context) == TfDensity.compact
            ? TfSize.m
            : TfSize.l;

    final Color fill;
    final Color textColour;
    if (w.isSelected) {
      fill = c.primary;
      textColour = c.onPrimary;
    } else if (w.inRange) {
      fill = c.surfaceSubtle;
      textColour = c.textPrimary;
    } else if (_hovered && !w.disabled) {
      fill = c.surfaceSubtle;
      textColour = c.textPrimary;
    } else {
      fill = Colors.transparent;
      textColour = w.disabled
          ? c.textDisabled
          : w.inMonth
              ? c.textPrimary
              : c.textMuted;
    }
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: textColour,
      fontWeight: w.isToday ? FontWeight.w600 : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    var spoken = w.labels.dayName(w.date);
    if (w.isToday) spoken = '$spoken, ${w.labels.todayMarker}';
    if (w.hasContent) spoken = '$spoken, ${w.labels.hasContentLabel}';
    if (w.reason != null) spoken = '$spoken, ${w.reason}';

    return Focus(
      focusNode: w.focusNode,
      skipTraversal: !w.isTabStop,
      onKeyEvent: (node, event) => w.onKey(w.date, event),
      child: tfDisabledReason(
        disabled: w.disabled,
        reason: w.reason,
        child: Semantics(
          button: true,
          selected: w.isSelected,
          enabled: !w.disabled,
          label: spoken,
          excludeSemantics: true,
          onTap: w.disabled ? null : w.onPick,
          child: MouseRegion(
            cursor: w.disabled
                ? SystemMouseCursors.forbidden
                : SystemMouseCursors.click,
            onEnter: (_) => setState(() => _hovered = true),
            onExit: (_) => setState(() => _hovered = false),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: w.disabled
                  ? null
                  : () {
                      w.focusNode.requestFocus();
                      w.onPick();
                    },
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: Padding(
                  padding: const EdgeInsets.all(1),
                  child: AnimatedContainer(
                    duration: motion.fast,
                    curve: motion.standard,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(TfRadius.sm),
                    ),
                    foregroundDecoration: focused
                        ? BoxDecoration(
                            borderRadius: BorderRadius.circular(TfRadius.sm),
                            border: Border.all(
                              color: c.focusRing,
                              width: TfFocusRing.width,
                            ),
                          )
                        : null,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: TfSpacing.s2,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('${w.date.day}', style: style),
                              // Under the numeral: the copper rule marks today and
                              // nothing else; a dot says the day has content.
                              SizedBox(
                                height: 5,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    if (w.isToday)
                                      Container(
                                        width: 12,
                                        height: 2,
                                        color: w.isSelected
                                            ? c.onPrimary
                                            : c.copperFill,
                                      ),
                                    if (w.isToday && w.hasContent)
                                      const SizedBox(width: 3),
                                    if (w.hasContent)
                                      Container(
                                        width: 5,
                                        height: 5,
                                        decoration: BoxDecoration(
                                          color: w.isSelected
                                              ? c.onPrimary
                                              : c.textSecondary,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quick picks above a calendar. [onPicked] gets the chosen date, or null for
/// "No date".
final class TfDatePickerPanel extends StatelessWidget {
  const TfDatePickerPanel({
    required this.labels,
    required this.today,
    required this.onPicked,
    this.selected,
    this.weekStart = DateTime.monday,
    this.minDate,
    this.maxDate,
    this.hasContent,
    this.disabledReason,
    this.allowClear = true,
    this.autofocus = false,
    super.key,
  });

  final TfDatePickerLabels labels;
  final TfDate today;
  final TfDate? selected;
  final int weekStart;
  final TfDate? minDate;
  final TfDate? maxDate;
  final bool Function(TfDate date)? hasContent;
  final String? Function(TfDate date)? disabledReason;
  final ValueChanged<TfDate?> onPicked;

  /// Shows the "No date" action.
  final bool allowClear;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final picks = tfQuickPicks(today, weekStart: weekStart);
    final entries = [
      (labels.todayLabel, picks.today),
      (labels.tomorrowLabel, picks.tomorrow),
      (labels.nextWeekLabel, picks.nextWeek),
      (labels.weekendLabel, picks.weekend),
    ];
    bool allowed(TfDate d) =>
        (minDate == null || !d.isBefore(minDate!)) &&
        (maxDate == null || !d.isAfter(maxDate!));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            TfSpacing.s4,
            TfSpacing.s4,
            TfSpacing.s4,
            TfSpacing.s2,
          ),
          child: Wrap(
            spacing: TfSpacing.s3,
            runSpacing: TfSpacing.s3,
            children: [
              for (final (label, date) in entries)
                TfChip.selectable(
                  label: label,
                  selected: selected == date,
                  onSelectedChanged:
                      allowed(date) ? (_) => onPicked(date) : null,
                ),
            ],
          ),
        ),
        TfCalendar(
          labels: labels,
          today: today,
          selected: selected,
          weekStart: weekStart,
          minDate: minDate,
          maxDate: maxDate,
          hasContent: hasContent,
          disabledReason: disabledReason,
          autofocus: autofocus,
          onSelected: onPicked,
        ),
        if (allowClear)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TfSpacing.s3,
              0,
              TfSpacing.s3,
              TfSpacing.s3,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: IntrinsicWidth(
                child: TfButton.tertiary(
                  label: labels.clearLabel,
                  onPressed: selected == null ? null : () => onPicked(null),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

final class _DateResult {
  const _DateResult(this.date);
  final TfDate? date;
}

/// The closed date field. Shows [displayText] (the app formats the date in the
/// user's locale) or [hintText], and opens a [TfDatePickerPanel].
final class TfDateField extends StatefulWidget {
  const TfDateField({
    required this.value,
    required this.onChanged,
    required this.labels,
    required this.today,
    required this.semanticLabel,
    this.displayText,
    this.hintText,
    this.weekStart = DateTime.monday,
    this.minDate,
    this.maxDate,
    this.hasContent,
    this.dayDisabledReason,
    this.hasError = false,
    this.errorText,
    this.reserveErrorSpace = true,
    this.disabledReason,
    this.focusNode,
    super.key,
  });

  final TfDate? value;

  /// Null disables the field. A null date means "cleared".
  final ValueChanged<TfDate?>? onChanged;
  final TfDatePickerLabels labels;
  final TfDate today;
  final String semanticLabel;

  /// The value formatted for display; required in practice when [value] is set.
  final String? displayText;
  final String? hintText;
  final int weekStart;
  final TfDate? minDate;
  final TfDate? maxDate;
  final bool Function(TfDate date)? hasContent;
  final String? Function(TfDate date)? dayDisabledReason;
  final bool hasError;
  final String? errorText;
  final bool reserveErrorSpace;
  final String? disabledReason;
  final FocusNode? focusNode;

  @override
  State<TfDateField> createState() => _TfDateFieldState();
}

final class _TfDateFieldState extends State<TfDateField> {
  bool _open = false;

  Future<void> _openPicker(BuildContext anchor) async {
    if (_open) return;
    final fromKeyboard =
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    setState(() => _open = true);
    final result = await showTfAdaptivePicker<_DateResult>(
      context,
      anchor: anchor,
      semanticLabel: widget.labels.pickerLabel,
      closeLabel: widget.labels.closeLabel,
      title: widget.semanticLabel,
      builder: (ctx, close) => SingleChildScrollView(
        child: TfDatePickerPanel(
          labels: widget.labels,
          today: widget.today,
          selected: widget.value,
          weekStart: widget.weekStart,
          minDate: widget.minDate,
          maxDate: widget.maxDate,
          hasContent: widget.hasContent,
          disabledReason: widget.dayDisabledReason,
          autofocus: fromKeyboard,
          onPicked: (d) => close(_DateResult(d)),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _open = false);
    if (result != null) widget.onChanged?.call(result.date);
  }

  @override
  Widget build(BuildContext context) => TfPickerField(
        onOpen: widget.onChanged == null ? null : _openPicker,
        semanticLabel: widget.semanticLabel,
        text: widget.value == null ? null : widget.displayText,
        hintText: widget.hintText,
        leadingIcon: TfIcons.dueDate,
        open: _open,
        hasError: widget.hasError,
        errorText: widget.errorText,
        reserveErrorSpace: widget.reserveErrorSpace,
        disabledReason: widget.disabledReason,
        focusNode: widget.focusNode,
      );
}
