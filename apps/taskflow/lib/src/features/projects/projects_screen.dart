import 'package:flutter/widgets.dart';
import 'package:tf_ui/tf_ui.dart';

import '../placeholder_screen.dart';

/// Placeholder for the projects destination; the real screen arrives in a later
/// phase.
class ProjectsScreen extends StatelessWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const PlaceholderScreen(destination: TfDestination.projects);
}
