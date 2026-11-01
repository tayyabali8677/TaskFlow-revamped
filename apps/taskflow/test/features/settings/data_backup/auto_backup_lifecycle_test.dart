/// The app-start and resume trigger for the automatic backup, with a fake
/// clock. The scheduling rules themselves are tested in tf_data.
library;

import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/data_providers.dart';
import 'package:taskflow/src/features/settings/data_backup/auto_backup_lifecycle.dart';
import 'package:tf_data/tf_data.dart';

import 'harness.dart';

void main() {
  Future<DataHarness> start(
    WidgetTester tester, {
    Duration delay = Duration.zero,
  }) async {
    final h = DataHarness(tester);
    await h.start(
      screen: AutoBackupLifecycle(
        startupDelay: delay,
        child: const SizedBox.expand(),
      ),
    );
    return h;
  }

  testWidgets('runs on start when none exists, and not again the same day', (
    tester,
  ) async {
    final h = await start(tester);
    await h.settle(8);
    expect(h.backupNames, hasLength(1));

    // A resume the same day does nothing.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(8);
    expect(h.backupNames, hasLength(1));
  });

  testWidgets('a resume after 6 days does nothing, after 7 days backs up', (
    tester,
  ) async {
    final h = await start(tester);
    await h.settle(8);
    expect(h.backupNames, hasLength(1));

    h.advance(const Duration(days: 6));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(8);
    expect(h.backupNames, hasLength(1));

    h.advance(const Duration(days: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(8);
    expect(h.backupNames, hasLength(2));
  });

  testWidgets('does nothing when switched off', (tester) async {
    final h = DataHarness(tester);
    await h.start(
      screen: const AutoBackupLifecycle(
        startupDelay: Duration(seconds: 1),
        child: SizedBox.expand(),
      ),
    );
    final auto = await tester.runAsync(
      () => h.container.read(autoBackupProvider.future),
    );
    await tester.runAsync(() => auto!.setEnabled(false));

    await tester.pump(const Duration(seconds: 2));
    await h.settle(8);
    expect(h.backupNames, isEmpty);
  });

  testWidgets('waits for the start-up delay and never blocks the first frame', (
    tester,
  ) async {
    final h = DataHarness(tester);
    await h.start(
      screen: const AutoBackupLifecycle(
        startupDelay: Duration(seconds: 3),
        child: Text('first frame'),
      ),
    );
    expect(find.text('first frame'), findsOneWidget);
    await h.settle(4);
    expect(h.backupNames, isEmpty, reason: 'still inside the delay');

    await tester.pump(const Duration(seconds: 3));
    await h.settle(8);
    expect(h.backupNames, hasLength(1));
  });

  testWidgets('a failing disk is recorded quietly and does not throw', (
    tester,
  ) async {
    final h = await start(tester, delay: const Duration(seconds: 1));
    h.storage.failWrites = true;
    await tester.pump(const Duration(seconds: 1));
    await h.settle(8);

    expect(tester.takeException(), isNull);
    final auto = await tester.runAsync(
      () => h.container.read(autoBackupProvider.future),
    );
    expect(
      await tester.runAsync(auto!.lastFailureDate),
      isNotNull,
      reason: 'the failure is remembered for Settings to show',
    );
    expect(h.backupNames, isEmpty);

    // Same day: a resume does not hammer the failing disk again.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(8);
    expect(h.backupNames, isEmpty);

    // Next day, disk back: it recovers by itself and clears the failure.
    h.storage.failWrites = false;
    h.advance(const Duration(days: 1));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle(8);
    expect(h.backupNames, hasLength(1));
    expect(await tester.runAsync(auto.lastFailureDate), isNull);
    expect(await tester.runAsync(auto.lastSuccessDate), isNotNull);
    expect(AutoBackupPolicy.defaultIntervalDays, 7);
  });
}
