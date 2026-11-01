import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../placeholder_screen.dart';

/// Placeholder for the automations destination; the real screen arrives in a later
/// phase.
class AutomationsScreen extends StatelessWidget {
  const AutomationsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(destination: TfDestination.automations);
}
