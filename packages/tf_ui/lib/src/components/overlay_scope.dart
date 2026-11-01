/// The rules every overlay shares, `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md`
/// section 1:
///
///  * only one modal dialog at a time: a second one queues, never stacks;
///  * a panel and a dialog may coexist, the dialog is always on top;
///  * every overlay returns focus to its trigger when it closes;
///  * Android hardware back dismisses the topmost overlay before navigating
///    (every overlay here is a route, so the navigator's own back handling
///    does it, and a [TfUnsavedGuard] can veto it);
///  * Escape dismisses what is dismissible;
///  * an overlay holding unsaved edits guards against dismissal.
///
/// [TfOverlayScope] additionally hosts the toast stack (section 2.4), which is
/// not a route because a transient never blocks input.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'toast.dart';

final Expando<_ModalQueue> _queues = Expando<_ModalQueue>('TfModalQueue');

final class _ModalQueue {
  bool busy = false;
  final List<Completer<void>> waiting = [];
}

/// How many modal dialogs are waiting behind the open one on the navigator
/// that [context] belongs to. Zero when nothing is queued.
int tfQueuedModalCount(BuildContext context) =>
    _queues[Navigator.of(context, rootNavigator: true)]?.waiting.length ?? 0;

/// Whether a modal dialog is open (or about to open) on [context]'s
/// navigator.
bool tfModalIsOpen(BuildContext context) =>
    _queues[Navigator.of(context, rootNavigator: true)]?.busy ?? false;

/// Pushes the route [routeBuilder] makes onto the root navigator, then puts
/// keyboard focus back where it was when the overlay was requested.
///
/// With [modal] true the push joins a first-in-first-out queue per navigator:
/// a second modal waits until the first has closed instead of stacking on it.
/// [returnFocusTo] overrides the node that gets focus back (default: whatever
/// had primary focus when this was called, which is the trigger when it was
/// activated from the keyboard).
Future<T?> tfPushOverlay<T>(
  BuildContext context,
  Route<T> Function() routeBuilder, {
  FocusNode? returnFocusTo,
  bool modal = false,
}) async {
  final nav = Navigator.of(context, rootNavigator: true);
  final prior = returnFocusTo ?? FocusManager.instance.primaryFocus;
  final priorScope = FocusScope.of(context);
  _ModalQueue? queue;
  if (modal) {
    queue = _queues[nav] ??= _ModalQueue();
    if (queue.busy) {
      final turn = Completer<void>();
      queue.waiting.add(turn);
      // The releasing modal keeps `busy` true and hands the turn over, so no
      // caller can slip in between.
      await turn.future;
    } else {
      queue.busy = true;
    }
  }
  T? result;
  try {
    if (nav.mounted) result = await nav.push<T>(routeBuilder());
  } finally {
    if (queue != null) {
      if (queue.waiting.isNotEmpty) {
        queue.waiting.removeAt(0).complete();
      } else {
        queue.busy = false;
      }
    }
    if (queue == null || !queue.busy) _restoreFocus(prior, priorScope);
  }
  return result;
}

/// Puts focus back on [node]. If that node was disposed or rebuilt while the
/// overlay was open (a list row re-keyed, a trigger swapped), falls back to
/// the first focusable control of [scope], the focus scope the overlay was
/// opened from, so a keyboard user is never dropped on nothing.
void _restoreFocus(FocusNode? node, FocusScopeNode scope) {
  bool attempt() {
    final context = node?.context;
    if (node != null &&
        context != null &&
        context.mounted &&
        node.canRequestFocus) {
      node.requestFocus();
      return true;
    }
    return false;
  }

  void fallback() {
    if (scope.context?.mounted != true) return;
    final current = FocusManager.instance.primaryFocus;
    // A real control inside the scope already has focus: leave it.
    if (current != null &&
        current is! FocusScopeNode &&
        scope.descendants.contains(current)) {
      return;
    }
    final ctx = scope.context!;
    final first = FocusTraversalGroup.of(ctx).findFirstFocus(scope);
    if (first != null && first != scope) {
      first.requestFocus();
    } else {
      scope.requestFocus();
    }
  }

  // Straight away, so code that runs next (a menu item opening a dialog) sees
  // the trigger as the focused control, and once more after the frame in case
  // the route underneath was not yet accepting focus.
  final restored = attempt();
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!attempt() && !restored) fallback();
  });
  WidgetsBinding.instance.scheduleFrame();
}

/// Escape pops the nearest route, which respects a [TfUnsavedGuard] and
/// Flutter's own `PopScope`. Wrap an overlay's content in this; the content
/// must be able to hold focus (a button, or the overlay's own focus scope).
final class TfDismissOnEscape extends StatelessWidget {
  const TfDismissOnEscape({
    required this.child,
    this.onEscape,
    super.key,
  });

  final Widget child;

  /// Replaces the default `Navigator.maybePop`, for example to ask a blocking
  /// operation to cancel.
  final VoidCallback? onEscape;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): () {
            if (onEscape != null) {
              onEscape!();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        },
        child: child,
      );
}

/// Vetoes dismissal (Escape, Android back, scrim tap, close button) while
/// [dirty], and asks [confirmDiscard] what to do instead. Wrap the content of
/// a panel, sheet or form dialog.
///
/// [confirmDiscard] normally opens `showTfUnsavedChangesDialog` and returns
/// true when the user chose to discard. It runs through the modal queue, so
/// the guard dialog sits on top of the panel it guards.
final class TfUnsavedGuard extends StatelessWidget {
  const TfUnsavedGuard({
    required this.dirty,
    required this.confirmDiscard,
    required this.child,
    super.key,
  });

  final bool dirty;
  final Future<bool> Function(BuildContext context) confirmDiscard;
  final Widget child;

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: !dirty,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          final navigator = Navigator.of(context);
          final discard = await confirmDiscard(context);
          if (discard && navigator.mounted) navigator.pop(result);
        },
        child: child,
      );
}

/// What [TfOverlayScope] offers to code that shows overlays.
final class TfOverlayController {
  TfOverlayController(this.toasts);

  /// The toast stack.
  final TfToastController toasts;

  /// Shows [data] and returns a handle to dismiss it early.
  TfToastHandle showToast(TfToastData data) => toasts.show(data);
}

/// Mount once, above the navigator (`MaterialApp.builder`). Hosts the toast
/// stack and gives descendants a [TfOverlayController].
///
/// [toastBottomInset] lifts toasts clear of a bottom bar or floating button.
final class TfOverlayScope extends StatefulWidget {
  const TfOverlayScope({
    required this.child,
    this.toastBottomInset = 0,
    this.maxVisibleToasts = 3,
    super.key,
  });

  final Widget child;
  final double toastBottomInset;
  final int maxVisibleToasts;

  /// The nearest controller. Throws if no scope is mounted.
  static TfOverlayController of(BuildContext context) {
    final controller = maybeOf(context);
    assert(controller != null, 'No TfOverlayScope above this context.');
    return controller!;
  }

  static TfOverlayController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ScopeInherited>()?.controller;

  @override
  State<TfOverlayScope> createState() => _TfOverlayScopeState();
}

final class _TfOverlayScopeState extends State<TfOverlayScope> {
  late final TfToastController _toasts =
      TfToastController(maxVisible: widget.maxVisibleToasts);
  late final TfOverlayController _controller = TfOverlayController(_toasts);

  @override
  void dispose() {
    _toasts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _ScopeInherited(
        controller: _controller,
        child: CallbackShortcuts(
          // A toast is outside every route's focus scope, so give the
          // keyboard a way in (undo must not be mouse-only).
          bindings: {
            const SingleActivator(LogicalKeyboardKey.f6): _toasts.focusToasts,
          },
          child: Stack(
            children: [
              Positioned.fill(child: widget.child),
              Positioned.fill(
                child: TfToastHost(
                  controller: _toasts,
                  bottomInset: widget.toastBottomInset,
                ),
              ),
            ],
          ),
        ),
      );
}

final class _ScopeInherited extends InheritedWidget {
  const _ScopeInherited({required this.controller, required super.child});

  final TfOverlayController controller;

  @override
  bool updateShouldNotify(_ScopeInherited oldWidget) =>
      controller != oldWidget.controller;
}
