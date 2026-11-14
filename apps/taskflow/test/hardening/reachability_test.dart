/// P1-T25: every P1 screen can be reached by tapping, not only by URL. The
/// list of repeating tasks had no link anywhere until this task.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/areas/areas_screen.dart';
import 'package:taskflow/src/features/recurrence/recurrence_screen.dart';
import 'package:taskflow/src/features/tags/tags_screen.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

void main() {
  for (final platform in TfPlatformKind.values) {
    testWidgets(
        'Tasks, Projects link on to Repeating, Areas and Tags '
        '(${platform.name})', (tester) async {
      final router = buildAppRouter(initialLocation: '/tasks');
      addTearDown(router.dispose);
      final app = await pumpApp(
        tester,
        router: router,
        platform: platform,
        size: platform == TfPlatformKind.android
            ? const Size(412, 915)
            : const Size(1280, 800),
      );
      Future<void> settle() async {
        await tester.pump();
        await app.settle();
        await tester.pumpAndSettle();
      }

      await settle();
      if (platform == TfPlatformKind.android) {
        // A phone keeps the links in the overflow menu beside the title.
        await tester.tap(find.byKey(const ValueKey('tasks-more')));
        await settle();
        await tester.tap(find.text('Recurring tasks'));
      } else {
        await tester.tap(find.byKey(const ValueKey('tasks-repeating-link')));
      }
      await settle();
      expect(find.byType(RecurrenceScreen), findsOneWidget);

      router.go('/projects');
      await settle();
      await tester.tap(find.text('Areas'));
      await settle();
      expect(find.byType(AreasScreen), findsOneWidget);

      router.go('/projects');
      await settle();
      await tester.tap(find.text('Tags').last);
      await settle();
      expect(find.byType(TagsScreen), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}
