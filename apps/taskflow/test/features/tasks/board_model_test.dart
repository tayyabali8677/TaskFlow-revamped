/// The board's pure model (P3-T09): columns, their order, and what a drop
/// asks of the repository.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/tasks/board/board_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

import '../../support/pump_app.dart';

void main() {
  test('the six statuses are the columns, work first, closed last', () {
    expect(boardStatuses, hasLength(6));
    expect(boardStatuses.toSet(), TaskStatus.values.toSet());
    expect(boardStatuses.take(4).every((s) => !s.isClosed), isTrue);
    expect(boardStatuses.skip(4).every((s) => s.isClosed), isTrue);
    expect(statusOfColumn(columnIdOf(TaskStatus.onHold)), TaskStatus.onHold);
  });

  testWidgets('columns, manual order and drop placement', (tester) async {
    final app = await pumpApp(
      tester,
      home: const SizedBox(),
      seed: (s) async {
        final p = await s.project('Launch');
        await s.task('A', project: p, position: 1000);
        await s.task('B', position: 2000);
        await s.task('C', project: p, position: 3000);
        await s.task('D', project: p, position: 4000);
        await s.task(
          'Working',
          status: TaskStatus.inProgress,
          project: p,
          position: 500,
        );
        await s.task('Old', completed: true);
      },
    );
    final all = <TaskRow>[
      ...await app.write(() => app.tasks.listForProject(null)),
      ...await app.write(() async {
        final p = (await app.projects.watchAll().first).single;
        return app.tasks.listForProject(p.id);
      }),
    ];
    final open = all.where((t) => !t.status.isClosed).toList()..shuffle();
    final closed = all.where((t) => t.status.isClosed).toList();
    final cols = boardColumns(open, closed);

    List<String> titles(TaskStatus s) => cols
        .firstWhere((c) => c.status == s)
        .tasks
        .map((t) => t.title)
        .toList();

    expect(cols.map((c) => c.status), boardStatuses);
    expect(titles(TaskStatus.notStarted), ['A', 'B', 'C', 'D']);
    expect(titles(TaskStatus.inProgress), ['Working']);
    expect(titles(TaskStatus.completed), ['Old']);
    expect(titles(TaskStatus.cancelled), isEmpty);

    final id = {for (final t in all) t.title: t.id};

    // Into another column, between two cards of the same project: after the
    // card above it.
    final toProgress = placementFor(
      cols,
      id['C']!,
      columnIdOf(TaskStatus.inProgress),
      1,
    )!;
    expect(toProgress.status, TaskStatus.inProgress);
    expect(toProgress.afterId, id['Working']);

    // At the top of a column: before the first card of its project.
    final top = placementFor(
      cols,
      id['C']!,
      columnIdOf(TaskStatus.inProgress),
      0,
    )!;
    expect(top.afterId, isNull);
    expect(top.beforeId, id['Working']);

    // A column with nothing of its project: status only.
    final alone = placementFor(
      cols,
      id['B']!,
      columnIdOf(TaskStatus.inProgress),
      1,
    )!;
    expect(alone.status, TaskStatus.inProgress);
    expect(alone.afterId, isNull);
    expect(alone.beforeId, isNull);

    // Within a column: B is project-less, so only its own list counts and
    // there is no neighbour to place against.
    expect(
      placementFor(cols, id['B']!, columnIdOf(TaskStatus.notStarted), 0),
      isNull,
    );
    // D above A (index is before removal): before A.
    final within = placementFor(
      cols,
      id['D']!,
      columnIdOf(TaskStatus.notStarted),
      0,
    )!;
    expect(within.status, TaskStatus.notStarted);
    expect(within.beforeId, id['A']);
    // Dropping a card on itself or right below itself changes nothing.
    expect(
      placementFor(cols, id['A']!, columnIdOf(TaskStatus.notStarted), 0),
      isNull,
    );
    expect(
      placementFor(cols, id['A']!, columnIdOf(TaskStatus.notStarted), 1),
      isNull,
    );
    // Below the last card of its own column.
    final end = placementFor(
      cols,
      id['A']!,
      columnIdOf(TaskStatus.notStarted),
      4,
    )!;
    expect(end.afterId, id['D']);

    // A closed column has no manual order: status only; same column no-op.
    final done = placementFor(
      cols,
      id['A']!,
      columnIdOf(TaskStatus.completed),
      0,
    )!;
    expect(done.status, TaskStatus.completed);
    expect(done.afterId, isNull);
    expect(done.beforeId, isNull);
    expect(
      placementFor(cols, id['Old']!, columnIdOf(TaskStatus.completed), 0),
      isNull,
    );

    // An unknown card is ignored.
    expect(
      placementFor(cols, 'nope', columnIdOf(TaskStatus.completed), 0),
      isNull,
    );
    await app.dispose();
  });
}
