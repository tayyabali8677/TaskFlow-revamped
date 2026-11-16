/// Buttons side by side when they fit (three at desktop width, two on a
/// phone), stacked when they do not. Buttons
/// fill their width, so in a plain `Wrap` each would take a whole line.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children, this.leading});

  /// A quiet extra action (a tertiary "More options"). With the others it
  /// leads the row when everything fits; when it does not, it takes a line of
  /// its own at the start and [children] still share the next one, so a phone
  /// shows two buttons and a link, not three stacked bars.
  final Widget? leading;

  /// Leftmost first; the primary action last (it ends up bottom-most when
  /// stacked, where the thumb is).
  final List<Widget> children;

  /// What one button needs at normal text size to show a short label.
  static const double _minButtonWidth = 132;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          // Larger text needs wider buttons: at 2x two buttons no longer
          // share a phone's width, and then they stack.
          final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
          double needFor(int n) =>
              n * _minButtonWidth * scale + (n - 1) * TfSpacing.s3;
          final all = [if (leading != null) leading!, ...children];
          if (leading != null &&
              box.maxWidth < needFor(all.length) &&
              box.maxWidth >= needFor(children.length)) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IntrinsicWidth(child: leading),
                ),
                const SizedBox(height: TfSpacing.s3),
                Row(
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(width: TfSpacing.s3),
                      Expanded(child: children[i]),
                    ],
                  ],
                ),
              ],
            );
          }
          final need = needFor(all.length);
          if (box.maxWidth >= need) {
            return Row(
              children: [
                for (var i = 0; i < all.length; i++) ...[
                  if (i > 0) const SizedBox(width: TfSpacing.s3),
                  Expanded(child: all[i]),
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < all.length; i++) ...[
                if (i > 0) const SizedBox(height: TfSpacing.s3),
                all[i],
              ],
            ],
          );
        },
      );
}
