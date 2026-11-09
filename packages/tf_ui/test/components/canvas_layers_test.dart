import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

import '../support/harness.dart';

const _labels = TfCanvasLabels(
  canvasLabel: 'Graph',
  zoomIn: 'Zoom in',
  zoomOut: 'Zoom out',
  zoomFit: 'Fit',
  previousItem: 'Previous',
  nextItem: 'Next',
  zoomPercent: _percent,
  minimap: 'Map',
  moveLeft: 'Left',
  moveRight: 'Right',
  moveUp: 'Up',
  moveDown: 'Down',
  grow: 'Grow',
  shrink: 'Shrink',
  openItem: 'Open',
  deleteItem: 'Delete',
  loading: 'Loading',
  emptyTitle: 'Empty',
  emptyMessage: 'Nothing',
  errorTitle: 'Error',
);

String _percent(int p) => '$p%';

void main() {
  testWidgets('backdrop and foreground paint in scene units, in order',
      (tester) async {
    final calls = <String>[];
    Rect? seen;
    double? seenScale;
    final controller = TfCanvasController(
      transform: const TfCanvasTransform(scale: 2, offset: Offset(-100, -50)),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      tfHarness(
        SizedBox(
          width: 400,
          height: 300,
          child: TfCanvasViewport(
            items: const [
              TfCanvasItem(
                id: 'a',
                rect: Rect.fromLTWH(60, 40, 40, 20),
                child: SizedBox(),
                semanticLabel: 'A',
              ),
            ],
            controller: controller,
            labels: _labels,
            summary: '1 node',
            paintBackdrop: (canvas, visible, scale) {
              calls.add('back');
              seen = visible;
              seenScale = scale;
              canvas.drawRect(
                const Rect.fromLTWH(0, 0, 10, 10),
                Paint()..color = Colors.red,
              );
            },
            paintForeground: (canvas, visible, scale) => calls.add('front'),
          ),
        ),
      ),
    );
    expect(calls.take(2), ['back', 'front']);
    expect(seenScale, 2);
    // The visible scene is the viewport mapped back: offset (-100, -50) at
    // scale 2 puts scene (50, 25) at the top left corner (plus the cull
    // margin).
    expect(seen!.contains(const Offset(50, 25)), isTrue);
    expect(seen!.contains(const Offset(60, 40)), isTrue);
    expect(seen!.width, greaterThanOrEqualTo(400 / 2));
  });

  testWidgets('the layers add nothing to the accessibility tree',
      (tester) async {
    final handle = tester.ensureSemantics();
    final controller = TfCanvasController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      tfHarness(
        SizedBox(
          width: 400,
          height: 300,
          child: TfCanvasViewport(
            items: const [],
            controller: controller,
            labels: _labels,
            summary: '0 nodes',
            paintBackdrop: (canvas, visible, scale) {},
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Graph'), findsOneWidget);
    handle.dispose();
  });
}
