/// The Gantt roadmap (S-33): every dated task, grouped by project or area,
/// with dependency arrows, a critical path highlight and drag to reschedule.
///
/// A sibling route of Projects (`/roadmap`), so a module hidden by module
/// enablement takes it away with the rest of Projects.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../core/errors/error_boundary.dart';
import '../../di/canvas_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_routes.dart';
import '../tasks/timeline/gantt_panel.dart';

class RoadmapScreen extends ConsumerWidget {
  const RoadmapScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tasks = ref.watch(datedTasksProvider(null));
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width < 600 ? TfSpacing.s5 : TfSpacing.s6;
    return Padding(
      padding: EdgeInsets.fromLTRB(gutter, gutter, gutter, TfSpacing.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: TfSpacing.s4,
            runSpacing: TfSpacing.s3,
            children: [
              Semantics(
                header: true,
                child: Text(
                  l10n.ganttTitle,
                  style: Theme.of(context).textTheme.headlineLarge,
                ),
              ),
              TfButton.tertiary(
                key: const ValueKey('roadmap-projects-link'),
                label: l10n.ganttProjectsLink,
                onPressed: () => goBackOr(context, const ProjectsRoute()),
              ),
            ],
          ),
          const SizedBox(height: TfSpacing.s4),
          Expanded(
            child: ErrorBoundary<List<TaskRow>>(
              value: tasks,
              reportAs: 'Roadmap',
              onRetry: () => ref.invalidate(datedTasksProvider(null)),
              data: (context, rows) => GanttPanel(
                key: const ValueKey('roadmap'),
                tasks: rows,
                roadmap: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
