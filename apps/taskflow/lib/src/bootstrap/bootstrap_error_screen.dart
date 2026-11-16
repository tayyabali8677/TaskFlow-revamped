/// ST-05: shown when the database cannot be opened at launch. It builds its
/// own [MaterialApp] because it replaces the whole app: no router, theme or
/// localisation above it can be assumed.
///
/// It never shows exception text. It offers real ways out (try again, set the
/// damaged file aside and start empty, or set it aside and go and restore a
/// backup) and never deletes the file; the choices depend on why it failed
/// (`classifyStartupError`).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../core/errors/storage_errors.dart';
import '../di/health_providers.dart';
import '../di/providers.dart';
import '../l10n/l10n.dart';

Widget _frame({required Widget home}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TfTheme.light(),
      darkTheme: TfTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

/// ST-05 and its siblings: the database could not be opened. What is offered
/// depends on why ([classifyStartupError]).
class BootstrapErrorScreen extends ConsumerWidget {
  const BootstrapErrorScreen({super.key, required this.error});

  /// Only used to decide which screen to show; never displayed.
  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _frame(
        home: _Recovery(problem: classifyStartupError(error)),
      );
}

class _Recovery extends ConsumerStatefulWidget {
  const _Recovery({required this.problem});

  final StartupProblem problem;

  @override
  ConsumerState<_Recovery> createState() => _RecoveryState();
}

class _RecoveryState extends ConsumerState<_Recovery> {
  bool _busy = false;
  bool _failed = false;

  void _retry() => ref.invalidate(databaseProvider);

  /// Sets the damaged file aside, then lets the app open on a fresh database.
  /// [restore] makes it open on Data and backup so a backup can be chosen.
  Future<void> _startFresh({required bool restore}) async {
    final l10n = context.l10n;
    final confirmed = await showTfConfirmDialog(
      context,
      title: l10n.sysstFreshConfirmTitle,
      message: l10n.sysstFreshConfirmBody,
      confirmLabel: l10n.sysstFreshConfirm,
      cancelLabel: l10n.sysstCancel,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await ref.read(databaseRecoveryProvider).setAside();
      if (restore) {
        ref.read(startLocationProvider.notifier).set('/settings/data-backup');
      }
      ref.invalidate(databaseProvider);
    } on Object {
      if (mounted) {
        setState(() {
          _busy = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final problem = widget.problem;
    final backups = ref.watch(backupCountProvider);

    final (String title, String body) = switch (problem) {
      StartupProblem.corrupt => (l10n.sysstCorruptTitle, l10n.sysstCorruptBody),
      StartupProblem.storageFull => (l10n.sysstFullTitle, l10n.sysstFullBody),
      StartupProblem.other => (
          l10n.bootstrapErrorTitle,
          l10n.bootstrapErrorBody,
        ),
    };

    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              key: const ValueKey('recovery-screen'),
              padding: const EdgeInsets.all(TfSpacing.s6),
              children: [
                Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.headlineMedium),
                ),
                const SizedBox(height: TfSpacing.s4),
                Text(body, style: theme.textTheme.bodyLarge),
                if (problem == StartupProblem.corrupt) ...[
                  const SizedBox(height: TfSpacing.s4),
                  Text(
                    backups.when(
                      data: (n) => n == null
                          ? l10n.sysstBackupsUnknown
                          : l10n.sysstBackupsFound(n),
                      error: (_, __) => l10n.sysstBackupsUnknown,
                      loading: () => '',
                    ),
                    style: theme.textTheme.bodyLarge,
                  ),
                ],
                const SizedBox(height: TfSpacing.s5),
                if (_busy)
                  Semantics(
                    liveRegion: true,
                    label: l10n.sysstRecovering,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(
                          color: c.accentFill,
                          backgroundColor: c.surfaceSubtle,
                        ),
                        const SizedBox(height: TfSpacing.s2),
                        Text(l10n.sysstRecovering),
                      ],
                    ),
                  )
                else ...[
                  if (_failed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: TfSpacing.s4),
                      child: TfValidationMessage(
                        kind: TfValidationKind.error,
                        message: l10n.sysstRecoverFailed,
                      ),
                    ),
                  if (problem == StartupProblem.corrupt) ...[
                    TfButton.primary(
                      label: l10n.sysstRestoreAction,
                      onPressed: () => _startFresh(restore: true),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: TfSpacing.s2,
                        bottom: TfSpacing.s4,
                      ),
                      child: Text(
                        l10n.sysstRestoreHint,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: c.textSecondary,
                        ),
                      ),
                    ),
                    TfButton.secondary(
                      label: l10n.sysstFreshAction,
                      onPressed: () => _startFresh(restore: false),
                    ),
                    const SizedBox(height: TfSpacing.s4),
                    TfButton.tertiary(
                      label: l10n.sysstRetry,
                      onPressed: _retry,
                    ),
                  ] else
                    TfButton.primary(
                      label: l10n.sysstRetry,
                      onPressed: _retry,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
