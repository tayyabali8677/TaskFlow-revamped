import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../l10n/l10n.dart';
import '../../router/app_router.dart';
import '../placeholder_screen.dart';

/// The app version shown in Settings > About. Keep in step with `pubspec.yaml`.
const String appVersion = '0.1.0';

/// Settings: Data and backup arrive with the backup task; everything else is a
/// placeholder. About carries the hidden entry to the notification check
/// (long-press the version row; plan decision D16).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        const Expanded(
          child: PlaceholderScreen(destination: TfDestination.settings),
        ),
        Padding(
          padding: const EdgeInsets.all(TfSpacing.s6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.settingsAboutTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: TfSpacing.s2),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => context.go(
                    '${destinationPath(TfDestination.settings)}/'
                    '$notificationSpikePath',
                  ),
                  child: Text(
                    context.l10n.settingsVersionRow(appVersion),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
