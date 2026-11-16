import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../di/platform.dart';
import '../features/settings/about/updates/update_section.dart';
import '../features/tour/tour_layer.dart';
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
    // The guided tour (P15-T08) sits over the chrome and lets taps through;
    // the weekly update check (P15-T09, off by default) runs once here.
    return UpdateAutoCheck(
      child: TourLayer(
        child: switch (ref.watch(platformKindProvider)) {
          TfPlatformKind.desktop =>
            DesktopShell(navigationShell: navigationShell),
          TfPlatformKind.android =>
            AndroidShell(navigationShell: navigationShell),
        },
      ),
    );
  }
}
