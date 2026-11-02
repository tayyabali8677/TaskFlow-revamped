/// The Sync screen: pairing on Windows and on Android, status, devices, code,
/// health, what needs a look, turning off. Platform pieces are fakes. Every
/// state is also built at 360 px wide and 2x text, where nothing may overflow.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/sync_providers.dart';
import 'package:taskflow/src/features/sync/sync_controller.dart';
import 'package:taskflow/src/features/sync/sync_runtime.dart';
import 'package:taskflow/src/features/sync/sync_screen.dart';
import 'package:taskflow/src/features/sync/sync_settings.dart';
import 'package:taskflow/src/features/sync/sync_transport.dart';
import 'package:tf_sync/tf_sync.dart' show ParkReason;

import '../../support/pump_app.dart';
import 'support/sync_fakes.dart';

const _narrow = Size(360, 740);
const _tall = Size(360, 9000);

Future<AppHarness> open(
  WidgetTester tester,
  SyncFixture f, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 3000),
  double textScale = 1,
}) =>
    pumpApp(
      tester,
      home: const SyncScreen(),
      overrides: f.overrides,
      platform: platform,
      size: size,
      textScale: textScale,
    );

Future<void> typeInto(WidgetTester tester, Key key, String text) async {
  await tester.enterText(
    find.descendant(of: find.byKey(key), matching: find.byType(EditableText)),
    text,
  );
  await tester.pump();
}

SyncSettings? stored(SyncFixture f) {
  final v = f.prefs.values;
  if (v['sync.secret'] == null) return null;
  return SyncSettings(
    transport: SyncTransportKind.values.byName(v['sync.transport']!),
    folderPath: v['sync.folder'],
    secretCode: v['sync.secret'],
    deviceName: v['sync.name'] ?? '',
  );
}

void main() {
  group('set-up on Windows', () {
    testWidgets(
        'offers Wi-Fi and folder; a new group shows a code and turns on',
        (tester) async {
      final f = SyncFixture();
      final h = await open(tester, f);

      expect(find.text('Same Wi-Fi'), findsOneWidget);
      expect(find.text('Shared folder'), findsOneWidget);
      // The default name is the machine's name and can be changed.
      expect(find.text('Test PC'), findsOneWidget);
      final code = tester
          .widget<SelectableText>(find.byKey(const ValueKey('sync-new-code')))
          .data!;
      expect(code.replaceAll('-', '').length, 26);

      await tester.tap(find.text('Copy'));
      await tester.pump();
      expect(f.clipboard.text, code);

      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      final s = stored(f)!;
      expect(s.transport, SyncTransportKind.lan);
      expect(s.secretCode, code);
      // The screen is now the dashboard.
      expect(find.text('Sync now'), findsOneWidget);
    });

    testWidgets('folder: the button waits for a chosen folder', (tester) async {
      final f = SyncFixture();
      f.folder.next = r'C:\Users\me\Sync';
      final h = await open(tester, f);

      await tester.tap(find.text('Shared folder'));
      await tester.pump();
      expect(find.text('No folder chosen yet.'), findsOneWidget);
      // Disabled without a folder: pressing does nothing.
      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      expect(stored(f), isNull);

      await tester.tap(find.text('Choose folder'));
      await h.settle();
      expect(f.folder.calls, 1);
      expect(find.text(r'Folder: C:\Users\me\Sync'), findsOneWidget);

      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      expect(stored(f)!.transport, SyncTransportKind.folder);
      expect(stored(f)!.folderPath, r'C:\Users\me\Sync');
    });

    testWidgets('a cancelled folder dialog changes nothing', (tester) async {
      final f = SyncFixture();
      final h = await open(tester, f);
      await tester.tap(find.text('Shared folder'));
      await tester.pump();
      await tester.tap(find.text('Choose folder'));
      await h.settle();
      expect(find.text('No folder chosen yet.'), findsOneWidget);
    });
  });

  group('set-up on Android', () {
    testWidgets('folder is not offered; joining with a pasted code works',
        (tester) async {
      final f = SyncFixture();
      final h = await open(tester, f, platform: TfPlatformKind.android);

      expect(
        find.text('Not available on Android. Use Same Wi-Fi on your phone.'),
        findsOneWidget,
      );
      // Tapping the disabled tile keeps Wi-Fi selected.
      await tester.tap(find.text('Shared folder'));
      await tester.pump();
      expect(find.text('Choose folder'), findsNothing);

      await tester.tap(find.text('Join with a code'));
      await tester.pump();
      // Nothing to join with yet: button disabled with a reason.
      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      expect(stored(f), isNull);

      f.clipboard.text = '  $testCode ';
      await tester.tap(find.text('Paste'));
      await h.settle();
      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      expect(stored(f)!.secretCode, testCode);
      expect(stored(f)!.transport, SyncTransportKind.lan);
    });

    testWidgets('a wrong code is explained and nothing is stored',
        (tester) async {
      final f = SyncFixture();
      final h = await open(tester, f, platform: TfPlatformKind.android);
      await tester.tap(find.text('Join with a code'));
      await tester.pump();
      await typeInto(tester, const ValueKey('sync-join-code'), 'NOT-A-CODE');
      await tester.tap(find.text('Turn on sync'));
      await h.settle();
      expect(
        find.textContaining('That code is not valid'),
        findsOneWidget,
      );
      expect(stored(f), isNull);
      // Editing clears the message.
      await typeInto(tester, const ValueKey('sync-join-code'), testCode);
      expect(find.textContaining('That code is not valid'), findsNothing);
    });
  });

  group('dashboard', () {
    Future<(SyncFixture, AppHarness)> dash(
      WidgetTester tester, {
      FakeSyncRuntime? runtime,
      Size size = const Size(1280, 3000),
      double textScale = 1,
      TfPlatformKind platform = TfPlatformKind.desktop,
    }) async {
      final f = SyncFixture(runtime: runtime, initial: setUpLan);
      final h = await open(
        tester,
        f,
        size: size,
        textScale: textScale,
        platform: platform,
      );
      return (f, h);
    }

    testWidgets('Sync now runs a round and reports it', (tester) async {
      final (f, h) = await dash(tester);
      expect(find.text('Not synced yet.'), findsOneWidget);
      expect(find.text('Ready to sync.'), findsOneWidget);

      await tester.tap(find.text('Sync now'));
      await h.settle();
      expect(f.runtime.runs, 1);
      expect(find.text('Up to date.'), findsOneWidget);
      expect(find.textContaining('Last synced Nov 1 at'), findsOneWidget);
    });

    final outcomes = <(SyncRunSummary, String)>[
      (
        const SyncRunSummary(
          status: SyncRunStatus.partial,
          atMs: 1,
          unreachableDevices: ['10.0.0.5:47601'],
        ),
        'Not answering: 10.0.0.5:47601.',
      ),
      (
        const SyncRunSummary(status: SyncRunStatus.unreachable, atMs: 1),
        'Cannot reach your other devices',
      ),
      (
        const SyncRunSummary(status: SyncRunStatus.updateRequired, atMs: 1),
        'Update TaskFlow on this device to sync',
      ),
      (
        const SyncRunSummary(status: SyncRunStatus.catchingUp, atMs: 1),
        'Catching up with your other devices',
      ),
      (
        const SyncRunSummary(status: SyncRunStatus.failed, atMs: 1),
        'Sync did not work',
      ),
    ];
    for (final (summary, text) in outcomes) {
      testWidgets('outcome in plain words: $text', (tester) async {
        final rt = FakeSyncRuntime()..next = summary;
        final (_, h) = await dash(tester, runtime: rt);
        await tester.tap(find.text('Sync now'));
        await h.settle();
        expect(find.textContaining(text), findsWidgets);
      });
    }

    testWidgets('devices: peers, stale and older, forget asks first',
        (tester) async {
      final rt = FakeSyncRuntime(
        health: healthOf(
          peers: [
            peerOf('b200000000000002', 'Laptop'),
            peerOf('c300000000000003', 'Old phone',
                platform: 'android', stale: true, schema: 3),
          ],
        ),
      );
      final (_, h) = await dash(tester, runtime: rt);
      await h.container.read(syncRuntimeProvider.future);
      await h.settle();
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('Old phone'), findsOneWidget);
      expect(find.text('Android phone'), findsOneWidget);
      expect(find.textContaining('Not seen for a long time'), findsOneWidget);
      expect(find.text('Runs an older version. It needs an update.'),
          findsOneWidget);

      // Cancel keeps it.
      await tester.tap(find.text('Forget').first);
      await h.settle();
      expect(find.text('Forget Laptop?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await h.settle();
      expect(rt.forgotten, isEmpty);

      await tester.tap(find.text('Forget').first);
      await h.settle();
      await tester.tap(find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Forget'),
      ));
      await h.settle();
      expect(rt.forgotten, ['b200000000000002']);
    });

    testWidgets('network: own address, manual address validation',
        (tester) async {
      final (f, h) = await dash(tester);
      expect(find.textContaining('192.168.1.20:47601'), findsWidgets);
      await typeInto(tester, const ValueKey('sync-address'), 'not an address!');
      await tester.tap(find.text('Add'));
      await h.settle();
      expect(find.textContaining('That is not an address'), findsOneWidget);

      await typeInto(tester, const ValueKey('sync-address'), '10.0.0.7');
      await tester.tap(find.text('Add'));
      await h.settle();
      expect(find.text('10.0.0.7:47601'), findsOneWidget);
      expect(f.prefs.values['sync.manual_peers'], contains('10.0.0.7:47601'));

      await tester.tap(find.text('Remove'));
      await h.settle();
      expect(find.text('10.0.0.7:47601'), findsNothing);
    });

    testWidgets('pairing code is hidden until shown, and can be copied',
        (tester) async {
      final (f, h) = await dash(tester);
      expect(find.byKey(const ValueKey('sync-code')), findsNothing);
      expect(find.byKey(const ValueKey('sync-code-hidden')), findsOneWidget);
      await tester.tap(find.text('Show'));
      await tester.pump();
      expect(
        tester
            .widget<SelectableText>(find.byKey(const ValueKey('sync-code')))
            .data,
        testCode,
      );
      await tester.tap(find.text('Hide'));
      await tester.pump();
      expect(find.byKey(const ValueKey('sync-code')), findsNothing);
      await tester.tap(find.text('Copy'));
      await h.settle();
      expect(f.clipboard.text, testCode);
    });

    testWidgets('health numbers and the comparison data', (tester) async {
      final rt = FakeSyncRuntime(
        health: healthOf(outbox: 2, tombstones: 1, parked: 3, conflicts: 1),
      );
      final (f, h) = await dash(tester, runtime: rt);
      expect(find.text('2 changes waiting to be sent.'), findsOneWidget);
      expect(find.text('1 deleted item kept for safety.'), findsOneWidget);
      expect(
          find.text('3 changes from other devices held back.'), findsOneWidget);
      expect(find.text('1 replaced note version kept.'), findsOneWidget);
      expect(find.text('No daily check yet.'), findsOneWidget);

      await tester.tap(find.text('Copy comparison data'));
      await h.settle();
      expect(f.clipboard.text, contains('"digest": "abc123"'));
      expect(f.clipboard.text, contains('taskflow-sync-digest'));
    });

    testWidgets('daily check results are shown', (tester) async {
      final f = SyncFixture(initial: setUpLan);
      await f.prefs.set(
        'sync.digest_log',
        '[{"at":1,"matched":2,"differing":0}]',
      );
      await open(tester, f);
      expect(
        find.text('Last daily check: 2 of 2 devices show the same data.'),
        findsOneWidget,
      );
    });

    testWidgets('nothing needs a look when everything is fine', (tester) async {
      await dash(tester);
      expect(find.text('Nothing needs your attention.'), findsOneWidget);
    });

    testWidgets('held-back and replaced items are explained', (tester) async {
      final rt = FakeSyncRuntime(
        diag: SyncDiagnostics(
          conflicts: [conflictOf()],
          parked: [
            parkedOf(ParkReason.clockSkew),
            parkedOf(ParkReason.missingParent),
            parkedOf(ParkReason.quarantine),
            parkedOf(ParkReason.constraint),
            parkedOf(ParkReason.awaitingSurvivor),
          ],
        ),
      );
      rt.next = const SyncRunSummary(
        status: SyncRunStatus.upToDate,
        atMs: 1,
        rejectedSegments: 2,
        incompleteReads: 1,
        heldSegments: 3,
      );
      final (_, h) = await dash(tester, runtime: rt);
      await tester.tap(find.text('Sync now'));
      await h.settle();

      expect(find.text('2 files from other devices could not be opened.'),
          findsOneWidget);
      expect(find.textContaining('pairing code differs'), findsOneWidget);
      expect(find.text('1 file was still being copied.'), findsOneWidget);
      expect(
          find.text('3 files kept for a different version.'), findsOneWidget);
      expect(
          find.textContaining('clock is more than a day ahead'), findsWidgets);
      expect(find.textContaining('Waiting for the project or task'),
          findsOneWidget);
      expect(find.textContaining('away for a long time'), findsWidgets);
      expect(find.textContaining('clashes with something'), findsOneWidget);
      expect(find.textContaining('merged with a duplicate'), findsOneWidget);
      expect(find.text('Task: Pay rent'), findsNWidgets(5));
      // The replaced note text is there to copy back.
      expect(find.text('Task: Trip plan'), findsOneWidget);
      expect(find.text('Book flights and hotel'), findsOneWidget);
      expect(
        find.textContaining('Two devices changed the notes at the same time'),
        findsOneWidget,
      );
      // And the clock message is a banner of its own.
      expect(find.text('Clock problem'), findsOneWidget);
    });

    testWidgets('turn off asks, then returns to set-up', (tester) async {
      final (f, h) = await dash(tester);
      await tester.tap(find.text('Turn off sync on this device'));
      await h.settle();
      expect(find.text('Turn off sync?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await h.settle();
      expect(stored(f), isNotNull);

      await tester.tap(find.text('Turn off sync on this device'));
      await h.settle();
      await tester.tap(find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Turn off'),
      ));
      await h.settle();
      expect(stored(f), isNull);
      expect(find.text('Turn on sync'), findsOneWidget);
      // The device name survives.
      expect(f.prefs.values['sync.name'], 'Desk PC');
    });

    testWidgets('rename is stored', (tester) async {
      final (f, h) = await dash(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(TextField).first,
          matching: find.byType(EditableText),
        ),
        'Study PC',
      );
      await tester.tap(find.text('Save name'));
      await h.settle();
      expect(f.prefs.values['sync.name'], 'Study PC');
    });

    testWidgets('the controller keeps the last good time across failures',
        (tester) async {
      final rt = FakeSyncRuntime();
      final (_, h) = await dash(tester, runtime: rt);
      await tester.tap(find.text('Sync now'));
      await h.settle();
      final good = h.container.read(syncControllerProvider).lastOkMs;
      expect(good, isNotNull);
      rt.next =
          const SyncRunSummary(status: SyncRunStatus.unreachable, atMs: 5);
      await tester.tap(find.text('Sync now'));
      await h.settle();
      final s = h.container.read(syncControllerProvider);
      expect(s.lastOkMs, good);
      expect(s.last!.status, SyncRunStatus.unreachable);
    });
  });

  group('narrow screens at 2x text', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('set-up, $platform', (tester) async {
        final f = SyncFixture();
        final h = await open(
          tester,
          f,
          platform: platform,
          size: _tall,
          textScale: 2,
        );
        await tester.tap(find.text('Join with a code'));
        await h.settle();
        expect(tester.takeException(), isNull);
        if (platform == TfPlatformKind.desktop) {
          await tester.tap(find.text('Shared folder'));
          await h.settle();
          expect(tester.takeException(), isNull);
        }
      });

      testWidgets('dashboard with everything on it, $platform', (tester) async {
        final rt = FakeSyncRuntime(
          health: healthOf(
            outbox: 12,
            tombstones: 4,
            parked: 2,
            conflicts: 1,
            peers: [
              peerOf('b200000000000002', 'Laptop in the study upstairs'),
              peerOf('c300000000000003', 'Old phone', stale: true, schema: 3),
            ],
          ),
          diag: SyncDiagnostics(
            conflicts: [conflictOf()],
            parked: [parkedOf(ParkReason.clockSkew)],
          ),
        )
          ..nearbyList = const [
            NearbyDevice(
              deviceId: 'b200000000000002',
              host: '192.168.100.200',
              port: 47601,
            ),
          ]
          ..next = const SyncRunSummary(
            status: SyncRunStatus.partial,
            atMs: 1,
            unreachableDevices: ['192.168.100.200:47601'],
            rejectedSegments: 1,
            heldSegments: 1,
            incompleteReads: 1,
            parkedSkew: 1,
          );
        final f = SyncFixture(runtime: rt, initial: setUpLan);
        final h = await open(
          tester,
          f,
          platform: platform,
          size: _tall,
          textScale: 2,
        );
        await tester.tap(find.text('Sync now'));
        await h.settle();
        await tester.tap(find.text('Show'));
        await h.settle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('and it scrolls on a phone-sized window', (tester) async {
      final f = SyncFixture(initial: setUpLan);
      final h = await open(tester, f, size: _narrow, textScale: 2);
      await tester.scrollUntilVisible(
        find.text('Turn off sync on this device'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await h.settle();
      expect(tester.takeException(), isNull);
    });
  });
}
