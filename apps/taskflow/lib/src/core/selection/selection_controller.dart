/// Multi-select state for lists (S-10): pure state, no widgets.
///
/// A list passes its visible ids in display order whenever it needs a range or
/// "all"; the controller never reads data itself, so it works for tasks,
/// inbox items and anything else with a string id.
///
/// Rules (01 S-10, ST-09):
///  * selection mode is "at least one id selected": it cannot be entered with
///    nothing, and ends when the last id is removed;
///  * Shift-click extends from the anchor (the last id toggled or clicked)
///    over the visible order; Ctrl/Cmd-click toggles one id;
///  * ids that left the list (deleted, completed out of view) are dropped by
///    [prune] so the count never lies;
///  * leaving the screen clears it ([selectionControllerProvider] does this on
///    a path change).
library;

import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../router/app_router.dart';

/// How a click or tap combines with the current selection.
enum SelectionGesture {
  /// Plain click: with a selection active it toggles, else it is not a
  /// selection gesture (the caller opens the item).
  plain,

  /// Ctrl or Cmd held, or a long press: toggle one id.
  toggle,

  /// Shift held: select the range from the anchor.
  range,
}

class SelectionController extends ChangeNotifier {
  final LinkedHashSet<String> _selected = LinkedHashSet<String>();
  String? _anchor;
  bool _disposed = false;

  /// Selected ids in the order they were selected. Unmodifiable view.
  Set<String> get selected => UnmodifiableSetView(_selected);

  int get count => _selected.length;
  bool get isActive => _selected.isNotEmpty;
  bool get isEmpty => _selected.isEmpty;

  /// The id range selection extends from, or null.
  String? get anchor => _anchor;

  bool contains(String id) => _selected.contains(id);

  /// Whether every id in [visibleIds] is selected (and there is at least one).
  bool containsAll(Iterable<String> visibleIds) =>
      visibleIds.isNotEmpty && visibleIds.every(_selected.contains);

  /// Adds or removes [id] and makes it the anchor.
  void toggle(String id) {
    if (!_selected.remove(id)) _selected.add(id);
    _anchor = id;
    _changed();
  }

  /// Selects only [id].
  void selectOnly(String id) {
    _selected
      ..clear()
      ..add(id);
    _anchor = id;
    _changed();
  }

  /// Shift-select: everything between the anchor and [id] in [visibleIds]
  /// joins the selection (the anchor stays). With no usable anchor it behaves
  /// like [selectOnly].
  void selectRange(String id, List<String> visibleIds) {
    final to = visibleIds.indexOf(id);
    final from = _anchor == null ? -1 : visibleIds.indexOf(_anchor!);
    if (to < 0) return;
    if (from < 0) {
      selectOnly(id);
      return;
    }
    final lo = from < to ? from : to;
    final hi = from < to ? to : from;
    _selected.addAll(visibleIds.getRange(lo, hi + 1));
    _changed();
  }

  /// Select-all-visible.
  void selectAll(Iterable<String> visibleIds) {
    final ids = visibleIds.toList();
    if (ids.isEmpty) return;
    _selected.addAll(ids);
    _anchor ??= ids.first;
    _changed();
  }

  /// Flips every id in [visibleIds].
  void invert(Iterable<String> visibleIds) {
    for (final id in visibleIds) {
      if (!_selected.remove(id)) _selected.add(id);
    }
    _changed();
  }

  /// Applies a click or tap on [id] with the given [gesture]. Returns whether
  /// it was a selection gesture; a [SelectionGesture.plain] with nothing
  /// selected returns false so the caller can open the item instead.
  bool handleGesture(
    String id,
    SelectionGesture gesture,
    List<String> visibleIds,
  ) {
    switch (gesture) {
      case SelectionGesture.toggle:
        toggle(id);
        return true;
      case SelectionGesture.range:
        selectRange(id, visibleIds);
        return true;
      case SelectionGesture.plain:
        if (!isActive) return false;
        toggle(id);
        return true;
    }
  }

  /// Drops ids that are no longer in [existingIds].
  void prune(Iterable<String> existingIds) {
    final keep = existingIds.toSet();
    final before = _selected.length;
    _selected.removeWhere((id) => !keep.contains(id));
    if (_anchor != null && !keep.contains(_anchor)) _anchor = null;
    if (_selected.length != before) _changed();
  }

  void clear() {
    if (_selected.isEmpty && _anchor == null) return;
    _selected.clear();
    _anchor = null;
    _changed();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// The gesture the keyboard implies right now: Shift is a range, Ctrl or Cmd a
/// toggle, nothing a plain click.
SelectionGesture selectionGestureFromKeyboard() {
  final keyboard = HardwareKeyboard.instance;
  if (keyboard.isShiftPressed) return SelectionGesture.range;
  if (keyboard.isControlPressed || keyboard.isMetaPressed) {
    return SelectionGesture.toggle;
  }
  return SelectionGesture.plain;
}

/// Every live [SelectionController], so the app-wide Escape can clear whichever
/// list has a selection without knowing which screen is up.
class SelectionRegistry {
  final Set<SelectionController> _live = {};

  /// Whether any registered controller has a selection.
  bool get hasSelection => _live.any((c) => c.isActive);

  /// Clears every active selection. Returns whether there was one.
  bool clearAny() {
    var cleared = false;
    for (final controller in _live.toList()) {
      if (controller.isActive) {
        controller.clear();
        cleared = true;
      }
    }
    return cleared;
  }
}

final selectionRegistryProvider =
    Provider<SelectionRegistry>((ref) => SelectionRegistry());

/// One controller per [scope] (a screen name, or `tasks:<project>`), cleared
/// when the route's path changes and disposed with its last listener.
///
/// Rebuild widgets with a `ListenableBuilder` on the controller.
final selectionControllerProvider =
    Provider.autoDispose.family<SelectionController, String>((ref, scope) {
  final controller = SelectionController();
  final registry = ref.watch(selectionRegistryProvider);
  registry._live.add(controller);
  final router = ref.watch(appRouterProvider);
  String path() => router.routerDelegate.currentConfiguration.uri.path;
  var last = path();
  void onRoute() {
    final now = path();
    if (now != last) {
      last = now;
      controller.clear();
    }
  }

  router.routerDelegate.addListener(onRoute);
  ref.onDispose(() {
    router.routerDelegate.removeListener(onRoute);
    registry._live.remove(controller);
    controller.dispose();
  });
  return controller;
});
