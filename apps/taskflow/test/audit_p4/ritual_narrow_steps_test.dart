/// Audit P4: every step of the morning, evening and weekly flows lays out at
/// 360 px wide and 2x text, on both platforms, with data in every list.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_routes.dart';

import '../features/ritual/ritual_harness.dart';
import '../support/seed.dart';

Future<void> _walk(
  WidgetTester tester,
  RitualKind kind,
  TfPlatformKind platform,
  Future<void> Function(Seeder s) seed,
) async {
  final h = await openRitual(
    tester,
    kind: kind,
    platform: platform,
    size: const Size(360, 740),
    textScale: 2,
    seed: seed,
  );
  expect(tester.takeException(), isNull, reason: '$kind first step');
  for (var step = 0; step < 6; step++) {
    final next = find.text('Continue');
    if (next.evaluate().isEmpty) break;
    await tester.ensureVisible(next.first);
    await tester.pumpAndSettle();
    await tester.tap(next.first);
    await tester.pumpAndSettle();
    await h.settle();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: '$kind step ${step + 2}');
  }
  await unmount(tester);
}

void main() {
  for (final platform in TfPlatformKind.values) {
    testWidgets('morning flow fits 360 px at 2x text on $platform',
        (tester) async {
      await _walk(tester, RitualKind.morning, platform, seedMorning);
    });
    testWidgets('evening flow fits 360 px at 2x text on $platform',
        (tester) async {
      await _walk(tester, RitualKind.evening, platform, seedEvening);
    });
    testWidgets('weekly flow fits 360 px at 2x text on $platform',
        (tester) async {
      await _walk(tester, RitualKind.weekly, platform, seedMorning);
    });
  }
}
