import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../di/providers.dart';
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
      data: (_) => child,
      error: (error, _) => BootstrapErrorScreen(error: error),
      loading: () => const StartupLoadingScreen(),
    );
  }
}
