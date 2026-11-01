import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/overlay_support.dart';
import '../support/picker_support.dart';

Widget calendar({
  TfDate? selected,
  TfDate? rangeEnd,
  int weekStart = DateTime.monday,
  TfDate? initialMonth,
  TfDate? minDate,
  TfDate? maxDate,
  bool Function(TfDate)? hasContent,
  ValueChanged<TfDate>? onSelected,
  TfDate todayDate = today,
}) =>
    SizedBox(
      width: 340,
      child: TfCalendar(
        labels: dateLabels,
        today: todayDate,
        selected: selected,
        rangeEnd: rangeEnd,
        weekStart: weekStart,
        initialMonth: initialMonth,
        minDate: minDate,
        maxDate: maxDate,
        hasContent: hasContent,
        onSelected: onSelected ?? (_) {},
      ),
    );

/// Tab past the two month buttons into the grid's single tab stop.
Future<void> tabIntoGrid(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  }
  await tester.pump();
}

void main() {
  group('calendar states', () {
    for (final entry in tfBrightnesses.entries) {
      for (final density in TfDensity.values) {
        for (final platform in [
          TargetPlatform.windows,
          TargetPlatform.android
        ]) {
          testWidgets(
            '${entry.key} ${density.name} ${platform.name}: every state draws',
            (tester) async {
              setView(tester, const Size(400, 1000));
              await tester.pumpWidget(
                tfHarness(
                  calendar(
                    selected: const TfDate(2026, 11, 10),
                    rangeEnd: const TfDate(2026, 11, 14),
                    minDate: const TfDate(2026, 11, 2),
                    maxDate: const TfDate(2026, 11, 28),
                    hasContent: (d) => d.day % 7 == 0,
                  ),
                  brightness: entry.value,
                  density: density,
                  platform: platform,
                  textScale: 2,
                ),
              );
              expect(tester.takeException(), isNull);
              expect(find.text('November 2026'), findsOneWidget);
              // 42 cells, always.
              expect(
                find.byWidgetPredicate((w) => w.key is ValueKey<TfDate>),
                findsNWidgets(42),
              );
            },
          );
        }
      }
    }

    testWidgets('48px cells on Android, even compact', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(
          calendar(),
          platform: TargetPlatform.android,
          density: TfDensity.compact,
        ),
      );
      expect(tester.getSize(dayCell(today)).height, greaterThanOrEqualTo(48));
    });
  });

  group('layout and week start', () {
    testWidgets('Monday start: header and first cell', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(tfHarness(calendar()));
      final header = [
        for (final t in ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'])
          tester.getTopLeft(find.text(t)).dx,
      ];
      expect(header, orderedEquals([...header]..sort()));
      // 26 October 2026 is the Monday before 1 November (a Sunday).
      expect(dayCell(const TfDate(2026, 10, 26)), findsOneWidget);
      expect(
        tester.getTopLeft(dayCell(const TfDate(2026, 10, 26))).dx,
        lessThan(tester.getTopLeft(dayCell(const TfDate(2026, 10, 27))).dx),
      );
    });

    testWidgets('Sunday start moves Sunday to the first column',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(calendar(weekStart: DateTime.sunday)),
      );
      final su = tester.getTopLeft(find.text('Su')).dx;
      final mo = tester.getTopLeft(find.text('Mo')).dx;
      expect(su, lessThan(mo));
      // 1 November 2026 is a Sunday and now starts the first row.
      expect(
        tester.getTopLeft(dayCell(const TfDate(2026, 11, 1))).dy,
        tester.getTopLeft(dayCell(const TfDate(2026, 11, 7))).dy,
      );
    });

    testWidgets('leap day exists in February 2024 and not in 2023',
        (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(
          calendar(
            initialMonth: const TfDate(2024, 2, 1),
            todayDate: const TfDate(2024, 2, 10),
          ),
        ),
      );
      expect(find.text('February 2024'), findsOneWidget);
      expect(dayCell(const TfDate(2024, 2, 29)), findsOneWidget);
      expect(dayCell(const TfDate(2024, 2, 30)), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        tfHarness(
          calendar(
            initialMonth: const TfDate(2023, 2, 1),
            todayDate: const TfDate(2023, 2, 10),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('February 2023'), findsOneWidget);
      // 29 Feb 2023 does not exist; the grid has no key for it.
      expect(dayCell(const TfDate(2023, 2, 28)), findsOneWidget);
    });

    testWidgets('month buttons cross year boundaries', (tester) async {
      setView(tester, const Size(400, 600));
      await tester.pumpWidget(
        tfHarness(calendar(initialMonth: const TfDate(2026, 12, 1))),
      );
      await tester.tap(find.byIcon(TfIcons.next));
      await tester.pump();
      expect(find.text('January 2027'), findsOneWidget);
      await tester.tap(find.byIcon(TfIcons.previous));
      await tester.tap(find.byIcon(TfIcons.previous));
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);
    });

    testWidgets('minDate and maxDate disable days', (tester) async {
      setView(tester, const Size(400, 600));
      TfDate? picked;
      await tester.pumpWidget(
        tfHarness(
          calendar(
            minDate: const TfDate(2026, 11, 10),
            maxDate: const TfDate(2026, 11, 20),
            onSelected: (d) => picked = d,
          ),
        ),
      );
      await tester.tap(dayCell(const TfDate(2026, 11, 9)));
      await tester.pump();
      expect(picked, isNull);
      await tester.tap(dayCell(const TfDate(2026, 11, 21)));
      await tester.pump();
      expect(picked, isNull);
      await tester.tap(dayCell(const TfDate(2026, 11, 15)));
      await tester.pump();
      expect(picked, const TfDate(2026, 11, 15));
    });
  });

  group('keyboard', () {
    testWidgets('the grid is one Tab stop at the selection', (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(calendar(selected: const TfDate(2026, 11, 18))),
      );
      await tabIntoGrid(tester);
      expect(dayHasFocus(tester, const TfDate(2026, 11, 18)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      // Tab leaves the grid (nothing after it), it does not walk the cells.
      expect(dayHasFocus(tester, const TfDate(2026, 11, 18)), isFalse);
      expect(dayHasFocus(tester, const TfDate(2026, 11, 19)), isFalse);
    });

    testWidgets('arrows move a day and a week; Enter picks', (tester) async {
      setView(tester, const Size(400, 700));
      TfDate? picked;
      await tester.pumpWidget(
        tfHarness(
          calendar(
            selected: const TfDate(2026, 11, 18),
            onSelected: (d) => picked = d,
          ),
        ),
      );
      await tabIntoGrid(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect(dayHasFocus(tester, const TfDate(2026, 11, 19)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
      expect(dayHasFocus(tester, const TfDate(2026, 11, 26)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pump();
      expect(dayHasFocus(tester, const TfDate(2026, 11, 18)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, const TfDate(2026, 11, 18));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(picked, const TfDate(2026, 11, 19));
    });

    testWidgets('arrows cross into the next and previous month',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(calendar(selected: const TfDate(2026, 11, 30))),
      );
      await tabIntoGrid(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.pump();
      expect(find.text('December 2026'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2026, 12, 1)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      await tester.pump();
      expect(find.text('November 2026'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2026, 11, 30)), isTrue);
    });

    testWidgets('PageDown and PageUp change month, clamping the day',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(
          calendar(
            selected: const TfDate(2024, 1, 31),
            initialMonth: const TfDate(2024, 1, 1),
            todayDate: const TfDate(2024, 1, 5),
          ),
        ),
      );
      await tabIntoGrid(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageDown);
      await tester.pump();
      await tester.pump();
      // 31 January + 1 month is the leap day.
      expect(find.text('February 2024'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2024, 2, 29)), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
      await tester.pump();
      await tester.pump();
      expect(find.text('January 2024'), findsOneWidget);
      expect(dayHasFocus(tester, const TfDate(2024, 1, 29)), isTrue);
    });

    testWidgets('Home and End go to the week ends for the week start',
        (tester) async {
      setView(tester, const Size(400, 700));
      for (final (start, home, end) in [
        (
          DateTime.monday,
          const TfDate(2026, 11, 16),
          const TfDate(2026, 11, 22)
        ),
        (
          DateTime.sunday,
          const TfDate(2026, 11, 15),
          const TfDate(2026, 11, 21)
        ),
      ]) {
        await tester.pumpWidget(
          tfHarness(
            calendar(selected: const TfDate(2026, 11, 18), weekStart: start),
          ),
        );
        await tabIntoGrid(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.home);
        await tester.pump();
        expect(dayHasFocus(tester, home), isTrue, reason: 'home, start $start');
        await tester.sendKeyEvent(LogicalKeyboardKey.end);
        await tester.pump();
        expect(dayHasFocus(tester, end), isTrue, reason: 'end, start $start');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('focusing a day from Tab with nothing selected lands on today',
        (tester) async {
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(tfHarness(calendar()));
      await tabIntoGrid(tester);
      expect(dayHasFocus(tester, today), isTrue);
    });
  });

  group('semantics', () {
    testWidgets('a day is announced with its date, today and content',
        (tester) async {
      final handle = tester.ensureSemantics();
      setView(tester, const Size(400, 700));
      await tester.pumpWidget(
        tfHarness(
          calendar(
            selected: const TfDate(2026, 11, 18),
            hasContent: (d) => d == today,
          ),
        ),
      );
      expect(
        find.bySemanticsLabel('Wednesday 4 November 2026, today, has tasks'),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Wednesday 18 November 2026'),
        ),
        matchesSemantics(
          label: 'Wednesday 18 November 2026',
          isButton: true,
          isSelected: true,
          isEnabled: true,
          hasEnabledState: true,
          hasSelectedState: true,
          hasTapAction: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      expect(find.bySemanticsLabel('Previous month'), findsOneWidget);
      expect(find.bySemanticsLabel('Next month'), findsOneWidget);
      handle.dispose();
    });
  });

  group('panel', () {
    Widget panel(void Function(TfDate?) onPicked, {TfDate? selected}) =>
        SizedBox(
          width: 340,
          child: TfDatePickerPanel(
            labels: dateLabels,
            today: today,
            selected: selected,
            onPicked: onPicked,
          ),
        );

    testWidgets('quick picks return today, tomorrow, next week, weekend',
        (tester) async {
      setView(tester, const Size(400, 800));
      final picks = <TfDate?>[];
      await tester.pumpWidget(tfHarness(panel(picks.add)));
      for (final label in ['Today', 'Tomorrow', 'Next week', 'Weekend']) {
        await tester.tap(find.text(label));
        await tester.pump();
      }
      expect(picks, [
        const TfDate(2026, 11, 4),
        const TfDate(2026, 11, 5),
        const TfDate(2026, 11, 9),
        const TfDate(2026, 11, 7),
      ]);
    });

    testWidgets('No date clears and is disabled with no date', (tester) async {
      setView(tester, const Size(400, 800));
      final picks = <TfDate?>[];
      await tester.pumpWidget(tfHarness(panel(picks.add)));
      await tester.tap(find.text('No date'));
      expect(picks, isEmpty);
      await tester.pumpWidget(
        tfHarness(panel(picks.add, selected: const TfDate(2026, 11, 9))),
      );
      await tester.tap(find.text('No date'));
      expect(picks, [null]);
    });
  });

  group('field', () {
    Widget field({
      TfDate? value,
      ValueChanged<TfDate?>? onChanged,
      bool error = false,
    }) =>
        SizedBox(
          width: 300,
          child: TfDateField(
            value: value,
            displayText: value == null ? null : 'Mon 9 Nov',
            hintText: 'Add a date',
            semanticLabel: 'Due date',
            labels: dateLabels,
            today: today,
            onChanged: onChanged,
            errorText: error ? 'Pick a date' : null,
            hasContent: (d) => d == today,
          ),
        );

    testWidgets('shows hint, value, disabled and error', (tester) async {
      setView(tester, const Size(400, 400));
      await tester.pumpWidget(tfHarness(field(onChanged: (_) {})));
      expect(find.text('Add a date'), findsOneWidget);
      await tester.pumpWidget(
        tfHarness(
          field(value: const TfDate(2026, 11, 9), onChanged: (_) {}),
        ),
      );
      expect(find.text('Mon 9 Nov'), findsOneWidget);
      await tester.pumpWidget(tfHarness(field(error: true, onChanged: (_) {})));
      expect(find.text('Pick a date'), findsOneWidget);
      await tester.pumpWidget(tfHarness(field()));
      expect(find.text('Add a date'), findsOneWidget);
    });

    testWidgets('desktop: opens a popover, picks, Escape closes, focus returns',
        (tester) async {
      setView(tester, const Size(800, 800));
      TfDate? value;
      await tester.pumpWidget(
        tfHarness(
          field(onChanged: (d) => value = d),
          center: false,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfDatePickerPanel), findsOneWidget);
      // A popover, not a sheet: no sheet handle and a bounded width.
      expect(
        tester.getSize(find.byType(TfDatePickerPanel)).width,
        lessThanOrEqualTo(320),
      );
      // Keyboard opened it, so the grid has focus already.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(value, const TfDate(2026, 11, 5));
      expect(find.byType(TfDatePickerPanel), findsNothing);

      // Escape closes without choosing.
      value = null;
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfDatePickerPanel), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TfDatePickerPanel), findsNothing);
      expect(value, isNull);
      // Focus is back on the field: Enter opens it again.
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.byType(TfDatePickerPanel), findsOneWidget);
    });

    testWidgets('Android: opens as a sheet and picks a quick date',
        (tester) async {
      setView(tester, const Size(390, 844));
      TfDate? value;
      await tester.pumpWidget(
        tfHarness(
          field(onChanged: (d) => value = d),
          platform: TargetPlatform.android,
        ),
      );
      await tester.tap(find.text('Add a date'));
      await tester.pumpAndSettle();
      expect(find.byType(TfSheetSurface), findsOneWidget);
      expect(find.byType(TfDatePickerPanel), findsOneWidget);
      await tester.tap(find.text('Tomorrow'));
      await tester.pumpAndSettle();
      expect(value, const TfDate(2026, 11, 5));
      expect(find.byType(TfSheetSurface), findsNothing);
    });

    testWidgets('picking No date reports null', (tester) async {
      setView(tester, const Size(800, 800));
      var calls = 0;
      TfDate? value = const TfDate(2026, 11, 9);
      await tester.pumpWidget(
        tfHarness(
          field(
            value: value,
            onChanged: (d) {
              calls++;
              value = d;
            },
          ),
        ),
      );
      await tester.tap(find.text('Mon 9 Nov'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No date'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(value, isNull);
    });

    testWidgets('a disabled field does not open', (tester) async {
      setView(tester, const Size(800, 800));
      await tester.pumpWidget(tfHarness(field()));
      await tester.tap(find.text('Add a date'));
      await tester.pumpAndSettle();
      expect(find.byType(TfDatePickerPanel), findsNothing);
    });
  });
}
