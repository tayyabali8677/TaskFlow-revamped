import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../di/providers.dart';
import '../features/onboarding/onboarding_providers.dart';
import 'bootstrap_error_screen.dart';
import 'startup_loading_screen.dart';

/// Holds the app back until the database is open and the device row exists.
///
/// While it opens, [StartupLoadingScreen] shows (ST-04). Any failure on that
/// path shows [BootstrapErrorScreen] (ST-05): the recovery screen, never the
/// raw message. Beneath the gate, the repository providers
/// can read their dependencies synchronously.
class BootstrapGate extends ConsumerWidget {
  const BootstrapGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final device = ref.watch(deviceProvider);
    return device.when(
      // The module choice and the first-run marker are read before the app
      // shows, so a hidden module never flashes in the sidebar and a first
      // run opens straight into setup. A store that cannot be read counts as
      // "everything shown, setup done" and never blocks the start.
      data: (_) => ref.watch(startupSettingsProvider).when(
            data: (_) => child,
            error: (_, __) => child,
            loading: () => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: TfTheme.light(),
              darkTheme: TfTheme.dark(),
              home: const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
      error: (error, _) => BootstrapErrorScreen(error: error),
      loading: () => const StartupLoadingScreen(),
    );
  }
}
