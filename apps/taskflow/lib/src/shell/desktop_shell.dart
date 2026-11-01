import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Desktop chrome (SH-01 / SH-02).
///
/// Minimal for now: it hosts the current destination and nothing else. The
/// sidebar, rail and top bar arrive with the desktop shell task, once the
/// navigation-item components exist.
class DesktopShell extends StatelessWidget {
  const DesktopShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(body: navigationShell);
}
