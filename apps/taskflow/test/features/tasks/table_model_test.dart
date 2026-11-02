/// The table's pure model (P3-T10): header sort cycle, stored sort and widths
/// (damaged values never break it), and how rows sort.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/src/features/tasks/table/table_model.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';
import 'package:tf_ui/tf_ui.dart' show TfSortDirection;

import '../../support/pump_app.dart';

void main() {
  group('header sort', () {
    test('a new column sorts ascending, again descending, again none', () {
      var s = TableSort.none;
      s = s.after(TableColumn.due);
      expect(s, const TableSort(TableColumn.due, TfSortDirection.ascending));
      s = s.after(TableColumn.due);
      expect(s, const TableSort(TableColumn.due, TfSortDirection.descending));
      s = s.after(TableColumn.due);
      expect(s.isNone, isTrue);
      // Another column starts again at ascending.
      s = const TableSort(TableColumn.due, TfSortDirection.descending)
          .after(TableColumn.title);
      expect(s, const TableSort(TableColumn.title, TfSortDirection.ascending));
    });

    test('encodes and decodes; anything unknown is none', () {
      for (final s in const [
        TableSort(TableColumn.status, TfSortDirection.descending),
        TableSort(TableColumn.estimate, TfSortDirection.ascending),
      ]) {
        expect(TableSort.decode(s.encode()), s);
      }
      expect(TableSort.none.encode(), '');
      for (final bad in [
        null,
        '',
        'due',
        'due:sideways',
        'nope:ascending',
        'tags:ascending', // not sortable
        'due:none',
        'a:b:c',
      ]) {
        expect(TableSort.decode(bad).isNone, isTrue, reason: '$bad');
      }
    });
  });

  group('column widths', () {
    test('defaults, clamping and the stored value', () {
      expect(tableWidthOf(TableColumn.title, const {}), 280);
      expect(tableWidthOf(TableColumn.title, const {'title': 10}), 160);
      expect(tableWidthOf(TableColumn.title, const {'title': 5000}),
          tableMaxColumnWidth);
      expect(tableWidthOf(TableColumn.due, const {'due': 200}), 200);
    });

    test('round trip, and a damaged value is dropped, not thrown', () {
      final stored = encodeWidths({'title': 321.456, 'due': 150});
      final back = decodeWidths(stored);
      expect(back['title'], 321.5);
      expect(back['due'], 150);
      expect(decodeWidths(null), isEmpty);
      expect(decodeWidths(''), isEmpty);
      expect(decodeWidths('not json'), isEmpty);
      expect(decodeWidths('[1,2]'), isEmpty);
      expect(
        decodeWidths('{"title":"wide","nope":100,"due":1e999,"status":10}'),
        {'status': TableColumn.status.minWidth},
      );
    });
  });

  testWidgets('rows sort by each column, missing values last', (tester) async {
    final app = await pumpApp(
      tester,
      home: const SizedBox(),
      seed: (s) async {
        final alpha = await s.project('Alpha');
        final beta = await s.project('Beta');
        await s.task('banana',
            project: beta,
            dueInDays: 3,
            priority: Priority.low,
            estimateMinutes: 90,
            position: 1);
        await s.task('Apple',
            project: alpha,
            dueInDays: 1,
            priority: Priority.high,
            status: TaskStatus.inProgress,
            position: 2);
        await s.task('cherry',
            dueInDays: null,
            priority: Priority.medium,
            estimateMinutes: 30,
            position: 3);
      },
    );
    final all = <TaskRow>[
      ...await app.write(() => app.tasks.listForProject(null)),
      for (final p in await app.write(() => app.projects.watchAll().first))
        ...await app.write(() => app.tasks.listForProject(p.id)),
    ]..sort((a, b) => a.position.compareTo(b.position));
    final names = {
      for (final p in await app.write(() => app.projects.watchAll().first))
        p.id: p.name,
    };

    List<String> order(TableColumn c, TfSortDirection d) => sortTableRows(
          all,
          TableSort(c, d),
          projectNames: names,
        ).map((t) => t.title).toList();

    // Folding is case-insensitive: Apple, banana, cherry.
    expect(order(TableColumn.title, TfSortDirection.ascending),
        ['Apple', 'banana', 'cherry']);
    expect(order(TableColumn.title, TfSortDirection.descending),
        ['cherry', 'banana', 'Apple']);
    // No project last, either way.
    expect(order(TableColumn.project, TfSortDirection.ascending),
        ['Apple', 'banana', 'cherry']);
    expect(order(TableColumn.project, TfSortDirection.descending),
        ['banana', 'Apple', 'cherry']);
    // Priority: most urgent first when ascending.
    expect(order(TableColumn.priority, TfSortDirection.ascending),
        ['Apple', 'cherry', 'banana']);
    // No due date last in both directions.
    expect(order(TableColumn.due, TfSortDirection.ascending),
        ['Apple', 'banana', 'cherry']);
    expect(order(TableColumn.due, TfSortDirection.descending),
        ['banana', 'Apple', 'cherry']);
    // No estimate last in both directions.
    expect(order(TableColumn.estimate, TfSortDirection.ascending),
        ['cherry', 'banana', 'Apple']);
    expect(order(TableColumn.estimate, TfSortDirection.descending),
        ['banana', 'cherry', 'Apple']);
    // Status follows the board's column order.
    expect(
        order(TableColumn.status, TfSortDirection.descending).first, 'Apple');
    // None keeps the list's order; equal keys keep it too (stable).
    expect(
      sortTableRows(all, TableSort.none, projectNames: names)
          .map((t) => t.title),
      ['banana', 'Apple', 'cherry'],
    );
    expect(
      sortTableRows(
        all,
        const TableSort(TableColumn.tags, TfSortDirection.ascending),
        projectNames: names,
      ).map((t) => t.title),
      ['banana', 'Apple', 'cherry'],
    );
    await app.dispose();
  });
}
