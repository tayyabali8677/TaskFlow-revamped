/// The scheduler wired into the app: asleep until sync is set up, then it
/// syncs on start, on resume and after local writes; turning sync off puts it
/// back to sleep.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/sync_providers.dart';
import 'package:taskflow/src/features/sync/sync_lifecycle.dart';
import 'package:taskflow/src/features/sync/sync_settings.dart';

import '../../support/pump_app.dart';
import 'support/sync_fakes.dart';

Future<AppHarness> mount(
  WidgetTester tester,
  SyncFixture f, {
  StreamController<int>? writes,
}) =>
    pumpApp(
      tester,
      home: const SyncLifecycle(child: SizedBox()),
      overrides: [
        ...f.overrides,
        if (writes != null)
          syncLocalWritesProvider.overrideWithValue(() => writes.stream),
      ],
    );

void main() {
  testWidgets('not set up: no runtime, no transport, no sync, no timers',
      (tester) async {
    final f = SyncFixture();
    final factory = CountingTransportFactory();
    final writes = StreamController<int>.broadcast();
    addTearDown(writes.close);
    final h = await pumpApp(
      tester,
      home: const SyncLifecycle(child: SizedBox()),
      overrides: [
        ...f.overrides.where((o) => o != f.overrides[1]),
        syncTransportFactoryProvider.overrideWithValue(factory),
        syncLocalWritesProvider.overrideWithValue(() => writes.stream),
      ],
    );
    final scheduler = h.container.read(syncSchedulerProvider);
    expect(scheduler.enabled, isFalse);
    expect(scheduler.hasWork, isFalse);
    writes.add(5);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 30));
    expect(factory.opens, 0);
    expect(await h.container.read(syncRuntimeProvider.future), isNull);
    expect(writes.hasListener, isFalse);
    expect(f.runtime.runs, 0);
    await h.dispose();
  });

  testWidgets('set up: syncs at start and runs the daily job', (tester) async {
    final f = SyncFixture(initial: setUpLan);
    final h = await mount(tester, f);
    expect(h.container.read(syncSchedulerProvider).enabled, isTrue);
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    expect(f.runtime.runs, 1);
    expect(f.runtime.maintains, 1);
    await h.dispose();
  });

  testWidgets('a local write syncs 3 seconds later; resume syncs at once',
      (tester) async {
    final f = SyncFixture(initial: setUpLan);
    final writes = StreamController<int>.broadcast();
    addTearDown(writes.close);
    final h = await mount(tester, f, writes: writes);
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    final base = f.runtime.runs;

    writes.add(2);
    await tester.pump(const Duration(seconds: 1));
    expect(f.runtime.runs, base);
    await tester.pump(const Duration(seconds: 3));
    await h.settle();
    expect(f.runtime.runs, base + 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await h.settle();
    expect(f.runtime.runs, base + 2);
    await h.dispose();
  });

  testWidgets('setting up later starts it; turning off stops it',
      (tester) async {
    final f = SyncFixture();
    final h = await mount(tester, f);
    final scheduler = h.container.read(syncSchedulerProvider);
    expect(scheduler.enabled, isFalse);

    unawaited(
      h.container.read(syncSettingsProvider.notifier).setUp(
            transport: SyncTransportKind.lan,
            secret: testSecret,
          ),
    );
    await tester.pump();
    await tester.pump();
    expect(scheduler.enabled, isTrue);
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(f.runtime.runs, 1);

    unawaited(h.container.read(syncSettingsProvider.notifier).turnOff());
    await tester.pump();
    await tester.pump();
    expect(scheduler.enabled, isFalse);
    expect(scheduler.hasWork, isFalse);
    await h.dispose();
  });
}
