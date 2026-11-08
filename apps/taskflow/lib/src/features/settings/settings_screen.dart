import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../di/sync_providers.dart';
import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../../router/app_routes.dart' show EnergyZonesRoute;
import 'data_backup/backup_controller.dart';

/// Settings: Appearance (placeholder), Data and backup (a row that opens the
/// backup and import page), About. About carries the hidden entry to the
/// notification check (long-press the version row; plan decision D16). One
/// scrollable list, so a short window never overflows.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, this.packageInfo});

  /// Test seam; defaults to the platform's package info (the pubspec version).
  final Future<PackageInfo>? packageInfo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    // A failed automatic backup surfaces here, quietly, as a second line on the
    // Data and backup row. Loading and errors show nothing.
    final failed = ref.watch(backupStatusProvider).asData?.value.lastFailure;
    final syncOn = ref.watch(syncSettingsProvider).value?.isSetUp ?? false;
    return ListView(
      key: const ValueKey(TfDestination.settings),
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(
          destinationLabel(context, TfDestination.settings),
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(
          l10n.settingsAppearanceTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: TfSpacing.s2),
        Text(
          l10n.placeholderComingSoon,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.notifsSectionTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        _NavRow(
          title: l10n.notifsRowSettingsTitle,
          body: l10n.notifsRowSettingsBody,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/'
            '$notificationSettingsPath',
          ),
        ),
        _NavRow(
          title: l10n.notifsRowRemindersTitle,
          body: l10n.notifsRowRemindersBody,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/$remindersPath',
          ),
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.energySectionTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        _NavRow(
          title: l10n.energyRowTitle,
          body: l10n.energyRowBody,
          onTap: () => const EnergyZonesRoute().go(context),
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.syncSectionTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        _NavRow(
          title: l10n.syncRowTitle,
          body: syncOn ? l10n.syncRowBodyOn : l10n.syncRowBodyOff,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/$syncPath',
          ),
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.settingsDataTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        _NavRow(
          title: l10n.settingsDataRowTitle,
          body: failed != null
              ? l10n.settingsDataRowBackupFailed
              : l10n.settingsDataRowBody,
          isWarning: failed != null,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/$dataBackupPath',
          ),
        ),
        _NavRow(
          title: l10n.exportRowTitle,
          body: l10n.exportRowBody,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/$exportPath',
          ),
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(l10n.modulesSectionTitle, style: theme.textTheme.titleMedium),
        const SizedBox(height: TfSpacing.s2),
        _NavRow(
          title: l10n.modulesRowTitle,
          body: l10n.modulesRowBody,
          onTap: () => context.go(
            '${destinationPath(TfDestination.settings)}/$modulesPath',
          ),
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(
          l10n.settingsAboutTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: TfSpacing.s2),
        _VersionRow(packageInfo: packageInfo),
      ],
    );
  }
}

/// The version line. Its own widget so the platform call is made when the row
/// is built (a long page builds it lazily), not every time Settings rebuilds:
/// a future created in a build and never listened to would report its failure
/// to nobody.
class _VersionRow extends StatefulWidget {
  const _VersionRow({this.packageInfo});

  final Future<PackageInfo>? packageInfo;

  @override
  State<_VersionRow> createState() => _VersionRowState();
}

class _VersionRowState extends State<_VersionRow> {
  late final Future<PackageInfo> _info =
      widget.packageInfo ?? PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return FutureBuilder<PackageInfo>(
      future: _info,
      builder: (context, snapshot) {
        final info = snapshot.data;
        if (info == null) return const SizedBox.shrink();
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => context.go(
            '${destinationPath(TfDestination.settings)}/'
            '$notificationSpikePath',
          ),
          child: Text(
            context.l10n.settingsVersionRow(info.version),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: c.textSecondary,
            ),
          ),
        );
      },
    );
  }
}

/// A full-width tappable row with a title, a line of detail and a chevron.
/// At least 48px tall (the Android touch target), with a focus ring.
class _NavRow extends StatelessWidget {
  const _NavRow({
    required this.title,
    required this.body,
    required this.onTap,
    this.isWarning = false,
  });

  final String title;
  final String body;
  final VoidCallback onTap;
  final bool isWarning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = TfColorSet.of(context);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TfRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: TfSize.xl),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TfSpacing.s3),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: theme.textTheme.bodyLarge),
                      Text(
                        body,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isWarning ? c.dangerText : c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TfSpacing.s3),
                Icon(
                  TfIcons.chevronRight,
                  size: TfIcons.standard,
                  color: c.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
