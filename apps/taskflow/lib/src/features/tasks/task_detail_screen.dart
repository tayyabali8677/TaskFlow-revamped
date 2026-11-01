import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../placeholder_screen.dart';
import 'tasks_providers.dart';

/// Placeholder for `/tasks/:id`; the real detail panel is P1-T10. The key
/// carries the id so route tests can tell which task the router resolved.
///
/// Already handles the three ways the id can be wrong, which the real screen
/// keeps: malformed (not a UUID), unknown, or deleted. All show
/// [UnavailableRouteState] with a way back to the list.
class TaskDetailScreen extends ConsumerWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void toList() => const TasksRoute().go(context);
    Widget unavailable() => UnavailableRouteState(
          actionLabel: l10n.routeUnavailableGoToTasks,
          onAction: toList,
        );

    final id = validRouteId(taskId);
    if (id == null) return unavailable();
    return ErrorBoundary(
      value: ref.watch(taskByIdProvider(id)),
      reportAs: 'TaskDetailScreen',
      onRetry: () => ref.invalidate(taskByIdProvider(id)),
      onBack: toList,
      data: (context, task) => task == null
          ? unavailable()
          : RoutePlaceholderScreen(
              key: ValueKey('task-detail:$id'),
              title: l10n.tasksDetailTitle,
            ),
    );
  }
}
