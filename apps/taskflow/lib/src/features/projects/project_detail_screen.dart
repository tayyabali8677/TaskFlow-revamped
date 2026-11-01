import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/error_boundary.dart';
import '../../core/routes/route_ids.dart';
import '../../core/routes/unavailable_route_state.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../placeholder_screen.dart';
import 'projects_providers.dart';

/// Placeholder for `/projects/:id`; the real screen is P1-T15. Handles a
/// malformed, unknown or deleted id with [UnavailableRouteState].
class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    void toList() => const ProjectsRoute().go(context);
    Widget unavailable() => UnavailableRouteState(
          actionLabel: l10n.routeUnavailableGoToProjects,
          onAction: toList,
        );

    final id = validRouteId(projectId);
    if (id == null) return unavailable();
    return ErrorBoundary(
      value: ref.watch(projectByIdProvider(id)),
      reportAs: 'ProjectDetailScreen',
      onRetry: () => ref.invalidate(projectsAllProvider),
      onBack: toList,
      data: (context, project) => project == null
          ? unavailable()
          : RoutePlaceholderScreen(
              key: ValueKey('project-detail:$id'),
              title: l10n.projectsDetailTitle,
            ),
    );
  }
}
