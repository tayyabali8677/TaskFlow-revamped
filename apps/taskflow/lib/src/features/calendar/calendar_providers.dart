/// State and live data of the calendar (S-21, S-22). Hand-written providers
/// (no code generation): they compose repository streams and the pure
/// functions of `calendar_model.dart`.
///
/// The view state (week or month, and the day it is centred on) lives in a
/// provider, not in the screen, so leaving the Calendar tab and coming back
/// finds the same week (03 section 5).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../di/providers.dart';
import '../../di/locale_providers.dart';
import '../../di/time_providers.dart';
import '../../router/app_routes.dart' show CalendarView;
import '../recurrence/occurrence_providers.dart';
import 'calendar_model.dart';

/// What the calendar is looking at.
final class CalendarViewState {
  const CalendarViewState({
    required this.mode,
    required this.anchor,
    this.filters = const CalendarFilters(),
  });

  final CalendarView mode;

  /// A day inside the window: the first day of a 1 or 3 day window, any day
  /// of the week or month otherwise.
  final LocalDate anchor;
  final CalendarFilters filters;

  CalendarViewState copyWith({
    CalendarView? mode,
    LocalDate? anchor,
    CalendarFilters? filters,
  }) =>
      CalendarViewState(
        mode: mode ?? this.mode,
        anchor: anchor ?? this.anchor,
        filters: filters ?? this.filters,
      );
}

class CalendarViewNotifier extends Notifier<CalendarViewState> {
  @override
  CalendarViewState build() => CalendarViewState(
        mode: CalendarView.week,
        anchor: ref.read(todayProvider),
      );

  void setMode(CalendarView mode) => state = state.copyWith(mode: mode);
  void goTo(LocalDate date) => state = state.copyWith(anchor: date);
  void setFilters(CalendarFilters filters) =>
      state = state.copyWith(filters: filters);

  /// Opens [mode] on [date] in one step (a deep link).
  void open({CalendarView? mode, LocalDate? date}) =>
      state = state.copyWith(mode: mode, anchor: date);
}

final calendarViewProvider =
    NotifierProvider<CalendarViewNotifier, CalendarViewState>(
  CalendarViewNotifier.new,
);

/// The first day of the week (P16, D20): the setting under Language and
/// region, by default the day the language starts its week on (CLDR: English
/// and Urdu Sunday, Spanish Monday, Arabic Saturday, Chinese Sunday). Every
/// screen that lays out weeks reads it here (Calendar week and month, the
/// dashboard's month, the year heatmap, the weekday spending chart), so they
/// never disagree.
final weekStartProvider = Provider<WeekStart>((ref) {
  return switch (ref.watch(languageProvider).weekStart) {
    WeekStartChoice.language => WeekStart.fromIsoWeekday(
        ref.watch(localeFormatProvider).firstWeekday,
      ),
    WeekStartChoice.monday => WeekStart.monday,
    WeekStartChoice.sunday => WeekStart.sunday,
    WeekStartChoice.saturday => WeekStart.saturday,
  };
});

/// A span of days, both ends included. A record, so equal windows share one
/// provider instance.
typedef DateWindow = ({LocalDate from, LocalDate to});

/// Live tasks on the calendar in [window].
final calendarTasksProvider =
    StreamProvider.autoDispose.family<List<TaskRow>, DateWindow>(
  (ref, window) => ref
      .watch(schedulingRepositoryProvider)
      .watchOnCalendarBetween(window.from, window.to),
);

/// Live finished focus phases in [window].
final calendarFocusProvider =
    StreamProvider.autoDispose.family<List<FocusSessionRow>, DateWindow>(
  (ref, window) => ref
      .watch(focusSessionRepositoryProvider)
      .watchRange(window.from, window.to),
);

/// Project id to stored colour key, live. Missing colours simply mean
/// neutral blocks, so a slow or failed read never blocks the grid.
final projectColourKeysProvider =
    StreamProvider.autoDispose<Map<String, String?>>(
  (ref) => ref.watch(projectRepositoryProvider).watchAll().map(
        (rows) => {for (final p in rows) p.id: p.colour},
      ),
);

/// Everything in [window], as calendar items. Loading until tasks, repeating
/// tasks and focus phases have all answered (never a false empty week); an
/// error if any of them failed.
final calendarItemsProvider = Provider.autoDispose
    .family<AsyncValue<List<CalendarItem>>, DateWindow>((ref, window) {
  final tasks = ref.watch(calendarTasksProvider(window));
  final series = ref.watch(recurrenceSeriesProvider);
  final focus = ref.watch(calendarFocusProvider(window));
  for (final v in [tasks, series, focus]) {
    if (v.hasError && !v.hasValue && !v.isLoading) {
      return AsyncError(v.error!, v.stackTrace!);
    }
  }
  if (!tasks.hasValue || !series.hasValue || !focus.hasValue) {
    return const AsyncLoading();
  }
  return AsyncData([
    for (final t in tasks.requireValue)
      if (itemOfTask(t) case final item?) item,
    ...itemsOfSeries(series.requireValue, window.from, window.to),
    ...itemsOfFocus(focus.requireValue),
  ]);
});

/// How full each day of [window] is (month grid), live.
final calendarDensityProvider =
    StreamProvider.autoDispose.family<Map<LocalDate, DayDensity>, DateWindow>(
  (ref, window) => ref
      .watch(schedulingRepositoryProvider)
      .watchDayDensity(window.from, window.to),
);

/// The days a week view of [columns] columns shows around [anchor].
List<LocalDate> weekViewDays(
  LocalDate anchor,
  int columns,
  WeekStart weekStart,
) =>
    windowDates(
      anchor,
      switch (columns) {
        >= 7 => PlanWindow.week,
        >= 3 => PlanWindow.threeDay,
        _ => PlanWindow.day,
      },
      weekStart: weekStart,
    );
