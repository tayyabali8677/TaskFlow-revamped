import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../placeholder_screen.dart';

/// Placeholder for `/tags`; the real screen is P1-T17.
class TagsScreen extends StatelessWidget {
  const TagsScreen({super.key});

  @override
  Widget build(BuildContext context) => RoutePlaceholderScreen(
        key: const ValueKey('tags'),
        title: context.l10n.tagsTitle,
      );
}
