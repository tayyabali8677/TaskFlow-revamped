/// ST-04: the launch screen shown while the database opens. It builds its own
/// [MaterialApp] because it replaces the whole app: no router, theme or
/// localisation above it can be assumed.
library;

import 'package:flutter/material.dart';
import 'package:tf_ui/tf_ui.dart';

import '../l10n/l10n.dart';

Widget _frame({required Widget home}) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TfTheme.light(),
      darkTheme: TfTheme.dark(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );

/// ST-04: shown while the database opens, which after an update includes
/// migrating it. The bar has no value: opening a file reports no steps.
class StartupLoadingScreen extends StatelessWidget {
  const StartupLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) => _frame(
        home: Builder(
          builder: (context) {
            final l10n = context.l10n;
            final theme = Theme.of(context);
            final c = TfColorSet.of(context);
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Padding(
                        padding: const EdgeInsets.all(TfSpacing.s6),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.appName,
                                style: theme.textTheme.headlineMedium),
                            const SizedBox(height: TfSpacing.s6),
                            Semantics(
                              liveRegion: true,
                              label: l10n.sysstMigratingLabel,
                              child: LinearProgressIndicator(
                                color: c.accentFill,
                                backgroundColor: c.surfaceSubtle,
                              ),
                            ),
                            const SizedBox(height: TfSpacing.s5),
                            Text(
                              l10n.sysstMigratingTitle,
                              style: theme.textTheme.titleMedium,
                            ),
                            const SizedBox(height: TfSpacing.s2),
                            Text(
                              l10n.sysstMigratingBody,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: c.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      );
}
