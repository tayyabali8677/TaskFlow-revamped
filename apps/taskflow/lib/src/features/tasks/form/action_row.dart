/// Buttons side by side when they fit (three at desktop width, two on a
/// phone), stacked when they do not. Buttons
/// fill their width, so in a plain `Wrap` each would take a whole line.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children});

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
          final need = children.length * _minButtonWidth * scale +
              (children.length - 1) * TfSpacing.s3;
          if (box.maxWidth >= need) {
            return Row(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0) const SizedBox(width: TfSpacing.s3),
                  Expanded(child: children[i]),
                ],
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: TfSpacing.s3),
                children[i],
              ],
            ],
          );
        },
      );
}
