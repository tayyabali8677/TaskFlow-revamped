/// Toast, C-47, O-82. A brief message that never blocks input.
///
/// **Stacking rule (the spec asks for it to be defined):** at most
/// [TfToastController.maxVisible] (three) toasts are on screen. The newest sits
/// nearest the screen edge and older ones are pushed away from it. A fourth
/// toast waits in a first-in-first-out queue and appears when one leaves.
/// Hovering or focusing a toast holds its timer; it restarts only when both
/// the pointer and focus have left.
///
/// **Never over its subject:** a toast may carry the [GlobalKey] of the thing
/// it describes; the host measures it and moves the stack to the opposite edge
/// if the two would overlap.
///
/// A toast sits outside the route's focus scope, so Tab cannot reach it. Press
/// F6 (handled by [TfOverlayScope]) to move focus into the toast stack, and
/// Escape to give focus back to where it was.
///
/// A toast is announced without moving focus: info, success and warning are
/// polite live regions, an error is announced assertively. A toast with an action (undo) stays up longer, because
/// reaching it takes time.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show Assertiveness, SemanticsService;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:material_symbols_icons/symbols.dart';

import '../foundation/density_scope.dart';
import '../tokens/colors.dart';
import '../tokens/icons.dart';
import '../tokens/metrics.dart';
import '../tokens/motion.dart';
import 'button.dart';
import 'overlay_scope.dart';
import 'skeleton.dart';
import 'validation_message.dart';

enum TfToastKind { info, success, warning, error }

/// Everything a toast shows. All strings come from the caller.
@immutable
final class TfToastData {
  const TfToastData({
    required this.message,
    required this.dismissLabel,
    this.kind = TfToastKind.info,
    this.actionLabel,
    this.onAction,
    this.duration,
    this.persistent = false,
    this.progress,
    this.progressLabel,
    this.subject,
  }) : assert(
          (actionLabel == null) == (onAction == null),
          'actionLabel and onAction go together',
        );

  final String message;

  /// Semantic and tooltip label of the close button.
  final String dismissLabel;
  final TfToastKind kind;

  /// The action, for example "Undo". Runs once, then the toast closes.
  final String? actionLabel;
  final VoidCallback? onAction;

  /// How long it stays. Null picks the default: 5s for info and success, 8s
  /// with an action; errors, and warnings without an action, carry what the person
  /// must read or act on, so with no [duration] they stay until dismissed (WCAG 2.2.1,
  /// spec 03 section 8 "time limits").
  final Duration? duration;

  /// Never closes by itself. Used with [progress].
  final bool persistent;

  /// Whether this toast stays until the person closes it.
  bool get staysUntilDismissed =>
      persistent ||
      (duration == null &&
          (kind == TfToastKind.error ||
              // A warning with an action is an undo window: it stays timed.
              (kind == TfToastKind.warning && actionLabel == null)));

  /// With-progress variant: 0..1, or null (not given) for no bar. Update it by
  /// notifying the listenable.
  final ValueListenable<double?>? progress;

  /// Announced with the bar, for example "Exporting".
  final String? progressLabel;

  /// The element this toast is about; the stack keeps clear of it.
  final GlobalKey? subject;
}

/// Closes a toast early.
final class TfToastHandle {
  TfToastHandle._(this._controller, this.id);

  final TfToastController _controller;
  final int id;

  void dismiss() => _controller.dismiss(id);
}

enum _EntryState { queued, visible, exiting }

final class TfToastEntry {
  TfToastEntry._(this.id, this.data);

  final int id;
  final TfToastData data;
  _EntryState _state = _EntryState.queued;
  Timer? _timer;
  Duration _duration = Duration.zero;
  bool _hovered = false;
  bool _focused = false;

  bool get isExiting => _state == _EntryState.exiting;
}

/// The model behind the stack. Owned by [TfOverlayScope].
final class TfToastController extends ChangeNotifier {
  TfToastController({this.maxVisible = 3});

  final int maxVisible;
  final List<TfToastEntry> _entries = [];

  /// Set by the host: moves keyboard focus into the stack (F6).
  VoidCallback? _focusRequest;

  /// Moves keyboard focus to the newest toast's first control. A no-op when no
  /// toast is showing.
  void focusToasts() => _focusRequest?.call();
  int _nextId = 1;

  /// Visible and exiting toasts, oldest first.
  List<TfToastEntry> get entries => List.unmodifiable(
        _entries.where((e) => e._state != _EntryState.queued),
      );

  /// Toasts waiting for room.
  int get queuedCount =>
      _entries.where((e) => e._state == _EntryState.queued).length;

  TfToastHandle show(TfToastData data) {
    final entry = TfToastEntry._(_nextId++, data);
    _entries.add(entry);
    _promote();
    notifyListeners();
    return TfToastHandle._(this, entry.id);
  }

  Duration _durationFor(TfToastData d) =>
      d.duration ??
      (d.actionLabel != null
          ? const Duration(seconds: 8)
          : const Duration(seconds: 5));

  void _promote() {
    var visible = _entries.where((e) => e._state == _EntryState.visible).length;
    for (final e in _entries) {
      if (visible >= maxVisible) break;
      if (e._state == _EntryState.queued) {
        e._state = _EntryState.visible;
        visible++;
        if (!e.data.staysUntilDismissed) {
          e._duration = _durationFor(e.data);
          _arm(e);
        }
      }
    }
  }

  void _arm(TfToastEntry e) {
    e._timer?.cancel();
    e._timer = Timer(e._duration, () => dismiss(e.id));
  }

  /// The pointer entered or left [id]. The countdown holds while the pointer
  /// or keyboard focus is on the toast and restarts in full once both are
  /// gone, so reading never races the timer.
  void setHovered(int id, {required bool hovered}) {
    final e = _find(id);
    if (e == null) return;
    e._hovered = hovered;
    _syncTimer(e);
  }

  /// Keyboard focus entered or left [id]. See [setHovered].
  void setFocused(int id, {required bool focused}) {
    final e = _find(id);
    if (e == null) return;
    e._focused = focused;
    _syncTimer(e);
  }

  void _syncTimer(TfToastEntry e) {
    if (e._state != _EntryState.visible || e.data.staysUntilDismissed) return;
    if (e._hovered || e._focused) {
      e._timer?.cancel();
      e._timer = null;
    } else if (e._timer == null) {
      _arm(e);
    }
  }

  TfToastEntry? _find(int id) {
    for (final e in _entries) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Starts the exit animation; the tile calls [remove] when it is done.
  void dismiss(int id) {
    final e = _find(id);
    if (e == null || e._state == _EntryState.exiting) return;
    e._timer?.cancel();
    e._timer = null;
    if (e._state == _EntryState.queued) {
      _entries.remove(e);
    } else {
      e._state = _EntryState.exiting;
    }
    _promote();
    notifyListeners();
  }

  /// Called by the tile once its exit animation has finished.
  void remove(int id) {
    _entries.removeWhere((e) => e.id == id);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final e in _entries) {
      e._timer?.cancel();
    }
    super.dispose();
  }
}

/// Shows [data] on the nearest [TfOverlayScope].
TfToastHandle showTfToast(BuildContext context, TfToastData data) =>
    TfOverlayScope.of(context).showToast(data);

/// Lays out the stack. Mounted by [TfOverlayScope].
final class TfToastHost extends StatefulWidget {
  const TfToastHost({
    required this.controller,
    this.bottomInset = 0,
    super.key,
  });

  final TfToastController controller;
  final double bottomInset;

  @override
  State<TfToastHost> createState() => _TfToastHostState();
}

final class _TfToastHostState extends State<TfToastHost> {
  final GlobalKey _stackKey = GlobalKey(debugLabel: 'TfToastStack');
  final FocusScopeNode _scope = FocusScopeNode(debugLabel: 'TfToasts');
  FocusNode? _before;
  bool _atTop = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    widget.controller._focusRequest = _focusToasts;
  }

  void _focusToasts() {
    if (widget.controller.entries.isEmpty) return;
    // The rebuild that makes the scope focusable may not have run yet.
    _scope
      ..skipTraversal = false
      ..canRequestFocus = true;
    final current = FocusManager.instance.primaryFocus;
    if (current != null && !_scope.hasFocus) _before = current;
    _scope.requestFocus();
    // Requesting a scope focuses the scope itself; step into its first control.
    // (Focus changes apply in a microtask, so wait for it.)
    scheduleMicrotask(() {
      if (mounted && _scope.hasPrimaryFocus) _scope.nextFocus();
    });
  }

  void _giveFocusBack() {
    final before = _before;
    _before = null;
    if (before != null && before.context?.mounted == true) {
      before.requestFocus();
    } else {
      _scope.unfocus();
    }
  }

  @override
  void didUpdateWidget(TfToastHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_changed);
      widget.controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    widget.controller._focusRequest = null;
    _scope.dispose();
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Chooses the edge that keeps the stack off every subject. Runs after
  /// layout because it needs real rectangles.
  void _avoidSubjects() {
    if (!mounted) return;
    final stackBox = _stackKey.currentContext?.findRenderObject();
    final hostBox = context.findRenderObject();
    if (stackBox is! RenderBox ||
        !stackBox.attached ||
        hostBox is! RenderBox ||
        !hostBox.attached) {
      return;
    }
    final subjects = <Rect>[];
    for (final e in widget.controller.entries) {
      final box = e.data.subject?.currentContext?.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        subjects.add(box.localToGlobal(Offset.zero) & box.size);
      }
    }
    if (subjects.isEmpty) return;
    final size = stackBox.size;
    final host = hostBox.localToGlobal(Offset.zero) & hostBox.size;
    final media = MediaQuery.of(context);
    final bottomRect = Rect.fromLTWH(
      stackBox.localToGlobal(Offset.zero).dx,
      host.bottom -
          media.padding.bottom -
          media.viewInsets.bottom -
          widget.bottomInset -
          TfSpacing.s5 -
          size.height,
      size.width,
      size.height,
    );
    final topRect = Rect.fromLTWH(
      bottomRect.left,
      host.top + media.padding.top + TfSpacing.s5,
      size.width,
      size.height,
    );
    bool hits(Rect r) => subjects.any((s) => s.overlaps(r));
    final wantTop = hits(bottomRect) && !hits(topRect);
    if (wantTop != _atTop) setState(() => _atTop = wantTop);
  }

  @override
  Widget build(BuildContext context) {
    final entries = widget.controller.entries;
    final media = MediaQuery.of(context);
    WidgetsBinding.instance.addPostFrameCallback((_) => _avoidSubjects());
    final stack = entries.isEmpty
        ? const SizedBox.shrink()
        : ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              key: _stackKey,
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Oldest first; with the stack at the bottom the newest ends
                // up nearest the edge, and at the top the order flips so the
                // newest is still nearest the edge.
                for (final e in _atTop ? entries.reversed : entries)
                  Padding(
                    key: ValueKey<int>(e.id),
                    padding: const EdgeInsets.only(top: TfSpacing.s3),
                    child: _ToastTile(entry: e, controller: widget.controller),
                  ),
              ],
            ),
          );
    return Align(
      alignment: _atTop ? Alignment.topCenter : Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TfSpacing.s5 + media.padding.left,
          TfSpacing.s5 + media.padding.top,
          TfSpacing.s5 + media.padding.right,
          TfSpacing.s5 +
              widget.bottomInset +
              (media.viewInsets.bottom > media.padding.bottom
                  ? media.viewInsets.bottom
                  : media.padding.bottom),
        ),
        child: Material(
          type: MaterialType.transparency,
          // With no toast the scope has nothing to focus. If Tab could still
          // land on it, the last stop of every page would be an empty scope
          // that Tab cannot leave (a keyboard trap), so it is skipped until a
          // toast exists (P3-T18).
          child: FocusScope(
            node: _scope,
            skipTraversal: entries.isEmpty,
            canRequestFocus: entries.isNotEmpty,
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.escape):
                    _giveFocusBack,
              },
              child: stack,
            ),
          ),
        ),
      ),
    );
  }
}

final class _ToastTile extends StatefulWidget {
  const _ToastTile({required this.entry, required this.controller});

  final TfToastEntry entry;
  final TfToastController controller;

  @override
  State<_ToastTile> createState() => _ToastTileState();
}

final class _ToastTileState extends State<_ToastTile>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;
  bool _started = false;

  TfToastData get _data => widget.entry.data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final motion = TfMotion.of(context);
    _anim ??= AnimationController(vsync: this);
    _anim!.duration = motion.base;
    _anim!.reverseDuration = motion.base;
    if (!_started) {
      _started = true;
      _anim!.forward();
      if (_data.kind == TfToastKind.error) {
        // An error interrupts; everything else is a polite live region.
        SemanticsService.sendAnnouncement(
          View.of(context),
          _data.message,
          Directionality.of(context),
          assertiveness: Assertiveness.assertive,
        );
      }
    }
  }

  @override
  void didUpdateWidget(_ToastTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.entry.isExiting && _anim!.status != AnimationStatus.reverse) {
      _anim!.reverse().whenComplete(() {
        if (mounted) widget.controller.remove(widget.entry.id);
      });
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  static IconData _icon(TfToastKind k) => switch (k) {
        TfToastKind.info => TfValidationMessage.iconFor(TfValidationKind.info),
        TfToastKind.success =>
          TfValidationMessage.iconFor(TfValidationKind.success),
        TfToastKind.warning =>
          TfValidationMessage.iconFor(TfValidationKind.warning),
        TfToastKind.error =>
          TfValidationMessage.iconFor(TfValidationKind.error),
      };

  static Color _tone(TfColorSet c, TfToastKind k) => switch (k) {
        TfToastKind.info => c.infoText,
        TfToastKind.success => c.successText,
        TfToastKind.warning => c.warningText,
        TfToastKind.error => c.dangerText,
      };

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final theme = Theme.of(context);
    final curve = widget.entry.isExiting ? motion.exit : motion.enter;
    final curved = CurvedAnimation(parent: _anim!, curve: curve);
    final touch = tfIsTouchPlatform(context);

    final action = _data.actionLabel == null
        ? null
        : IntrinsicWidth(
            child: TfButton.tertiary(
              label: _data.actionLabel!,
              onPressed: () {
                _data.onAction!();
                widget.controller.dismiss(widget.entry.id);
              },
            ),
          );
    final close = TfIconButton(
      icon: Symbols.close,
      semanticLabel: _data.dismissLabel,
      tooltip: _data.dismissLabel,
      onPressed: () => widget.controller.dismiss(widget.entry.id),
    );

    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(TfRadius.lg),
        border: Border.all(color: c.borderDivider),
        boxShadow: TfElevation.medium,
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          TfSpacing.s4,
          TfSpacing.s2,
          TfSpacing.s2,
          TfSpacing.s2,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // The action sits beside the message when there is room, and
            // under it on a phone or at large text, so the message never
            // collapses into a narrow column.
            final inline = constraints.maxWidth >= 420 &&
                MediaQuery.textScalerOf(context).scale(14) <= 21;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: touch ? TfTouchTarget.android : TfSize.xl - 8,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _icon(_data.kind),
                        size: TfIcons.dense,
                        fill: TfIcons.activeFill,
                        color: _tone(c, _data.kind),
                      ),
                      const SizedBox(width: TfSpacing.s4),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: TfSpacing.s3,
                          ),
                          child: Text(
                            _data.message,
                            style: theme.textTheme.bodyMedium,
                          ),
                        ),
                      ),
                      if (inline && action != null) ...[
                        const SizedBox(width: TfSpacing.s3),
                        action,
                      ],
                      close,
                    ],
                  ),
                ),
                if (!inline && action != null)
                  Align(
                      alignment: AlignmentDirectional.centerEnd, child: action),
                if (_data.progress != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      top: TfSpacing.s2,
                      end: TfSpacing.s3,
                      bottom: TfSpacing.s3,
                    ),
                    child: ValueListenableBuilder<double?>(
                      valueListenable: _data.progress!,
                      builder: (context, v, _) => TfProgressBar(
                        value: v,
                        semanticLabel: _data.progressLabel ?? _data.message,
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );

    return FadeTransition(
      opacity: curved,
      child: AnimatedBuilder(
        animation: curved,
        builder: (context, child) => Transform.translate(
          offset: motion.allowsMovement
              ? Offset(0, (1 - curved.value) * TfSpacing.s3)
              : Offset.zero,
          child: child,
        ),
        child: Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onFocusChange: (focused) =>
              widget.controller.setFocused(widget.entry.id, focused: focused),
          child: MouseRegion(
            onEnter: (_) =>
                widget.controller.setHovered(widget.entry.id, hovered: true),
            onExit: (_) =>
                widget.controller.setHovered(widget.entry.id, hovered: false),
            child: Semantics(
              // Errors are announced assertively (below) instead of as a
              // polite live region, so they are not read twice.
              liveRegion: _data.kind != TfToastKind.error,
              container: true,
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
