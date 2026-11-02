/// The ritual hub (S-05): the selector with its done marks, which flow opens
/// first, switching without losing a draft, swipe on touch platforms, loading
/// and error states, keyboard operation, and the layout at 360 px and 2x text
/// on both platforms.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/providers.dart' hide today;
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/ritual/ritual_providers.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import 'ritual_harness.dart';

void main() {
  group('the selector', () {
    testWidgets('offers the three rituals', (tester) async {
      await openRitual(tester);
      expect(find.text('Daily ritual'), findsOneWidget);
      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Weekly'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('marks the rituals that are done', (tester) async {
      await openRitual(tester, seed: (s) async {
        final r = s.container.read(ritualRepositoryProvider);
        await r.start('morning', today);
        await r.complete('morning', today);
        await r.start('evening', yesterday); // another day: not today's
        await r.complete('evening', yesterday);
        final w = s.container.read(weeklyReviewRepositoryProvider);
        await w.start(monday);
        await w.complete(monday);
      });
      expect(find.text('Morning, done'), findsOneWidget);
      expect(find.text('Evening'), findsOneWidget);
      expect(find.text('Weekly, done'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a draft is not a done mark', (tester) async {
      await openRitual(tester, seed: (s) async {
        await s.container
            .read(ritualRepositoryProvider)
            .start('morning', today);
      });
      expect(find.text('Morning'), findsOneWidget);
      expect(find.text('Morning, done'), findsNothing);
      await unmount(tester);
    });

    testWidgets('opens on the morning flow before mid-afternoon',
        (tester) async {
      await openRitual(tester);
      expect(find.text('Morning ritual'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('opens on the evening flow in the evening', (tester) async {
      await openRitual(tester, now: DateTime(2026, 11, 1, 18));
      expect(find.text('Evening ritual'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a link names the flow', (tester) async {
      await openRitual(tester, kind: RitualKind.evening);
      expect(find.text('Evening ritual'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('switching flow keeps what was typed', (tester) async {
      final h = await openRitual(tester);
      await typeIn(tester, 'Morning note, still typing');
      await tapText(tester, h, 'Evening');
      expect(find.text('Evening ritual'), findsOneWidget);
      expect(find.text('Morning note, still typing'), findsNothing);
      final row = await h.write(() => rituals(h).find('morning', today));
      expect(row?.reflection, 'Morning note, still typing');
      await tapText(tester, h, 'Morning');
      expect(find.text('Morning note, still typing'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('arrow keys move between the rituals', (tester) async {
      final h = await openRitual(tester);
      for (var i = 0; i < 12; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<
                TfSegmentedControl<RitualKind>>() !=
            null) {
          break;
        }
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await waitLoaded(tester, h);
      expect(find.text('Evening ritual'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('touch platforms', () {
    testWidgets('a swipe changes step, and so do the buttons', (tester) async {
      final h = await openRitual(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(412, 2400),
      );
      expect(find.text('Step 1 of 4'), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('ritual-step-title')),
        const Offset(-300, 0),
        1200,
      );
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Step 2 of 4'), findsOneWidget);
      await tester.fling(
        find.byKey(const ValueKey('ritual-step-title')),
        const Offset(300, 0),
        1200,
      );
      await tester.pumpAndSettle();
      await h.settle();
      expect(find.text('Step 1 of 4'), findsOneWidget);
      await tapText(tester, h, 'Continue');
      expect(find.text('Step 2 of 4'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('a slow drag does not change step', (tester) async {
      await openRitual(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(412, 2400),
      );
      await tester.timedDrag(
        find.byKey(const ValueKey('ritual-step-title')),
        const Offset(-300, 0),
        const Duration(seconds: 3),
      );
      await tester.pumpAndSettle();
      expect(find.text('Step 1 of 4'), findsOneWidget);
      await unmount(tester);
    });

    testWidgets('the step rail is a desktop thing', (tester) async {
      await openRitual(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(900, 2400),
      );
      expect(find.byKey(const ValueKey('ritual-rail-0')), findsNothing);
      await unmount(tester);
      await openRitual(tester, size: const Size(1280, 2400));
      expect(find.byKey(const ValueKey('ritual-rail-0')), findsOneWidget);
      await unmount(tester);
    });
  });

  group('loading and error', () {
    testWidgets('while the stored ritual loads there is a skeleton',
        (tester) async {
      final never = StreamController<RitualLogRow?>();
      addTearDown(never.close);
      final h = await openRitual(
        tester,
        overrides: [ritualRowProvider.overrideWith((ref, key) => never.stream)],
      );
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('Step 1 of 4'), findsNothing);
      await h.dispose();
    });

    testWidgets('a stored ritual that cannot be read says so and retries',
        (tester) async {
      var fail = true;
      final h = await openRitual(
        tester,
        overrides: [
          ritualRowProvider.overrideWith((ref, key) {
            if (fail) return Stream<RitualLogRow?>.error(StateError('x'));
            return Stream<RitualLogRow?>.value(null);
          }),
        ],
      );
      expect(find.text('This ritual could not be loaded'), findsOneWidget);
      expect(find.textContaining('StateError'), findsNothing);
      fail = false;
      await tapText(tester, h, 'Try again');
      expect(find.text('Step 1 of 4'), findsOneWidget);
      await unmount(tester);
    });
  });

  group('layout', () {
    for (final platform in TfPlatformKind.values) {
      for (final brightness in Brightness.values) {
        for (final kind in RitualKind.values) {
          testWidgets(
              '${kind.name} at 360 px wide and 2x text, ${platform.name}, '
              '${brightness.name}', (tester) async {
            final h = await openRitual(
              tester,
              kind: kind,
              platform: platform,
              size: const Size(360, 740),
              textScale: 2,
              brightness: brightness,
              seed: (s) async {
                await seedMorning(s);
                await seedEvening(s);
                final tasks = s.container.read(taskRepositoryProvider);
                const long = 'A deliberately long task title that has to wrap '
                    'across several lines at twice the text size';
                await tasks.create(title: long, dueDate: today);
                await tasks.create(title: long, dueDate: yesterday);
              },
            );
            final last = kind == RitualKind.weekly ? 5 : 4;
            for (var i = 0; i < last; i++) {
              for (var scroll = 0; scroll < 3; scroll++) {
                await tester.drag(
                  find.byType(ListView).first,
                  const Offset(0, -400),
                );
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
              }
              await tester.drag(
                find.byType(ListView).first,
                const Offset(0, 4000),
              );
              await tester.pumpAndSettle();
              if (i < last - 1) {
                await tapText(tester, h, 'Continue');
                expect(tester.takeException(), isNull);
              }
            }
            await unmount(tester);
          });
        }
      }
    }

    testWidgets('touch buttons keep 48 px targets', (tester) async {
      await openRitual(
        tester,
        platform: TfPlatformKind.android,
        size: const Size(360, 740),
      );
      final size = tester.getSize(find.widgetWithText(TfButton, 'Continue'));
      expect(size.height, greaterThanOrEqualTo(48));
      await unmount(tester);
    });
  });
}
