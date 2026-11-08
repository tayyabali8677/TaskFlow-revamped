import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

final _labels = TfCanvasLabels(
  canvasLabel: 'Whiteboard',
  zoomIn: 'Zoom in',
  zoomOut: 'Zoom out',
  zoomFit: 'Fit to content',
  previousItem: 'Previous item',
  nextItem: 'Next item',
  zoomPercent: (p) => '$p%',
  minimap: 'Overview map',
  moveLeft: 'Move left',
  moveRight: 'Move right',
  moveUp: 'Move up',
  moveDown: 'Move down',
  grow: 'Make bigger',
  shrink: 'Make smaller',
  openItem: 'Open',
  deleteItem: 'Delete',
  loading: 'Loading the board',
  emptyTitle: 'Nothing on the board',
  emptyMessage: 'Add a note to start.',
  errorTitle: 'The board did not load',
  errorMessage: 'Try again.',
  retry: 'Try again',
);

Widget _face(String text) => ColoredBox(
      color: const Color(0xFFE0E7FF),
      child: Text(text, maxLines: 1, overflow: TextOverflow.clip),
    );

TfCanvasItem _item(
  String id,
  Rect rect, {
  bool movable = true,
  bool resizable = true,
}) =>
    TfCanvasItem(
      id: id,
      rect: rect,
      child: _face(id),
      semanticLabel: 'Note $id',
      movable: movable,
      resizable: resizable,
    );

List<TfCanvasItem> _three() => [
      _item('a', const Rect.fromLTWH(20, 40, 100, 60)),
      _item('b', const Rect.fromLTWH(20, 200, 100, 60)),
      _item('c', const Rect.fromLTWH(160, 40, 80, 60)),
    ];

/// Holds the items like a screen would and records what the canvas reports.
final class _Host extends StatefulWidget {
  const _Host({
    required this.controller,
    this.initial,
    this.snapper = TfCanvasSnapper.none,
    this.status = TfCanvasStatus.ready,
    this.showMinimap = false,
    this.onActivated,
    this.deleted,
    super.key,
  });

  final TfCanvasController controller;
  final List<TfCanvasItem>? initial;
  final TfCanvasSnapper snapper;
  final TfCanvasStatus status;
  final bool showMinimap;
  final void Function(String id)? onActivated;
  final List<Set<String>>? deleted;

  @override
  State<_Host> createState() => _HostState();
}

final class _HostState extends State<_Host> {
  late List<TfCanvasItem> items = widget.initial ?? _three();
  final List<Map<String, Rect>> moves = [];
  final List<(String, Rect)> resizes = [];
  int retries = 0;

  void _apply(String id, Rect r) {
    items = [
      for (final i in items)
        if (i.id == id)
          TfCanvasItem(
            id: i.id,
            rect: r,
            child: i.child,
            semanticLabel: i.semanticLabel,
            movable: i.movable,
            resizable: i.resizable,
          )
        else
          i,
    ];
  }

  @override
  Widget build(BuildContext context) => TfCanvasViewport(
        items: items,
        controller: widget.controller,
        labels: _labels,
        summary: '${items.length} notes',
        snapper: widget.snapper,
        status: widget.status,
        showMinimap: widget.showMinimap,
        onRetry: () => retries++,
        onItemsMoved: (m) => setState(() {
          moves.add(m);
          m.forEach(_apply);
        }),
        onItemResized: (id, r) => setState(() {
          resizes.add((id, r));
          _apply(id, r);
        }),
        onItemActivated: widget.onActivated,
        onDeleteRequested: (ids) {
          widget.deleted?.add(ids);
          setState(() => items = [
                for (final i in items)
                  if (!ids.contains(i.id)) i,
              ]);
        },
      );
}

Future<_HostState> _pump(
  WidgetTester tester,
  TfCanvasController controller, {
  Key? key,
  TargetPlatform platform = TargetPlatform.windows,
  double textScale = 1,
  List<TfCanvasItem>? items,
  TfCanvasSnapper snapper = TfCanvasSnapper.none,
  TfCanvasStatus status = TfCanvasStatus.ready,
  bool minimap = false,
  void Function(String id)? onActivated,
  List<Set<String>>? deleted,
}) async {
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    tfHarness(
      _Host(
        key: key ?? const ValueKey('host'),
        controller: controller,
        initial: items,
        snapper: snapper,
        status: status,
        showMinimap: minimap,
        onActivated: onActivated,
        deleted: deleted,
      ),
      center: false,
      platform: platform,
      textScale: textScale,
    ),
  );
  await tester.pump();
  return tester.state<_HostState>(find.byType(_Host));
}

Finder _itemFinder(String id) => find.byKey(ValueKey('tf-canvas-item-$id'));

Future<void> _focusCanvas(WidgetTester tester) async {
  // A tap on empty canvas focuses it without selecting anything.
  await tester.tapAt(const Offset(200, 560));
  await tester.pump();
}

Future<void> _key(
  WidgetTester tester,
  LogicalKeyboardKey key, {
  bool alt = false,
  bool shift = false,
  bool ctrl = false,
}) async {
  if (alt) await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
  if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  if (ctrl) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(key);
  if (ctrl) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  if (alt) await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
  await tester.pump();
}

void main() {
  late TfCanvasController controller;
  setUp(() => controller = TfCanvasController());
  tearDown(() => controller.dispose());

  group('rendering', () {
    testWidgets('shows items and announces a summary', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, controller);
      expect(_itemFinder('a'), findsOneWidget);
      expect(_itemFinder('b'), findsOneWidget);
      expect(find.bySemanticsLabel('Note a'), findsOneWidget);
      final node = tester.getSemantics(find.bySemanticsLabel('Whiteboard'));
      expect(node.value, '3 notes');
      handle.dispose();
    });

    testWidgets('builds only the items on screen (5,000 items)',
        (tester) async {
      final many = [
        for (var i = 0; i < 5000; i++)
          _item(
            'n$i',
            Rect.fromLTWH((i % 100) * 150.0, (i ~/ 100) * 90.0, 120, 60),
          ),
      ];
      await _pump(tester, controller, items: many);
      final built = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('tf-canvas-item-'),
      );
      expect(built.evaluate().length, lessThan(60));
      expect(built.evaluate().length, greaterThan(0));

      // Panning far away builds a different handful, not all.
      controller.transform =
          const TfCanvasTransform(offset: Offset(-9000, -3000));
      await tester.pump();
      expect(built.evaluate().length, lessThan(60));
      expect(find.byKey(const ValueKey('tf-canvas-item-n0')), findsNothing);
    });

    testWidgets('empty, loading and error states', (tester) async {
      await _pump(tester, controller, items: const []);
      expect(find.text('Nothing on the board'), findsOneWidget);
      expect(find.text('Add a note to start.'), findsOneWidget);

      await _pump(
        tester,
        controller,
        key: const ValueKey('loading'),
        status: TfCanvasStatus.loading,
      );
      expect(find.bySemanticsLabel('Loading the board'), findsOneWidget);

      final host = await _pump(
        tester,
        controller,
        key: const ValueKey('error'),
        status: TfCanvasStatus.error,
      );
      expect(find.text('The board did not load'), findsOneWidget);
      await tester.tap(find.text('Try again').last);
      await tester.pump();
      expect(host.retries, 1);
    });
  });

  group('pointer', () {
    testWidgets('dragging empty canvas pans the view', (tester) async {
      await _pump(tester, controller);
      await tester.dragFrom(const Offset(200, 500), const Offset(-60, -40));
      await tester.pump();
      expect(controller.transform.offset, const Offset(-60, -40));
      expect(controller.transform.scale, 1);
    });

    testWidgets('the wheel pans and ctrl plus wheel zooms at the pointer',
        (tester) async {
      await _pump(tester, controller);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(const Offset(200, 300)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, 50)));
      await tester.pump();
      expect(controller.transform.offset, const Offset(0, -50));

      controller.transform = TfCanvasTransform.identity;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      final before = controller.transform.toScene(const Offset(200, 300));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -150)));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
      expect(controller.transform.scale, greaterThan(1));
      final after = controller.transform.toScene(const Offset(200, 300));
      expect(after.dx, closeTo(before.dx, 1e-6));
      expect(after.dy, closeTo(before.dy, 1e-6));
    });

    testWidgets('a pinch zooms', (tester) async {
      await _pump(tester, controller);
      final a = await tester.startGesture(const Offset(150, 400));
      final b = await tester.startGesture(const Offset(210, 400));
      await tester.pump();
      await a.moveTo(const Offset(100, 400));
      await b.moveTo(const Offset(260, 400));
      await tester.pump();
      await a.up();
      await b.up();
      await tester.pump();
      expect(controller.transform.scale, greaterThan(1.3));
    });

    testWidgets('tap selects, shift tap adds, tap on empty clears',
        (tester) async {
      await _pump(tester, controller);
      await tester.tapAt(const Offset(60, 70)); // a
      await tester.pump();
      expect(controller.selection, {'a'});
      expect(controller.focusedId, 'a');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.tapAt(const Offset(190, 70)); // c
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(controller.selection, {'a', 'c'});

      await tester.tapAt(const Offset(60, 70)); // a only
      await tester.pump(const Duration(milliseconds: 500));
      expect(controller.selection, {'a'});

      await tester.tapAt(const Offset(200, 560));
      await tester.pump();
      expect(controller.selection, isEmpty);
    });

    testWidgets('double tap activates the item', (tester) async {
      final activated = <String>[];
      await _pump(tester, controller, onActivated: activated.add);
      await tester.tapAt(const Offset(60, 70));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(60, 70));
      await tester.pump();
      expect(activated, ['a']);
    });

    testWidgets('dragging an item moves it and reports the new rectangle',
        (tester) async {
      final host = await _pump(tester, controller);
      await tester.dragFrom(const Offset(60, 70), const Offset(50, 30));
      await tester.pump();
      expect(host.moves, hasLength(1));
      expect(host.moves.single['a'], const Rect.fromLTWH(70, 70, 100, 60));
      expect(controller.selection, {'a'});
      expect(controller.transform, TfCanvasTransform.identity,
          reason: 'moving an item does not pan');
    });

    testWidgets('a drag moves the whole selection', (tester) async {
      final host = await _pump(tester, controller);
      controller.select({'a', 'c'}, focus: 'a');
      await tester.pump();
      await tester.dragFrom(const Offset(190, 70), const Offset(0, 100));
      await tester.pump();
      expect(host.moves.single.keys.toSet(), {'a', 'c'});
      expect(host.moves.single['c'], const Rect.fromLTWH(160, 140, 80, 60));
      expect(host.moves.single['a'], const Rect.fromLTWH(20, 140, 100, 60));
    });

    testWidgets('a move snaps to a neighbour edge', (tester) async {
      final host = await _pump(
        tester,
        controller,
        snapper: const TfCanvasSnapper(guideThreshold: 8),
      );
      // b's left edge is x=20, drag it so that it lands near c's left, 160.
      await tester.dragFrom(const Offset(60, 230), const Offset(137, 0));
      await tester.pump();
      expect(host.moves.single['b']!.left, 160);
    });

    testWidgets('a locked item is not moved; the drag pans instead',
        (tester) async {
      final host = await _pump(
        tester,
        controller,
        items: [
          _item('a', const Rect.fromLTWH(20, 40, 100, 60), movable: false)
        ],
      );
      await tester.dragFrom(const Offset(60, 70), const Offset(30, 0));
      await tester.pump();
      expect(host.moves, isEmpty);
      expect(controller.transform.offset.dx, 30);
    });

    testWidgets('dragging a handle of the selected item resizes it',
        (tester) async {
      final host = await _pump(tester, controller);
      await tester.tapAt(const Offset(60, 70));
      await tester.pump(const Duration(milliseconds: 500));
      // Bottom-right corner of a is (120, 100).
      await tester.dragFrom(const Offset(120, 100), const Offset(30, 20));
      await tester.pump();
      expect(host.resizes, hasLength(1));
      expect(host.resizes.single.$1, 'a');
      expect(host.resizes.single.$2, const Rect.fromLTRB(20, 40, 150, 120));
      expect(host.moves, isEmpty);
    });

    testWidgets('a resize stops at the minimum size', (tester) async {
      final host = await _pump(tester, controller);
      await tester.tapAt(const Offset(60, 70));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.dragFrom(const Offset(120, 100), const Offset(-300, -300));
      await tester.pump();
      final r = host.resizes.single.$2;
      expect(r.width, 24);
      expect(r.height, 24);
      expect(r.topLeft, const Offset(20, 40));
    });

    testWidgets('shift-drag on empty canvas selects with a rectangle',
        (tester) async {
      await _pump(tester, controller);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.dragFrom(const Offset(10, 20), const Offset(240, 100));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pump();
      expect(controller.selection, {'a', 'c'});
    });

    testWidgets('moving works at another zoom and offset', (tester) async {
      final host = await _pump(tester, controller);
      controller.transform =
          const TfCanvasTransform(scale: 2, offset: Offset(10, 10));
      await tester.pump();
      // a is now at (50, 90, 200, 120) on screen.
      await tester.dragFrom(const Offset(100, 120), const Offset(40, 0));
      await tester.pump();
      // 40 screen pixels at 2x is 20 scene units.
      expect(host.moves.single['a'], const Rect.fromLTWH(40, 40, 100, 60));
    });
  });

  group('keyboard', () {
    testWidgets('arrows move focus between items and select the target',
        (tester) async {
      await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      // Nothing focused yet: the first in reading order.
      expect(controller.focusedId, 'a');
      expect(controller.selection, {'a'});
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(controller.focusedId, 'c');
      await _key(tester, LogicalKeyboardKey.arrowLeft);
      expect(controller.focusedId, 'a');
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.focusedId, 'b');
      // Nothing below b: focus stays.
      await _key(tester, LogicalKeyboardKey.arrowDown);
      expect(controller.focusedId, 'b');
    });

    testWidgets('shift plus an arrow extends the selection, space toggles',
        (tester) async {
      await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight); // a
      await _key(tester, LogicalKeyboardKey.arrowRight, shift: true); // + c
      expect(controller.selection, {'a', 'c'});
      await _key(tester, LogicalKeyboardKey.space); // toggles c off
      expect(controller.selection, {'a'});
    });

    testWidgets('alt plus arrows nudge the selection, alt shift resizes',
        (tester) async {
      final host = await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight); // a
      await _key(tester, LogicalKeyboardKey.arrowRight, alt: true);
      expect(host.moves.last['a'], const Rect.fromLTWH(28, 40, 100, 60));
      await _key(tester, LogicalKeyboardKey.arrowDown, alt: true, shift: true);
      expect(host.resizes.last.$1, 'a');
      // Four steps of 8 on the bottom edge.
      expect(host.resizes.last.$2, const Rect.fromLTRB(28, 40, 128, 132));
    });

    testWidgets('enter activates, delete requests deletion, escape clears',
        (tester) async {
      final activated = <String>[];
      final deleted = <Set<String>>[];
      await _pump(
        tester,
        controller,
        onActivated: activated.add,
        deleted: deleted,
      );
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      await _key(tester, LogicalKeyboardKey.enter);
      expect(activated, ['a']);

      await _key(tester, LogicalKeyboardKey.delete);
      expect(deleted, [
        {'a'}
      ]);
      await tester.pump();
      expect(_itemFinder('a'), findsNothing);
      expect(controller.selection, isEmpty,
          reason: 'a deleted item is not left selected');

      controller.select({'b'}, focus: 'b');
      await tester.pump();
      await _key(tester, LogicalKeyboardKey.escape);
      expect(controller.selection, isEmpty);
    });

    testWidgets('ctrl plus A selects all', (tester) async {
      await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.keyA, ctrl: true);
      expect(controller.selection, {'a', 'b', 'c'});
    });

    testWidgets('plus, minus and 0 zoom and fit; ctrl arrows pan',
        (tester) async {
      await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.equal);
      expect(controller.transform.scale, closeTo(1.25, 1e-9));
      await _key(tester, LogicalKeyboardKey.minus);
      expect(controller.transform.scale, closeTo(1.0, 1e-9));
      await _key(tester, LogicalKeyboardKey.arrowLeft, ctrl: true);
      expect(controller.transform.offset, const Offset(48, 0),
          reason: 'ctrl+left shows content further left, so it moves right');
      await _key(tester, LogicalKeyboardKey.digit0);
      expect(controller.transform.scale, lessThanOrEqualTo(1));
      // All three items are inside the viewport after a fit.
      final v = controller.transform.visibleScene(const Size(360, 640));
      expect(v.contains(const Offset(20, 40)), isTrue);
      expect(v.contains(const Offset(240, 260)), isTrue);
    });

    testWidgets('keys do nothing unless the canvas has focus', (tester) async {
      await _pump(tester, controller);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      expect(controller.focusedId, isNull);
    });

    testWidgets('the focused item shows a focus ring and is reported',
        (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, controller);
      await _focusCanvas(tester);
      await _key(tester, LogicalKeyboardKey.arrowRight);
      final node = tester.getSemantics(find.bySemanticsLabel('Note a'));
      expect(node.flagsCollection.isSelected, Tristate.isTrue);
      expect(node.flagsCollection.isFocused, Tristate.isTrue);
      handle.dispose();
    });
  });

  group('screen readers and on-screen controls', () {
    Future<void> perform(
      WidgetTester tester,
      String itemLabel,
      String action,
    ) async {
      final node = tester.getSemantics(find.bySemanticsLabel(itemLabel));
      final data = node.getSemanticsData();
      final id = data.customSemanticsActionIds!.firstWhere(
          (i) => CustomSemanticsAction.getAction(i)!.label == action);
      tester.semantics.performAction(
        find.semantics.byLabel(itemLabel),
        SemanticsAction.customAction,
        args: id,
      );
      await tester.pump();
    }

    testWidgets('every item offers move, resize, open and delete actions',
        (tester) async {
      final handle = tester.ensureSemantics();
      final activated = <String>[];
      final deleted = <Set<String>>[];
      final host = await _pump(
        tester,
        controller,
        onActivated: activated.add,
        deleted: deleted,
      );
      await perform(tester, 'Note a', 'Move right');
      expect(host.moves.last['a'], const Rect.fromLTWH(28, 40, 100, 60));
      await perform(tester, 'Note a', 'Move up');
      expect(host.moves.last['a']!.top, 32);
      await perform(tester, 'Note a', 'Make bigger');
      expect(host.resizes.last.$2.width, 108);
      await perform(tester, 'Note a', 'Make smaller');
      await perform(tester, 'Note a', 'Open');
      expect(activated, ['a']);
      await perform(tester, 'Note a', 'Delete');
      expect(deleted, [
        {'a'}
      ]);
      handle.dispose();
    });

    testWidgets('a locked item offers no move action', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(
        tester,
        controller,
        items: [
          _item('a', const Rect.fromLTWH(20, 40, 100, 60), movable: false)
        ],
      );
      final labels = tester
          .getSemantics(find.bySemanticsLabel('Note a'))
          .getSemanticsData()
          .customSemanticsActionIds!
          .map((i) => CustomSemanticsAction.getAction(i)!.label);
      expect(labels, isNot(contains('Move left')));
      handle.dispose();
    });

    testWidgets('the zoom buttons zoom and fit', (tester) async {
      await _pump(tester, controller);
      expect(find.text('100%'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Zoom in'));
      await tester.pump();
      expect(controller.transform.scale, closeTo(1.25, 1e-9));
      expect(find.text('125%'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Zoom out'));
      await tester.tap(find.bySemanticsLabel('Zoom out'));
      await tester.pump();
      expect(controller.transform.scale, closeTo(0.8 * 0.8 * 1.25, 1e-9));
      await tester.tap(find.bySemanticsLabel('Fit to content'));
      await tester.pump();
      expect(controller.transform.scale, lessThanOrEqualTo(1));
    });

    testWidgets('zoom buttons disable at the limits', (tester) async {
      await _pump(tester, controller);
      controller.transform = const TfCanvasTransform(scale: tfCanvasMaxScale);
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('Zoom in'));
      await tester.pump();
      expect(controller.transform.scale, tfCanvasMaxScale);
    });

    testWidgets('next and previous step through every item and pan to it',
        (tester) async {
      final many = [
        _item('a', const Rect.fromLTWH(20, 40, 100, 60)),
        _item('far', const Rect.fromLTWH(2000, 3000, 100, 60)),
      ];
      await _pump(tester, controller, items: many);
      await tester.tap(find.bySemanticsLabel('Next item'));
      await tester.pump();
      expect(controller.focusedId, 'a');
      await tester.tap(find.bySemanticsLabel('Next item'));
      await tester.pump();
      expect(controller.focusedId, 'far');
      expect(
        controller.transform
            .visibleScene(const Size(360, 640))
            .overlaps(const Rect.fromLTWH(2000, 3000, 100, 60)),
        isTrue,
        reason: 'an off-screen item is brought into view',
      );
      expect(_itemFinder('far'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Next item'));
      await tester.pump();
      expect(controller.focusedId, 'a', reason: 'wraps around');
      await tester.tap(find.bySemanticsLabel('Previous item'));
      await tester.pump();
      expect(controller.focusedId, 'far');
    });

    testWidgets('the minimap centres the view where it is tapped',
        (tester) async {
      await _pump(
        tester,
        controller,
        minimap: true,
        items: [
          _item('a', const Rect.fromLTWH(0, 0, 100, 60)),
          _item('b', const Rect.fromLTWH(1000, 700, 100, 60)),
        ],
      );
      // The minimap sits at the bottom-start corner, 128 by 88.
      const tap = Offset(8 + 100, 640 - 8 - 44);
      final before = controller.transform;
      await tester.tapAt(tap);
      await tester.pump();
      expect(controller.transform, isNot(before));
    });

    testWidgets('auto fit shows all items at first layout', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        tfHarness(
          TfCanvasViewport(
            items: [
              _item('a', const Rect.fromLTWH(0, 0, 100, 60)),
              _item('b', const Rect.fromLTWH(3000, 2000, 100, 60)),
            ],
            controller: controller,
            labels: _labels,
            summary: '2',
            autoFit: true,
          ),
          center: false,
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(controller.transform.scale, lessThan(0.2));
    });
  });

  group('layout at 360 wide and 2x text', () {
    for (final platform in [TargetPlatform.windows, TargetPlatform.android]) {
      testWidgets('${platform.name}: items, controls and minimap fit',
          (tester) async {
        await _pump(
          tester,
          controller,
          platform: platform,
          textScale: 2,
          minimap: true,
        );
        expect(tester.takeException(), isNull);
        controller.select({'a'}, focus: 'a');
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('${platform.name}: empty, loading and error fit',
          (tester) async {
        for (final status in TfCanvasStatus.values) {
          await _pump(
            tester,
            controller,
            key: ValueKey(status),
            platform: platform,
            textScale: 2,
            status: status,
            items: status == TfCanvasStatus.ready ? const [] : null,
          );
          expect(tester.takeException(), isNull, reason: status.name);
        }
      });
    }
  });
}
