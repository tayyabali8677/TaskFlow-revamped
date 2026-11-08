/// Settings > Modules and setup (P7-T41): show or hide a module at any time,
/// remove the sample data, run the first-run flow again.
///
/// Hiding a module only takes it out of the navigation. Its data is never
/// touched, and showing it again brings everything back.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../settings/data_backup/confirm_dialog.dart';
import '../settings/data_backup/shared_widgets.dart';
import 'module_chooser.dart';
import 'modules.dart';
import 'onboarding_providers.dart';

class ModulesSettingsScreen extends ConsumerStatefulWidget {
  const ModulesSettingsScreen({super.key});

  @override
  ConsumerState<ModulesSettingsScreen> createState() =>
      _ModulesSettingsScreenState();
}

class _ModulesSettingsScreenState extends ConsumerState<ModulesSettingsScreen> {
  bool _saving = false;
  String? _notice;
  bool _noticeIsError = false;

  Future<void> _set(AppModule module, bool enabled) async {
    if (_saving) return;
    final saveFailed = context.l10n.modulesSaveFailed;
    setState(() {
      _saving = true;
      _notice = null;
    });
    String? failed;
    try {
      await ref
          .read(onboardingActionsProvider)
          .setModuleEnabled(module, enabled);
    } on Object {
      failed = saveFailed;
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _notice = failed;
      _noticeIsError = failed != null;
    });
  }

  Future<void> _removeSample(SampleIds ids) async {
    final l10n = context.l10n;
    final ok = await showConfirmDialog(
      context,
      title: l10n.modulesSampleRemoveTitle,
      body: l10n.modulesSampleRemoveBody,
      confirmLabel: l10n.modulesSampleRemoveConfirm,
      destructive: true,
    );
    if (!ok || !mounted) return;
    String text;
    var error = false;
    try {
      final n = await ref.read(onboardingActionsProvider).removeSampleData();
      if (!mounted) return;
      text = l10n.modulesSampleRemoved(n);
    } on Object {
      if (!mounted) return;
      text = l10n.modulesSampleRemoveFailed;
      error = true;
    }
    setState(() {
      _notice = text;
      _noticeIsError = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final selection = ref.watch(moduleSelectionProvider);
    final sample = ref.watch(sampleDataProvider).asData?.value;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const ValueKey('modules-settings-screen'),
          padding: const EdgeInsets.all(TfSpacing.s6),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                label: l10n.dataBackupBackToSettings,
                onPressed: () =>
                    context.go(destinationPath(TfDestination.settings)),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              header: true,
              child: Text(
                l10n.modulesTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Text(l10n.modulesIntro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.modulesDataSafe,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s5),
            if (_notice != null) ...[
              InlineNotice(isError: _noticeIsError, text: _notice!),
              const SizedBox(height: TfSpacing.s5),
            ],
            selection.when(
              loading: () => TfSkeleton(
                semanticLabel: l10n.modulesLoading,
                child: const Column(
                  children: [
                    TfSkeletonBlock(height: 40),
                    SizedBox(height: TfSpacing.s4),
                    TfSkeletonBlock(height: 40),
                    SizedBox(height: TfSpacing.s4),
                    TfSkeletonBlock(height: 40),
                  ],
                ),
              ),
              error: (error, stack) => TfErrorState.component(
                title: l10n.modulesErrorTitle,
                message: l10n.modulesErrorBody,
                retryLabel: l10n.modulesRetry,
                onRetry: () => ref.invalidate(moduleSelectionProvider),
              ),
              data: (value) => ModuleChooser(
                selection: value,
                onChanged: _saving ? null : (m, on) => unawaited(_set(m, on)),
              ),
            ),
            const GroupDivider(),
            if (sample != null) ...[
              SubHeading(l10n.modulesSampleTitle),
              const SizedBox(height: TfSpacing.s2),
              Text(
                l10n.modulesSampleBody(sample.taskIds.length),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.secondary(
                  label: l10n.modulesSampleRemoveButton,
                  onPressed: () => unawaited(_removeSample(sample)),
                ),
              ),
              const GroupDivider(),
            ],
            SubHeading(l10n.modulesSetupTitle),
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.modulesSetupBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: c.textSecondary,
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.secondary(
                label: l10n.modulesSetupButton,
                onPressed: () => context.go(onboardingPath),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
