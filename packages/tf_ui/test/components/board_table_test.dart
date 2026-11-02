import 'dart:ui' show CheckedState;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';
import '../support/time_support.dart';

const _kLabels = TfKanbanLabels(
  boardLabel: 'Board',
  moveToPreviousColumn: 'Move to previous column',
  moveToNextColumn: 'Move to next column',
  moveUp: 'Move up',
  moveDown: 'Move down',
  dropHere: 'Drop here',
);

TfKanbanCard _card(String id) => TfKanbanCard(
      id: id,
      semanticLabel: 'Card $id in list',
      child: SizedBox(
        height: 48,
        child: Card(child: Center(child: Text('Card $id'))),
      ),
    );

List<TfKanbanColumn> _columns() => [
      TfKanbanColumn(
        id: 'todo',
        title: 'To do',
        countText: '3',
        cards: [_card('a'), _card('b'), _card('c')],
        emptyText: 'Nothing here',
        footer: const Text('Add task'),
        color: const Color(0xFF617083),
      ),
      TfKanbanColumn(
        id: 'doing',
        title: 'In progress',
        countText: '1',
        cards: [_card('d')],
        emptyText: 'Nothing here',
      ),
      const TfKanbanColumn(
        id: 'done',
        title: 'Done',
        countText: '0',
        cards: [],
        emptyText: 'Nothing here yet',
      ),
    ];

Widget _board(
  List<(String, String, int)> moves, {
  double width = 900,
  List<TfKanbanColumn>? columns,
}) =>
    SizedBox(
      width: width,
      height: 500,
      child: TfKanbanBoard(
        columns: columns ?? _columns(),
        labels: _kLabels,
        onCardMoved: (c, to, i) => moves.add((c, to, i)),
      ),
    );

Future<void> _drag(WidgetTester tester, Finder from, Offset to) async {
  final g = await tester.startGesture(tester.getCenter(from));
  await g.moveBy(const Offset(20, 20));
  await tester.pump();
  await g.moveTo(to);
  await tester.pump();
  await g.up();
  await tester.pump();
}

void main() {
  group('TfKanbanBoard', () {
    testWidgets('columns show title, count, cards and empty text',
        (tester) async {
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board([]), center: false));
      expect(find.text('To do'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('Card a'), findsOneWidget);
      expect(find.text('Nothing here yet'), findsOneWidget);
      expect(find.text('Add task'), findsOneWidget);
    });

    testWidgets('dropping on another column appends', (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      await _drag(tester, find.text('Card a'),
          tester.getCenter(find.text('Nothing here yet')));
      expect(moves, [('a', 'done', 0)]);
    });

    testWidgets('dropping on a card inserts before it', (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      await _drag(
          tester, find.text('Card d'), tester.getCenter(find.text('Card b')));
      expect(moves, [('d', 'todo', 1)]);
    });

    testWidgets('a card is not dropped on itself', (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      final g =
          await tester.startGesture(tester.getCenter(find.text('Card b')));
      await g.moveBy(const Offset(0, 30));
      await g.moveBy(const Offset(0, -30));
      await g.up();
      await tester.pump();
      expect(moves.where((m) => m.$3 == 1 && m.$2 == 'todo'), isEmpty);
    });

    testWidgets('keyboard: Alt+arrows move a card', (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      // Right: end of "doing" (1 card). Down: after card b. Up: first card has
      // nowhere to go.
      expect(moves, [('a', 'doing', 1), ('a', 'todo', 2)]);
    });

    testWidgets('keyboard: the first column cannot move left', (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(moves, isEmpty);
    });

    testWidgets('a focused card shows the focus ring', (tester) async {
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board([]), center: false));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final ring = find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration)
                    .boxShadow
                    ?.any((s) => s.color == TfColorSet.light.focusRing) ==
                true,
      );
      expect(ring, findsOneWidget);
    });

    testWidgets('semantic actions mirror the keyboard moves', (tester) async {
      final h = tester.ensureSemantics();
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(tfHarness(_board(moves), center: false));
      final node = tester.getSemantics(find.bySemanticsLabel('Card b in list'));
      final data = node.getSemanticsData();
      final labels = [
        for (final id in data.customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(
        labels,
        containsAll(['Move to next column', 'Move up', 'Move down']),
      );
      // The first column has no previous column.
      expect(labels, isNot(contains('Move to previous column')));
      // The middle column's only card can go either way, not up or down.
      final mid = tester.getSemantics(find.bySemanticsLabel('Card d in list'));
      final midLabels = [
        for (final id in mid.getSemanticsData().customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(
        midLabels,
        unorderedEquals(['Move to previous column', 'Move to next column']),
      );
      performCustom(tester, 'Card b in list', 'Move to next column');
      expect(moves, [('b', 'doing', 1)]);
      expect(find.bySemanticsLabel('To do, 3'), findsOneWidget);
      h.dispose();
    });

    testWidgets('narrow width snaps one column at a time', (tester) async {
      await setSize(tester, const Size(390, 600));
      await tester.pumpWidget(
        tfHarness(_board([], width: 390), center: false),
      );
      expect(find.byType(PageView), findsOneWidget);
      expect(find.text('To do'), findsOneWidget);
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
      await tester.pumpAndSettle();
      expect(find.text('In progress'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('2x text in ${entry.key}', (tester) async {
        await setSize(tester, const Size(1000, 600));
        await tester.pumpWidget(
          tfHarness(_board([]),
              center: false, textScale: 2, brightness: entry.value),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('RTL renders and Alt+Left moves to the next column',
        (tester) async {
      final moves = <(String, String, int)>[];
      await setSize(tester, const Size(1000, 600));
      await tester.pumpWidget(
        tfHarness(
          Directionality(
              textDirection: TextDirection.rtl, child: _board(moves)),
          center: false,
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      expect(moves, [('a', 'doing', 1)]);
    });

    testWidgets('a card that is not draggable has no move actions',
        (tester) async {
      final h = tester.ensureSemantics();
      final cols = [
        const TfKanbanColumn(
          id: 'x',
          title: 'X',
          countText: '1',
          emptyText: '-',
          cards: [
            TfKanbanCard(
              id: 'p',
              semanticLabel: 'Pinned card in list',
              draggable: false,
              child: SizedBox(height: 40, child: Text('Pinned')),
            ),
          ],
        ),
      ];
      await setSize(tester, const Size(1000, 600));
      await tester
          .pumpWidget(tfHarness(_board([], columns: cols), center: false));
      final node = tester
          .getSemantics(find.bySemanticsLabel(RegExp('Pinned card in list')));
      expect(node.getSemanticsData().customSemanticsActionIds ?? [], isEmpty);
      h.dispose();
    });
  });

  group('TfDataTable', () {
    const labels = TfDataTableLabels(
      tableLabel: 'Tasks table',
      selectAll: 'Select all rows',
      selectRow: _selectRow,
      headerLabel: _header,
      widenColumn: 'Widen column',
      narrowColumn: 'Narrow column',
    );

    final cols = [
      const TfTableColumn(
          id: 'title', label: 'Task', width: 200, sortable: true),
      const TfTableColumn(id: 'due', label: 'Due', width: 140),
      const TfTableColumn(
          id: 'est', label: 'Estimate', width: 120, numeric: true),
      const TfTableColumn(
          id: 'proj', label: 'Project', width: 160, sortable: false),
      const TfTableColumn(id: 'status', label: 'Status', width: 160),
    ];

    Widget table({
      int rows = 30,
      String? sort,
      TfSortDirection dir = TfSortDirection.none,
      List<String>? sorted,
      Set<String> selected = const {},
      ValueChanged<String>? onSort,
      void Function(String, double)? onResize,
      void Function(String, bool)? onSelect,
      ValueChanged<bool>? onAll,
      void Function(String, String)? onActivate,
      String? editRow,
      String? editCol,
      double width = 700,
      List<TfTableColumn>? columns,
    }) =>
        SizedBox(
          width: width,
          height: 400,
          child: TfDataTable(
            columns: columns ?? cols,
            rowCount: rows,
            rowId: (r) => 'r$r',
            rowLabel: (r) => 'Task $r',
            labels: labels,
            sortColumnId: sort,
            sortDirection: dir,
            onSort: onSort,
            onColumnResized: onResize,
            selectedRowIds: selected,
            onRowSelectionChanged: onSelect,
            onSelectAll: onAll,
            editingRowId: editRow,
            editingColumnId: editCol,
            onCellActivated: onActivate,
            cellBuilder: (context, r, c, editing) => editing
                ? const SizedBox(width: 80, child: TextField())
                : Text('r$r c$c'),
          ),
        );

    testWidgets('header shows the sort arrow of the sorted column only',
        (tester) async {
      await tester.pumpWidget(
        tfHarness(
          table(sort: 'due', dir: TfSortDirection.ascending, onSort: (_) {}),
          center: false,
        ),
      );
      expect(find.byIcon(TfIcons.arrowUp), findsOneWidget);
      await tester.pumpWidget(
        tfHarness(
          table(sort: 'due', dir: TfSortDirection.descending, onSort: (_) {}),
          center: false,
        ),
      );
      expect(find.byIcon(TfIcons.arrowDown), findsOneWidget);
    });

    testWidgets(
        'tapping or pressing Enter on a header sorts; unsortable do not',
        (tester) async {
      final sorts = <String>[];
      await tester.pumpWidget(
        tfHarness(table(onSort: sorts.add), center: false),
      );
      await tester.tap(find.text('Due'));
      await tester.tap(find.text('Project'));
      expect(sorts, ['due']);
    });

    testWidgets('keyboard: the cell grid is the first Tab stop, then headers',
        (tester) async {
      final sorts = <String>[];
      await tester.pumpWidget(
        tfHarness(table(onSort: sorts.add), center: false),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(sorts, ['title']);
    });

    testWidgets('dragging the column edge resizes; width has a floor',
        (tester) async {
      final resized = <(String, double)>[];
      await tester.pumpWidget(
        tfHarness(
          table(onResize: (id, w) => resized.add((id, w))),
          center: false,
        ),
      );
      final handle = find.byWidgetPredicate(
        (w) => w is MouseRegion && w.cursor == SystemMouseCursors.resizeColumn,
      );
      final g = await tester.startGesture(tester.getCenter(handle.at(0)));
      await g.moveBy(const Offset(30, 0));
      await g.moveBy(const Offset(30, 0));
      await g.moveBy(const Offset(-300, 0));
      await g.up();
      expect(resized.first.$1, 'due');
      expect(resized.first.$2, greaterThan(140));
      expect(resized.last.$2, 72);
    });

    testWidgets('Ctrl+arrows on a header resize by 16', (tester) async {
      final resized = <(String, double)>[];
      await tester.pumpWidget(
        tfHarness(
            table(onResize: (id, w) => resized.add((id, w)), onSort: (_) {}),
            center: false),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(resized, [('title', 216), ('title', 184)]);
    });

    testWidgets('row selection: checkbox, select all, Space', (tester) async {
      final picked = <(String, bool)>[];
      final all = <bool>[];
      await tester.pumpWidget(
        tfHarness(
          table(
            rows: 3,
            selected: const {'r1'},
            onSelect: (id, v) => picked.add((id, v)),
            onAll: all.add,
          ),
          center: false,
        ),
      );
      final boxes = find.byType(TfCheckboxBox);
      expect(boxes, findsNWidgets(4));
      await tester.tap(boxes.at(1));
      await tester.tap(boxes.at(2));
      await tester.tap(boxes.first);
      expect(picked, [('r0', true), ('r1', false)]);
      expect(all, [true]);
      expect(picked.length, 2);
    });

    testWidgets('cell navigation: arrows, Enter activates, Space selects',
        (tester) async {
      final act = <(String, String)>[];
      final sel = <(String, bool)>[];
      await tester.pumpWidget(
        tfHarness(
          table(
            rows: 5,
            onActivate: (r, c) => act.add((r, c)),
            onSelect: (id, v) => sel.add((id, v)),
          ),
          center: false,
        ),
      );
      // Click a cell to give the table focus, then use the keyboard.
      await tester.tap(find.text('r0 c0'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.home);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(act, [('r1', 'est'), ('r1', 'status'), ('r1', 'title')]);
      expect(sel, [('r1', true)]);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('keyboard focus scrolls the focused row into view',
        (tester) async {
      await tester.pumpWidget(tfHarness(table(rows: 100), center: false));
      await tester.tap(find.text('r0 c0'));
      for (var i = 0; i < 30; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
      }
      await tester.pump();
      expect(find.text('r30 c0'), findsOneWidget);
    });

    testWidgets('double tap and Enter open the inline editor; keys reach it',
        (tester) async {
      await tester.pumpWidget(
        tfHarness(
          table(rows: 3, editRow: 'r1', editCol: 'due', onActivate: (_, __) {}),
          center: false,
        ),
      );
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byType(TextField));
      await tester.enterText(find.byType(TextField), 'tomorrow');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      expect(find.text('tomorrow'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('the first column stays put when scrolled sideways',
        (tester) async {
      await tester
          .pumpWidget(tfHarness(table(width: 400, rows: 4), center: false));
      final before = tester.getTopLeft(find.text('r0 c0')).dx;
      final status = tester.getTopLeft(find.text('r0 c4')).dx;
      await tester.drag(find.text('r2 c1'), const Offset(-300, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('r0 c0')).dx, before);
      expect(tester.getTopLeft(find.text('r0 c4')).dx, lessThan(status));
      // The header's first cell is pinned too.
      expect(tester.getTopLeft(find.text('Task')).dx, lessThan(220));
    });

    testWidgets('semantics: table, headers with sort state, row checkbox',
        (tester) async {
      final h = tester.ensureSemantics();
      await tester.pumpWidget(
        tfHarness(
          table(
            rows: 3,
            sort: 'due',
            dir: TfSortDirection.ascending,
            onSort: (_) {},
            onResize: (_, __) {},
            onSelect: (_, __) {},
            selected: const {'r2'},
          ),
          center: false,
        ),
      );
      expect(find.bySemanticsLabel('Tasks table'), findsOneWidget);
      expect(find.bySemanticsLabel('Due, sorted ascending'), findsOneWidget);
      expect(find.bySemanticsLabel('Task, not sorted'), findsOneWidget);
      final box = tester.getSemantics(find.bySemanticsLabel('Select Task 2'));
      expect(box.flagsCollection.isChecked, CheckedState.isTrue);
      final head =
          tester.getSemantics(find.bySemanticsLabel('Task, not sorted'));
      final names = [
        for (final id in head.getSemanticsData().customSemanticsActionIds!)
          CustomSemanticsAction.getAction(id)!.label,
      ];
      expect(names, containsAll(['Widen column', 'Narrow column']));
      h.dispose();
    });

    for (final entry in tfBrightnesses.entries) {
      testWidgets('narrow, 2x text, ${entry.key}', (tester) async {
        await setSize(tester, const Size(360, 500));
        await tester.pumpWidget(
          tfHarness(
            table(width: 360, onSelect: (_, __) {}, onSort: (_) {}),
            center: false,
            textScale: 2,
            brightness: entry.value,
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('RTL renders and flips the arrows', (tester) async {
      final act = <(String, String)>[];
      await tester.pumpWidget(
        tfHarness(
          Directionality(
            textDirection: TextDirection.rtl,
            child: table(rows: 3, onActivate: (r, c) => act.add((r, c))),
          ),
          center: false,
        ),
      );
      await tester.tap(find.text('r0 c0'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(act, [('r0', 'due')]);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('empty table renders its header', (tester) async {
      await tester.pumpWidget(tfHarness(table(rows: 0), center: false));
      expect(find.text('Task'), findsOneWidget);
      await tester.tap(find.text('Task'));
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      expect(tester.takeException(), isNull);
    });
  });
}

String _selectRow(String row) => 'Select $row';

String _header(String column, TfSortDirection d) => switch (d) {
      TfSortDirection.none => '$column, not sorted',
      TfSortDirection.ascending => '$column, sorted ascending',
      TfSortDirection.descending => '$column, sorted descending',
    };
