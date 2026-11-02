/// Text and icons of the habits screens that are decided in code but spelled
/// in the ARB: day-state names, weekday names, streak lengths.
library;

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../calendar/calendar_labels.dart' show dateTimeOf;
import '../projects/entity_style.dart';
import 'habit_widgets.dart';

/// The icon of a habit or routine item; the habits glyph when none is set.
IconData habitIcon(String? key) =>
    TfIcons.projectIcons[key] ?? TfIcons.destination[TfDestination.habits]!;

/// The icon keys the picker offers for habits and routine items (the same
/// shared set the project picker uses).
String habitIconName(AppLocalizations l10n, String key) => iconName(l10n, key);

/// "Mon", "Tue" ... for an ISO weekday (1 Monday to 7 Sunday).
String weekdayShort(BuildContext context, int isoWeekday) {
  final locale = Localizations.localeOf(context).toString();
  // 2026-11-02 is a Monday.
  return DateFormat.E(locale).format(DateTime(2026, 11, 1 + isoWeekday));
}

/// The spoken name of a day state.
String dayStateName(AppLocalizations l10n, HabitDayState state) =>
    switch (state) {
      HabitDayState.done => l10n.habitsStateDone,
      HabitDayState.skipped => l10n.habitsStateSkipped,
      HabitDayState.missed => l10n.habitsStateMissed,
      HabitDayState.notScheduled => l10n.habitsStateNotScheduled,
      HabitDayState.future => l10n.habitsStateFuture,
    };

/// "Mon 2 Nov, done" for a strip cell.
String cellLabel(AppLocalizations l10n, LocalDate date, HabitDayState state) =>
    l10n.habitsCellLabel(dateTimeOf(date), dayStateName(l10n, state));

/// A strip cell for [date] in [state].
StripCell stripCell(
  AppLocalizations l10n,
  LocalDate date,
  HabitDayState state, {
  bool pending = false,
}) =>
    StripCell(
      date: date,
      state: state,
      label: cellLabel(l10n, date, state),
      pending: pending,
    );

/// The percentage of a 0..1 rate, rounded to a whole number.
int percentOf(double rate) => (rate * 100).round();
