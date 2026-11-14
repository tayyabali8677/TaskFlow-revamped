/// P9-T07 (5): reduced motion. Page transitions, the timer and the chevron
/// animation have a reduced variant under `MediaQuery.disableAnimations`; the
/// celebration's own reduced variant is tested in
/// `features/progression/celebration_test.dart` ("reduced motion: no movement,
/// shown at once"), the toast, sheet and dialog ones in tf_ui.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:taskflow/src/core/theme/reduced_motion_routes.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:tf_ui/tf_ui.dart';

import '../hardening/hardening_support.dart';
import '../support/pump_app.dart';
import 'a11y_support.dart';

void _reduce(WidgetTester tester, {required bool on}) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: on);
}

void main() {
  setUp(() => PackageInfo.setMockInitialValues(
        appName: 'TaskFlow',
        packageName: 'app.taskflow',
        version: '0.1.0',
        buildNumber: '1',
        buildSignature: '',
      ));

  test('the motion tokens drop movement and durations when reduced', () {
    const reduced = TfMotion(reduced: true);
    expect(reduced.allowsMovement, isFalse);
    expect(reduced.fast, Duration.zero);
    expect(reduced.base, Duration.zero);
    expect(reduced.deliberate, Duration.zero);
    expect(reduced.slow, lessThanOrEqualTo(const Duration(milliseconds: 100)));
    const normal = TfMotion(reduced: false);
    expect(normal.allowsMovement, isTrue);
    expect(normal.base, greaterThan(Duration.zero));
  });

  for (final reduce in [false, true]) {
    testWidgets(
        'app page transitions with reduced motion ${reduce ? 'on' : 'off'}',
        (tester) async {
      _reduce(tester, on: reduce);
      final h = await pumpApp(
        tester,
        useApp: true,
        platform: TfPlatformKind.android,
        size: const Size(390, 800),
      );
      // The real app mounts the wrapper above its navigator, so every route
      // sees this theme.
      expect(find.byType(ReducedMotionRoutes), findsOneWidget);
      final context = tester.element(find.byType(Scaffold).first);
      final builders = Theme.of(context).pageTransitionsTheme.builders;
      for (final platform in TargetPlatform.values) {
        expect(
          builders[platform] is NoMotionTransitions,
          reduce,
          reason: '$platform page transition under reduce=$reduce',
        );
      }
      if (!reduce) {
        // Motion on: the token transition (TOKENS 17.3), not a hard-coded one.
        for (final platform in TargetPlatform.values) {
          expect(builders[platform], isA<TfPageTransitionsBuilder>());
        }
      }
      expect(MediaQuery.disableAnimationsOf(context), reduce);
      await h.dispose();
      await tester.pump(const Duration(seconds: 12));
    });
  }

  testWidgets('a no-motion transition shows the page at once', (tester) async {
    const builder = NoMotionTransitions();
    const page = SizedBox(key: ValueKey('page'));
    late Widget built;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            built = builder.buildTransitions<void>(
              MaterialPageRoute<void>(builder: (_) => page),
              context,
              const AlwaysStoppedAnimation<double>(0.1),
              const AlwaysStoppedAnimation<double>(0),
              page,
            );
            return built;
          },
        ),
      ),
    );
    expect(identical(built, page), isTrue);
  });

  testWidgets('the project group chevron does not rotate slowly',
      (tester) async {
    _reduce(tester, on: true);
    final app = await openRoute(tester, '/projects', withData: true);
    final rotations = tester.widgetList<AnimatedRotation>(
      find.byType(AnimatedRotation),
    );
    expect(rotations, isNotEmpty);
    for (final r in rotations) {
      expect(r.duration, Duration.zero);
    }
    await closeRoute(tester, app);
  });

  testWidgets('a running focus timer starts no animation under reduced motion',
      (tester) async {
    _reduce(tester, on: true);
    final e = await openScreen(tester, '/focus',
        textScale: 1, running: true, withData: false);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.transientCallbackCount, 0,
        reason: 'the timer must tick without a running animation');
    await closeScreen(tester, e);
  });
}
