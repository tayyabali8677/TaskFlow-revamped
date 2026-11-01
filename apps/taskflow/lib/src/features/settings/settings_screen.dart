import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';

/// Settings: Data and backup arrive with the backup task; everything else is a
/// placeholder. About carries the hidden entry to the notification check
/// (long-press the version row; plan decision D16). One scrollable list, so a
/// short window never overflows.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.packageInfo});

  /// Test seam; defaults to the platform's package info (the pubspec version).
  final Future<PackageInfo>? packageInfo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      key: const ValueKey(TfDestination.settings),
      padding: const EdgeInsets.all(TfSpacing.s6),
      children: [
        Text(
          destinationLabel(context, TfDestination.settings),
          style: theme.textTheme.headlineLarge,
        ),
        const SizedBox(height: TfSpacing.s4),
        Text(
          context.l10n.placeholderComingSoon,
          style: theme.textTheme.bodyLarge,
        ),
        const SizedBox(height: TfSpacing.s6),
        Text(
          context.l10n.settingsAboutTitle,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: TfSpacing.s2),
        FutureBuilder<PackageInfo>(
          future: packageInfo ?? PackageInfo.fromPlatform(),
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
                style: theme.textTheme.bodyMedium,
              ),
            );
          },
        ),
      ],
    );
  }
}
