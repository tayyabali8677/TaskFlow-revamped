import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:tf_ui/tf_ui.dart';

import '../../../l10n/l10n.dart';
import '../../../router/app_router.dart';
import 'backup_section.dart';
import 'import_section.dart';
import 'legacy_export_section.dart';
import 'shared_widgets.dart';

/// Settings > Data and backup (S-90): backups, restore and import on one
/// scrollable page. Reading width is capped on a wide desktop window.
class DataBackupScreen extends StatelessWidget {
  const DataBackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          key: const ValueKey('data-backup-screen'),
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
                l10n.dataBackupTitle,
                style: theme.textTheme.headlineLarge,
              ),
            ),
            const SizedBox(height: TfSpacing.s6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TfButton.secondary(
                label: l10n.exportRowTitle,
                onPressed: () => context.go(
                  '${destinationPath(TfDestination.settings)}/$exportPath',
                ),
              ),
            ),
            const SizedBox(height: TfSpacing.s6),
            const BackupSection(),
            const GroupDivider(),
            const LegacyExportSection(),
            const GroupDivider(),
            const ImportSection(),
          ],
        ),
      ),
    );
  }
}
