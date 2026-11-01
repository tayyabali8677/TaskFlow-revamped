/// The shared test support is itself code: pin what it promises.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/tasks/tasks_providers.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import 'pump_app.dart';
import 'seed.dart';

void main() {
  testWidgets('pumpApp: fixed clock, localisation, theme and overlay scope',
      (tester) async {
    late BuildContext captured;
    final app = await pumpApp(
      tester,
      home: Builder(builder: (context) {
        captured = context;
        return Text(context.l10n.appName);
      }),
    );

    expect(find.text('TaskFlow'), findsOneWidget);
    expect(TfOverlayScope.maybeOf(captured), isNotNull);
    expect(() => TfColorSet.of(captured), returnsNormally);
    expect(app.container.read(clockProvider)(), testNow);
    expect(app.container.read(todayProvider), testToday);
  });

  testWidgets('pumpApp: each call gets its own empty database', (tester) async {
    final first = await pumpApp(tester, home: const SizedBox());
    await first.write(() => first.seed.task('Only here'));
    expect(await tester.runAsync(() => first.tasks.watchHasAnyTask().first),
        isTrue);
    await first.dispose();

    final second = await pumpApp(tester, home: const SizedBox());
    expect(await tester.runAsync(() => second.tasks.watchHasAnyTask().first),
        isFalse);
  });

  testWidgets('pumpApp: seed runs before the first frame, stamped at now',
      (tester) async {
    final app = await pumpApp(
      tester,
      seed: (s) async {
        await s.task('Seeded');
      },
      home: Consumer(
        builder: (context, ref, _) {
          final tasks = ref.watch(
            smartViewTasksProvider(SmartView.inbox),
          );
          return Text(tasks.value?.map((t) => t.title).join(',') ?? '...');
        },
      ),
    );
    expect(find.text('Seeded'), findsOneWidget);
    final row =
        (await tester.runAsync(() => app.tasks.listForProject(null)))!.single;
    expect(row.updatedAt, testNow.millisecondsSinceEpoch);
  });

  testWidgets('pumpApp: honours the window size', (tester) async {
    final app = await pumpApp(
      tester,
      size: const Size(390, 800),
      home: const SizedBox(),
    );
    expect(tester.view.physicalSize, const Size(390, 800));
    expect(app.router, isNull);
  });

  group('Seeder.world', () {
    testWidgets('fills each smart view as its documentation says',
        (tester) async {
      late SeedWorld world;
      final app = await pumpApp(
        tester,
        seed: (s) async => world = await s.world(),
        home: const SizedBox(),
      );
      final counts = await tester.runAsync(
        () => app.tasks.countsBySmartView(testToday),
      );

      expect(counts![SmartView.inbox], 1);
      expect(counts[SmartView.today], 2);
      expect(counts[SmartView.upcoming], 2);
      expect(counts[SmartView.anytime], 1);
      expect(counts[SmartView.someday], 1);
      expect(world.tasks.keys, hasLength(8));
      expect(world.tasks['done']!.status, TaskStatus.completed);
      expect(world.launch.areaId, world.work.id);
    });
  });
}
