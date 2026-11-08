/// The block editor sheet draws a block once and writes when Save is pressed.
/// It used to write the day it had drawn along with the start and length, so a
/// block that moved to another day while the sheet was open (a sync, a drag on
/// another screen) was put back on the old day by a Save that never touched
/// the day.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';

import '../features/calendar/calendar_harness.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

void main() {
  testWidgets('Save does not move a block back to the day the sheet was drawn',
      (tester) async {
    final h = await pumpCalendar(
      tester,
      platform: TfPlatformKind.android,
      size: const Size(390, 800),
    );
    final task = await seedBlock(h, 'Standup', calMon, 9 * 60);
    await h.settle();
    await tester.tap(blockChip('Standup'));
    await tester.pumpAndSettle();
    expect(find.text('Starts at'), findsOneWidget);

    // While the sheet is open the block is moved to Tuesday.
    await h.write(
      () => h.container.read(schedulingRepositoryProvider).moveBlock(
            task.id,
            date: calTue,
            startMinute: 9 * 60,
          ),
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await h.settle();

    final row = await readTask(h, task.id);
    expect(row.scheduledDate, calTue, reason: 'the newer move stands');
    await _unmount(tester);
  });
}
