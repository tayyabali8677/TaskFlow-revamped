/// The game layer wired into the app (P7): every local write reaches the
/// awarder, the automation runner and the activity log; a failing listener
/// never costs the write; the time ticker runs on the primary device only.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/life_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/di/time_providers.dart';
import 'package:taskflow/src/features/automations/automation_ticker.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/pump_app.dart';

final class _Boom implements TaskWriteListener {
  @override
  Future<void> onTaskCreated(TaskRow task) => throw StateError('boom');
  @override
  Future<void> onTaskChanged(TaskRow before, TaskRow after) =>
      throw StateError('boom');
  @override
  Future<void> onTaskDeleted(TaskRow task) => throw StateError('boom');
  @override
  Future<void> onTaskRestored(TaskRow task) => throw StateError('boom');
}

Future<AppHarness> _open(
  WidgetTester tester, {
  TfPlatformKind platform = TfPlatformKind.desktop,
  List<Override> overrides = const [],
}) =>
    pumpApp(
      tester,
      home: const SizedBox(),
      platform: platform,
      overrides: overrides,
    );

Future<int> _count(AppHarness h, String sql) => h.write(
    () async => (await h.db.customSelect(sql).getSingle()).read<int>('n'));

void main() {
  testWidgets('a completed task earns XP and is logged, once', (tester) async {
    final h = await _open(tester);
    final t = await h.write(() => h.tasks.create(title: 'Write'));
    await h.write(() => h.tasks.setStatus(t.id, TaskStatus.completed));
    final ledger = await h.write(
      () => h.container.read(rpgAwardRepositoryProvider).ledger(),
    );
    expect(ledger.countEffective(AwardKind.taskComplete), 1);
    expect(await _count(h, 'SELECT COUNT(*) n FROM activity_log'), 2);
    await h.write(() => h.tasks.setStatus(t.id, TaskStatus.notStarted));
    final after = await h.write(
      () => h.container.read(rpgAwardRepositoryProvider).ledger(),
    );
    expect(after.countEffective(AwardKind.taskComplete), 0);
  });

  testWidgets(
      'a habit tick, a finished focus phase and key result progress '
      'reach the awarder', (tester) async {
    final h = await _open(tester);
    final habits = h.container.read(habitRepositoryProvider);
    final habit = await h.write(
      () => habits.create(name: 'Read', startDate: testToday.addDays(-3)),
    );
    await h.write(() => habits.complete(habit.id, testToday));
    final goals = h.container.read(goalRepositoryProvider);
    final goal = await h.write(
      () => goals.create(title: 'Ship', quarter: '2026-Q4'),
    );
    final kr = await h.write(
      () => goals.addKeyResult(goal.id, title: 'Pages', target: 10),
    );
    await h.write(() => goals.setProgress(kr.id, 4));
    final sessions = h.container.read(focusSessionRepositoryProvider);
    await h.write(
      () => sessions.append(FocusRecord(
        id: 'f1',
        kind: FocusPhase.work,
        taskId: null,
        taskTitle: null,
        startedAtMs: 1000,
        endedAtMs: 1000 + 25 * 60000,
        plannedSeconds: 1500,
        actualSeconds: 1500,
        completed: true,
        localDate: testToday,
      )),
    );
    final ledger = await h.write(
      () => h.container.read(rpgAwardRepositoryProvider).ledger(),
    );
    expect(ledger.countEffective(AwardKind.habitComplete), 1);
    expect(ledger.countEffective(AwardKind.goalKrProgress), 1);
    expect(ledger.countEffective(AwardKind.focusSession), 1);
  });

  testWidgets('measured badge facts let a badge beyond the cheap counts unlock',
      (tester) async {
    final h = await _open(tester);
    final goals = h.container.read(goalRepositoryProvider);
    final goal = await h.write(
      () => goals.create(title: 'Ship', quarter: '2026-Q4'),
    );
    await h.write(() => goals.markAchieved(goal.id));
    final facts = await h.write(() =>
        h.container.read(badgeFactsReaderProvider).measure(const BadgeFacts()));
    expect(facts.goalsCompleted, 1);
  });

  testWidgets('a throwing listener never costs the write and is recorded',
      (tester) async {
    final h = await _open(tester, overrides: [
      taskWriteListenerProvider.overrideWith((ref) => _Boom()),
    ]);
    final t = await h.write(() => h.tasks.create(title: 'Write'));
    await h.write(() => h.tasks.setStatus(t.id, TaskStatus.completed));
    expect((await h.write(() => h.tasks.find(t.id)))!.status,
        TaskStatus.completed);
    expect(h.container.read(listenerFailureLogProvider).total, 2);
  });

  group('the automation time ticker', () {
    Future<void> rule(AppHarness h) => h.write(
          () => h.container.read(automationRuleRepositoryProvider).create(
            name: 'Daily review',
            trigger: const TimeOfDayTrigger(minuteOfDay: 9 * 60),
            actions: [const CreateTaskAction(title: 'Daily review')],
          ),
        );

    Future<int> reviews(AppHarness h) =>
        _count(h, "SELECT COUNT(*) n FROM tasks WHERE title = 'Daily review'");

    testWidgets('does nothing on a device that is not the primary one',
        (tester) async {
      final h = await _open(tester, platform: TfPlatformKind.android);
      await rule(h);
      final ticker = AutomationTicker(
        runner: h.container.read(automationRunnerProvider),
        now: () => testNow,
      );
      expect(await h.write(ticker.step), isFalse);
      expect(await reviews(h), 0);
      expect(await _count(h, 'SELECT COUNT(*) n FROM automation_logs'), 0);
    });

    testWidgets('runs once on the primary device', (tester) async {
      final h = await _open(tester);
      await rule(h);
      final ticker = AutomationTicker(
        runner: h.container.read(automationRunnerProvider),
        now: () => DateTime(2026, 11, 1, 9, 0),
      );
      expect(await h.write(ticker.step), isTrue);
      expect(await reviews(h), 1);
      await h.write(ticker.step);
      expect(await reviews(h), 1);
    });

    testWidgets('a stored choice overrides the platform default',
        (tester) async {
      final h = await _open(tester, platform: TfPlatformKind.android);
      await rule(h);
      await h.write(() => h.container
          .read(localPreferencesProvider)
          .set(automationPrimaryDeviceKey, 'true'));
      final ticker = AutomationTicker(
        runner: h.container.read(automationRunnerProvider),
        now: () => DateTime(2026, 11, 1, 9, 0),
      );
      expect(await h.write(ticker.step), isTrue);
      expect(await reviews(h), 1);
    });
  });
}
