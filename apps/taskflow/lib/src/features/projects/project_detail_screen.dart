import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../placeholder_screen.dart';

/// Placeholder for `/projects/:id`; the real screen is P1-T15.
class ProjectDetailScreen extends StatelessWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context) => RoutePlaceholderScreen(
        key: ValueKey('project-detail:$projectId'),
        title: context.l10n.projectsDetailTitle,
      );
}
