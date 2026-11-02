import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tf_ui/tf_ui.dart';

/// Labels for the time grid tests (the real app passes translated strings).
final TfTimeGridLabels gridLabels = TfTimeGridLabels(
  gridLabel: 'Week grid',
  allDayLabel: 'All day',
  hourLabel: (h) => '$h:00',
  slotLabel: (d, m) => 'Place on day $d at $m',
  moveEarlier: 'Move earlier',
  moveLater: 'Move later',
  moveToPreviousDay: 'Move to previous day',
  moveToNextDay: 'Move to next day',
  longer: 'Make longer',
  shorter: 'Make shorter',
);

TfTimeBlock block(
  String id, {
  int start = 540,
  int end = 600,
  int lane = 0,
  int laneCount = 1,
  int laneSpan = 1,
  Color? color,
  String? title,
  bool editable = true,
  TfBlockKind kind = TfBlockKind.task,
}) =>
    TfTimeBlock(
      id: id,
      title: title ?? 'Task $id',
      startMinute: start,
      endMinute: end,
      timeText: '$start to $end',
      semanticLabel: 'Task $id, $start to $end',
      color: color,
      lane: lane,
      laneCount: laneCount,
      laneSpan: laneSpan,
      editable: editable,
      kind: kind,
    );

TfTimeGridDay day(
  int i, {
  List<TfTimeBlock> blocks = const [],
  List<TfAllDayItem> allDay = const [],
  List<TfTimeGridZone> zones = const [],
  int? now,
  bool today = false,
}) =>
    TfTimeGridDay(
      label: 'Day $i',
      semanticLabel: 'Day $i full',
      secondaryLabel: '${blocks.length} tasks',
      isToday: today,
      blocks: blocks,
      allDay: allDay,
      allDayOverflowText: '+more',
      zones: zones,
      nowMinute: now,
      nowLabel: now == null ? null : 'Now, $now',
    );

Future<void> setSize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<TestGesture> mouseDown(WidgetTester tester, Offset at) async {
  final g = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await g.addPointer(location: at);
  await g.down(at);
  return g;
}

/// Top-left of the grid body (the range start line).
Offset bodyOrigin(WidgetTester tester) {
  final paint = find.byWidgetPredicate(
    (w) =>
        w is CustomPaint && w.painter.runtimeType.toString() == '_GridPainter',
  );
  return tester.getTopLeft(paint);
}

/// Performs the custom semantics action named [action] on the node labelled
/// [nodeLabel].
void performCustom(WidgetTester tester, String nodeLabel, String action) {
  tester.semantics.performAction(
    find.semantics.byLabel(nodeLabel),
    SemanticsAction.customAction,
    args: CustomSemanticsAction.getIdentifier(
      CustomSemanticsAction(label: action),
    ),
  );
}
