import 'package:flutter/widgets.dart';

/// Decides whether the Android add button is shown, from the scrolling of the
/// page under it (P16-L2): it hides while the user scrolls down through a
/// list and returns as soon as they scroll up, reach the top, or move
/// keyboard focus onto it.
///
/// Only the page's main vertical scrollable counts (notification depth 0), so
/// a horizontal chip row or a nested list cannot hide it. A short dead zone
/// ([threshold]) keeps a jittery finger from flickering the button.
class FabScrollVisibility extends ChangeNotifier {
  FabScrollVisibility({this.threshold = 12});

  /// Scroll distance in one direction before the state flips.
  final double threshold;

  bool _visible = true;
  double _run = 0;

  bool get visible => _visible;

  /// Feed this from a `NotificationListener<ScrollNotification>`; returns
  /// false so the notification keeps bubbling.
  bool onNotification(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n is ScrollUpdateNotification) {
      final delta = n.scrollDelta ?? 0;
      if (delta == 0) return false;
      // Opposite direction restarts the run.
      if ((delta > 0) != (_run > 0)) _run = 0;
      _run += delta;
      final m = n.metrics;
      if (m.pixels <= m.minScrollExtent + 1) {
        show();
      } else if (_run >= threshold) {
        _set(false);
      } else if (_run <= -threshold) {
        _set(true);
      }
    } else if (n is ScrollStartNotification) {
      _run = 0;
    }
    return false;
  }

  void show() {
    _run = 0;
    _set(true);
  }

  void _set(bool value) {
    if (_visible == value) return;
    _visible = value;
    notifyListeners();
  }
}
