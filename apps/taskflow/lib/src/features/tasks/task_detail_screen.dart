import 'package:flutter/widgets.dart';

import '../../l10n/l10n.dart';
import '../placeholder_screen.dart';

/// Placeholder for `/tasks/:id`; the real detail panel is P1-T10. The key
/// carries the id so route tests can tell which task the router resolved.
class TaskDetailScreen extends StatelessWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context) => RoutePlaceholderScreen(
        key: ValueKey('task-detail:$taskId'),
        title: context.l10n.tasksDetailTitle,
      );
}
