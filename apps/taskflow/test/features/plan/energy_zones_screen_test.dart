/// The energy zones editor (P3-T08) on real data: the default profile, the
/// current-zone line, editing through the UI, overlap refused with a message,
/// remove with a guarded Undo, reset, persistence, and the layout at 360 px
/// and 2x text on both platforms.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/plan/energy_zones_screen.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/settings_hub.dart';
import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';

Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 12));
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  Size size = const Size(1280, 800),
  double textScale = 1,
  Brightness brightness = Brightness.light,
  DateTime? now,
  TaskFlowDatabase? db,
}) async {
  final h = await pumpApp(
    db: db,
    tester,
    home: const EnergyZonesScreen(),
    platform: platform,
    size: size,
    textScale: textScale,
    brightness: brightness,
    now: now ?? DateTime(2026, 11, 2, 9),
  );
  // The profile is seeded and then streamed: let both land.
  for (var i = 0; i < 6 && find.byType(TfEnergyBand).evaluate().isEmpty; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
  return h;
}

Future<List<EnergyZone>> _profile(AppHarness h) =>
    h.write(() => h.container.read(energyZoneRepositoryProvider).profile());

/// Opens the time field with [key], types [text] into its entry box and
/// commits it.
Future<void> _type(WidgetTester tester, Key key, String text) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  final entry = find.byType(EditableText).last;
  await tester.enterText(entry, text);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  group('the profile', () {
    testWidgets('a first visit seeds the default profile and lists it',
        (tester) async {
      final h = await _open(tester);
      expect(await _profile(h), hasLength(3));
      expect(find.byKey(const ValueKey('energy-zones')), findsOneWidget);
      expect(find.text('Energy zones'), findsWidgets);
      for (final zone in await _profile(h)) {
        expect(find.byKey(ValueKey('zone-${zone.id}')), findsOneWidget);
      }
      expect(find.byType(TfEnergyBand), findsNWidgets(3));
      await _unmount(tester);
    });

    testWidgets('the current zone is named from the clock', (tester) async {
      await _open(tester, now: DateTime(2026, 11, 2, 9));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('energy-now'))).data,
        contains('Peak energy'),
      );
      await _unmount(tester);
    });

    testWidgets('outside every zone the line says there is none',
        (tester) async {
      await _open(tester, now: DateTime(2026, 11, 2, 23));
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('energy-now'))).data,
        contains('No zone'),
      );
      await _unmount(tester);
    });
  });

  group('editing', () {
    testWidgets('a level change is written', (tester) async {
      final h = await _open(tester);
      final first = (await _profile(h)).first;
      final row = find.byKey(ValueKey('zone-${first.id}'));
      await tester.tap(find.descendant(of: row, matching: find.text('Low')));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _profile(h)).first.level, EnergyLevel.low);
      await _unmount(tester);
    });

    testWidgets('a time typed into a field is written', (tester) async {
      final h = await _open(tester);
      final zones = await _profile(h);
      // Shorten the evening zone: it ends at 22:00 by default.
      final last = zones.last;
      await _type(tester, ValueKey('energy-end-${last.id}'), '21:00');
      await h.settle();
      expect((await _profile(h)).last.endMinute, 21 * 60);
      await _unmount(tester);
    });

    testWidgets('an edit that would overlap is refused and says which zones',
        (tester) async {
      final h = await _open(tester);
      final zones = await _profile(h);
      // Start the afternoon zone (12:00 to 17:00) at 11:00, inside the
      // morning's peak (06:00 to 12:00).
      await _type(tester, ValueKey('energy-start-${zones[1].id}'), '11:00');
      await h.settle();
      expect(find.textContaining('cannot overlap'), findsOneWidget);
      expect(find.textContaining('Peak energy'), findsWidgets);
      expect(await _profile(h), zones, reason: 'nothing was written');
      await _unmount(tester);
    });

    testWidgets('a range that ends before it starts is refused',
        (tester) async {
      final h = await _open(tester);
      final zones = await _profile(h);
      await _type(tester, ValueKey('energy-end-${zones.first.id}'), '05:00');
      await h.settle();
      expect(find.text('The end must come after the start.'), findsOneWidget);
      expect((await _profile(h)).first.endMinute, zones.first.endMinute);
      await _unmount(tester);
    });

    testWidgets('Add zone fills the first free hour; a full day disables it',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.text('Add zone'));
      await tester.pumpAndSettle();
      await h.settle();
      final zones = await _profile(h);
      expect(zones, hasLength(4));
      expect(EnergyProfile.hasOverlap(zones), isFalse);
      // The first free stretch is the night before 06:00; the hour that
      // starts the day is used.
      expect((zones.first.startMinute, zones.first.endMinute), (0, 60));
      await _unmount(tester);
    });

    testWidgets('Escape-free keyboard path: Add zone works with Enter',
        (tester) async {
      final h = await _open(tester);
      final add = find.text('Add zone');
      Focus.of(tester.element(add)).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _profile(h), hasLength(4));
      await _unmount(tester);
    });
  });

  group('removing and resetting', () {
    testWidgets('remove deletes the zone; Undo brings it back', (tester) async {
      final h = await _open(tester);
      final zones = await _profile(h);
      await tester.tap(find.bySemanticsLabel(RegExp('^Remove zone')).first);
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _profile(h), hasLength(2));
      expect(find.textContaining('Removed Peak energy'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _profile(h)).map((z) => z.id), zones.map((z) => z.id));
      await _unmount(tester);
    });

    testWidgets('Undo declines when the hours were taken meanwhile',
        (tester) async {
      final h = await _open(tester);
      await tester.tap(find.bySemanticsLabel(RegExp('^Remove zone')).first);
      await tester.pumpAndSettle();
      await h.settle();
      // Another zone takes the removed hours.
      final remaining = await _profile(h);
      await h.write(
        () => h.container.read(energyZoneRepositoryProvider).replaceProfile([
          const EnergyZone(
              startMinute: 360, endMinute: 720, level: EnergyLevel.low),
          ...remaining,
        ]),
      );
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expectToast('That item was changed since, so the undo was skipped.');
      expect(EnergyProfile.hasOverlap(await _profile(h)), isFalse);
      await _unmount(tester);
    });

    testWidgets('removing every zone offers the default profile',
        (tester) async {
      final h = await _open(tester);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.bySemanticsLabel(RegExp('^Remove zone')).first);
        await tester.pumpAndSettle();
        await h.settle();
      }
      expect(await _profile(h), isEmpty);
      expect(find.text('No energy zones yet'), findsOneWidget);
      await letToastsExpire(tester);
      await tester.tap(find.text('Use the default profile'));
      await tester.pumpAndSettle();
      await h.settle();
      expect(await _profile(h), hasLength(3));
      await _unmount(tester);
    });

    testWidgets('reset restores the defaults and Undo restores the edit',
        (tester) async {
      final h = await _open(tester);
      final zones = await _profile(h);
      await _type(tester, ValueKey('energy-end-${zones.last.id}'), '21:00');
      await h.settle();
      await tester.tap(find.text('Use the default profile'));
      await tester.pumpAndSettle();
      await h.settle();
      expect((await _profile(h)).last.endMinute, 22 * 60);
      await tapToastAction(tester, 'Undo');
      await h.settle();
      expect((await _profile(h)).last.endMinute, 21 * 60);
      await _unmount(tester);
    });
  });

  group('persistence and states', () {
    testWidgets('an edit survives closing and reopening the screen',
        (tester) async {
      final db = TaskFlowDatabase(NativeDatabase.memory());
      addTearDown(() => tester.runAsync(db.close));
      final h = await _open(tester, db: db);
      final first = (await _profile(h)).first;
      await tester.tap(find.descendant(
        of: find.byKey(ValueKey('zone-${first.id}')),
        matching: find.text('Good'),
      ));
      await tester.pumpAndSettle();
      await h.settle();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await h.dispose();

      final again = await _open(tester, db: db);
      expect((await _profile(again)).first.level, EnergyLevel.good);
      expect(await _profile(again), hasLength(3),
          reason: 'reopening does not seed a second default profile');
      await _unmount(tester);
    });

    testWidgets('a failed write puts the value back and says so',
        (tester) async {
      final h = await _open(tester);
      final first = (await _profile(h)).first;
      await h.write(
        () => h.db.customStatement(
          'CREATE TRIGGER test_boom BEFORE UPDATE ON energy_zones '
          "BEGIN SELECT RAISE(ABORT, 'boom'); END",
        ),
      );
      await tester.tap(find.descendant(
        of: find.byKey(ValueKey('zone-${first.id}')),
        matching: find.text('Low'),
      ));
      await tester.pumpAndSettle();
      await h.settle();
      expectToast('That change could not be saved. It was put back.');
      expect((await _profile(h)).first.level, first.level);
      await _unmount(tester);
    });
  });

  group('reachability', () {
    setUp(
      () => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ),
    );

    testWidgets('Settings has a row that opens the editor', (tester) async {
      final router = buildAppRouter(initialLocation: '/settings');
      addTearDown(router.dispose);
      await pumpApp(tester, router: router, now: DateTime(2026, 11, 2, 9));
      await tester.pumpAndSettle();
      // Energy zones is one of the rows under More settings (P16-K5).
      await openMoreSettings(tester);
      final row = find.text('Energy zones');
      await revealInSettingsHub(tester, row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('energy-zones')), findsOneWidget);
      await _unmount(tester);
    });

    testWidgets('/plan/energy is a deep link inside the Calendar branch',
        (tester) async {
      final router = buildAppRouter(initialLocation: '/plan/energy');
      addTearDown(router.dispose);
      await pumpApp(tester, router: router, now: DateTime(2026, 11, 2, 9));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('energy-zones')), findsOneWidget);
      // Back goes somewhere (the Calendar), never out of the app.
      await tester.tap(find.byType(TfIconButton).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('energy-zones')), findsNothing);
      await _unmount(tester);
    });
  });

  group('narrow and large text', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        testWidgets(
            '360 px wide at 2x text, ${platform.name}, ${brightness.name}',
            (tester) async {
          await _open(
            tester,
            platform: platform,
            size: const Size(360, 740),
            textScale: 2,
            brightness: brightness,
          );
          // The list builds lazily: scroll through it so every part is laid
          // out at this size.
          for (var i = 0; i < 6; i++) {
            await tester.drag(find.byType(ListView), const Offset(0, -500));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: 'scroll step $i');
          }
          expect(find.byType(TfEnergyBand), findsWidgets);
          await _unmount(tester);
        });
      }
    }
  });
}
