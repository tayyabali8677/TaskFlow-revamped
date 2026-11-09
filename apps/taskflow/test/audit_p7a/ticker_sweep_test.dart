/// P7 audit: a daily sweep that failed once must be tried again, not marked
/// done for the day.
library;

import 'package:drift/drift.dart' show Variable;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/di/providers.dart';
import 'package:taskflow/src/di/rpg_providers.dart';
import 'package:taskflow/src/features/automations/automation_ticker.dart';
import 'package:tf_domain/tf_domain.dart';

import '../support/pump_app.dart';

void main() {
  testWidgets('a failed daily sweep is retried on the next step',
      (tester) async {
    final h = await pumpApp(tester, home: const SizedBox());
    final today = LocalDate(testNow.year, testNow.month, testNow.day);
    final rule = await h.write(
      () => h.container.read(automationRuleRepositoryProvider).create(
        name: 'Due today is high',
        trigger: const DueDateReachedTrigger(),
        actions: [const ChangePriorityAction(Priority.high)],
      ),
    );
    final task = await h.write(
      () => h.tasks.create(title: 'Due', dueDate: today),
    );
    final good = await h.write(
      () async => (await h.db.customSelect(
        'SELECT trigger_json AS j FROM automation_rules WHERE id = ?',
        variables: [Variable<String>(rule.id)],
      ).getSingle())
          .read<String>('j'),
    );

    Future<void> setJson(String json) => h.write(() async {
          final stamp =
              h.container.read(syncContextProvider).requireValue.stamp();
          await h.db.customStatement(
            'UPDATE automation_rules SET trigger_json = ?, hlc = ?, '
            'updated_at = ?, last_device_id = ? WHERE id = ?',
            [json, stamp.hlcSql, stamp.updatedAt, stamp.deviceSql, rule.id],
          );
        });

    final ticker = AutomationTicker(
      runner: h.container.read(automationRunnerProvider),
      now: () => testNow,
    );
    await setJson('not json');
    await h.write<void>(() async {
      try {
        await ticker.step(); // the sweep fails (so does the tick's read)
      } on Object {
        // The lifecycle catches this and steps again a minute later.
      }
    });
    expect((await h.write(() => h.tasks.find(task.id)))!.priority,
        Priority.medium);
    await setJson(good);
    await h.write(ticker.step);
    final after = await h.write(() => h.tasks.find(task.id));
    expect(after!.priority, Priority.high);
  });
}
