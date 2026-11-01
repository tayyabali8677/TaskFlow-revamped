import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tf_ui/tf_ui.dart';

import '../di/providers.dart';
import 'bootstrap_error_screen.dart';

/// Holds the app back until the database is open and the device row exists.
///
/// Any failure on that path shows [BootstrapErrorScreen] with the raw message
/// (app scaffold spec section 9). Beneath the gate, the repository providers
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
      loading: () => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TfTheme.light(),
        darkTheme: TfTheme.dark(),
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}
