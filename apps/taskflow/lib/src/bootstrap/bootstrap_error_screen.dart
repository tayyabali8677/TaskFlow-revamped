import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:tf_ui/tf_ui.dart';

import '../l10n/l10n.dart';

/// Shown when the database cannot be opened at launch.
///
/// Deliberately plain and loud: the raw message, selectable so it can be
/// copied. The designed recovery experience (ST-05) is a later screen
/// (app scaffold spec section 9). It builds its own [MaterialApp] because it
/// replaces the whole app, so no router, theme or localisation above it can be
/// assumed.
class BootstrapErrorScreen extends StatelessWidget {
  const BootstrapErrorScreen({super.key, required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: TfTheme.light(),
      darkTheme: TfTheme.dark(),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.bootstrapErrorTitle,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.l10n.bootstrapErrorBody,
                          style: theme.textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 16),
                        SelectableText(
                          error.toString(),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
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
}
