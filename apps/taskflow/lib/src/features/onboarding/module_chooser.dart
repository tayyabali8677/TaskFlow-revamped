/// The list of modules with a box each, shared by first-run setup and
/// Settings > Modules and setup (P7-T41).
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import 'modules.dart';

/// One line saying what a module is for.
String moduleDescription(AppLocalizations l10n, AppModule module) =>
    switch (module) {
      AppModule.inbox => l10n.onboardModuleInbox,
      AppModule.calendar => l10n.onboardModuleCalendar,
      AppModule.projects => l10n.onboardModuleProjects,
      AppModule.habits => l10n.onboardModuleHabits,
      AppModule.focus => l10n.onboardModuleFocus,
      AppModule.notes => l10n.onboardModuleNotes,
      AppModule.finance => l10n.onboardModuleFinance,
      AppModule.analytics => l10n.onboardModuleAnalytics,
      AppModule.automations => l10n.onboardModuleAutomations,
    };

class ModuleChooser extends StatelessWidget {
  const ModuleChooser({
    super.key,
    required this.selection,
    required this.onChanged,
  });

  final ModuleSelection selection;

  /// Null disables every box (a change is being saved).
  final void Function(AppModule module, bool enabled)? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final module in AppModule.values)
          Padding(
            key: ValueKey('module-${module.name}'),
            padding: const EdgeInsets.only(bottom: TfSpacing.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TfCheckbox(
                  value: selection.isEnabled(module),
                  label: destinationLabel(context, module.destination),
                  onChanged: onChanged == null
                      ? null
                      : (v) => onChanged!(module, v ?? false),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: TfCheckbox.boxSize + TfSpacing.s3,
                    top: TfSpacing.s1,
                  ),
                  child: Text(
                    moduleDescription(l10n, module),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
