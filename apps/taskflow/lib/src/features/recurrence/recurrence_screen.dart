import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../placeholder_screen.dart';

/// Placeholder for `/recurrence`; the real screen is P1-T18.
class RecurrenceScreen extends StatelessWidget {
  const RecurrenceScreen({super.key});

  @override
  Widget build(BuildContext context) => RoutePlaceholderScreen(
        key: const ValueKey('recurrence'),
        title: context.l10n.recurrenceTitle,
      );
}
