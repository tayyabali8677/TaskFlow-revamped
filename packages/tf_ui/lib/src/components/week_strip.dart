/// Week strip, C-31 "day strip": the Android row of days above a single-day
/// time grid.
///
/// Seven (or any number of) equal day cells, each at least 48px tall. One day
/// is selected, today carries the short copper rule, and a day with content
/// shows up to three dots. Arrow keys move between days (one tab stop for the
/// whole strip), Enter or Space selects. All text comes from the caller.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyEvent, KeyRepeatEvent, LogicalKeyboardKey;

import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';

@immutable
final class TfWeekStripDay {
  const TfWeekStripDay({
    required this.weekdayText,
    required this.dayText,
    required this.semanticLabel,
    this.isToday = false,
    this.contentCount = 0,
    this.disabled = false,
  });

  /// "Mon".
  final String weekdayText;

  /// "2".
  final String dayText;

  /// "Monday 2 November, today, 3 tasks".
  final String semanticLabel;
  final bool isToday;

  /// Drives the dots: 0 none, up to 3 shown.
  final int contentCount;
  final bool disabled;
}

final class TfWeekStrip extends StatefulWidget {
  const TfWeekStrip({
    required this.days,
    required this.selectedIndex,
    required this.onSelect,
    required this.label,
    super.key,
  });

  final List<TfWeekStripDay> days;
  final int selectedIndex;
  final ValueChanged<int> onSelect;

  /// Spoken name of the strip, for example "Days of this week".
  final String label;

  @override
  State<TfWeekStrip> createState() => _TfWeekStripState();
}

final class _TfWeekStripState extends State<TfWeekStrip> {
  final FocusNode _node = FocusNode(debugLabel: 'TfWeekStrip');
  late int _focusIndex = widget.selectedIndex;
  bool _pointerFocus = false;

  @override
  void initState() {
    super.initState();
    _node.addListener(() {
      if (!_node.hasFocus) _pointerFocus = false;
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    _pointerFocus = false;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final key = event.logicalKey;
    var delta = 0;
    if (key == LogicalKeyboardKey.arrowRight) delta = rtl ? -1 : 1;
    if (key == LogicalKeyboardKey.arrowLeft) delta = rtl ? 1 : -1;
    if (delta != 0) {
      setState(() {
        _focusIndex = (_focusIndex + delta).clamp(0, widget.days.length - 1);
      });
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.space) {
      if (!widget.days[_focusIndex].disabled) {
        widget.onSelect(_focusIndex);
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final theme = Theme.of(context).textTheme;
    final focus = _node.hasFocus && !_pointerFocus;
    return Semantics(
      container: true,
      label: widget.label,
      child: Focus(
        focusNode: _node,
        onKeyEvent: _onKey,
        child: Row(
          children: [
            for (var i = 0; i < widget.days.length; i++)
              Expanded(
                child: _day(context, i, c, theme, focus && _focusIndex == i),
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(
    BuildContext context,
    int i,
    TfColorSet c,
    TextTheme theme,
    bool focused,
  ) {
    final d = widget.days[i];
    final selected = widget.selectedIndex == i;
    final textColor = d.disabled
        ? c.textDisabled
        : selected
            ? c.onPrimary
            : c.textPrimary;
    void tap() {
      _pointerFocus = true;
      _node.requestFocus();
      setState(() => _focusIndex = i);
      widget.onSelect(i);
    }

    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: !d.disabled,
      label: d.semanticLabel,
      onTap: d.disabled ? null : tap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: d.disabled ? null : tap,
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(minHeight: TfTouchTarget.android + 8),
          child: Padding(
            padding: const EdgeInsets.all(TfSpacing.s1),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: selected ? c.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(TfRadius.lg),
                boxShadow: tfFocusRing(c, focused: focused),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d.weekdayText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.bodySmall!.copyWith(
                        color: selected ? c.onPrimary : c.textMuted,
                      ),
                    ),
                    Text(
                      d.dayText,
                      maxLines: 1,
                      style: theme.labelLarge!.copyWith(color: textColor),
                    ),
                    SizedBox(
                      height: 6,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (d.isToday)
                            Container(
                              width: 14,
                              height: 2,
                              color: selected ? c.copperSubtle : c.copperFill,
                            )
                          else
                            for (var k = 0; k < d.contentCount.clamp(0, 3); k++)
                              Container(
                                width: 4,
                                height: 4,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 1,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      selected ? c.onPrimary : c.borderStrong,
                                  shape: BoxShape.circle,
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
    );
  }
}
