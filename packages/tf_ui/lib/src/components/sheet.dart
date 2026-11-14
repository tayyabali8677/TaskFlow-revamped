/// Bottom sheet, C-45, `docs/specs/03-OVERLAYS-RESPONSIVE-PLATFORM.md` 1.
///
/// The Android counterpart of a desktop panel or popover. Two forms:
///  * fixed: as tall as its content, up to 92% of the window;
///  * with snap points: [snapSizes] are fractions of the window height (for
///    example 0.4, 0.7, 1.0 for peek, half and full). Drag the handle and it
///    settles on the nearest one; a hard downward fling from the lowest point
///    dismisses.
///
/// Every drag has a tap alternative (03 section 7.1): the handle is a button
/// that steps to the next snap point, back dismisses, and a scrim tap
/// dismisses. Desktop does not use sheets; it uses `showTfPanel` or a menu, so
/// on a wide window the sheet is capped to 640px and centred.
library;

import 'package:flutter/material.dart';

import '../foundation/density_scope.dart';
import '../foundation/interactive.dart';
import '../tokens/colors.dart';
import '../tokens/metrics.dart';
import '../foundation/overlay_route.dart';
import '../tokens/motion.dart';
import 'overlay_scope.dart';

/// The sheet's frame: handle, optional title and scrolling content. Used by
/// [showTfSheet] and by `showTfPanel` on narrow windows.
final class TfSheetSurface extends StatefulWidget {
  const TfSheetSurface({
    required this.child,
    this.title,
    this.handleLabel,
    this.snapSizes,
    this.initialSnap = 0,
    super.key,
  }) : assert(
          snapSizes == null || handleLabel != null,
          'a sheet with snap points needs a handleLabel',
        );

  final Widget child;
  final String? title;

  /// Accessible name of the handle button, for example "Resize sheet".
  final String? handleLabel;

  /// Ascending fractions of the window height; null for a fixed sheet.
  final List<double>? snapSizes;

  /// Index into [snapSizes] the sheet opens at.
  final int initialSnap;

  @override
  State<TfSheetSurface> createState() => _TfSheetSurfaceState();
}

final class _TfSheetSurfaceState extends State<TfSheetSurface> {
  late int _snap = widget.initialSnap.clamp(0, _sizes.length - 1);
  double _drag = 0; // pixels, positive is down
  bool _dragging = false;

  List<double> get _sizes => widget.snapSizes ?? const [1];
  bool get _hasSnaps => widget.snapSizes != null;

  void _cycle() => setState(() => _snap = (_snap + 1) % _sizes.length);

  void _end(double velocity, double available) {
    final nav = Navigator.of(context);
    final lowest = _sizes.first * available;
    if (!_hasSnaps) {
      final dismiss = _drag > 80 || velocity > 700;
      setState(() {
        _dragging = false;
        _drag = 0;
      });
      if (dismiss) nav.maybePop();
      return;
    }
    final current = (_sizes[_snap] * available - _drag).clamp(0.0, available);
    var target = _snap;
    var dismiss = false;
    if (velocity > 700) {
      if (_snap == 0) {
        dismiss = true;
      } else {
        target = _snap - 1;
      }
    } else if (velocity < -700) {
      target = (_snap + 1).clamp(0, _sizes.length - 1);
    } else if (current < lowest * 0.6) {
      dismiss = true;
    } else {
      var best = 0;
      for (var i = 1; i < _sizes.length; i++) {
        if ((_sizes[i] * available - current).abs() <
            (_sizes[best] * available - current).abs()) {
          best = i;
        }
      }
      target = best;
    }
    setState(() {
      _dragging = false;
      _drag = 0;
      _snap = target;
    });
    if (dismiss) nav.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = TfColorSet.of(context);
    final motion = TfMotion.of(context);
    final media = MediaQuery.of(context);
    final touch = tfIsTouchPlatform(context);
    final handleZone = touch ? TfTouchTarget.android : TfSize.m;
    final bottomInset = media.viewInsets.bottom > media.padding.bottom
        ? media.viewInsets.bottom
        : media.padding.bottom;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : media.size.height;
        final fixedMax = available * 0.92;
        final snapHeight = _sizes[_snap] * available;

        final handle = Semantics(
          container: true,
          button: _hasSnaps,
          label: widget.handleLabel,
          excludeSemantics: _hasSnaps,
          child: TfInteractive(
            expandHitArea: false,
            onActivate: _hasSnaps ? _cycle : null,
            cursor: _hasSnaps ? SystemMouseCursors.click : MouseCursor.defer,
            builder: (context, state) => SizedBox(
              height: handleZone,
              width: double.infinity,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.borderInteractive,
                    borderRadius: BorderRadius.circular(TfRadius.sm),
                    boxShadow: tfFocusRing(c, focused: state.focused),
                  ),
                  child: const SizedBox(width: TfSize.m, height: TfSpacing.s2),
                ),
              ),
            ),
          ),
        );

        // The whole header (handle and title) is the drag area; the content
        // below it scrolls on its own.
        final header = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: (_) => setState(() => _dragging = true),
          onVerticalDragUpdate: (d) => setState(() {
            _drag = _hasSnaps
                ? _drag + d.delta.dy
                : (_drag + d.delta.dy).clamp(0.0, double.infinity);
          }),
          onVerticalDragEnd: (d) =>
              _end(d.velocity.pixelsPerSecond.dy, available),
          onVerticalDragCancel: () => setState(() {
            _dragging = false;
            _drag = 0;
          }),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              handle,
              if (widget.title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TfSpacing.s5,
                    0,
                    TfSpacing.s5,
                    TfSpacing.s3,
                  ),
                  child: Text(
                    widget.title!,
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ),
            ],
          ),
        );

        final body = Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(child: widget.child),
        );

        final Widget sheet;
        if (_hasSnaps) {
          final height = (snapHeight - _drag).clamp(0.0, available);
          sheet = AnimatedContainer(
            duration: _dragging ? Duration.zero : motion.base,
            curve: motion.standard,
            height: height,
            child: _frame(c, Column(children: [header, Expanded(child: body)])),
          );
        } else {
          sheet = Transform.translate(
            offset: Offset(0, _drag),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: fixedMax),
              child: _frame(
                c,
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [header, Flexible(child: body)],
                ),
              ),
            ),
          );
        }
        return Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: sheet,
          ),
        );
      },
    );
  }

  Widget _frame(TfColorSet c, Widget child) => Material(
        color: c.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(TfRadius.xl),
          ),
          side: BorderSide(color: c.borderDivider),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      );
}

/// Route for a sheet-like page that slides up from the bottom.
Route<T> tfSheetRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required String dismissLabel,
  bool dismissible = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final density = TfDensityScope.of(context);
  final motion = TfMotion.of(context);
  final colors = TfColorSet.of(context);
  return TfOverlayRoute<T>(
    reverseDuration: motion.base,
    barrierDismissible: dismissible,
    barrierLabel: dismissLabel,
    barrierColor: colors.scrim,
    transitionDuration: motion.slow,
    pageBuilder: (ctx, _, __) => themes.wrap(
      TfDensityScope(
        density: density,
        child: TfDismissOnEscape(child: Builder(builder: builder)),
      ),
    ),
    transitionBuilder: (ctx, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: motion.emphasized,
        reverseCurve: motion.exit,
      );
      if (!motion.allowsMovement) {
        return FadeTransition(opacity: curved, child: child);
      }
      // Rises from the bottom edge, where the trigger bar sits, growing
      // slightly from its bottom centre as it fades in.
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0, 0.6),
          reverseCurve: const Interval(0.4, 1),
        ),
        child: ScaleTransition(
          alignment: Alignment.bottomCenter,
          scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Opens a bottom sheet around [builder]'s content and resolves with the value
/// the content pops. See the library comment for [snapSizes].
///
/// [dismissLabel] names the scrim for assistive technology ("Close").
Future<T?> showTfSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  required String dismissLabel,
  String? title,
  String? handleLabel,
  List<double>? snapSizes,
  int initialSnap = 0,
}) =>
    tfPushOverlay<T>(
      context,
      () => tfSheetRoute<T>(
        context,
        dismissLabel: dismissLabel,
        builder: (ctx) => TfSheetSurface(
          title: title,
          handleLabel: handleLabel,
          snapSizes: snapSizes,
          initialSnap: initialSnap,
          child: Builder(builder: builder),
        ),
      ),
    );
