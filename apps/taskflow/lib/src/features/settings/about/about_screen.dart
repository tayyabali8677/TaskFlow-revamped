/// Settings > About (S-96): version, build, platform and database version,
/// what updating means on this platform, the licence viewer, and a
/// "copy diagnostics" that carries no personal data.
///
/// Updates: Windows ships as an installer package and Android as a file or a
/// store listing, so an in-app "check now" is later work (P9). Until then the
/// page says so and the button is disabled with that reason; it never pretends
/// to have checked.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../di/data_providers.dart' show appVersionProvider;
import '../../../di/health_providers.dart';
import '../../../di/platform.dart';
import '../../../l10n/l10n.dart';
import '../data_backup/formatting.dart';
import '../settings_page.dart';

/// Where the clipboard is written; a test replaces it.
typedef ClipboardWriter = Future<void> Function(String text);

class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key, this.packageInfo, this.copy});

  /// Test seam; defaults to the platform's package info.
  final Future<PackageInfo>? packageInfo;

  /// Test seam; defaults to the system clipboard.
  final ClipboardWriter? copy;

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  late Future<PackageInfo> _info = _load();

  Future<PackageInfo> _load() =>
      widget.packageInfo ?? PackageInfo.fromPlatform();

  String _platformName(AppLocalizations l10n) =>
      switch (defaultTargetPlatform) {
        TargetPlatform.windows => l10n.aboutOsWindows,
        TargetPlatform.linux => l10n.aboutOsLinux,
        TargetPlatform.macOS => l10n.aboutOsMac,
        TargetPlatform.android => l10n.aboutOsAndroid,
        _ => l10n.aboutOsOther,
      };

  Future<void> _copyDiagnostics(PackageInfo? info) async {
    final l10n = context.l10n;
    final scope = TfOverlayScope.maybeOf(context);
    final schema = ref.read(schemaVersionProvider).asData?.value;
    final size = ref.read(databaseFileSizeProvider).asData?.value;
    final text = l10n.aboutDiagText(
      info?.version ?? l10n.aboutUnavailable,
      info?.buildNumber ?? l10n.aboutUnavailable,
      _platformName(l10n),
      schema == null ? l10n.aboutUnavailable : '$schema',
      size == null ? l10n.aboutUnavailable : formatBytes(l10n, size),
    );
    var ok = true;
    try {
      await (widget.copy ?? _systemCopy)(text);
    } on Object {
      ok = false;
    }
    scope?.showToast(
      TfToastData(
        message: ok ? l10n.aboutDiagCopied : l10n.aboutDiagFailed,
        dismissLabel: l10n.commonDismiss,
        kind: ok ? TfToastKind.success : TfToastKind.error,
      ),
    );
  }

  static Future<void> _systemCopy(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    final schema = ref.watch(schemaVersionProvider);
    // Watched so it is loaded by the time diagnostics are copied.
    ref.watch(databaseFileSizeProvider);

    return SettingsPage(
      listKey: const ValueKey('about-screen'),
      title: l10n.aboutTitle,
      backLabel: l10n.aboutBack,
      children: [
        FutureBuilder<PackageInfo>(
          future: _info,
          builder: (context, snapshot) {
            final info = snapshot.data;
            final Widget details;
            if (snapshot.hasError) {
              details = TfErrorState.component(
                title: l10n.aboutLoadFailedTitle,
                message: l10n.aboutLoadFailedBody,
                retryLabel: l10n.aboutRetry,
                onRetry: () => setState(() => _info = _load()),
              );
            } else if (info == null) {
              details = TfSkeleton(
                semanticLabel: l10n.aboutTitle,
                child: const TfSkeletonBlock(height: 72),
              );
            } else {
              details = Column(
                children: [
                  _Fact(l10n.aboutVersion, info.version),
                  _Fact(l10n.aboutBuild, info.buildNumber),
                  _Fact(l10n.aboutPlatform, _platformName(l10n)),
                  _Fact(
                    l10n.aboutSchema,
                    schema.asData?.value.toString() ?? l10n.aboutUnavailable,
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SettingsBlock(title: l10n.appName, child: details),
                SettingsBlock(
                  title: l10n.aboutDiagTitle,
                  body: l10n.aboutDiagBody,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TfButton.secondary(
                      label: l10n.aboutDiagCopy,
                      onPressed: () => _copyDiagnostics(info),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
        SettingsBlock(
          title: l10n.aboutUpdatesTitle,
          body: android ? l10n.aboutUpdatesAndroid : l10n.aboutUpdatesDesktop,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TfButton.secondary(
              label: l10n.aboutUpdatesCheck,
              onPressed: null,
              disabledReason: l10n.aboutUpdatesDisabled,
            ),
          ),
        ),
        SettingsBlock(
          title: l10n.aboutLicencesTitle,
          body: l10n.aboutLicencesBody,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TfButton.secondary(
                  label: l10n.aboutLicencesOpen,
                  onPressed: () async {
                    final version = ref.read(appVersionProvider).asData?.value;
                    showLicensePage(
                      context: context,
                      applicationName: l10n.appName,
                      applicationVersion: version,
                    );
                  },
                ),
              ),
              const SizedBox(height: TfSpacing.s3),
              Text(
                l10n.aboutCredits,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: c.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One label and its value, on one line while they fit.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TfSpacing.s2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style:
                  theme.textTheme.bodyLarge?.copyWith(color: c.textSecondary),
            ),
          ),
          const SizedBox(width: TfSpacing.s4),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
