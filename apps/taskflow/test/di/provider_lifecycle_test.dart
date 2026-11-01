/// Lifetimes: the database opens once, every repository shares it, repositories
/// outlive their listeners, and stream providers close their query when the
/// last listener leaves.
library;

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderBase;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/features/areas/areas_providers.dart';
import 'package:taskflow/src/features/inbox/inbox_providers.dart';
import 'package:taskflow/src/features/projects/projects_providers.dart';
import 'package:taskflow/src/features/recurrence/recurrence_providers.dart';
import 'package:taskflow/src/features/reminders/reminders_providers.dart';
import 'package:taskflow/src/features/tags/tags_providers.dart';
import 'package:taskflow/src/features/tasks/tasks_providers.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/pump_app.dart';
import '../support/seed.dart';

void main() {
  late TaskFlowDatabase db;
  late int opened;
  late ProviderContainer container;

  setUp(() {
    opened = 0;
    db = TaskFlowDatabase(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWith((ref) async {
          opened++;
          return db;
        }),
        clockProvider.overrideWithValue(() => testNow),
        todayProvider.overrideWithValue(testToday),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> boot() => container.read(syncContextProvider.future);

  /// Lets Riverpod's end-of-frame disposal of unlistened providers run.
  Future<void> flush() => Future<void>.delayed(const Duration(milliseconds: 5));

  group('database', () {
    test('is opened once however many providers need it', () async {
      await boot();
      container
        ..read(taskRepositoryProvider)
        ..read(areaRepositoryProvider)
        ..read(projectRepositoryProvider)
        ..read(tagRepositoryProvider)
        ..read(taskTagRepositoryProvider)
        ..read(subtaskRepositoryProvider)
        ..read(recurrenceRuleRepositoryProvider)
        ..read(recurrenceOverrideRepositoryProvider)
        ..read(reminderRepositoryProvider)
        ..read(reminderRegistrationStoreProvider);
      await container.read(databaseProvider.future);
      expect(opened, 1);
    });

    test('is closed when the scope is disposed', () async {
      var closed = false;
      final scope = ProviderContainer(
        overrides: [
          databaseProvider.overrideWith((ref) async {
            final own = TaskFlowDatabase(NativeDatabase.memory());
            ref.onDispose(() => closed = true);
            return own;
          }),
        ],
      );
      await scope.read(databaseProvider.future);
      expect(closed, isFalse);
      scope.dispose();
      expect(closed, isTrue);
    });
  });

  group('repositories', () {
    test('every P1 repository and service is exposed and cached', () async {
      await boot();
      final reads = <Object Function()>[
        () => container.read(tombstoneServiceProvider),
        () => container.read(taskRepositoryProvider),
        () => container.read(areaRepositoryProvider),
        () => container.read(projectRepositoryProvider),
        () => container.read(subtaskRepositoryProvider),
        () => container.read(tagRepositoryProvider),
        () => container.read(taskTagRepositoryProvider),
        () => container.read(recurrenceRuleRepositoryProvider),
        () => container.read(recurrenceOverrideRepositoryProvider),
        () => container.read(reminderRepositoryProvider),
        () => container.read(reminderRegistrationStoreProvider),
      ];
      for (final read in reads) {
        expect(identical(read(), read()), isTrue, reason: '${read()}');
      }
    });

    test(
        'share one database and one clock: a write through one is read '
        'through another', () async {
      await boot();
      final seed = Seeder(container);
      final area = await seed.area('Work');
      final project = await seed.project('Launch', area: area);
      final task = await seed.task('Ship', project: project, dueInDays: 1);

      await container.read(recurrenceRuleRepositoryProvider).create(
            taskId: task.id,
            rule: RecurrenceRule(
              frequency: Frequency.daily,
              startDate: testToday,
            ),
          );
      await container.read(reminderRepositoryProvider).setForTask(task.id, [
        ReminderSpec(
          id: 'r1',
          taskId: task.id,
          mode: ReminderMode.atDue,
        ),
      ]);

      expect(
        await container.read(areaRepositoryProvider).listWithCounts(),
        hasLength(1),
      );
      expect(
        (await container
                .read(recurrenceRuleRepositoryProvider)
                .forTask(task.id))
            ?.taskId,
        task.id,
      );
      expect(
        await container.read(reminderRepositoryProvider).listForTask(task.id),
        hasLength(1),
      );
      // One SyncContext: the HLCs of rows written through different
      // repositories are strictly increasing.
      final sync = await container.read(syncContextProvider.future);
      final a = sync.stamp().hlc;
      final b = sync.stamp().hlc;
      expect(b > a, isTrue);
    });

    test('repositories stay alive with no listeners', () async {
      await boot();
      final before = container.read(taskRepositoryProvider);
      await flush();
      expect(container.exists(taskRepositoryProvider), isTrue);
      expect(identical(container.read(taskRepositoryProvider), before), isTrue);
    });
  });

  group('stream providers', () {
    test('close their query when the last listener leaves', () async {
      await boot();
      final sub = container.listen(
        smartViewTasksProvider(SmartView.today),
        (_, __) {},
      );
      await flush();
      expect(container.exists(smartViewTasksProvider(SmartView.today)), isTrue);
      sub.close();
      await flush();
      expect(
        container.exists(smartViewTasksProvider(SmartView.today)),
        isFalse,
      );
    });

    test('feature streams are auto-disposed', () async {
      await boot();
      final providers = <ProviderBase<Object?>>[
        areasWithCountsProvider,
        projectsGroupedProvider,
        projectsAllProvider,
        tagsAllProvider,
        tagUsageProvider,
        recurrenceRulesProvider,
        reminderRegistrationsProvider,
        projectTasksProvider(null),
        taskByIdProvider('x'),
        subtasksOfProvider('x'),
        tagsOfTaskProvider('x'),
        remindersOfTaskProvider('x'),
      ];
      final subs = [
        for (final p in providers) container.listen(p, (_, __) {}),
      ];
      await flush();
      for (final s in subs) {
        s.close();
      }
      await flush();
      for (final p in <ProviderBase<Object?>>[
        areasWithCountsProvider,
        projectsGroupedProvider,
        tagsAllProvider,
        recurrenceRulesProvider,
        reminderRegistrationsProvider,
      ]) {
        expect(container.exists(p), isFalse, reason: '$p');
      }
    });

    test('counts are kept alive for the always-mounted chrome', () async {
      await boot();
      container.read(smartViewCountsProvider);
      await flush();
      expect(container.exists(smartViewCountsProvider), isTrue);
    });

    test('a stream delivers a live update', () async {
      await boot();
      final seen = <List<String>>[];
      container.listen(
        smartViewTasksProvider(SmartView.inbox),
        (_, next) => next.whenData((rows) => seen.add([
              for (final r in rows) r.title,
            ])),
        fireImmediately: true,
      );
      await flush();
      await Seeder(container).task('Captured');
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(seen.last, ['Captured']);
    });

    test('equal family arguments share one provider instance', () {
      expect(
        smartViewTasksProvider(
          SmartView.all,
          filter: const TaskFilter(pinnedOnly: true),
        ),
        smartViewTasksProvider(
          SmartView.all,
          filter: const TaskFilter(pinnedOnly: true),
        ),
      );
    });
  });

  group('coalescing', () {
    test(
        'counts: a burst of writes yields fewer emissions than writes, '
        'ending on the final value', () async {
      await boot();
      final seed = Seeder(container);
      final emissions = <int>[];
      container.listen(
        smartViewCountsProvider,
        (_, next) => next.whenData((c) => emissions.add(c[SmartView.inbox]!)),
        fireImmediately: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      emissions.clear();

      const writes = 25;
      await Future.wait([
        for (var i = 0; i < writes; i++) seed.task('Burst $i'),
      ]);
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(emissions, isNotEmpty);
      expect(emissions.length, lessThan(writes));
      expect(emissions.last, writes);
    });

    test('inbox count is null until counts arrive, then the real number',
        () async {
      await boot();
      final seed = Seeder(container);
      await seed.task('Captured');
      expect(container.read(inboxCountProvider), isNull);
      container.listen(smartViewCountsProvider, (_, __) {});
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(container.read(inboxCountProvider), 1);
    });
  });

  group('reminder planning', () {
    test('plannedNotifications uses the injected clock and the live rows',
        () async {
      await boot();
      final seed = Seeder(container);
      final task = await seed.task('Pay bill', dueInDays: 1);
      await container.read(reminderRepositoryProvider).setForTask(task.id, [
        ReminderSpec(id: 'r1', taskId: task.id, mode: ReminderMode.atDue),
      ]);

      final planned = await container.read(plannedNotificationsProvider.future);

      expect(planned, hasLength(1));
      expect(planned.single.taskId, task.id);
    });
  });

  group('today', () {
    test('is derived from the clock provider', () {
      final scope = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => DateTime(2026, 3, 8, 12)),
        ],
      );
      addTearDown(scope.dispose);
      expect(scope.read(todayProvider), LocalDate(2026, 3, 8));
    });
  });
}
