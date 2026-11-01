import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import 'l10n/l10n.dart';
import 'features/settings/data_backup/auto_backup_lifecycle.dart';
import 'notifications/notification_activation_listener.dart';
import 'router/app_router.dart';

/// The application root below the bootstrap gate.
class TaskFlowApp extends ConsumerWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: TfTheme.light(),
      darkTheme: TfTheme.dark(),
      themeMode: ThemeMode.system,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
      builder: (context, child) => AutoBackupLifecycle(
        child: NotificationActivationListener(
          router: router,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
