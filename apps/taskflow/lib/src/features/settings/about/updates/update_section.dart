/// The Updates block of About (S-96, P15-T09) and the weekly check the
/// shell runs when the person turned it on.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../../di/platform.dart';
import '../../../../di/url_opener.dart';
import '../../../../l10n/l10n.dart';
import '../../../../router/app_router.dart';
import '../../data_backup/formatting.dart';
import '../../settings_page.dart';
import 'update_controller.dart';
import 'update_manifest.dart';

class UpdateSection extends ConsumerStatefulWidget {
  const UpdateSection({super.key});

  @override
  ConsumerState<UpdateSection> createState() => _UpdateSectionState();
}

class _UpdateSectionState extends ConsumerState<UpdateSection> {
  bool _openFailed = false;

  Future<void> _open(Uri url) async {
    final ok = await ref.read(urlOpenerProvider).open(url);
    if (mounted) setState(() => _openFailed = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final c = TfColorSet.of(context);
    final secondary = text.bodyMedium?.copyWith(color: c.textSecondary);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final s = ref.watch(updateCheckProvider);
    final controller = ref.read(updateCheckProvider.notifier);
    final material = MaterialLocalizations.of(context);
    String when(DateTime t) {
      final local = t.toLocal();
      return '${material.formatMediumDate(local)} '
          '${material.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
    }

    final result = s.result;
    final Widget? outcome = s.checking
        ? Text(l10n.updChecking, key: const ValueKey('upd-checking'))
        : switch (result) {
            null => null,
            UpdateUpToDate(:final installed) => Text(
                l10n.updUpToDate(installed.version, '${installed.build}'),
                key: const ValueKey('upd-up-to-date'),
              ),
            UpdateAvailable(:final manifest, :final asset) => _Available(
                manifest: manifest,
                asset: asset,
                android: android,
                onOpen: _open,
              ),
            UpdateOffline() => Text(
                l10n.updOffline,
                key: const ValueKey('upd-offline'),
              ),
            UpdateBadData() => Text(
                l10n.updBadData,
                key: const ValueKey('upd-bad-data'),
              ),
            UpdateServerError(:final status) => Text(
                l10n.updServerError(status),
                key: const ValueKey('upd-server-error'),
              ),
            UpdateNoInstalledVersion() => Text(
                l10n.updNoVersion,
                key: const ValueKey('upd-no-version'),
              ),
          };

    return SettingsBlock(
      title: l10n.aboutUpdatesTitle,
      body: android ? l10n.aboutUpdatesAndroid : l10n.aboutUpdatesDesktop,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: IntrinsicWidth(
              child: TfButton.secondary(
                key: const ValueKey('upd-check'),
                label: l10n.aboutUpdatesCheck,
                disabledReason: s.checking ? l10n.updChecking : null,
                onPressed: s.checking ? null : controller.check,
              ),
            ),
          ),
          if (outcome != null) ...[
            const SizedBox(height: TfSpacing.s3),
            Semantics(
              liveRegion: true,
              child: DefaultTextStyle.merge(
                style: text.bodyLarge,
                child: outcome,
              ),
            ),
          ],
          if (_openFailed) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.updOpenFailed,
              key: const ValueKey('upd-open-failed'),
              style: text.bodyMedium,
            ),
          ],
          if (s.lastChecked != null) ...[
            const SizedBox(height: TfSpacing.s2),
            Text(
              l10n.updLastChecked(when(s.lastChecked!)),
              key: const ValueKey('upd-last'),
              style: secondary,
            ),
          ],
          const SizedBox(height: TfSpacing.s4),
          TfToggle(
            key: const ValueKey('upd-auto'),
            value: s.autoCheck,
            label: l10n.updAutoLabel,
            onChanged: s.loaded ? controller.setAutoCheck : null,
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(l10n.updPrivacy, style: secondary),
        ],
      ),
    );
  }
}

class _Available extends StatelessWidget {
  const _Available({
    required this.manifest,
    required this.asset,
    required this.android,
    required this.onOpen,
  });

  final UpdateManifest manifest;
  final UpdateAsset? asset;
  final bool android;
  final ValueChanged<Uri> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = Theme.of(context).textTheme;
    final secondary =
        text.bodyMedium?.copyWith(color: TfColorSet.of(context).textSecondary);
    final notes =
        manifest.notesFor(Localizations.localeOf(context).languageCode);
    final a = asset;
    final page = manifest.page;
    return Column(
      key: const ValueKey('upd-available'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.updAvailable(manifest.version.version),
          style: text.titleMedium,
        ),
        if (manifest.published != null)
          Text(l10n.updPublished(manifest.published!), style: secondary),
        const SizedBox(height: TfSpacing.s2),
        Text(l10n.updNotesTitle, style: text.labelLarge),
        Text(
          notes ?? l10n.updNoNotes,
          key: const ValueKey('upd-notes'),
          style: text.bodyMedium,
        ),
        const SizedBox(height: TfSpacing.s3),
        if (a == null)
          Text(
            l10n.updNoAsset,
            key: const ValueKey('upd-no-asset'),
            style: text.bodyMedium,
          )
        else ...[
          if (a.size != null)
            Text(l10n.updSize(formatBytes(l10n, a.size!)), style: secondary),
          SelectableText(
            l10n.updChecksum(a.sha256),
            key: const ValueKey('upd-sha'),
            style: secondary,
          ),
          const SizedBox(height: TfSpacing.s2),
          Text(
            android ? l10n.updHowAndroid : l10n.updHowDesktop,
            style: text.bodyMedium,
          ),
        ],
        const SizedBox(height: TfSpacing.s3),
        Wrap(
          spacing: TfSpacing.s3,
          runSpacing: TfSpacing.s2,
          children: [
            if (a != null)
              IntrinsicWidth(
                child: TfButton.primary(
                  key: const ValueKey('upd-get'),
                  label: l10n.updGet,
                  onPressed: () => onOpen(a.url),
                ),
              ),
            if (page != null)
              IntrinsicWidth(
                child: TfButton.tertiary(
                  key: const ValueKey('upd-page'),
                  label: l10n.updOpenPage,
                  onPressed: () => onOpen(page),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Runs the weekly check once when the shell first appears, if the person
/// turned it on, and says so only when a newer release exists.
class UpdateAutoCheck extends ConsumerStatefulWidget {
  const UpdateAutoCheck({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateAutoCheck> createState() => _UpdateAutoCheckState();
}

class _UpdateAutoCheckState extends ConsumerState<UpdateAutoCheck> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    if (!mounted) return;
    final result =
        await ref.read(updateCheckProvider.notifier).autoCheckIfDue();
    if (!mounted || result is! UpdateAvailable) return;
    final l10n = context.l10n;
    final router = GoRouter.maybeOf(context);
    TfOverlayScope.maybeOf(context)?.showToast(
      TfToastData(
        message: l10n.updToast(result.manifest.version.version),
        dismissLabel: l10n.commonDismiss,
        actionLabel: router == null ? null : l10n.updToastAction,
        onAction: router == null
            ? null
            : () => router.go(
                  '${destinationPath(TfDestination.settings)}/$aboutPath',
                ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
