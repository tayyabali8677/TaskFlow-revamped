/// What the whiteboard draws, from element rows: no widgets, no providers.
///
/// A row holds everything about one element (kind, box, style as JSON text,
/// words, the stroke's points, a connector's two ends, a linked card's
/// target). Reading is forgiving: a style or stroke that does not parse is the
/// default style or no stroke, never an exception, because rows also arrive
/// from other devices.
library;

import 'dart:convert';
import 'dart:ui' show Offset, Rect;

import 'package:flutter/foundation.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_domain/tf_domain.dart';

/// The colours a note or shape can take. Names, not colours: each maps to a
/// design token in the current theme.
enum WbTone {
  neutral,
  success,
  warning,
  info,
  danger;

  static WbTone fromName(String? name) {
    for (final t in values) {
      if (t.name == name) return t;
    }
    return neutral;
  }
}

/// The shapes the Shape tool offers.
const List<String> wbShapeKinds = [
  'rectangle',
  'rounded',
  'ellipse',
  'diamond'
];

/// Default sizes (scene units) of a new element.
Rect wbDefaultRect(String kind, Offset center) {
  final (w, h) = switch (kind) {
    'sticky' => (168.0, 128.0),
    'text' => (200.0, 44.0),
    'frame' => (360.0, 240.0),
    'linked_card' => (232.0, 72.0),
    _ => (168.0, 104.0),
  };
  return Rect.fromCenter(center: center, width: w, height: h);
}

@immutable
final class WbItem {
  const WbItem({
    required this.id,
    required this.kind,
    required this.rect,
    required this.hlc,
    required this.zIndex,
    this.text = '',
    this.tone = WbTone.neutral,
    this.points,
    this.fromId,
    this.toId,
    this.refKind,
    this.refId,
  });

  final String id;
  final String kind;
  final Rect rect;
  final String hlc;
  final String zIndex;
  final String text;
  final WbTone tone;

  /// A stroke's points relative to [rect]'s top left.
  final List<double>? points;
  final String? fromId;
  final String? toId;
  final String? refKind;
  final String? refId;

  bool get isConnector => kind == 'connector';
  bool get isStroke => kind == 'stroke';
  bool get hasText => switch (kind) {
        'sticky' ||
        'text' ||
        'rectangle' ||
        'rounded' ||
        'ellipse' ||
        'diamond' ||
        'frame' =>
          true,
        _ => false,
      };
}

WbTone _toneOf(String styleJson) {
  try {
    final raw = jsonDecode(styleJson);
    if (raw is Map && raw['tone'] is String) {
      return WbTone.fromName(raw['tone'] as String);
    }
  } on FormatException {
    // fall through to the default
  }
  return WbTone.neutral;
}

String wbStyleJson(WbTone tone) => jsonEncode({'tone': tone.name});

/// One row as an item.
WbItem wbItemOf(WhiteboardElementRow e) => WbItem(
      id: e.id,
      kind: e.kind,
      rect: Rect.fromLTWH(e.x, e.y, e.w, e.h),
      hlc: e.hlc,
      zIndex: e.zIndex,
      text: e.content,
      tone: _toneOf(e.styleJson),
      points: e.kind == 'stroke' ? decodeStroke(e.pointsJson) : null,
      fromId: e.fromElementId,
      toId: e.toElementId,
      refKind: e.refKind,
      refId: e.refId,
    );

/// The items of a board, back to front.
List<WbItem> wbItemsOf(Iterable<WhiteboardElementRow> rows) => [
      for (final r in rows) wbItemOf(r),
    ];

/// Where a connector's line starts and ends: on the edge of each box, facing
/// the other. Null when an end is missing (a connector to a deleted element is
/// not drawn).
({Offset a, Offset b})? connectorEnds(WbItem c, Map<String, WbItem> byId) {
  final from = c.fromId == null ? null : byId[c.fromId];
  final to = c.toId == null ? null : byId[c.toId];
  if (from == null || to == null || from.isConnector || to.isConnector) {
    return null;
  }
  return (
    a: edgePoint(from.rect, to.rect.center),
    b: edgePoint(to.rect, from.rect.center),
  );
}

/// The point where the line from the middle of [r] towards [toward] leaves
/// [r].
Offset edgePoint(Rect r, Offset toward) {
  final c = r.center;
  final dx = toward.dx - c.dx;
  final dy = toward.dy - c.dy;
  if (dx == 0 && dy == 0) return c;
  final sx = dx == 0 ? double.infinity : (r.width / 2) / dx.abs();
  final sy = dy == 0 ? double.infinity : (r.height / 2) / dy.abs();
  final s = sx < sy ? sx : sy;
  return Offset(c.dx + dx * s, c.dy + dy * s);
}

/// The rectangle of a new stroke from absolute scene [points]: the box around
/// them, at least a few units each way so it can be picked.
Rect strokeRect(List<double> points) {
  final b = strokeBounds(points);
  if (b == null) return Rect.zero;
  final w = b.maxX - b.minX < 8 ? 8.0 : b.maxX - b.minX;
  final h = b.maxY - b.minY < 8 ? 8.0 : b.maxY - b.minY;
  return Rect.fromLTWH(b.minX, b.minY, w, h);
}

/// [points] relative to the top left of [rect].
List<double> relativeStroke(List<double> points, Rect rect) =>
    shiftStroke(points, -rect.left, -rect.top);

/// The text a screen reader gets for the whole board.
String wbSummary(Iterable<WbItem> items,
    {required String Function(int elements, int links) words}) {
  var links = 0;
  var elements = 0;
  for (final i in items) {
    if (i.isConnector) {
      links++;
    } else {
      elements++;
    }
  }
  return words(elements, links);
}
