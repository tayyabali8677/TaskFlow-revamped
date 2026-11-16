/// One habit on the S-36 list: the check for today, name, streak, rate and the
/// strip of recent days.
///
/// Two layouts share the same pieces. **Wide** (a desktop window, 720 px and
/// up at normal text size) is a table row with the strip at the right;
/// **compact** (a phone, or any width at large text) stacks the strip under
/// the name so nothing is squeezed. The strip shortens from 30 to 14 to 7 days
/// as the row narrows (03 §6.2 "Habit week strip").
library;

import 'package:flutter/material.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../projects/entity_style.dart';
import 'habit_labels.dart';
import 'habit_model.dart';
import 'habit_widgets.dart';
import 'habits_providers.dart';

/// Narrowest row that gets the table layout.
const double habitWideBreakpoint = 720;

/// Row width from which the strip shows 14 and 30 days.
const double habitStrip14From = 1000;
const double habitStrip30From = 1300;

/// How many days the strip shows in a row of [width].
int habitStripDays(double width, {required bool wide}) {
  if (!wide) return 7;
  if (width >= habitStrip30From) return 30;
  if (width >= habitStrip14From) return 14;
  return 7;
}

/// Whether a row of [width] uses the table layout at the current text size.
bool habitRowIsWide(BuildContext context, double width) {
  final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
  return width >= habitWideBreakpoint && scale <= 1.35;
}

const double _toggleSize = 28;
const double _wideStreakWidth = 76;
const double _wideRateWidth = 56;

/// The header of the wide table.
class HabitTableHeader extends StatelessWidget {
  const HabitTableHeader({super.key, required this.stripDays});

  final int stripDays;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
          color: TfColorSet.of(context).textSecondary,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s3,
      ),
      child: Row(
        children: [
          const SizedBox(width: _toggleSize + TfSpacing.s4),
          Expanded(child: Text(l10n.habitsColHabit, style: style)),
          SizedBox(
            width: _wideStreakWidth,
            child: Text(l10n.habitsColStreak, style: style),
          ),
          SizedBox(
            width: _wideStreakWidth,
            child: Text(l10n.habitsColBest, style: style),
          ),
          SizedBox(
            width: _wideRateWidth,
            child: Text(l10n.habitsColRate, style: style),
          ),
          const SizedBox(width: TfSpacing.s4),
          SizedBox(
            width: stripWidth(stripDays),
            child: Text(l10n.habitsColDays(stripDays), style: style),
          ),
          SizedBox(
            width: TfSpacing.s3 + TfDensityScope.controlHeight(context),
          ),
        ],
      ),
    );
  }
}

/// Width of the wide strip of [days] cells.
double stripWidth(int days) {
  final cell = _wideCell(days);
  return days * cell + (days - 1) * 4;
}

double _wideCell(int days) => days >= 30 ? 20 : 24;

/// A habit row. [pending] holds the check-offs still being written.
class HabitRowTile extends StatelessWidget {
  const HabitRowTile({
    super.key,
    required this.model,
    required this.pending,
    required this.width,
    required this.onToggle,
    required this.onOpen,
    required this.menu,
  });

  final HabitRowModel model;
  final Map<String, PendingCheck> pending;

  /// The width the row has.
  final double width;

  /// Toggle [date] of this habit.
  final void Function(LocalDate date) onToggle;

  /// Open the habit's detail (null when there is no detail screen).
  final VoidCallback? onOpen;

  /// The overflow menu button.
  final Widget menu;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final habit = model.habit;
    final wide = habitRowIsWide(context, width);
    final days = habitStripDays(width, wide: wide);
    final today = model.today;

    bool doneShown(LocalDate d) =>
        pending[pendingCheckKey(habit.id, d)]?.desired ??
        model.history.completions.contains(d);

    final cells = [
      for (final c in model.strip(days))
        stripCell(
          l10n,
          c.date,
          _shownState(c, doneShown(c.date)),
          pending:
              pending[pendingCheckKey(habit.id, c.date)]?.inFlight ?? false,
        ),
    ];

    final todayPending =
        pending[pendingCheckKey(habit.id, today)]?.inFlight ?? false;
    final toggle = RoundCheck(
      checked: doneShown(today),
      pending: todayPending,
      size: _toggleSize,
      color: entityColour(habit.colour),
      label: l10n.habitsToggleLabel(habit.name),
      onChanged: () => onToggle(today),
    );

    final strip = DayStrip(
      cells: cells,
      today: today,
      onTap: onToggle,
      cellSize: wide ? _wideCell(days) : 32,
      stretch: !wide,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TfSpacing.s5,
        vertical: TfSpacing.s4,
      ),
      child: wide
          ? _wideRow(context, toggle, strip, days)
          : _compactRow(context, toggle, strip),
    );
  }

  /// The strip shows the optimistic state of a cell that is being written.
  HabitDayState _shownState(HabitDayCell cell, bool done) {
    final actual = cell.state == HabitDayState.done;
    if (done == actual) return cell.state;
    if (done) return HabitDayState.done;
    // Optimistically un-done: back to what the schedule says for that day.
    return model.history.schedule.isScheduledOn(cell.date)
        ? (cell.date >= model.today
            ? HabitDayState.future
            : HabitDayState.missed)
        : HabitDayState.notScheduled;
  }

  Widget _nameBlock(BuildContext context, {required bool showStreak}) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final habit = model.habit;
    final badges = <Widget>[
      if (model.atRisk) TfBadge.label(label: l10n.habitsAtRisk),
      if (model.activeChallenge != null && model.challengeProgress != null)
        TfBadge.label(
          variant: TfBadgeVariant.accent,
          label: l10n.habitsChallengeBadge(
            model.challengeProgress!.completed,
            model.activeChallenge!.targetDays,
          ),
        ),
    ];
    final colour = entityColour(habit.colour) ?? c.textSecondary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(habitIcon(habit.icon), size: TfIcons.dense, color: colour),
            const SizedBox(width: TfSpacing.s3),
            Expanded(
              child: _NameLink(
                name: habit.name,
                style: theme.textTheme.titleSmall,
                onOpen: onOpen,
              ),
            ),
          ],
        ),
        if (habit.description != null && habit.description!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Text(
              habit.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        if (showStreak)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s1),
            child: Text(
              model.scheduledToday
                  ? l10n.habitsStreakLine(
                      l10n.habitsStreakDay(model.streak.current),
                      l10n.habitsDays(model.streak.longest),
                    )
                  : l10n.habitsStreakLineRest(
                      l10n.habitsStreakDay(model.streak.current),
                      l10n.habitsDays(model.streak.longest),
                    ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: c.textSecondary,
              ),
            ),
          ),
        if (badges.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: TfSpacing.s2),
            child: Wrap(
              spacing: TfSpacing.s2,
              runSpacing: TfSpacing.s2,
              children: badges,
            ),
          ),
      ],
    );
  }

  Widget _wideRow(
    BuildContext context,
    Widget toggle,
    Widget strip,
    int days,
  ) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final percent = percentOf(model.rate.rate);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        toggle,
        const SizedBox(width: TfSpacing.s4),
        Expanded(child: _nameBlock(context, showStreak: false)),
        SizedBox(
          width: _wideStreakWidth,
          child: Text(
            l10n.habitsStreakDay(model.streak.current),
            style: theme.textTheme.bodyMedium,
          ),
        ),
        SizedBox(
          width: _wideStreakWidth,
          child: Text(
            l10n.habitsDays(model.streak.longest),
            style: theme.textTheme.bodyMedium,
          ),
        ),
        SizedBox(
          width: _wideRateWidth,
          child: Semantics(
            label: l10n.habitsRateSemantics(percent, habitRateDays),
            excludeSemantics: true,
            child: Text(
              model.rate.hasData ? l10n.habitsRateText(percent) : '',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ),
        const SizedBox(width: TfSpacing.s4),
        Semantics(
          container: true,
          label: l10n.habitsStripLabel(model.habit.name, days),
          child: strip,
        ),
        const SizedBox(width: TfSpacing.s3),
        menu,
      ],
    );
  }

  Widget _compactRow(BuildContext context, Widget toggle, Widget strip) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: TfSpacing.s1),
              child: toggle,
            ),
            const SizedBox(width: TfSpacing.s4),
            Expanded(child: _nameBlock(context, showStreak: true)),
            menu,
          ],
        ),
        const SizedBox(height: TfSpacing.s4),
        Semantics(
          container: true,
          label: l10n.habitsStripLabel(model.habit.name, 7),
          child: strip,
        ),
      ],
    );
  }
}

/// The habit's name; a link to the detail screen when there is one.
class _NameLink extends StatelessWidget {
  const _NameLink({required this.name, required this.style, this.onOpen});

  final String name;
  final TextStyle? style;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final text = Text(name, style: style);
    if (onOpen == null) return text;
    return TfInteractive(
      onActivate: onOpen,
      builder: (context, state) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(TfRadius.sm),
          boxShadow: tfFocusRing(
            TfColorSet.of(context),
            focused: state.focused,
          ),
        ),
        child: text,
      ),
    );
  }
}
