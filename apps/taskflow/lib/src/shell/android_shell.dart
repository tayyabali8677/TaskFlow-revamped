import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Android chrome (SH-03).
///
/// Minimal for now: it hosts the current destination and nothing else. The
/// bottom bar, capture button and "More" sheet arrive with the Android shell
/// task, once the navigation-item components exist.
class AndroidShell extends StatelessWidget {
  const AndroidShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) => Scaffold(body: navigationShell);
}
