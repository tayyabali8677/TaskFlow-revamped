/// Renders the wave C time components to PNGs for visual review.
///
/// Writes only when `TF_RENDER_DIR` is set (a scratch directory outside the
/// repo); otherwise each case just pumps and checks nothing threw.
///
///     TF_RENDER_DIR=/tmp/tf-render flutter test test/render/render_time_test.dart
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/render_png.dart';
import '../support/time_support.dart';

const _blue = Color(0xFF2563EB);
const _green = Color(0xFF16A34A);
const _amber = Color(0xFFC68009);

List<TfTimeGridDay> _week(int count) => [
      for (var i = 0; i < count; i++)
        TfTimeGridDay(
          label: [
            'Mon 2',
            'Tue 3',
            'Wed 4',
            'Thu 5',
            'Fri 6',
            'Sat 7',
            'Sun 8'
          ][i],
          semanticLabel: 'Day $i',
          secondaryLabel: i == 0 ? '4 tasks, 5h' : (i < 4 ? '2 tasks' : null),
          isToday: i == 0,
          nowMinute: i == 0 ? 645 : null,
          nowLabel: 'Now, 10:45',
          allDay: i == 1
              ? const [
                  TfAllDayItem(
                    id: 'ad',
                    title: 'Submit expenses',
                    semanticLabel: 'Submit expenses, all day',
                    color: _amber,
                  ),
                ]
              : const [],
          zones: i < 5
              ? const [
                  TfTimeGridZone(
                    startMinute: 540,
                    endMinute: 720,
                    level: TfEnergyLevel.peak,
                    label: 'Peak',
                    semanticLabel: 'Peak energy',
                  ),
                  TfTimeGridZone(
                    startMinute: 780,
                    endMinute: 900,
                    level: TfEnergyLevel.low,
                    label: 'Low',
                    semanticLabel: 'Low energy',
                  ),
                ]
              : const [],
          blocks: i == 0
              ? [
                  block('a',
                      start: 540,
                      end: 630,
                      color: _blue,
                      title: 'Draft the proposal'),
                  block('b',
                      start: 600,
                      end: 660,
                      lane: 1,
                      laneCount: 2,
                      color: _green,
                      title: 'Call the plumber'),
                  block('c',
                      start: 780,
                      end: 810,
                      title: 'Focus session',
                      kind: TfBlockKind.focusSession,
                      editable: false),
                  block('r',
                      start: 840,
                      end: 900,
                      color: _amber,
                      title: 'Weekly review',
                      kind: TfBlockKind.recurring),
                ]
              : (i < 4
                  ? [
                      block('x$i',
                          start: 570 + i * 30,
                          end: 630 + i * 45,
                          color: _blue,
                          title: 'Task $i')
                    ]
                  : const []),
        ),
    ];

Widget _grid(int days, {bool placeMode = false}) => TfTimeGrid(
      days: _week(days),
      labels: gridLabels,
      startMinute: 480,
      endMinute: 1080,
      selectedBlockId: 'a',
      placeMode: placeMode,
    );

const _monthLabels = TfMonthGridLabels(
  gridLabel: 'November 2026',
  weekdays: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
  overdueLabel: 'Has overdue tasks',
);

List<TfMonthCell> _month() => [
      for (var i = 0; i < 35; i++)
        TfMonthCell(
          dayText: '${(i + 26) % 31 + 1}',
          semanticLabel: 'Day $i',
          inMonth: i >= 6 && i < 36,
          isToday: i == 7,
          overdue: i == 9,
          density: i % 5 == 0 ? 3 : (i % 4 == 0 ? 1 : 0),
          countText: i % 4 == 0 ? '3 tasks' : null,
          overflowText: i % 5 == 0 ? '+2 more' : null,
          items: i % 4 == 0
              ? [
                  const TfMonthItem(title: 'Draft the proposal', color: _blue),
                  const TfMonthItem(title: 'Call the plumber', color: _green),
                  const TfMonthItem(title: 'Pay invoice', completed: true),
                  if (i % 5 == 0) const TfMonthItem(title: 'Review notes'),
                ]
              : const [],
        ),
    ];

void main() {
  setUpAll(loadTfFonts);

  for (final b in Brightness.values) {
    testWidgets('week, 7 columns, ${b.name}', (tester) async {
      await renderPng(tester, _grid(7),
          name: 'time-week', size: const Size(1280, 640), brightness: b);
      expect(tester.takeException(), isNull);
    });

    testWidgets('day, 1 column on a phone, ${b.name}', (tester) async {
      await renderPng(
        tester,
        Column(
          children: [
            TfWeekStrip(
              days: [
                for (var i = 0; i < 7; i++)
                  TfWeekStripDay(
                    weekdayText: ['M', 'T', 'W', 'T', 'F', 'S', 'S'][i],
                    dayText: '${i + 2}',
                    semanticLabel: 'Day $i',
                    isToday: i == 0,
                    contentCount: i % 4,
                  ),
              ],
              selectedIndex: 0,
              onSelect: (_) {},
              label: 'Days',
            ),
            Expanded(child: _grid(1)),
          ],
        ),
        name: 'time-day-phone',
        size: const Size(390, 700),
        brightness: b,
        platform: TargetPlatform.android,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap to place, ${b.name}', (tester) async {
      await renderPng(tester, _grid(3, placeMode: true),
          name: 'time-place', size: const Size(700, 500), brightness: b);
      expect(tester.takeException(), isNull);
    });

    testWidgets('month at 1100, 600 and 360, ${b.name}', (tester) async {
      for (final w in [1100.0, 600.0, 360.0]) {
        await renderPng(
          tester,
          TfMonthGrid(cells: _month(), labels: _monthLabels, selectedIndex: 12),
          name: 'time-month-${w.toInt()}',
          size: Size(w, 560),
          brightness: b,
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('timer states, ${b.name}', (tester) async {
      const labels = TfTimerLabels(
          start: 'Start',
          pause: 'Pause',
          resume: 'Resume',
          skip: 'Skip',
          stop: 'Stop');
      await renderPng(
        tester,
        Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 24,
            runSpacing: 24,
            children: [
              for (final s in TfTimerState.values)
                SizedBox(
                  width: 260,
                  child: TfTimerDisplay(
                    state: s,
                    digitsText: s == TfTimerState.overRun ? '+02:10' : '24:59',
                    phaseLabel: s.name,
                    semanticLabel: s.name,
                    labels: labels,
                    progress: 0.4,
                    taskTitle: 'Write the report',
                    onStart: () {},
                    onPause: () {},
                    onResume: () {},
                    onSkip: () {},
                    onStop: () {},
                  ),
                ),
              for (final s in [TfTimerState.runningWork, TfTimerState.paused])
                SizedBox(
                  width: 300,
                  child: TfTimerDisplay(
                    state: s,
                    variant: TfTimerVariant.compact,
                    digitsText: '12:04',
                    phaseLabel: s.name,
                    semanticLabel: s.name,
                    labels: labels,
                    progress: 0.6,
                    taskTitle: 'Write the report',
                    onPause: () {},
                    onResume: () {},
                    onStop: () {},
                  ),
                ),
            ],
          ),
        ),
        name: 'time-timer',
        size: const Size(1200, 760),
        brightness: b,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('chips and bands, ${b.name}', (tester) async {
      await renderPng(
        tester,
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final t in TfTokenType.values)
                    for (final s in TfTokenState.values)
                      if (t.index < 3 || s == TfTokenState.confirmed)
                        TfParsedTokenChip(
                          type: t,
                          state: s,
                          label: '${t.name} ${s.name}',
                          semanticLabel: '${t.name} ${s.name}',
                          onPrimary: () {},
                          onReject: () {},
                          rejectLabel: 'Remove',
                        ),
                ],
              ),
              const SizedBox(height: 24),
              for (final l in TfEnergyLevel.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: 360,
                    height: 40,
                    child: TfEnergyBand(
                        level: l,
                        label: '${l.name} energy',
                        current: l == TfEnergyLevel.good),
                  ),
                ),
              const SizedBox(
                width: 360,
                height: 40,
                child: TfEnergyBand(
                    level: TfEnergyLevel.peak,
                    label: 'Overlaps another zone',
                    conflict: true),
              ),
            ],
          ),
        ),
        name: 'time-chips',
        size: const Size(900, 460),
        brightness: b,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
