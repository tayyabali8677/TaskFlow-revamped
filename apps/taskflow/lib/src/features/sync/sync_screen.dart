/// Settings > Sync (route `/settings/sync`). Before set-up it is the pairing
/// flow; afterwards it is status, devices, health and what needs a look.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/sync_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import 'sync_dashboard.dart';
import 'sync_setup.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(syncSettingsProvider);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const ValueKey('sync-screen'),
          padding: const EdgeInsets.all(TfSpacing.s6),
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.tertiary(
                label: l10n.syncBack,
                onPressed: () =>
                    context.go(destinationPath(TfDestination.settings)),
              ),
            ),
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              header: true,
              child: Text(
                l10n.syncTitle,
                style: Theme.of(context).textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s4),
            settings.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, __) => Text(l10n.syncLoadFailed),
              data: (s) =>
                  s.isSetUp ? SyncDashboard(settings: s) : const SyncSetup(),
            ),
          ],
        ),
      ),
    );
  }
}
