/// Automations (P7-T28, S-79 to S-82): the rules list, the rule builder with its
/// live preview, loop warning, test and stepped phone flow, scheduled
/// triggers with the primary-device and permission honesty, the run log, the
/// notification wiring and the ticker, phone size on both platform kinds.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:taskflow/src/di/automation_providers.dart';
import 'package:taskflow/src/di/platform.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/automations/automation_data.dart';
import 'package:taskflow/src/features/automations/automation_labels.dart';
import 'package:taskflow/src/features/automations/automation_tabs.dart';
import 'package:taskflow/src/features/automations/automation_ticker.dart';
import 'package:taskflow/src/features/automations/automations_screen.dart';
import 'package:taskflow/src/features/automations/rule_builder.dart';
import 'package:taskflow/src/features/onboarding/modules.dart';
import 'package:taskflow/src/features/progression/progression_providers.dart';
import 'package:taskflow/src/features/search/palette_commands.dart';
import 'package:taskflow/src/features/search/search_registry.dart';
import 'package:taskflow/src/features/settings/data_backup/file_gateway.dart';
import 'package:taskflow/src/l10n/l10n.dart';
import 'package:taskflow/src/notifications/fake_notification_scheduler.dart';
import 'package:taskflow/src/notifications/notification_scheduler.dart';
import 'package:taskflow/src/router/app_routes.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../support/overlay_helpers.dart';
import '../../support/pump_app.dart';
import '../../support/seed.dart';

void tw(String name, Future<void> Function(WidgetTester t) body) =>
    testWidgets(name, (t) async {
      await body(t);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 12));
    });

class _CelebrationsOff extends CelebrationsEnabledNotifier {
  @override
  Future<bool> build() async => false;
}

class FakeGateway implements FileGateway {
  final List<({String name, Uint8List bytes})> saved = [];

  @override
  Future<PickedFile?> pickFile({
    required String dialogTitle,
    required int maxBytes,
  }) async =>
      null;

  @override
  Future<bool> saveFile({
    required String dialogTitle,
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    saved.add((name: fileName, bytes: bytes));
    return true;
  }
}

GoRouter routerFor({String initial = '/automations'}) => GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/automations',
          builder: (context, state) =>
              const Scaffold(body: AutomationsScreen()),
          routes: [
            GoRoute(
              path: 'rule/:id',
              builder: (context, state) {
                final r = RuleBuilderRoute.fromState(state);
                return Scaffold(
                  body: RuleBuilderScreen(ruleId: r.id, template: r.template),
                );
              },
            ),
          ],
        ),
        GoRoute(
          path: '/settings/notifications',
          builder: (context, state) =>
              const Scaffold(body: Text('notification settings')),
        ),
        GoRoute(
          path: '/tasks/:id',
          builder: (context, state) =>
              Scaffold(body: Text('detail ${state.pathParameters['id']}')),
        ),
      ],
    );

late FakeNotificationScheduler scheduler;
late FakeGateway gateway;

Future<AppHarness> open(
  WidgetTester t, {
  Future<void> Function(Seeder s)? seed,
  Size size = const Size(1280, 3000),
  TfPlatformKind platform = TfPlatformKind.desktop,
  double textScale = 1,
  String initial = '/automations',
  List<Override> overrides = const [],
  bool primary = true,
  bool animated = false,
}) async {
  scheduler = FakeNotificationScheduler(now: testNow);
  await scheduler.initialize(
    strings:
        const NotificationStrings(channelName: 'c', channelDescription: 'd'),
  );
  gateway = FakeGateway();
  final app = await pumpApp(
    t,
    router: routerFor(initial: initial),
    scheduler: scheduler,
    seed: (s) async {
      await s.container
          .read(automationRunnerProvider)
          .setPrimaryDevice(primary: primary);
      await seed?.call(s);
    },
    size: size,
    platform: platform,
    textScale: textScale,
    overrides: [
      celebrationsEnabledProvider.overrideWith(_CelebrationsOff.new),
      fileGatewayProvider.overrideWithValue(gateway),
      ...overrides,
    ],
  );
  await app.settle();
  if (animated) {
    await t.pump(const Duration(milliseconds: 100));
  } else {
    await t.pumpAndSettle();
  }
  return app;
}

AutomationRuleRepository rulesOf(AppHarness a) =>
    a.container.read(automationRuleRepositoryProvider);

Future<AutomationRule> makeRule(
  Seeder s,
  String name, {
  AutomationTrigger trigger = const TaskCompletedTrigger(),
  List<AutomationAction>? actions,
  List<AutomationCondition> conditions = const [],
  bool enabled = true,
}) =>
    s.container.read(automationRuleRepositoryProvider).create(
          name: name,
          trigger: trigger,
          actions: actions ?? [const AddTagAction('done')],
          conditions: conditions,
          enabled: enabled,
        );

Future<void> logRun(
  Seeder s,
  AutomationRule rule,
  String eventKey, {
  RunStatus status = RunStatus.success,
  String message = 'Tagged "done".',
  String? taskId,
  int minutesAgo = 30,
}) =>
    s.container.read(automationLogRepositoryProvider).append([
      AutomationLogEntry(
        ruleId: rule.id,
        ruleName: rule.name,
        eventKey: eventKey,
        actionIndex: 0,
        status: status,
        message: message,
        atMs: testNow
            .subtract(Duration(minutes: minutesAgo))
            .millisecondsSinceEpoch,
        occurredOn: testToday,
        taskId: taskId,
      ),
    ]);

Finder key(String k) => find.byKey(ValueKey(k));

Future<void> settleWrites(AppHarness app, WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await app.settle();
    await t.pumpAndSettle();
  }
}

Future<void> tapVisible(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pump();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> openTab(WidgetTester t, String label) async {
  await t.ensureVisible(find.text(label).first);
  await t.pump();
  await t.tap(find.text(label).first);
  await t.pumpAndSettle();
}

String textOf(WidgetTester t, Finder f) => (t.widget(f) as Text).data!;

void main() {
  group('rules list (S-79)', () {
    tw('no rules: concrete examples that open the builder from a template',
        (t) async {
      await open(t);
      expect(find.text('No rules yet'), findsOneWidget);
      expect(key('template-tag-done'), findsOneWidget);
      expect(find.textContaining('When a task is completed, then add the tag'),
          findsWidgets);
      await t.tap(key('template-tag-done'));
      await t.pumpAndSettle();
      expect(find.text('New rule'), findsWidgets);
      expect(
        textOf(t, key('rule-summary-text')),
        'When a task is completed, then add the tag "Done".',
      );
    });

    tw('lists rules in words with runs, last run and health', (t) async {
      late AutomationRule a;
      await open(t, seed: (s) async {
        a = await makeRule(s, 'Tag finished');
        await makeRule(s, 'Quiet one', enabled: false);
        await logRun(s, a, 'e1');
      });
      expect(textOf(t, key('rules-counts')),
          '1 rule on, no failures in the last 7 days');
      expect(
        textOf(t, key('rule-summary-${a.id}')),
        'When a task is completed, then add the tag "done".',
      );
      expect(textOf(t, key('rule-health-${a.id}')), 'Healthy');
      expect(find.text('No runs yet'), findsOneWidget);
    });

    tw('the switch turns a rule on and off through the repository', (t) async {
      late AutomationRule r;
      final app = await open(t, seed: (s) async {
        r = await makeRule(s, 'Off rule', enabled: false);
      });
      await t.tap(key('rule-toggle-${r.id}'));
      await settleWrites(app, t);
      expect((await app.write(() => rulesOf(app).find(r.id)))!.enabled, isTrue);
      expect(textOf(t, key('rules-counts')), startsWith('1 rule on'));
    });

    tw('a rule that failed three times in a row is called out above the list',
        (t) async {
      late AutomationRule r;
      await open(t, seed: (s) async {
        r = await makeRule(s, 'Flaky');
        for (var i = 0; i < 3; i++) {
          await logRun(s, r, 'e$i',
              status: RunStatus.failed,
              message: 'Moving to a section is not available in this version.',
              minutesAgo: 10 + i);
        }
      });
      expect(key('failing-${r.id}'), findsOneWidget);
      expect(find.text('"Flaky" keeps failing'), findsOneWidget);
      expect(textOf(t, key('rules-counts')),
          '1 rule on, 3 failures in the last 7 days');
      expect(textOf(t, key('rule-health-${r.id}')), 'Failing');
      // "View the log" opens the log filtered to that rule, in the app's words.
      await t.tap(find.text('View the log'));
      await t.pumpAndSettle();
      expect(find.text('Moving to a section is not available in this version.'),
          findsWidgets);
    });

    tw('delete asks first and Undo brings the rule back', (t) async {
      late AutomationRule r;
      final app = await open(t, seed: (s) async {
        r = await makeRule(s, 'Doomed');
      });
      await t.tap(key('rule-delete-${r.id}'));
      await t.pumpAndSettle();
      expect(find.text('Delete "Doomed"?'), findsOneWidget);
      await t.tap(find.text('Delete').last);
      await settleWrites(app, t);
      expect(find.text('Deleted "Doomed".'), findsOneWidget);
      expect(await app.write(() => rulesOf(app).find(r.id)), isNull);
      await tapToastAction(t, 'Undo');
      await settleWrites(app, t);
      expect(await app.write(() => rulesOf(app).find(r.id)), isNotNull);
      await letToastsExpire(t);
    });

    tw('Undo declines when the rule changed since the delete', (t) async {
      late AutomationRule r;
      final app = await open(t, seed: (s) async {
        r = await makeRule(s, 'Doomed');
      });
      await t.tap(key('rule-delete-${r.id}'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete').last);
      await settleWrites(app, t);
      // Someone (sync, another screen) touches the tombstoned row.
      await app.write(() async {
        final db = app.container.read(databaseProvider).requireValue;
        final stamp =
            app.container.read(syncContextProvider).requireValue.stamp();
        await db.customUpdate(
          'UPDATE automation_rules SET name = ?, hlc = ?, updated_at = ?, '
          'last_device_id = ? WHERE id = ?',
          variables: [
            const Variable<String>('changed'),
            Variable<String>(stamp.hlcSql),
            Variable<int>(stamp.updatedAt),
            Variable<String>(stamp.deviceSql),
            Variable<String>(r.id),
          ],
        );
      });
      await tapToastAction(t, 'Undo');
      await settleWrites(app, t);
      expect(await app.write(() => rulesOf(app).find(r.id)), isNull);
      await letToastsExpire(t);
    });

    tw('duplicate makes a switched-off copy; move down reorders', (t) async {
      late AutomationRule a;
      late AutomationRule b;
      final app = await open(t, seed: (s) async {
        a = await makeRule(s, 'First');
        b = await makeRule(s, 'Second');
      });
      await t.tap(key('rule-duplicate-${a.id}'));
      await settleWrites(app, t);
      final all = await app.write(() => rulesOf(app).listRules());
      final copy = all.firstWhere((r) => r.name == 'First (copy)');
      expect(copy.enabled, isFalse);
      await letToastsExpire(t);
      await t.tap(key('rule-down-${a.id}'));
      await settleWrites(app, t);
      final order = (await app.write(() => rulesOf(app).listRules()))
          .map((r) => r.id)
          .toList();
      expect(order.indexOf(b.id), lessThan(order.indexOf(a.id)));
    });

    tw('a failing read shows the error with a retry', (t) async {
      await open(t, overrides: [
        rulesDataProvider.overrideWith(
          (ref) => Stream<RulesData>.error(StateError('boom')),
        ),
      ]);
      expect(find.text('Try again'), findsOneWidget);
    });

    tw('loading shows a skeleton, not "no rules"', (t) async {
      await open(t, animated: true, overrides: [
        rulesDataProvider
            .overrideWith((ref) => const Stream<RulesData>.empty()),
      ]);
      expect(find.byType(TfSkeleton), findsWidgets);
      expect(find.text('No rules yet'), findsNothing);
    });
  });

  group('rule builder (S-80)', () {
    tw('an empty draft cannot be saved and says why; a valid one saves',
        (t) async {
      final app = await open(t, initial: '/automations/rule/new');
      expect(textOf(t, key('rule-summary-text')),
          'When a task is completed, then (no action yet).');
      final save = find.byKey(const ValueKey('builder-save'));
      expect(t.widget<TfButton>(save).onPressed, isNull);
      await t.tap(key('action-add'));
      await t.pumpAndSettle();
      // Still no name.
      expect(t.widget<TfButton>(save).onPressed, isNull);
      await t.enterText(
        find.descendant(
            of: key('rule-name'), matching: find.byType(EditableText)),
        'Raise it',
      );
      await t.pumpAndSettle();
      expect(t.widget<TfButton>(save).onPressed, isNotNull);
      expect(textOf(t, key('rule-summary-text')),
          'When a task is completed, then set the priority to High.');
      await t.tap(save);
      await settleWrites(app, t);
      final saved = (await app.write(() => rulesOf(app).listRules())).single;
      expect(saved.name, 'Raise it');
      expect(saved.actions.single, isA<ChangePriorityAction>());
      // Back on the list.
      expect(find.text('Raise it'), findsWidgets);
      await letToastsExpire(t);
    });

    tw('the preview counts the tasks the rule would act on, live', (t) async {
      await open(t, initial: '/automations/rule/new?template=tag-done',
          seed: (s) async {
        await s.task('Done 1', completed: true);
        await s.task('Done 2', completed: true);
        await s.task('Open');
      });
      expect(textOf(t, key('rule-preview')),
          '2 tasks fit the trigger right now; the rule would act on 2.');
    });

    tw('the test shows what it would do and writes nothing', (t) async {
      final app = await open(t,
          initial: '/automations/rule/new?template=tag-done', seed: (s) async {
        await s.task('Done 1', completed: true);
      });
      await t.tap(key('rule-test'));
      await t.pumpAndSettle();
      expect(textOf(t, key('test-headline')), 'This event would run 1 action.');
      expect(textOf(t, key('test-event')),
          startsWith('Test event: When a task is completed'));
      expect(find.textContaining('would change the task'), findsOneWidget);
      expect(find.text('Nothing was changed or sent.'), findsOneWidget);
      await t.tap(key('test-close'));
      await t.pumpAndSettle();
      expect(
          await app
              .write(() => app.container.read(tagRepositoryProvider).list()),
          isEmpty);
    });

    tw('a rule that can set itself off is a blocking reason until ticked',
        (t) async {
      late AutomationRule r;
      final app = await open(t, seed: (s) async {
        r = await makeRule(
          s,
          'Loopy',
          trigger: const StatusChangedTrigger(),
          actions: [const ChangeStatusAction(TaskStatus.completed)],
        );
      }, initial: '/automations');
      await t.tap(key('rule-edit-${r.id}'));
      await t.pumpAndSettle();
      expect(key('rule-loop'), findsOneWidget);
      final save = find.byKey(const ValueKey('builder-save'));
      expect(t.widget<TfButton>(save).onPressed, isNull);
      await t.ensureVisible(key('rule-loop-ack'));
      await t.tap(key('rule-loop-ack'));
      await t.pumpAndSettle();
      expect(t.widget<TfButton>(save).onPressed, isNotNull);
      await t.tap(save);
      await settleWrites(app, t);
      expect(find.text('Loopy'), findsWidgets);
      await letToastsExpire(t);
    });

    tw('a time of day has no conditions and no task actions', (t) async {
      await open(t, initial: '/automations/rule/new?template=daily-review');
      expect(
          find.text(
              'A time of day has no task to check, so it cannot have conditions.'),
          findsWidgets);
      expect(key('condition-add'), findsNothing);
      expect(textOf(t, key('rule-preview')),
          'A time of day has no task, so there is nothing to count.');
    });

    tw('a rule that no longer exists says so', (t) async {
      await open(t, initial: '/automations/rule/missing');
      expect(find.text('This rule no longer exists'), findsOneWidget);
    });

    tw('stepped flow on a phone keeps the draft across steps', (t) async {
      await open(
        t,
        platform: TfPlatformKind.android,
        size: const Size(360, 780),
        initial: '/automations/rule/new?template=tag-done',
      );
      expect(textOf(t, key('builder-step')), 'Step 1 of 4: Trigger');
      await t.tap(key('builder-next'));
      await t.pumpAndSettle();
      expect(textOf(t, key('builder-step')), 'Step 2 of 4: Conditions');
      await t.tap(key('builder-next'));
      await t.pumpAndSettle();
      expect(textOf(t, key('builder-step')), 'Step 3 of 4: Actions');
      expect(key('action-0'), findsOneWidget);
      await t.tap(key('builder-next'));
      await t.pumpAndSettle();
      expect(textOf(t, key('builder-step')), 'Step 4 of 4: Review');
      expect(key('builder-save'), findsOneWidget);
      expect(textOf(t, key('rule-summary-text')),
          'When a task is completed, then add the tag "Done".');
      await t.tap(key('builder-back'));
      await t.pumpAndSettle();
      expect(textOf(t, key('builder-step')), 'Step 3 of 4: Actions');
      expect(t.takeException(), isNull);
    });
  });

  group('scheduled triggers (S-81)', () {
    tw('empty, then a trigger is made through the form', (t) async {
      final app = await open(t);
      await openTab(t, 'Scheduled');
      expect(find.text('No scheduled triggers'), findsOneWidget);
      await t.tap(find.text('New scheduled trigger').first);
      await t.pumpAndSettle();
      await t.tap(key('trigger-save'));
      await t.pumpAndSettle();
      expect(find.text('Give the trigger a name.'), findsOneWidget);
      await t.enterText(
        find.descendant(
            of: key('trigger-name'), matching: find.byType(EditableText)),
        'Stand up',
      );
      await t.tap(key('trigger-save'));
      await settleWrites(app, t);
      final list = await app.write(
          () => app.container.read(scheduledTriggerRepositoryProvider).list());
      expect(list.single.name, 'Stand up');
      expect(list.single.minuteOfDay, 9 * 60);
      expect(list.single.weekdaysMask, 127);
      expect(find.text('Every day at 09:00'), findsOneWidget);
      expect(find.text('Has not fired on this device'), findsOneWidget);
    });

    tw('says plainly when this device does not run triggers', (t) async {
      late ScheduledTriggerRow row;
      await open(t, primary: false, seed: (s) async {
        row = await s.container
            .read(scheduledTriggerRepositoryProvider)
            .create(name: 'Review', minuteOfDay: 17 * 60);
      });
      await openTab(t, 'Scheduled');
      expect(textOf(t, key('primary-note')),
          startsWith('Another device runs rules with a time'));
      expect(key('trigger-cannot-${row.id}'), findsOneWidget);
      expect(
          find.textContaining('Does not fire on this device'), findsOneWidget);
    });

    tw('says plainly when notifications are off, and Test shows the refusal',
        (t) async {
      late ScheduledTriggerRow row;
      await open(t, seed: (s) async {
        row = await s.container
            .read(scheduledTriggerRepositoryProvider)
            .create(name: 'Review', minuteOfDay: 17 * 60, message: 'Look back');
      });
      scheduler.permission = NotificationPermission.denied;
      await openTab(t, 'Scheduled');
      expect(key('notify-off'), findsOneWidget);
      expect(textOf(t, key('trigger-when-${row.id}')), 'Every day at 17:00');
      expect(find.textContaining('Cannot show its message'), findsOneWidget);
      await t.tap(key('trigger-test-${row.id}'));
      await t.pumpAndSettle();
      expect(
        find.text(
            'Notifications are turned off for TaskFlow, so the notification was not shown.'),
        findsOneWidget,
      );
      expect(scheduler.pendingReminders, isEmpty);
      await letToastsExpire(t);
    });

    tw('Test fire shows the message through the notification scheduler',
        (t) async {
      late ScheduledTriggerRow row;
      await open(t, seed: (s) async {
        row = await s.container
            .read(scheduledTriggerRepositoryProvider)
            .create(name: 'Review', minuteOfDay: 17 * 60, message: 'Look back');
      });
      await openTab(t, 'Scheduled');
      await t.tap(key('trigger-test-${row.id}'));
      await t.pumpAndSettle();
      expect(find.text('Test notification sent.'), findsOneWidget);
      final shown = scheduler.pendingReminders.values.single;
      expect(shown.title, 'Review');
      expect(shown.body, 'Look back');
      await letToastsExpire(t);
    });

    tw('the primary switch changes where triggers run', (t) async {
      final app = await open(t, primary: false);
      await openTab(t, 'Scheduled');
      await t.tap(key('primary-toggle'));
      await settleWrites(app, t);
      expect(
        await app.write(() =>
            app.container.read(automationRunnerProvider).isPrimaryDevice()),
        isTrue,
      );
      expect(textOf(t, key('primary-note')),
          startsWith('This is the automation device'));
    });

    tw('delete asks, Undo restores', (t) async {
      late ScheduledTriggerRow row;
      final app = await open(t, seed: (s) async {
        row = await s.container
            .read(scheduledTriggerRepositoryProvider)
            .create(name: 'Review', minuteOfDay: 17 * 60);
      });
      await openTab(t, 'Scheduled');
      await t.tap(key('trigger-delete-${row.id}'));
      await t.pumpAndSettle();
      await t.tap(find.text('Delete').last);
      await settleWrites(app, t);
      expect(key('trigger-${row.id}'), findsNothing);
      await tapToastAction(t, 'Undo');
      await settleWrites(app, t);
      expect(key('trigger-${row.id}'), findsOneWidget);
      await letToastsExpire(t);
    });
  });

  group('run log (S-82)', () {
    tw('lists entries in the app words, filters by result, jumps to a live task',
        (t) async {
      late TaskRow live;
      late TaskRow gone;
      await open(t, seed: (s) async {
        final r = await makeRule(s, 'Tagger');
        live = await s.task('Live task');
        gone = await s.task('Gone task');
        await s.container.read(taskRepositoryProvider).delete(gone.id);
        await logRun(s, r, 'e1', taskId: live.id, message: 'Archived.');
        await logRun(s, r, 'e2',
            taskId: gone.id,
            status: RunStatus.failed,
            message: 'Moving to a section is not available in this version.');
      });
      await openTab(t, 'Run log');
      expect(find.text('Archived the task.'), findsOneWidget);
      expect(key('log-task-gone-${gone.id}'), findsOneWidget);
      await t.tap(
        find.descendant(of: key('log-status'), matching: find.text('Failed')),
      );
      await t.pumpAndSettle();
      expect(find.text('Archived the task.'), findsNothing);
      await t.tap(
        find.descendant(of: key('log-status'), matching: find.text('All')),
      );
      await t.pumpAndSettle();
      await t.tap(key('log-task-${live.id}'));
      await t.pumpAndSettle();
      expect(find.text('detail ${live.id}'), findsOneWidget);
    });

    tw('empty log explains itself', (t) async {
      await open(t);
      await openTab(t, 'Run log');
      expect(find.text('No automation has run yet'), findsOneWidget);
    });

    tw('clear old entries keeps the recent week and says how many go',
        (t) async {
      final app = await open(t, seed: (s) async {
        final r = await makeRule(s, 'Tagger');
        await logRun(s, r, 'recent', minutesAgo: 60);
        await logRun(s, r, 'old', minutesAgo: 60 * 24 * 40);
      });
      await openTab(t, 'Run log');
      await t.tap(key('log-clear'));
      await t.pumpAndSettle();
      await app.settle();
      expect(textOf(t, key('log-clear-count')), '1 entry will be removed.');
      await t.tap(key('log-clear-confirm'));
      await settleWrites(app, t);
      expect(
        (await app.write(() =>
                app.container.read(automationLogRepositoryProvider).entries()))
            .map((e) => e.eventKey),
        ['recent'],
      );
      await letToastsExpire(t);
    });

    tw('export saves a CSV of the filtered log', (t) async {
      await open(t, seed: (s) async {
        final r = await makeRule(s, 'Tagger "x"');
        await logRun(s, r, 'e1', message: 'Archived.');
      });
      await openTab(t, 'Run log');
      await t.tap(key('log-export'));
      for (var i = 0; i < 3; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pumpAndSettle();
      expect(gateway.saved, hasLength(1));
      final csv = String.fromCharCodes(gateway.saved.single.bytes);
      expect(csv, contains('"Tagger ""x"""'));
      expect(csv, contains('"Archived the task."'));
      await letToastsExpire(t);
    });
  });

  group('notifications and the ticker', () {
    tw('a "send notification" action shows through the scheduler and the task is still saved',
        (t) async {
      late AutomationRule r;
      final app = await open(t, seed: (s) async {
        r = await makeRule(
          s,
          'Ping',
          trigger: const TaskCreatedTrigger(),
          actions: [const SendNotificationAction('A task was added')],
        );
      });
      final task = await app.write(
        () => app.container.read(taskRepositoryProvider).create(title: 'Hello'),
      );
      expect(task.title, 'Hello');
      final shown = scheduler.pendingReminders.values.single;
      expect(shown.title, 'Ping');
      expect(shown.body, 'A task was added');
      final log = await app.write(
          () => app.container.read(automationLogRepositoryProvider).entries());
      expect(log.single.status, RunStatus.success);
      expect(r.id, log.single.ruleId);
    });

    tw('with notifications off the action fails in the log; the write stands',
        (t) async {
      final app = await open(t, seed: (s) async {
        await makeRule(
          s,
          'Ping',
          trigger: const TaskCreatedTrigger(),
          actions: [const SendNotificationAction('hi')],
        );
      });
      scheduler.permission = NotificationPermission.denied;
      final task = await app.write(
        () => app.container.read(taskRepositoryProvider).create(title: 'Hello'),
      );
      expect(
          await app.write(
              () => app.container.read(taskRepositoryProvider).find(task.id)),
          isNotNull);
      final log = await app.write(
          () => app.container.read(automationLogRepositoryProvider).entries());
      expect(log.single.status, RunStatus.failed);
      expect(log.single.message, automationNotificationsOffMessage);
      expect(scheduler.pendingReminders, isEmpty);
    });

    tw('the ticker fires a scheduled trigger once, on the primary device only',
        (t) async {
      late ScheduledTriggerRow row;
      final app = await open(t, seed: (s) async {
        row = await s.container.read(scheduledTriggerRepositoryProvider).create(
            name: 'Stand up', minuteOfDay: 9 * 60 + 5, message: 'stand');
      });
      var now = DateTime(2026, 11, 1, 9, 0);
      final shown = <String>[];
      final ticker = AutomationTicker(
        runner: app.container.read(automationRunnerProvider),
        scheduled: app.container.read(scheduledTriggerRepositoryProvider),
        onScheduledTrigger: (r) async => shown.add(r.name),
        now: () => now,
      );
      await t.runAsync(() async {
        expect(await ticker.step(), isTrue); // 09:00: nothing due
        expect(shown, isEmpty);
        now = DateTime(2026, 11, 1, 9, 5);
        await ticker.step(); // the minute of the trigger
        expect(shown, ['Stand up']);
        now = DateTime(2026, 11, 1, 9, 6);
        await ticker.step();
        expect(shown, ['Stand up']); // once
        expect(
          await app.container
              .read(scheduledTriggerRepositoryProvider)
              .lastFired(row.id),
          LocalDate(2026, 11, 1),
        );
        // Another device: nothing at all.
        await app.container
            .read(automationRunnerProvider)
            .setPrimaryDevice(primary: false);
        now = DateTime(2026, 11, 2, 9, 5);
        expect(await ticker.step(), isFalse);
        expect(shown, ['Stand up']);
      });
    });

    tw('a notification that fails does not stop the ticker', (t) async {
      final app = await open(t, seed: (s) async {
        final repo = s.container.read(scheduledTriggerRepositoryProvider);
        await repo.create(name: 'A', minuteOfDay: 9 * 60 + 5);
        await repo.create(name: 'B', minuteOfDay: 9 * 60 + 5);
      });
      var now = DateTime(2026, 11, 1, 9, 0);
      final shown = <String>[];
      final failed = <String>[];
      final ticker = AutomationTicker(
        runner: app.container.read(automationRunnerProvider),
        scheduled: app.container.read(scheduledTriggerRepositoryProvider),
        onScheduledTrigger: (r) async {
          if (r.name == 'A') throw StateError('no');
          shown.add(r.name);
        },
        onScheduledFailure: (r, e) => failed.add(r.name),
        now: () => now,
      );
      await t.runAsync(() async {
        await ticker.step();
        now = DateTime(2026, 11, 1, 9, 5);
        await ticker.step();
      });
      expect(failed, ['A']);
      expect(shown, ['B']);
    });
  });

  group('words and wiring', () {
    test('the module and the palette follow Automations', () {
      expect(moduleForPath('/automations'), AppModule.automations);
      expect(moduleForPath('/automations/rule/abc'), AppModule.automations);
      expect(paletteCommandModule(PaletteCommandIds.goAutomations),
          AppModule.automations);
      const hidden = ModuleSelection(hidden: {AppModule.automations});
      expect(hidden.isEnabled(moduleForPath('/automations/rule/x')!), isFalse);
      expect(const RuleBuilderRoute().location, '/automations/rule/new');
      expect(const RuleBuilderRoute(id: 'a', template: 'x').location,
          '/automations/rule/a?template=x');
    });

    testWidgets('known log lines are translated, unknown ones kept', (t) async {
      late AppLocalizations l10n;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(builder: (c) {
          l10n = c.l10n;
          return const SizedBox();
        }),
      ));
      AutomationLogEntry e(String m) => AutomationLogEntry(
            ruleId: 'r',
            ruleName: 'n',
            eventKey: 'k',
            actionIndex: 0,
            status: RunStatus.success,
            message: m,
            atMs: 0,
            occurredOn: LocalDate(2026, 1, 1),
          );
      expect(logMessageText(l10n, e('Priority set to very_high.')),
          'Priority set to Very high.');
      expect(logMessageText(l10n, e('Status set to in_progress.')),
          'Status set to In progress.');
      expect(
          logMessageText(l10n, e('Created "A b".')), 'Created the task "A b".');
      expect(logMessageText(l10n, e('Notified: hi')), 'Notified: hi');
      expect(logMessageText(l10n, e('Something new')), 'Something new');
      expect(weekdaysText(l10n, {1, 2, 3, 4, 5}), 'Every weekday');
      expect(weekdaysText(l10n, {6, 7}), 'Every weekend');
      expect(weekdaysText(l10n, {}), 'Every day');
      expect(weekdaysText(l10n, {1, 3}), 'Every Mon, Wed');
      const rule = AutomationRule(
        id: 'x',
        name: 'x',
        trigger: DaysBeforeDueTrigger(days: 1),
        conditions: [
          AutomationCondition(
            field: ConditionField.priority,
            op: ConditionOp.isOp,
            value: 'high',
          ),
        ],
        actions: [
          ChangePriorityAction(Priority.veryHigh),
          AddTagAction('soon'),
        ],
      );
      expect(
        ruleSummary(l10n, rule),
        'When a task is due in 1 day, if priority is High, then set the priority to Very high and add the tag "soon".',
      );
      // Every issue code has a sentence.
      for (final c in IssueCode.values) {
        expect(issueText(l10n, c), isNotEmpty);
      }
      for (final r in SkipReason.values) {
        expect(skipReasonText(l10n, r), isNotEmpty);
      }
    });
  });

  group('phone size at 2x text', () {
    for (final kind in TfPlatformKind.values) {
      tw('360 px on ${kind.name}: every tab, the builder and the dialogs fit',
          (t) async {
        late AutomationRule r;
        late ScheduledTriggerRow row;
        await open(
          t,
          platform: kind,
          size: const Size(360, 780),
          textScale: 2,
          seed: (s) async {
            r = await makeRule(
              s,
              'A rule with a rather long name indeed',
              conditions: const [
                AutomationCondition(
                  field: ConditionField.priority,
                  op: ConditionOp.isOp,
                  value: 'high',
                ),
              ],
            );
            await logRun(s, r, 'e1');
            row = await s.container
                .read(scheduledTriggerRepositoryProvider)
                .create(name: 'A trigger with a long name', minuteOfDay: 540);
          },
        );
        expect(t.takeException(), isNull);
        await t.drag(key('automations-scroll'), const Offset(0, -3000));
        await t.pump();
        expect(t.takeException(), isNull);
        await t.drag(key('automations-scroll'), const Offset(0, 3000));
        await openTab(t, 'Scheduled');
        expect(t.takeException(), isNull);
        expect(key('trigger-${row.id}'), findsOneWidget);
        await tapVisible(t, key('trigger-edit-${row.id}'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await tapVisible(t, find.text('Cancel'));
        await t.pumpAndSettle();
        await openTab(t, 'Run log');
        expect(t.takeException(), isNull);
        await tapVisible(t, key('log-clear'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await tapVisible(t, find.text('Cancel'));
        await t.pumpAndSettle();
        await openTab(t, 'Rules');
        await tapVisible(t, key('rule-edit-${r.id}'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        for (var i = 0; i < 3; i++) {
          await tapVisible(t, key('builder-next'));
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
        }
      });

      tw('360 px on ${kind.name}: empty states and the form fit', (t) async {
        await open(
          t,
          platform: kind,
          size: const Size(360, 780),
          textScale: 2,
        );
        expect(t.takeException(), isNull);
        await openTab(t, 'Scheduled');
        expect(t.takeException(), isNull);
        await openTab(t, 'Run log');
        expect(t.takeException(), isNull);
      });
    }
  });

  group('keyboard', () {
    tw('Tab reaches New rule and Enter opens the builder', (t) async {
      await open(t, seed: (s) async {
        await makeRule(s, 'One');
      });
      for (var i = 0; i < 40; i++) {
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<TfButton>()?.key ==
            const ValueKey('rule-new')) {
          break;
        }
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(
          find.text(
              'Choose what starts the rule, what must be true, and what happens.'),
          findsOneWidget);
    });

    tw('the tabs are one stop; arrows and Enter switch them', (t) async {
      await open(t);
      final tabs = find.byType(TfTabs);
      expect(tabs, findsOneWidget);
      // Focus the selected tab, move right, activate.
      for (var i = 0; i < 30; i++) {
        final ctx = FocusManager.instance.primaryFocus?.context;
        if (ctx?.findAncestorWidgetOfExactType<TfTabs>() != null) break;
        await t.sendKeyEvent(LogicalKeyboardKey.tab);
        await t.pump();
      }
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.sendKeyEvent(LogicalKeyboardKey.enter);
      await t.pumpAndSettle();
      expect(key('primary-card'), findsOneWidget);
      expect(
        t.element(tabs).findAncestorWidgetOfExactType<Scaffold>(),
        isNotNull,
      );
      expect(AutomationTab.values, hasLength(3));
    });
  });
}
