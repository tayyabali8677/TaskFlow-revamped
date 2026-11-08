/// A task whose estimate is longer than a day (the capture parser accepts up
/// to 30 days, "~30h") could not be put on the daily plan: placing it passed
/// that estimate on as the block length and the repository refuses a length
/// above 1440 minutes (or below 1), so every placement ended in "could not be
/// saved".
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/plan/plan_screen.dart';

import '../features/calendar/calendar_harness.dart';
import '../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

void main() {
  for (final estimate in [1800, 0]) {
    testWidgets('a task estimated at $estimate minutes can be placed',
        (tester) async {
      final h = await pumpApp(
        tester,
        home: const PlanScreen(),
        now: calNow,
        today: calMon,
      );
      await tester.pumpAndSettle();
      await h.settle();
      final task = await h.write(
        () => h.tasks.create(
          title: 'Long job',
          dueDate: calMon,
          estimateMinutes: estimate,
        ),
      );
      await h.settle();
      await tester.tap(find.byKey(ValueKey('unscheduled-${task.id}')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(RegExp(r'^Place on Monday at 10:30\sAM$')),
      );
      await tester.pumpAndSettle();
      await h.settle();

      final row = await readTask(h, task.id);
      expect(row.scheduledDate, calMon);
      expect(row.scheduledStartMinute, 10 * 60 + 30);
      expect(row.estimateMinutes, estimate, reason: 'the estimate is kept');
      await _unmount(tester);
    });
  }
}
