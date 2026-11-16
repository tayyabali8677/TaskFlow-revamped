/// The strike-through of a completed title (P16-L4).
///
/// When [struck] turns true while the widget is on screen, the line draws
/// across the title from the start edge to the end edge over `base` (200 ms,
/// right to left in RTL). A title that is already struck when the widget first
/// builds, or that scrolls into view struck, shows its line at once: nothing
/// animates on first paint (TOKENS 17.4). Un-completing removes the line at
/// once. Under reduced motion every change is instant (17.5).
///
/// [child] is a `Text` (or any widget that reads `DefaultTextStyle`): the line
/// is drawn by Flutter's own `TextDecoration.lineThrough`, so it sits exactly
/// where a plain struck title would put it, on every line of a wrapped title.
/// While the sweep runs a second, glyph-transparent copy of [child] draws only
/// the line, clipped to the swept part.
library;

import 'package:flutter/material.dart';

import '../tokens/motion.dart';

class TfStrikeSweep extends StatefulWidget {
  const TfStrikeSweep({
    super.key,
    required this.struck,
    required this.color,
    required this.child,
  });

  /// Whether the title is struck through.
  final bool struck;

  /// The colour of the line.
  final Color color;

  final Widget child;

  @override
  State<TfStrikeSweep> createState() => _TfStrikeSweepState();
}

class _TfStrikeSweepState extends State<TfStrikeSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    value: widget.struck ? 1 : 0,
  );

  @override
  void didUpdateWidget(TfStrikeSweep old) {
    super.didUpdateWidget(old);
    if (old.struck == widget.struck) return;
    if (!widget.struck) {
      _sweep.value = 0;
      return;
    }
    final motion = TfMotion.of(context);
    if (!motion.allowsMovement) {
      _sweep.value = 1;
      return;
    }
    _sweep.duration = motion.base;
    _sweep.forward(from: 0);
  }

  @override
  void dispose() {
    _sweep.dispose();
    super.dispose();
  }

  TextStyle _line(Color? glyph) => TextStyle(
        color: glyph,
        decoration: TextDecoration.lineThrough,
        decorationColor: widget.color,
      );

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _sweep,
      child: widget.child,
      builder: (context, child) {
        final p = _sweep.value;
        if (p >= 1) {
          return DefaultTextStyle.merge(style: _line(null), child: child!);
        }
        if (p <= 0) return child!;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        final curved = Curves.easeOutCubic.transform(p);
        return Stack(
          children: [
            child!,
            Positioned.fill(
              child: ExcludeSemantics(
                child: ClipRect(
                  clipper: _SweepClipper(curved, rtl),
                  child: DefaultTextStyle.merge(
                    style: _line(Colors.transparent),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SweepClipper extends CustomClipper<Rect> {
  const _SweepClipper(this.progress, this.rtl);

  final double progress;
  final bool rtl;

  @override
  Rect getClip(Size size) {
    final w = size.width * progress;
    return rtl
        ? Rect.fromLTRB(size.width - w, 0, size.width, size.height)
        : Rect.fromLTWH(0, 0, w, size.height);
  }

  @override
  bool shouldReclip(_SweepClipper old) =>
      old.progress != progress || old.rtl != rtl;
}
