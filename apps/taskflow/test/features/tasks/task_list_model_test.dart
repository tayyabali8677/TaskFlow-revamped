import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/tasks/inline_add.dart';
import 'package:taskflow/src/features/tasks/task_list_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

void main() {
  test('dueBucketOf names the buckets', () {
    final d = testToday;
    expect(dueBucketOf(null, d), DueBucket.noDate);
    expect(dueBucketOf(d.addDays(-1), d), DueBucket.overdue);
    expect(dueBucketOf(d, d), DueBucket.today);
    expect(dueBucketOf(d.addDays(1), d), DueBucket.tomorrow);
    expect(dueBucketOf(d.addDays(7), d), DueBucket.thisWeek);
    expect(dueBucketOf(d.addDays(8), d), DueBucket.later);
  });

  test('a new task gets what its view needs to show it', () {
    final d = testToday;
    expect(newTaskContext(SmartView.today, d).dueDate, d);
    expect(newTaskContext(SmartView.upcoming, d).dueDate, d.addDays(1));
    expect(newTaskContext(SmartView.someday, d).isSomeday, isTrue);
    expect(newTaskContext(SmartView.inbox, d).dueDate, isNull);
    final anytime = newTaskContext(SmartView.anytime, d).dueDate!;
    expect(d.daysUntil(anytime), greaterThan(upcomingDays));
  });

  testWidgets('grouping, reorder targets and restore patches', (tester) async {
    final app = await pumpApp(
      tester,
      home: const SizedBox(),
      seed: (s) async {
        final p = await s.project('Launch');
        await s.task('A', project: p, dueInDays: 0, position: 1);
        await s.task('B', dueInDays: 1, position: 2);
        await s.task('C', project: p, dueInDays: 9, position: 3);
      },
    );
    final rows = await app.write(() => app.tasks.listForProject(null)) +
        await app.write(() async {
          final all = await app.projects.watchAll().first;
          return app.tasks.listForProject(all.single.id);
        });
    rows.sort((a, b) => a.title.compareTo(b.title));
    final byDue = groupTasks(
      rows,
      TaskGroupBy.dueBucket,
      today: testToday,
    );
    expect([
      for (final s in byDue) s.bucket
    ], [
      DueBucket.today,
      DueBucket.tomorrow,
      DueBucket.later,
    ]);
    final byProject = groupTasks(
      rows,
      TaskGroupBy.project,
      today: testToday,
      projectNames: {rows.first.projectId!: 'Launch'},
    );
    expect(byProject.map((s) => s.name), ['Launch', null]);
    expect(byProject.first.tasks.map((t) => t.title), ['A', 'C']);

    // Moving A below B: B has no project, so the nearest same-project
    // neighbour is C (after nothing, before C... A stays first of its list).
    final t = reorderTarget(rows, 0, 2);
    expect(t?.afterId, rows[2].id);
    expect(reorderTarget(rows, 1, 1), isNull, reason: 'no move');
    // B is alone in its (project-less) list: nothing to move past.
    expect(stepTarget(rows, 1, 1), isNull);
    expect(stepTarget(rows, 0, 1)?.afterId, rows[2].id);

    final before = rows.first;
    const applied = TaskPatch(priority: PatchValue(Priority.high));
    final restore = restorePatch(before, applied);
    expect(restore.priority.value, before.priority);
    expect(restore.status.present, isFalse);
  });
}
