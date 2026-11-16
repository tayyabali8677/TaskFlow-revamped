/// P1-T25: loading and error states exist on every P1 list screen, at 360 px
/// and 2x text. A failed load says "Could not load this screen" with a retry and
/// never leaks the exception text; a pending load never shows the empty state.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/features/areas/areas_providers.dart';
import 'package:taskflow/src/features/projects/projects_providers.dart';
import 'package:taskflow/src/features/recurrence/occurrence_providers.dart';
import 'package:taskflow/src/features/tags/tags_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_providers.dart';
import 'package:taskflow/src/router/app_router.dart';

import '../support/pump_app.dart';

class _Case {
  const _Case(this.location, this.make);

  final String location;
  final Override Function(Stream<Never> Function() stream) make;
}

final _cases = <_Case>[
  _Case(
      '/inbox', (s) => smartViewTasksProvider.overrideWith((ref, args) => s())),
  _Case('/projects', (s) => projectsGroupedProvider.overrideWith((ref) => s())),
  _Case('/areas', (s) => areasWithCountsProvider.overrideWith((ref) => s())),
  _Case('/tags', (s) => tagsAllProvider.overrideWith((ref) => s())),
  _Case('/recurrence',
      (s) => recurrenceSeriesProvider.overrideWith((ref) => s())),
];

Future<void> _open(
  WidgetTester tester,
  _Case c,
  Stream<Never> Function() stream,
) async {
  final router = buildAppRouter(initialLocation: c.location);
  addTearDown(router.dispose);
  final app = await pumpApp(
    tester,
    router: router,
    platform: TfPlatformKind.android,
    size: const Size(360, 1600),
    textScale: 2,
    overrides: [c.make(stream)],
  );
  await tester.pump();
  await app.settle();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  for (final c in _cases) {
    testWidgets('${c.location}: a failed load offers a retry', (tester) async {
      await _open(tester, c, () => Stream.error(StateError('secret detail')));
      expect(tester.takeException(), isNull);
      expect(find.text('Try again'), findsWidgets);
      expect(find.textContaining('secret detail'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });

    testWidgets('${c.location}: a pending load is not an empty state',
        (tester) async {
      final never = StreamController<Never>();
      addTearDown(never.close);
      await _open(tester, c, () => never.stream);
      expect(tester.takeException(), isNull);
      expect(find.text('Could not load this screen'), findsNothing);
      expect(find.textContaining('No '), findsNothing,
          reason: 'loading must not read as "No ... yet"');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 12));
    });
  }
}
