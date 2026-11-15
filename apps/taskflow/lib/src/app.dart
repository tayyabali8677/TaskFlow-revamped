import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import 'core/errors/storage_full_notice.dart';
import 'core/shortcuts/app_shortcuts.dart';
import 'core/theme/appearance.dart';
import 'core/theme/reduced_motion_routes.dart';
import 'core/theme/theme_mode_controller.dart';
import 'di/appearance_providers.dart';
import 'di/locale_providers.dart';
import 'di/platform.dart';
import 'di/theme_providers.dart';
import 'l10n/format_scope.dart';
import 'l10n/l10n.dart';
import 'l10n/locale_support.dart';
import 'features/focus/blocker/focus_lock.dart';
import 'features/progression/celebration_host.dart';
import 'features/progression/progression_lifecycle.dart';
import 'features/settings/data_backup/auto_backup_lifecycle.dart';
import 'features/sync/sync_lifecycle.dart';
import 'notifications/notification_activation_listener.dart';
import 'router/app_router.dart';
import 'router/app_routes.dart' show RpgRoute;
import 'shell/android_shell.dart' show androidToastBottomInset;

/// The application root below the bootstrap gate.
class TaskFlowApp extends ConsumerWidget {
  const TaskFlowApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final android = ref.watch(platformKindProvider) == TfPlatformKind.android;
    // The stored appearance loads in the background; until it arrives the
    // defaults are in use. Watching the load keeps it alive for the Appearance
    // screen's loading and error states.
    ref.watch(appearanceLoadProvider);
    final appearance = ref.watch(appearanceProvider);
    // The stored language loads in the background too; until it arrives the
    // app follows the system language. A change applies live, no restart.
    ref.watch(languageLoadProvider);
    final chosen = ref.watch(languageProvider).locale;
    final format = ref.watch(localeFormatProvider);
    // The chosen theme (palette) loads in the background too; until it
    // arrives the default palette is in use. A change applies live.
    ref.watch(themeLoadProvider);
    final palette = ref.watch(activePaletteProvider);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: appearanceTheme(
        Brightness.light,
        appearance.accent,
        palette: palette,
      ),
      darkTheme: appearanceTheme(
        Brightness.dark,
        appearance.accent,
        palette: palette,
      ),
      themeMode: ref.watch(themeModeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // null follows the system, resolved by resolveSystemLocale (zh_CN to
      // Simplified Chinese, anything unknown to English).
      locale: chosen,
      localeListResolutionCallback: (device, supported) =>
          resolveSystemLocale(device, supported),
      routerConfig: router,
      // The overlay scope sits above the navigator: it hosts the toast stack
      // (undo toasts included), which is not a route. It is mounted once, here.
      builder: (context, child) => TfFormatScope(
        format: format,
        child: _LocaleTypography(
          child: MediaQuery(
            // The chosen text size sits on top of the system's.
            data: MediaQuery.of(context).copyWith(
              textScaler: composeTextScaler(
                MediaQuery.textScalerOf(context),
                appearance.textScale,
              ),
            ),
            child: TfDensityScope(
              density: appearance.density,
              child: AutoBackupLifecycle(
                child: SyncLifecycle(
                  child: ProgressionLifecycle(
                    child: NotificationActivationListener(
                      router: router,
                      child: AppShortcuts(
                        child: FocusLockHost(
                          child: TfOverlayScope(
                            toastBottomInset:
                                android ? androidToastBottomInset : 0,
                            // The celebration overlay sits above the whole app and
                            // takes no pointer events outside its card.
                            child: CelebrationHost(
                              onView: (tab) =>
                                  router.go(RpgRoute(tab).location),
                              child: StorageFullNotice(
                                child: ReducedMotionRoutes(
                                  child: child ?? const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Rebuilds the text theme for the language in use (P9-T02): Naskh leads and
/// the line heights widen in Arabic and Urdu, the Chinese scale applies in
/// Chinese. English and Spanish already have the base theme, so nothing is
/// rebuilt for them.
class _LocaleTypography extends StatelessWidget {
  const _LocaleTypography({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    if (TfScripts.of(locale) == TfScript.latin) return child;
    return Theme(
      data: TfTheme.localize(Theme.of(context), locale),
      child: child,
    );
  }
}
