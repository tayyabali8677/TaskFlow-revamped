/// Renders the wave B pickers and the task row to PNGs for visual review.
///
/// Writes only when `TF_RENDER_DIR` is set (a scratch directory outside the
/// repo); otherwise each case just pumps and checks nothing threw.
///
///     TF_RENDER_DIR=/tmp/tf-render flutter test test/render/render_pickers_test.dart
library;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/picker_support.dart';
import '../support/render_png.dart';

const _projects = [
  TfEntityOption<String>(
    value: 'home',
    label: 'Household',
    color: Color(0xFF16A34A),
    trailingText: '8',
  ),
  TfEntityOption<String>(
    value: 'work',
    label: 'Website relaunch',
    subtitle: 'Work',
    color: Color(0xFF2563EB),
    trailingText: '14',
  ),
  TfEntityOption<String>(
    value: 'tax',
    label: 'Tax return 2026',
    color: Color(0xFFC68009),
    trailingText: '3',
  ),
];

Widget _frame(BuildContext context, Widget child, {double width = 360}) {
  final c = TfColorSet.of(context);
  return ColoredBox(
    color: c.background,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

Widget _surface(BuildContext context, Widget child, {double width = 320}) {
  final c = TfColorSet.of(context);
  return DecoratedBox(
    decoration: BoxDecoration(
      color: c.surface,
      borderRadius: BorderRadius.circular(TfRadius.md),
      border: Border.all(color: c.borderDivider),
      boxShadow: TfElevation.medium,
    ),
    child: SizedBox(width: width, child: child),
  );
}

Widget _row({
  String title = 'Send the invoice to the accountant',
  bool completed = false,
  TfPriorityLevel? priority = TfPriorityLevel.high,
  TfDueKind due = TfDueKind.tomorrow,
  String? dueText = 'Tomorrow',
  bool selected = false,
  String? project = 'Household',
  List<TfTaskRowTag> tags = const [
    TfTaskRowTag('finance', color: Color(0xFF7A5AA8)),
    TfTaskRowTag('errands'),
  ],
  bool full = true,
  List<TfTaskRowAction> actions = const [],
}) =>
    TfTaskRow(
      title: title,
      completed: completed,
      onToggleComplete: (_) {},
      checkboxLabel: 'Complete',
      semanticLabel: title,
      onOpen: () {},
      priority: priority,
      priorityLabel: 'Priority',
      dueKind: due,
      dueText: dueText,
      projectName: project,
      projectColor: const Color(0xFF16A34A),
      tags: tags,
      subtaskDone: full ? 2 : null,
      subtaskTotal: full ? 5 : null,
      estimateText: full ? '1h 30m' : null,
      recurrenceLabel: full ? 'Weekly' : null,
      reminderLabel: full ? 'Reminder' : null,
      pinnedLabel: full ? 'Pinned' : null,
      selected: selected,
      actions: actions,
      moreLabel: 'More',
      onMore: () {},
    );

void main() {
  setUpAll(loadTfFonts);

  for (final brightness in Brightness.values) {
    testWidgets('date picker ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            _surface(
              context,
              TfDatePickerPanel(
                labels: dateLabels,
                today: today,
                selected: const TfDate(2026, 11, 12),
                hasContent: (d) => d.day % 5 == 0 || d == today,
                onPicked: (_) {},
              ),
            ),
          ),
        ),
        name: 'date-picker',
        size: const Size(380, 520),
        brightness: brightness,
      );
    });

    testWidgets('time picker ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            _surface(
              context,
              TfTimePanel(
                labels: timeLabels,
                value: 9 * 60 + 30,
                autofocus: false,
                onPicked: (_) {},
              ),
              width: 240,
            ),
          ),
        ),
        name: 'time-picker',
        size: const Size(300, 440),
        brightness: brightness,
      );
    });

    testWidgets('entity picker ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            _surface(
              context,
              TfEntityPickerPanel<String>(
                options: _projects,
                selected: const ['work'],
                labels: entityLabels,
                multiple: true,
                onChanged: (_) {},
                onDone: () {},
                onCreate: (n) async => null,
                autofocus: false,
              ),
            ),
          ),
        ),
        name: 'entity-picker',
        size: const Size(380, 400),
        brightness: brightness,
        interact: (tester) async {
          await tester.enterText(find.byType(TextField), 'urgent');
          await tester.pump();
        },
      );
    });

    testWidgets('colour and icon pickers ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _surface(
                  context,
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: TfColourPicker(
                        value: TfPaletteColour.green,
                        onChanged: (_) {},
                        nameOf: (p) => p.name,
                      ),
                    ),
                  ),
                  width: 280,
                ),
                const SizedBox(height: 16),
                _surface(
                  context,
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Center(
                      child: TfIconPicker(
                        value: 'flag',
                        onChanged: (_) {},
                        nameOf: (k) => k,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        name: 'colour-icon-pickers',
        size: const Size(380, 360),
        brightness: brightness,
      );
    });

    testWidgets('form fields ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TfDateField(
                  value: const TfDate(2026, 11, 9),
                  displayText: 'Mon 9 Nov',
                  semanticLabel: 'Due date',
                  labels: dateLabels,
                  today: today,
                  onChanged: (_) {},
                ),
                TfTimeField(
                  value: 9 * 60 + 30,
                  labels: timeLabels,
                  semanticLabel: 'Time',
                  onChanged: (_) {},
                ),
                TfDurationField(
                  value: 150,
                  onChanged: (_) {},
                  invalidMessage: 'Try 1h 30m',
                  semanticLabel: 'Estimate',
                ),
                TfEntityPicker<String>.single(
                  options: _projects,
                  value: 'work',
                  onChanged: (_) {},
                  labels: entityLabels,
                  semanticLabel: 'Project',
                ),
                TfEntityPicker<String>.multiple(
                  options: _projects,
                  values: const ['home', 'work', 'tax'],
                  onChanged: (_) {},
                  labels: entityLabels,
                  semanticLabel: 'Tags',
                ),
                TfColourField(
                  value: TfPaletteColour.purple.color,
                  onChanged: (_) {},
                  nameOf: (p) => p.name,
                  semanticLabel: 'Colour',
                  pickerLabel: 'Choose',
                  closeLabel: 'Close',
                ),
                TfIconField(
                  value: 'folder',
                  onChanged: (_) {},
                  nameOf: (k) => 'Folder',
                  semanticLabel: 'Icon',
                  pickerLabel: 'Choose',
                  closeLabel: 'Close',
                ),
              ],
            ),
          ),
        ),
        name: 'fields',
        size: const Size(400, 520),
        brightness: brightness,
      );
    });

    testWidgets('task rows ${brightness.name} desktop', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              children: [
                _row(),
                _row(selected: true, title: 'Review the draft contract'),
                _row(
                  title: 'Call the bank about the standing order',
                  priority: TfPriorityLevel.veryHigh,
                  due: TfDueKind.overdue,
                  dueText: '2 days overdue',
                  full: false,
                  tags: const [],
                ),
                _row(
                  completed: true,
                  title: 'Book the dentist',
                  priority: null,
                  due: TfDueKind.completedOnTime,
                  dueText: 'Done Mon',
                  full: false,
                  tags: const [],
                  project: null,
                ),
                _row(
                  title: 'Short',
                  priority: TfPriorityLevel.low,
                  due: TfDueKind.none,
                  dueText: null,
                  full: false,
                  tags: const [],
                  project: null,
                ),
                _row(
                  title: List.filled(
                    12,
                    'Draft the quarterly review document',
                  ).join(' '),
                  priority: TfPriorityLevel.medium,
                  due: TfDueKind.future,
                  dueText: 'In 3 weeks',
                  tags: [
                    for (var i = 1; i <= 12; i++) TfTaskRowTag('tag $i'),
                  ],
                ),
              ],
            ),
            width: 720,
          ),
        ),
        name: 'task-rows-desktop',
        size: const Size(760, 640),
        brightness: brightness,
      );
    });

    testWidgets('task rows ${brightness.name} compact + hover', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              children: [
                _row(
                  actions: [
                    TfTaskRowAction(
                      icon: TfIcons.dueDate,
                      label: 'Schedule',
                      onPressed: () {},
                    ),
                    TfTaskRowAction(
                      icon: TfIcons.pin,
                      label: 'Pin',
                      onPressed: () {},
                    ),
                    TfTaskRowAction(
                      icon: TfIcons.delete,
                      label: 'Delete',
                      onPressed: () {},
                    ),
                  ],
                ),
                _row(full: false, title: 'Second row'),
                _row(full: false, title: 'Third row', tags: const []),
              ],
            ),
            width: 1000,
          ),
        ),
        name: 'task-rows-compact-hover',
        size: const Size(1040, 280),
        brightness: brightness,
        density: TfDensity.compact,
        interact: (tester) async {
          final g = await tester.createGesture(kind: PointerDeviceKind.mouse);
          await g.addPointer(location: Offset.zero);
          await g.moveTo(tester.getCenter(find.byType(TfTaskRow).first));
          await tester.pump(const Duration(milliseconds: 200));
        },
      );
    });

    testWidgets('task rows ${brightness.name} compact 2x text', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              children: [
                _row(),
                _row(full: false, title: 'Pay rent', tags: const []),
              ],
            ),
            width: 700,
          ),
        ),
        name: 'task-rows-compact-2x',
        size: const Size(740, 300),
        brightness: brightness,
        density: TfDensity.compact,
        textScale: 2,
      );
    });

    testWidgets('task rows ${brightness.name} android 390', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              children: [
                _row(),
                _row(
                  title: List.filled(
                    10,
                    'Prepare the annual report for the board',
                  ).join(' '),
                  tags: [
                    for (var i = 1; i <= 12; i++) TfTaskRowTag('tag $i'),
                  ],
                ),
                _row(full: false, title: 'Pay rent', tags: const []),
              ],
            ),
            width: 358,
          ),
        ),
        name: 'task-rows-android',
        size: const Size(390, 640),
        brightness: brightness,
        platform: TargetPlatform.android,
      );
    });

    testWidgets('due labels and recurrence ${brightness.name}', (tester) async {
      await renderPng(
        tester,
        Builder(
          builder: (context) => _frame(
            context,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (kind, text) in [
                  (TfDueKind.none, 'No date'),
                  (TfDueKind.future, 'In 3 days'),
                  (TfDueKind.tomorrow, 'Tomorrow'),
                  (TfDueKind.today, 'Today'),
                  (TfDueKind.overdue, '2 days overdue'),
                  (TfDueKind.completedOnTime, 'Done on time'),
                  (TfDueKind.completedLate, 'Done 1 day late'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: TfDueLabel(kind: kind, text: text),
                  ),
                const SizedBox(height: 16),
                const TfRecurrenceSummary(
                  summary: 'Every weekday',
                  nextText: 'Next: Mon 2 Nov',
                ),
                const SizedBox(height: 12),
                const TfRecurrenceSummary(
                  summary: 'Every 3 days',
                  nextText: 'Next: Wed 4 Nov',
                  overrideText: 'Moved to Thu 5 Nov',
                ),
                const SizedBox(height: 12),
                const TfRecurrenceSummary(
                  summary: 'Last day of each month',
                  state: TfRecurrenceState.paused,
                  stateLabel: 'Paused',
                ),
                const SizedBox(height: 12),
                const TfRecurrenceSummary(
                  summary: 'Every week',
                  state: TfRecurrenceState.ended,
                  stateLabel: 'Ended',
                ),
              ],
            ),
          ),
        ),
        name: 'due-recurrence',
        size: const Size(400, 520),
        brightness: brightness,
      );
    });
  }

  testWidgets('date field open as a popover (desktop)', (tester) async {
    await renderPng(
      tester,
      Builder(
        builder: (context) => _frame(
          context,
          Padding(
            padding: const EdgeInsets.all(8),
            child: TfDateField(
              value: const TfDate(2026, 11, 12),
              displayText: 'Thu 12 Nov',
              semanticLabel: 'Due date',
              labels: dateLabels,
              today: today,
              onChanged: (_) {},
              hasContent: (d) => d.day % 4 == 0,
            ),
          ),
          width: 340,
        ),
      ),
      name: 'date-field-open',
      size: const Size(420, 560),
      interact: (tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('date field open as a sheet (Android)', (tester) async {
    await renderPng(
      tester,
      Builder(
        builder: (context) => _frame(
          context,
          TfDateField(
            value: null,
            hintText: 'Add a date',
            semanticLabel: 'Due date',
            labels: dateLabels,
            today: today,
            onChanged: (_) {},
            hasContent: (d) => d.day % 4 == 0,
          ),
          width: 358,
        ),
      ),
      name: 'date-field-sheet-android',
      size: const Size(390, 780),
      platform: TargetPlatform.android,
      interact: (tester) async {
        await tester.tap(find.text('Add a date'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      },
    );
  });
}
