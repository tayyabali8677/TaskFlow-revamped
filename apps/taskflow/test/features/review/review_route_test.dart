/// The weekly review's route: typed location, tolerant parsing, and a deep
/// link that opens inside the shell on the right week.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/router/app_router.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:taskflow/src/shell/app_shell.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/monday_weeks.dart';
import '../../support/pump_app.dart';

GoRouterState _state(String location) => _FakeState(Uri.parse(location));

class _FakeState implements GoRouterState {
  _FakeState(this.uri);

  @override
  final Uri uri;

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _settle(WidgetTester tester, AppHarness h) async {
  for (var i = 0; i < 4; i++) {
    await h.settle();
    await tester.pumpAndSettle();
  }
}

void main() {
  group('WeeklyReviewRoute', () {
    test('is /weekly-review, with the week when there is one', () {
      expect(const WeeklyReviewRoute().location, '/weekly-review');
      expect(
        WeeklyReviewRoute(week: LocalDate(2026, 10, 14)).location,
        '/weekly-review?week=2026-10-14',
      );
    });

    test('reads the week back and ignores a malformed one', () {
      expect(
        WeeklyReviewRoute.fromState(_state('/weekly-review?week=2026-10-14'))
            .week,
        LocalDate(2026, 10, 14),
      );
      expect(
        WeeklyReviewRoute.fromState(_state('/weekly-review?week=soon')).week,
        isNull,
      );
      expect(
        WeeklyReviewRoute.fromState(_state('/weekly-review')).week,
        isNull,
      );
    });
  });

  group('deep link', () {
    for (final platform in TfPlatformKind.values) {
      testWidgets('opens the week inside the shell, ${platform.name}',
          (tester) async {
        final router = buildAppRouter(
          initialLocation: '/weekly-review?week=2026-10-14',
        );
        addTearDown(router.dispose);
        final h = await pumpApp(
          tester,
          router: router,
          overrides: [mondayWeeks],
          platform: platform,
          size: platform == TfPlatformKind.desktop
              ? const Size(1280, 2400)
              : const Size(412, 2400),
        );
        await _settle(tester, h);
        expect(find.byType(AppShell), findsOneWidget);
        expect(find.text('Weekly review'), findsWidgets);
        expect(find.text('Oct 12 to Oct 18'), findsWidgets);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
      });
    }

    testWidgets('a bare link opens the current week', (tester) async {
      final router = buildAppRouter(initialLocation: '/weekly-review');
      addTearDown(router.dispose);
      final h = await pumpApp(
        tester,
        router: router,
        overrides: [mondayWeeks],
        size: const Size(1280, 2400),
      );
      await _settle(tester, h);
      expect(find.text('Oct 26 to Nov 1'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    });
  });
}
