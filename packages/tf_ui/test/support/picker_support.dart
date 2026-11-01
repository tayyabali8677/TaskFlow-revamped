import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// English labels for the date picker, as an app's l10n would supply them.
final TfDatePickerLabels dateLabels = TfDatePickerLabels(
  weekdayNames: const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'],
  monthTitle: (m) => '${_months[m.month - 1]} ${m.year}',
  dayName: (d) =>
      '${_weekdays[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}',
  previousMonth: 'Previous month',
  nextMonth: 'Next month',
  todayLabel: 'Today',
  tomorrowLabel: 'Tomorrow',
  nextWeekLabel: 'Next week',
  weekendLabel: 'Weekend',
  clearLabel: 'No date',
  hasContentLabel: 'has tasks',
  todayMarker: 'today',
  pickerLabel: 'Choose a date',
  closeLabel: 'Close',
);

const TfTimePickerLabels timeLabels = TfTimePickerLabels(
  entryLabel: 'Time',
  entryHint: 'Type a time',
  invalidMessage: 'Not a time',
  clearLabel: 'No time',
  pickerLabel: 'Choose a time',
  closeLabel: 'Close',
);

/// Wednesday 4 November 2026.
const TfDate today = TfDate(2026, 11, 4);

final TfEntityPickerLabels entityLabels = TfEntityPickerLabels(
  searchHint: 'Search',
  searchLabel: 'Search projects',
  noResults: 'Nothing matches',
  emptyOptions: 'No projects yet',
  pickerLabel: 'Choose a project',
  closeLabel: 'Close',
  loadingLabel: 'Loading projects',
  doneLabel: 'Done',
  clearLabel: 'No project',
  createLabel: (q) => 'Create "$q"',
  createFailed: 'Could not create',
  createExists: (q) => '"$q" already exists',
  moreLabel: (n) => '$n more',
);

/// The calendar cell for [d] (cells are keyed by their date).
Finder dayCell(TfDate d) => find.byKey(ValueKey<TfDate>(d));

/// Whether the calendar cell for [d] holds keyboard focus.
bool dayHasFocus(WidgetTester tester, TfDate d) => tester
    .widget<Focus>(
      find.descendant(of: dayCell(d), matching: find.byType(Focus)).first,
    )
    .focusNode!
    .hasFocus;
