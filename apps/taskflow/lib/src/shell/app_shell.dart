import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../di/platform.dart';
import 'android_shell.dart';
import 'desktop_shell.dart';

/// The single entry widget for navigation chrome.
///
/// Chooses between [DesktopShell] and [AndroidShell] by **platform**, never by
/// window width (app scaffold spec section 3): the information architecture
/// deliberately differs by platform, so branching on width would contradict a
/// decision already made. Width only matters inside [DesktopShell], which
/// decides between its expanded and collapsed forms.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (ref.watch(platformKindProvider)) {
      TfPlatformKind.desktop => DesktopShell(navigationShell: navigationShell),
      TfPlatformKind.android => AndroidShell(navigationShell: navigationShell),
    };
  }
}
