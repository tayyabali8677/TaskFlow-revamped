import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../placeholder_screen.dart';

/// Placeholder for `/areas` and `/areas/:id`; the real screen is P1-T16.
class AreasScreen extends StatelessWidget {
  const AreasScreen({super.key, this.areaId});

  /// The area the route named, if any.
  final String? areaId;

  @override
  Widget build(BuildContext context) => RoutePlaceholderScreen(
        key: ValueKey('areas:${areaId ?? ''}'),
        title: context.l10n.areasTitle,
      );
}
