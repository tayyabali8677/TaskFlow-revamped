import 'package:flutter/widgets.dart';

/// A screen header (title, actions, filters) above an `Expanded` body.
///
/// At a big text scale or in a long language the header can be taller than the
/// window, and a `Column` then overflows. This caps the header at [fraction] of
/// the window height and lets it scroll inside that, so the body always keeps
/// the rest. A header that fits is laid out exactly as before.
class CappedHeader extends StatelessWidget {
  const CappedHeader({required this.child, this.fraction = 0.35, super.key});

  final Widget child;

  /// The most of the window height the header may take.
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * fraction,
      ),
      child: SingleChildScrollView(child: child),
    );
  }
}
