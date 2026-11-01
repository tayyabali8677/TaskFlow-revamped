/// Buttons side by side when there is room, stacked when there is not. Buttons
/// fill their width, so in a plain `Wrap` each would take a whole line.
library;

import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

class ActionRow extends StatelessWidget {
  const ActionRow({super.key, required this.children});

  /// Leftmost first; the primary action last (it ends up bottom-most when
  /// stacked, where the thumb is).
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          if (box.maxWidth >= 440) {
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
