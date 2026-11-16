/// Starter templates for a first project (P16-K4): the built-in project
/// templates of the templates system, offered where a project is begun (the
/// empty Projects screen and the new-project form).
///
/// Nothing is created by showing them. "Use" opens the templates screen's own
/// apply dialog, which shows what will be made and asks for the name and the
/// start date; only its confirm writes, all or nothing.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_data/tf_data.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_routes.dart' show TemplateKind, TemplatesRoute;
import '../templates/templates_actions.dart';
import '../templates/templates_providers.dart';

/// The built-in project templates, live; the built-ins are seeded first.
final starterTemplatesProvider =
    Provider.autoDispose<AsyncValue<List<TemplateRow>>>((ref) {
  final seeded = ref.watch(builtInTemplatesProvider);
  final all = ref.watch(templatesProvider(TemplateKind.project));
  if (seeded.isLoading && !all.hasValue) return const AsyncLoading();
  return all.whenData((rows) => [
        for (final t in rows)
          if (t.isBuiltin) t,
      ]);
});

/// A short list of starter templates, each with a Use button. Shows nothing
/// while loading or when the templates cannot be read: the plain "New
/// project" path is always there beside it.
class StarterTemplates extends ConsumerWidget {
  const StarterTemplates({super.key, this.onUse, this.showHeading = true});

  /// Called with the chosen template instead of opening the apply dialog
  /// here (the form closes itself first).
  final void Function(TemplateRow template)? onUse;
  final bool showHeading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final rows = ref.watch(starterTemplatesProvider).value ?? const [];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const ValueKey('projects-starters'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeading) ...[
          Semantics(
            header: true,
            child: Text(
              l10n.projectsStartersTitle,
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            l10n.projectsStartersBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
          const SizedBox(height: TfSpacing.s3),
        ],
        for (final t in rows)
          _StarterRow(
            template: t,
            onUse: () => onUse != null
                ? onUse!(t)
                : TemplatesActions(context, ref).use(t),
          ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TfButton.tertiary(
            key: const ValueKey('projects-starters-all'),
            label: l10n.projectsStartersAll,
            onPressed: () =>
                const TemplatesRoute(kind: TemplateKind.project).go(context),
          ),
        ),
      ],
    );
  }
}

class _StarterRow extends StatelessWidget {
  const _StarterRow({required this.template, required this.onUse});

  final TemplateRow template;
  final VoidCallback onUse;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final description = template.description ?? '';
    return Padding(
      key: ValueKey('projects-starter-${template.id}'),
      padding: const EdgeInsets.only(bottom: TfSpacing.s3),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(template.name, style: theme.textTheme.bodyLarge),
                if (description.isNotEmpty)
                  Text(
                    description,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: TfSpacing.s3),
          TfButton.secondary(
            label: l10n.projectsStarterUse,
            semanticLabel: l10n.projectsStarterUseLabel(template.name),
            onPressed: onUse,
          ),
        ],
      ),
    );
  }
}

/// The starters in a dialog, for the new-project form: resolves with the
/// chosen template, or null.
Future<TemplateRow?> showStarterTemplatePicker(BuildContext context) {
  final l10n = context.l10n;
  return showTfDialog<TemplateRow>(
    context,
    barrierDismissible: true,
    barrierLabel: l10n.commonClose,
    builder: (ctx) => TfDialog(
      title: l10n.projectsStartersTitle,
      message: l10n.projectsStartersBody,
      body: StarterTemplates(
        showHeading: false,
        onUse: (t) => Navigator.of(ctx).pop(t),
      ),
      actions: [
        TfButton.secondary(
          label: l10n.projectsCancel,
          onPressed: () => Navigator.of(ctx).pop(),
        ),
      ],
    ),
  );
}
